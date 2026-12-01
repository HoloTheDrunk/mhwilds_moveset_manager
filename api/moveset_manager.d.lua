---@meta

---@class ExternalMod
---@field enabled boolean Managed by the Moveset Manager mod. External mod developers shouldn't modify this value.
---@field attributes table<string, number> Values that need to be exposed to moveswap files.

---@class GameState
---@field player_mgr? REManagedObject app.PlayerManager
---@field player? REManagedObject app.cPlayerManageInfo
---@field hunter_character? REManagedObject app.HunterCharacter
---@field weapon_type? integer
---@field weapon_handling? REManagedObject app.cHunterWp<XX>Handling

---@class MovesetManagerState
---@field external table<string, ExternalMod>
---@field game GameState
MovesetManagerState = {}

---@param mod_name string
---@param attributes table<string, number> Values that need to be exposed to moveswap files.
---@return table<string, number> attributes A reference to the attributes table, just for ergonomic reasons.
function MovesetManagerState:register_external_mod(mod_name, attributes) end

---@param fn fun(swap: Swap): nil A function to be run every time a swap happens.
---@return nil
function MovesetManagerState:register_swap_callback(fn) end
