local indoc = require("lib.utils.indoc").indoc
local parsing = require("lib.utils.parsing")
local ArgType, parse_args = parsing.ArgType, parsing.parse_args
local Weapon = require("lib.moveset").Weapon

---@class IfHasExtracts : Check
---@field red boolean
---@field white boolean
---@field orange boolean
local IfHasExtracts = {}
IfHasExtracts.__index = IfHasExtracts

---@return IfHasExtracts?, string? error
function IfHasExtracts.parse(parser)
  ---@type IfHasExtracts
  local res = setmetatable({
    enabled = true,
    red = false,
    white = false,
    orange = false,
  } --[[@as IfHasExtracts]], IfHasExtracts)

  local error = parse_args(parser, {
    { type = ArgType.BOOLEAN, target = { res, "red" } },
    { type = ArgType.BOOLEAN, target = { res, "white" } },
    { type = ArgType.BOOLEAN, target = { res, "orange" } },
  })

  if error then return nil, error end

  return res
end

function IfHasExtracts.name()
  return "IfHasExtracts"
end

function IfHasExtracts.description()
  return "Checks what extracts the player has. A value of false means the extract isn't checked."
end

function IfHasExtracts.documentation()
  return {
    name = IfHasExtracts.name(),
    args = { {
      name = "red",
      type = ArgType.BOOLEAN,
      description = "Red extract check",
    }, {
      name = "white",
      type = ArgType.BOOLEAN,
      description = "White extract check",
    }, {
      name = "orange",
      type = ArgType.BOOLEAN,
      description = "Orange extract check",
    } },
    description = IfHasExtracts.description(),
    example = indoc([[
      2 0 => 2 3 | IfHasExtracts(true, false, false)
    ]]),
  } --[[@as ModifierDocumentation]]
end

function IfHasExtracts:enable()
  self.enabled = true
end

function IfHasExtracts:disable()
  self.enabled = false
end

function IfHasExtracts:check(state)
  if not state.game.weapon_type == Weapon.InsectGlaive then return false end

  if self.red and not state.game.weapon_handling:call("get_IsRed") then return false end
  if self.white and not state.game.weapon_handling:call("get_IsWhite") then return false end
  if self.orange and not state.game.weapon_handling:call("get_IsOrange") then return false end

  return true
end

function IfHasExtracts:__tostring()
  return string.format("IfHasExtracts(%s, %s, %s)", self.red, self.white, self.orange)
end

return IfHasExtracts
