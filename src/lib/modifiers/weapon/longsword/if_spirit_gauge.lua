local indoc = require("lib.utils.indoc").indoc
local parsing = require("lib.utils.parsing")
local ArgType, parse_args, Comparison = parsing.ArgType, parsing.parse_args, parsing.Comparison
local Weapon = require("lib.moveset").Weapon

---@class IfSpiritGauge : Check
---@field comparison Comparison
local IfSpiritGauge = {}
IfSpiritGauge.__index = IfSpiritGauge

---@return IfSpiritGauge?, string? error
function IfSpiritGauge.parse(parser)
  ---@type IfSpiritGauge
  local res = setmetatable({
    enabled = true,
    comparison = Comparison.new(),
  } --[[@as IfSpiritGauge]], IfSpiritGauge)

  local error = parse_args(parser, {
    { type = ArgType.COMPARISON, target = { res, "comparison" } },
  })

  if error then return nil, error end

  return res
end

function IfSpiritGauge.name()
  return "IfSpiritGauge"
end

function IfSpiritGauge.description()
  return "Checks the level of the spirit gauge against the provided value."
end

function IfSpiritGauge.documentation()
  return {
    name = IfSpiritGauge.name(),
    args = { {
      name = "check",
      type = ArgType.COMPARISON,
      description = "Spirit gauge level check",
    } },
    description = IfSpiritGauge.description(),
    example = indoc([[
      2 6 => 2 22 | IfSpiritGauge(>= 4)
    ]]),
  } --[[@as ModifierDocumentation]]
end

function IfSpiritGauge:enable()
  self.enabled = true
end

function IfSpiritGauge:disable()
  self.enabled = false
end

function IfSpiritGauge:check(state)
  if not state.game.weapon_type == Weapon.LongSword then return false end
  local aura_level = state.game.weapon_handling:call("get_AuraLevel")
  return self.comparison:check(aura_level)
end

function IfSpiritGauge:__tostring()
  return string.format("IfSpiritGauge(%s)", self.comparison)
end

return IfSpiritGauge
