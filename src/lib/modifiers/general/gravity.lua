local indoc = require("lib.utils.indoc").indoc
local parsing = require("lib.utils.parsing")
local ArgType, parse_args = parsing.ArgType, parsing.parse_args

---@class Gravity : Effect
---@field factor number
local Gravity = {}
Gravity.__index = Gravity

---@return Gravity?, string? error
function Gravity.parse(parser)
  ---@type Gravity
  local res = setmetatable({
    enabled = true,
    is_effect = true,
    factor = 1.,
  } --[[@as Gravity]], Gravity)

  local error = parse_args(parser, {
    { type = ArgType.NUMBER, target = { res, "factor" } },
  })

  if error then return nil, error end

  return res, nil
end

function Gravity.name()
  return "Gravity"
end

function Gravity.description()
  return "Changes gravity during the swap this modifier is applied to."
end

function Gravity.documentation()
  return {
    name = Gravity.name(),
    args = { {
      name = "multiplier",
      type = ArgType.NUMBER,
      description = "Gravity multiplier",
    } },
    description = Gravity.description(),
    example = indoc([[
      2 34 => 2 34 | Gravity(0.2) | Final
    ]]),
  } --[[@as ModifierDocumentation]]
end

function Gravity:enable()
  self.enabled = true
end

function Gravity:disable()
  self.enabled = false
end

function Gravity:on_frame(state)
  if self.factor ~= self.factor then self.factor = 1. end
  state.game.hunter_character:call("set_Gravity2", -9.81 * self.factor)
end

function Gravity:__tostring()
  return string.format("Gravity(%s)", self.factor)
end

return Gravity
