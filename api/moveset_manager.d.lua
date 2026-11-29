---@class ExternalMod
---@field attributes table<string, number>

---@class GameState
---@field player_mgr? REManagedObject
---@field player? REManagedObject
---@field hunter_character? REManagedObject
---@field weapon_type? integer
---@field weapon_handling? REManagedObject

---@class MovesetManagerState
---@field external table<string, ExternalMod>
---@field game GameState
MovesetManagerState = {}
