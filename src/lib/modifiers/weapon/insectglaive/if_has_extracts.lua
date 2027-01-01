local indoc = require("lib.utils.indoc").indoc
local parsing = require("lib.utils.parsing")
local ArgType, parse_args, Comparison = parsing.ArgType, parsing.parse_args, parsing.Comparison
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
  return "Checks what extracts player has."
end

function IfHasExtracts.documentation()
  return {
    name = IfHasExtracts.name(),
    args = { {
      name = "red",
      type = ArgType.BOOLEAN,
      description = "Red Extract check",
    }, {
      name = "white",
      type = ArgType.BOOLEAN,
      description = "White Extract check",
    },{
      name = "orange",
      type = ArgType.BOOLEAN,
      description = "Orange Extract check",
    } },
    description = IfHasExtracts.description(),
    example = indoc([[
      2 6 => 2 22 | IfHasExtracts(true, false, true)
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
  local red = state.game.weapon_handling:call("get_IsRed")
  local white = state.game.weapon_handling:call("get_IsWhite")
  local orange = state.game.weapon_handling:call("get_IsOrange")
  return (not self.red or self.red == red)
  and (not self.white or self.white == white)
  and (not self.orange or self.orange == orange)
end

function IfHasExtracts:__tostring()
  return string.format("IfHasExtracts(%s, %s, %s)", self.red, self.white, self.orange)
end

return IfHasExtracts
