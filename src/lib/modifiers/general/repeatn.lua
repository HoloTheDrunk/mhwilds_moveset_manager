local utils = require("lib.utils.parsing")
local parse_args, ArgType = utils.parse_args, utils.ArgType

---@class MaxRepeats : Check
---@field n integer
---@field current integer
local MaxRepeats = {}
MaxRepeats.__index = MaxRepeats

---@return MaxRepeats?, string? error
function MaxRepeats.parse(parser)
  ---@type MaxRepeats
  local res = setmetatable({
    enabled = true,
    n = 0,
    current = 0,
  } --[[@as MaxRepeats]], MaxRepeats)

  local error = parse_args(parser, {
    { type = ArgType.INTEGER, target = { res, "n" } }
  })

  if error then return nil, error end

  return res, nil
end

function MaxRepeats:name()
  return "MaxRepeats"
end

function MaxRepeats:description()
  return "Only allows the swap N times in a row."
end

function MaxRepeats:enable()
  self.enabled = true
end

function MaxRepeats:disable()
  self.enabled = false
end

function MaxRepeats:check(state)
  -- FIXME: modifiers currently don't know the swap being checked
  error("Unimplemented")
  -- return state.prev_swap and state.prev_swap.id == self.n
end

function MaxRepeats:__tostring()
  return string.format("MaxRepeats(%d)", self.n)
end

return MaxRepeats
