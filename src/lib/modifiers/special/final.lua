local indoc = require("lib.utils.indoc").indoc

---@class Final : Special
local Final = {}
Final.__index = Final

---@return Final?, string? error
---@diagnostic disable-next-line:unused-local
function Final.parse(parser)
  return setmetatable({
    enabled = true,
    is_special = true,
  } --[[@as Final]], Final), nil
end

function Final.name()
  return "Final"
end

function Final.description()
  return "Stops the swap chain after the swap this modifier is applied to."
end

function Final.documentation()
  return {
    name = Final.name(),
    args = {},
    description = Final.description(),
    example = indoc([[
      2 6 => 2 37 | Final
      2 37 => 2 6 | Final
    ]]),
  } --[[@as ModifierDocumentation]]
end

function Final:enable()
  self.enabled = true
end

function Final:disable()
  self.enabled = false
end

function Final:__tostring()
  return "Final"
end

return Final
