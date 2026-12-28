local moveset_lib = require("lib.moveset")
local Moveset, Weapon = moveset_lib.Moveset, moveset_lib.Weapon

local lexer_lib = require("lib.lexer")
local Lexer, Token = lexer_lib.Lexer, lexer_lib.Token

local ModifierLib = require("lib.modifiers._mod")

local parsing_utils = require("lib.utils.parsing")
local process, builders, ArgType = parsing_utils.process, parsing_utils.builders, parsing_utils.ArgType

local dump = require("lib.utils.pprint").dump

---@param str string
---@return string
function string.trim(str)
  return str:match([[^%s*(.-)%s*$]])
end

-- Used during development because hand-made parsers are a nightmare to debug.
local depth = 0
local debug_enabled = (os.getenv and os.getenv("DEBUG")) ~= nil
---@param text string
---@return string
local function pad(text)
  return ("|   "):rep(depth) .. text
end
local color_codes = {
  red = 31,
  green = 32,
  yellow = 33,
}
---@param text string
---@param text_color? "red" | "green" | "yellow"
---@return string
local function color(text, text_color)
  local code = color_codes[text_color]
  if code then
    return "\x1b[" .. code .. "m" .. text .. "\x1b[0m"
  else
    return text
  end
end
---@param text string
---@param text_color? "red" | "green" | "yellow"
---@return nil
local function debug_print(text, text_color)
  if not debug_enabled then return end

  if color then
    print(pad(color(text, text_color)))
  else
    print(pad(text))
  end
end
-- Debug utils end

---@class Parser
---@field lexer Lexer
---@field private defers Defer[]
local Parser = {}
Parser.__index = Parser

---@param input string
function Parser.new(input)
  return setmetatable({
    lexer = Lexer.new(input),
    defers = {},
  } --[[@as Parser]], Parser)
end

-- function Parser:debug_state()
--   local s = ""
--   for _, token in ipairs(self.lexer.tokens) do
--     s = s .. " " .. self.lexer:from_span(token.span)
--   end
--   s = s ..
--       ("\ncurrent: %d -> %s (%s)"):format(
--         self.lexer._tok_index,
--         lexer_lib.tok_name[self.lexer.tokens[self.lexer._tok_index].tok],
--         self.lexer:from_span(self.lexer.tokens[self.lexer._tok_index].span)
--       )
--   print(s)
-- end

---@alias MetaAction "run_defers"
---@alias ProcessingTarget [ table, string ] Destination table and field name.
---@alias ProcessingFunc fun(lexer: Lexer, tok: LexedToken, dst: table, field: string): string?
---@alias Process [ProcessingTarget, ProcessingFunc]
---@alias DeferFunc fun(lexer: Lexer, dst: table, field: string): string?
---@alias Defer [ProcessingTarget, DeferFunc]
---@alias SequenceTerminal { tok: Token, process?: Process, defer?: Defer }
---@alias SequenceChoice { choices: SequenceStep }
---@alias SequenceOptional { optional: SequenceStep, revert?: fun(): nil }
---@alias SequenceSubparse { subparse: fun(...): nil }
---@alias SequenceMeta { meta: MetaAction }
---@alias SequenceStep SequenceTerminal | SequenceOptional | SequenceChoice | SequenceMeta | Sequence
---@alias Sequence SequenceStep[]

---@param term SequenceTerminal
---@return string? err
function Parser:parse_sequence_terminal(term)
  debug_print("Terminal: '" .. lexer_lib.tok_name[term.tok] .. "'")

  local cur = self.lexer:next()

  if not cur or cur.tok ~= term.tok then
    local err = string.format("Invalid swap syntax. Expected '%s'", lexer_lib.tok_name[term.tok])
    if not cur then return err .. "." end
    if cur.tok ~= term.tok then
      err = err .. string.format(" got '%s' ('%s').", lexer_lib.tok_name[cur.tok], self.lexer:from_span(cur.span))
    end
    return debug.traceback(err)
  end

  if term.process then
    local target = term.process[1]
    local fn = term.process[2]
    local err = fn(self.lexer, cur, target[1], target[2])
    if err then return debug.traceback(err) end
  end

  if term.defer then
    self.defers[#self.defers + 1] = term.defer
  end
end

---@param opt SequenceOptional
function Parser:parse_sequence_optional(opt)
  debug_print("Optional {")
  depth = depth + 1

  self.lexer:begin_scope()
  local err = self:parse_sequence_dispatch(opt.optional)
  if err then
    if opt.revert then
      opt.revert()
    end
    self.lexer:cancel_scope()
    depth = depth - 1
    debug_print("} Optional KO", "yellow")
    return
  end
  self.lexer:end_scope()

  depth = depth - 1
  debug_print("} Optional OK", "green")
end

---@param choice SequenceChoice
---@return string? err
function Parser:parse_sequence_choice(choice)
  debug_print("Choice {")
  depth = depth + 1

  local success = false
  local err
  for _, option in ipairs(choice.choices) do
    self.lexer:begin_scope()
    err = self:parse_sequence_dispatch(option)
    if err then
      self.lexer:cancel_scope()
    else
      self.lexer:end_scope()
      success = true
      break
    end
  end

  depth = depth - 1
  if not success then
    debug_print("} Choice KO", "red")
    return "No valid next step found while parsing. Last parsing error was: " .. err
  else
    debug_print("} Choice OK", "green")
  end
end

---@param meta SequenceMeta
---@return string? err
function Parser:parse_sequence_meta(meta)
  debug_print("Meta: '" .. meta.meta .. "'")

  if meta.meta == "run_defers" then
    local defers = self.defers
    self.defers = {}

    for _, defer in ipairs(defers) do
      local target = defer[1]
      local fn = defer[2]
      local err = fn(self.lexer, target[1], target[2])
      if err then return debug.traceback(err) end
    end
  end
end

---@param step SequenceStep
---@return string? err
function Parser:parse_sequence_dispatch(step)
  if step.tok then
    return self:parse_sequence_terminal(step --[[@as SequenceTerminal]])
  elseif step.optional then
    return self:parse_sequence_optional(step --[[@as SequenceOptional]])
  elseif step.choices then
    return self:parse_sequence_choice(step --[[@as SequenceChoice]])
  elseif step.meta then
    return self:parse_sequence_meta(step --[[@as SequenceMeta]])
  else
    return self:parse_sequence(step --[[@as Sequence]])
  end
end

---@param sequence Sequence
---@return string? err
function Parser:parse_sequence(sequence)
  debug_print("Sequence {")
  depth = depth + 1
  for _, step in ipairs(sequence) do
    -- NOTE: commented out because I don't remember why this is checked
    -- local tmp = self.lexer:peek()
    -- if not tmp then
    --   depth = depth - 1
    --   print(pad(color("} Sequence KO", "red")))
    --   return debug.traceback("Unexpected end of file.")
    -- end

    local err = self:parse_sequence_dispatch(step)
    if err then
      depth = depth - 1
      debug_print("} Sequence KO", "red")
      return err
    end
  end
  depth = depth - 1
  debug_print("} Sequence OK", "green")
end

---@return Moveset?, string? error
function Parser:parse()
  self.lexer:reset()

  local metadata, err = self:parse_metadata()
  if not metadata then return nil, err end

  local description = nil
  local next = self.lexer:next()
  if next and next.tok == Token["-"] then
    self.lexer:skip_line()
    description, err = self:parse_description()
    if not description then return nil, err end
  end

  local swaps = nil
  next = self.lexer:next()
  if next and next.tok == Token["="] then
    self.lexer:skip_line()
    swaps, err = self:parse_swaps()
    if not swaps then return nil, err end
  end

  local mv_name = string.format("%s - %s", metadata.name, metadata.author)
  return Moveset.new(mv_name, metadata.weapon, swaps or {}, description), nil
end

---@return {name: string, author: string, weapon: Weapon}?, string? error
function Parser:parse_metadata()
  local metadata = {
    name = nil,
    author = nil,
    weapon = nil,
  }

  while true do
    local tok = self.lexer:next()
    if not tok then break end

    -- End of metadata section
    if tok.tok == Token["-"] or tok.tok == Token["="] then break end

    -- Comment
    if tok.tok == Token["!"] then
      self.lexer:skip_line()
      goto continue
    end

    -- Metadata definition is the only option left.
    if tok.tok ~= Token.IDENTIFIER then
      return nil, debug.traceback(string.format(
        "Unexpected token '%s' ('%s') in metadata section.",
        self.lexer:from_span(tok.span), lexer_lib.tok_name[tok.tok]
      ))
    end

    -- Metadata definitions always need a separating colon.
    local peek = self.lexer:peek()
    if not peek or peek.tok ~= Token[":"] then
      return nil, debug.traceback("Expected ':'.")
    end
    -- Skip colon
    self.lexer:next()

    local lower = self.lexer:from_span(tok.span):lower():trim()
    local parse_fn = ({
      name = function() metadata.name = self.lexer:line():trim() end,
      author = function() metadata.author = self.lexer:line():trim() end,
      weapon = function()
        local wp_name = self.lexer:line():trim()
        local wp = Weapon[wp_name]
        if not wp then return "Invalid weapon name" end
        metadata.weapon = wp
      end
    })[lower]
    local err = parse_fn()
    if err then
      return nil, debug.traceback(err)
    end

    ::continue::
  end

  if not metadata.name then
    return nil, debug.traceback("Missing 'name' field in metadata section.")
  end

  if not metadata.author then
    return nil, debug.traceback("Missing 'author' field in metadata section.")
  end

  if not metadata.weapon then
    return nil, debug.traceback("Missing 'weapon' field in metadata section.")
  end

  return metadata
end

---@return string?, string? error
function Parser:parse_description()
  ---@type string[]
  local lines = {}
  while true do
    local peeked = self.lexer:peek()
    if not peeked then return nil, "Unexpected EOF." end

    if peeked.tok == Token["="] then break end
    if peeked.tok == Token["!"] then
      self.lexer:skip_line()
      goto continue
    end

    lines[#lines + 1] = self.lexer:line():trim()
    ::continue::
  end
  local description = nil
  for _, line in ipairs(lines) do
    if #line == 0 then goto continue end

    if description then
      description = description .. "\n" .. line
    else
      description = line
    end
    ::continue::
  end
  return description
end

-- cat ind => cat ind | mod | mod | mod
---@return Swap[]? swaps, string? error
function Parser:parse_swaps()
  local swaps = {}
  while self.lexer:peek() do
    if self.lexer:peek().tok == Token["!"] then
      self.lexer:skip_line()
      goto continue
    end
    local res, err = self:parse_swap()
    if not res then return nil, err end
    swaps[#swaps + 1] = res
    ::continue::
  end
  return swaps
end

---@return Swap?, string? err
function Parser:parse_swap()
  local data = {
    id = -1,
    from_1 = 0,
    from_2 = 0,
    to_1 = 0,
    to_2 = 0,
  }

  local err = self:parse_sequence({
    {
      optional = {
        {
          choices = {
            -- builders[ArgType.INTEGER]({ data, "id" }),
            { tok = Token.NUMBER, process = { { data, "id" }, process.number } },
            { tok = Token["_"] }
          }
        },
        { tok = Token[":"] },
      },
      revert = function() data.id = -1 end,
    },
    builders[ArgType.INTEGER]({ data, "from_1" }),
    builders[ArgType.INTEGER]({ data, "from_2" }),
    { tok = Token["="] },
    { tok = Token[">"] },
    builders[ArgType.INTEGER]({ data, "to_1" }),
    builders[ArgType.INTEGER]({ data, "to_2" }),
  })
  if err then return nil, err end

  ---@type Modifiers
  local modifiers = { checks = {}, effects = {} }
  while true do
    local peeked = self.lexer:peek()
    if not peeked or peeked.tok ~= Token["|"] then break end
    self.lexer:next()
    local error = self:parse_modifier(modifiers)
    if error then return nil, string.format("Swap %d: %s", data.id, error) end
  end

  return { id = data.id, from = { data.from_1, data.from_2 }, to = { data.to_1, data.to_2 }, modifiers = modifiers }
end

---@param modifiers Modifiers
---@return string? err
function Parser:parse_modifier(modifiers)
  local name = self.lexer:next()
  if not name then
    return string.format("Unexpected EOF while parsing modifier.", name)
  end
  if name.tok ~= Token.IDENTIFIER then
    return string.format(
      "Expected IDENTIFIER as modifier name, got '%s' ('%s').",
      self.lexer:from_span(name.span), lexer_lib.tok_name[name.tok]
    )
  end

  local modifier_name = self.lexer:from_span(name.span) --[[@as string]]

  local class = ModifierLib:get(modifier_name)
  if not class then return string.format("Unrecognized modifier '%s'.", modifier_name) end

  local modifier, error = class.parse(self)
  if not modifier then return string.format("Modifier '%s': %s", modifier_name, error) end

  local lower = modifier_name:gsub("([a-z])([A-Z])", "%1_%2"):lower()

  if (modifier --[[@as Check]]).check then
    modifiers.checks[#modifiers.checks + 1] = modifier --[[@as Check]]
  elseif (modifier --[[@as Effect]]).is_effect then
    modifiers.effects[#modifiers.effects + 1] = modifier --[[@as Effect]]
  elseif (modifier --[[@as Special]]).is_special then
    modifiers[lower] = modifier
  else
    if re then
      log.warn("Unclassifiable modifier: " .. dump(modifier))
    else
      print(color("Unclassifiable modifier: " .. dump(modifier), "red"))
    end
  end
end

if not debug.getinfo(3) then
  local content = [[
name: My Moveset
author: Me
weapon: Hammer
!weapon: Longsword
----
!Ignored line
Switches Big Bang I and Overhead Smash I around.
Not very useful.
====
_: 1 -1 => 1 167 | IfSpiritGauge(> 1)
]]

  if arg and #arg > 0 and arg[1] == "--stdin" then
    content = io.stdin:read("*a")
  end

  local mv, err = Parser.new(content):parse()

  if not mv then
    print(err)
    if not re then
      os.exit(1)
    end
  else
    print(tostring(mv))
  end
end

return Parser
