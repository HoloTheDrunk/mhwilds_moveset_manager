local modifier_lib = require("lib.modifiers._mod")
local Parser = require("lib.parser")
local FileSelector = require("lib.editor.file_selector")
local pprint = require("lib.utils.pprint")
local parsing = require("lib.utils.parsing")

---@class DocumentationOpen
---@field main boolean
---@field parameters boolean
---@field description boolean
---@field example boolean
---@field counter_example boolean

---@class Editor
---@field private pretty_display boolean
---@field private file_selector FileSelector
---@field private loaded_moveset Moveset?
---@field private load_err string?
---@field private last_documented_modifier Modifier?
---@field private documentation_open DocumentationOpen
local Editor = {}
Editor.__index = Editor

function Editor.new()
  return setmetatable({
    pretty_display = false,
    file_selector = FileSelector.new("movesets", ".moveswap"),
    loaded_moveset = nil,
    load_err = nil,
    last_documented_modifier = nil,
    documentation_open = {
      main = true,
      parameters = true,
      description = true,
      example = true,
      counter_example = true,
    },
  } --[[@as Editor]], Editor)
end

---@return nil
function Editor:parse_moveset()
  if #self.file_selector.text > 0 then
    self.loaded_moveset, self.load_err = Parser.new(self.file_selector.text):parse()
  end
end

---@param input string
---@param pos integer
---@return string?
local function surrounding_word(input, pos)
  local s, e = pos, pos

  while s > 1 and input:sub(s - 1, s - 1):match("%a") do
    s = s - 1
  end

  while e < #input and input:sub(e + 1, e + 1):match("%a") do
    e = e + 1
  end

  local res = input:sub(s, e)

  local check = res:match("%a+")
  if not check or #check < #res then return nil end

  return input:sub(s, e)
end

---@param modifier Modifier
---@return nil
function Editor:draw_modifier_documentation(modifier)
  local documentation = modifier.documentation()

  imgui.set_next_item_open(self.documentation_open.main)
  self.documentation_open.main = imgui.tree_node(documentation.name)
  if self.documentation_open.main then
    -- Description
    imgui.set_next_item_open(self.documentation_open.description)
    self.documentation_open.description = imgui.tree_node("Description")
    if self.documentation_open.description then
      imgui.text(documentation.description)
      imgui.tree_pop()
    end

    -- Parameters
    if #documentation.args > 0 then
      imgui.set_next_item_open(self.documentation_open.parameters)
      self.documentation_open.parameters = imgui.tree_node("Parameters")
      if self.documentation_open.parameters then
        for _, arg in ipairs(documentation.args) do
          local types = parsing.decompose_arg_type(arg.type)
          local str_types = {}
          for i, type in ipairs(types) do
            str_types[i] = parsing.arg_type_name[type]
          end
          local full_type = pprint.join(str_types, " | ")

          imgui.text(arg.name .. " : ")
          imgui.same_line()
          imgui.text_colored(full_type, 0xff007fff)
          if arg.description then
            imgui.text_colored(arg.description, 0xffaaaaaa)
          end
        end

        imgui.tree_pop()
      end
    end

    -- Example
    imgui.set_next_item_open(self.documentation_open.example)
    self.documentation_open.example = imgui.tree_node("Example")
    if self.documentation_open.example then
      imgui.begin_rect()
      imgui.text(documentation.example)
      imgui.end_rect(0, 0)
      imgui.tree_pop()
    end

    -- Counter-example
    if documentation.counter_example then
      imgui.set_next_item_open(self.documentation_open.counter_example)
      self.documentation_open.counter_example = imgui.tree_node("Erroneous usage example")
      if self.documentation_open.counter_example then
        imgui.begin_rect()
        imgui.text(documentation.counter_example)
        imgui.end_rect(0, 0)
        imgui.tree_pop()
      end
    end

    imgui.tree_pop()
  end
end

function Editor:draw_ui()
  if self.file_selector:draw_ui() then self:parse_moveset() end

  -- Editor
  local font_size = imgui.get_default_font_size()
  local editor_size = imgui.calc_text_size(self.file_selector.text)
      + Vector2f.new(font_size * 2, font_size * 1.75)

  local changed, s_start, s_end = false, 0, 0
  changed, self.file_selector.text, s_start, s_end = imgui.input_text_multiline(
    "##Editor",
    self.file_selector.text,
    editor_size,
    32
  )

  -- Documentation
  local selected_text = self.file_selector.text:sub(s_start, s_end):trim()
  local modifier = modifier_lib:get(selected_text)
  if not modifier then
    local surround = surrounding_word(self.file_selector.text, s_start)
    modifier = surround and modifier_lib:get(surround)
  end
  if not modifier then
    modifier = self.last_documented_modifier
  else
    self.last_documented_modifier = modifier
  end

  if modifier then
    imgui.begin_rect()
    self:draw_modifier_documentation(modifier)
    imgui.end_rect(0, 0)
  end

  -- Validation
  if changed then
    self:parse_moveset()
  end

  if self.load_err then
    imgui.text_colored("Invalid moveset", 0xff7777ff)
    if self.load_err then
      imgui.text(self.load_err)
    end
  elseif self.loaded_moveset then
    imgui.text_colored("Valid moveset", 0xff77ff77)
  end
end

---@return boolean keep_open
function Editor:on_draw_ui()
  local keep_open = imgui.begin_window("Moveset Manager Editor", true)
  self:draw_ui()
  imgui.end_window()
  return keep_open
end

return Editor
