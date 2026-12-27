local indoc = require("lib.utils.indoc").indoc
local parsing = require("lib.utils.parsing")
local ArgType, parse_args, Comparison = parsing.ArgType, parsing.parse_args, parsing.Comparison
local Weapon = require("lib.moveset").Weapon

---@class IfRenkiGauge : Check
---@field comparison Comparison
local IfRenkiGauge = {}
IfRenkiGauge.__index = IfRenkiGauge

---@return IfRenkiGauge?, string? error
function IfRenkiGauge.parse(parser)
  ---@type IfRenkiGauge
  local res = setmetatable({
    enabled = true,
    comparison = Comparison.new(),
  } --[[@as IfRenkiGauge]], IfRenkiGauge)

  local error = parse_args(parser, {
    { type = ArgType.COMPARISON, target = { res, "comparison" } },
  })

  if error then return nil, error end

  return res
end

function IfRenkiGauge.name()
  return "IfRenkiGauge"
end

function IfRenkiGauge.description()
  return "Checks the level of the renki gauge against the provided value."
end

function IfRenkiGauge.documentation()
  return {
    name = IfRenkiGauge.name(),
    args = { {
      name = "check",
      type = ArgType.COMPARISON,
      description = "Renki gauge fill check",
    } },
    description = IfRenkiGauge.description(),
    example = indoc([[
      2 6 => 2 22 | IfRenkiGauge(>= 0.5)
    ]]),
  } --[[@as ModifierDocumentation]]
end

function IfRenkiGauge:enable()
  self.enabled = true
end

function IfRenkiGauge:disable()
  self.enabled = false
end

function IfRenkiGauge:check(state)
  if not state.game.weapon_type == Weapon.LongSword then return false end
  local renki_gauge = state.game.weapon_handling:call("get_RenkiGauge"):call("get_Value")
  return self.comparison:check(renki_gauge)
end

function IfRenkiGauge:__tostring()
  return string.format("IfRenkiGauge(%s)", self.comparison)
end

return IfRenkiGauge
