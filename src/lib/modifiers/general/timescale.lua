local indoc = require("lib.utils.indoc").indoc
local parsing = require("lib.utils.parsing")
local ArgType, parse_args = parsing.ArgType, parsing.parse_args

---@class Timescale : Effect
---@field ts number
local Timescale = {}
Timescale.__index = Timescale

---@return Timescale?, string? error
function Timescale.parse(parser)
  ---@type Timescale
  local res = setmetatable({
    enabled = true,
    is_effect = true,
    ts = 1.,
  } --[[@as Timescale]], Timescale)

  local error = parse_args(parser, {
    { type = ArgType.NUMBER, target = { res, "ts" } },
  })

  if error then return nil, error end

  return res
end

function Timescale.name()
  return "Timescale"
end

function Timescale.description()
  return "Changes the player's timescale during the swap this modifier is applied to."
end

function Timescale.documentation()
  return {
    name = Timescale.name(),
    args = { {
      name = "scale",
      type = ArgType.NUMBER,
      description = "Timescale multiplier",
    } },
    description = Timescale.description(),
    example = indoc([[
      2 34 => 2 34 | Timescale(5.0) | Final
    ]]),
  } --[[@as ModifierDocumentation]]
end

function Timescale:enable()
  self.enabled = true
end

function Timescale:disable()
  self.enabled = false
end

function Timescale:on_frame(state)
  if self.ts ~= self.ts then self.ts = 1 end
  state.game.player
      :call("get_Controller")
      :call("get_GameObject")
  -- Adding this tiny offset seems to prevent the game from locking up mysteriously
      :call("set_TimeScale", self.ts and self.ts + 0.0001 or 1.)
end

function Timescale:__tostring()
  return string.format("Timescale(%s)", self.ts)
end

return Timescale
