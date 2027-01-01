local data = require("lib.data")
local Logger = require("lib.utils.logger")

---@alias ModifierCategory table<string, Modifier>

---@class ModifierLib
---@field special ModifierCategory
---@field general ModifierCategory
---@field external ModifierCategory
---@field weapon table<Weapon, ModifierCategory>
local ModifierLib = {
  special = require("lib.modifiers.special._mod"),
  general = require("lib.modifiers.general._mod"),
  external = require("lib.modifiers.external._mod"),
  weapon = require("lib.modifiers.weapon._mod"),
} --[[@as ModifierLib]]

---@param name string
---@return Modifier?, string[]? path
function ModifierLib:get(name)
  local special = self.special[name]
  if special then return special, { "special" } end

  local general = self.general[name]
  if general then return general, { "general" } end

  local external = self.external[name]
  if external then return external, { "external" } end

  for id, weapon_category in pairs(self.weapon) do
    Logger:log("debug", "checking " .. tostring(id))
    local weapon = weapon_category[name]
    if weapon then return weapon, { "weapon_category", data.weapon_name[id] } end
  end

  return nil
end

return ModifierLib
