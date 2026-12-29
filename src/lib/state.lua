local Manager     = require("lib.moveset_manager")
local Editor      = require("lib.editor.editor")

---@class GameState
local GameState   = {}
GameState.__index = GameState
function GameState.new()
  return setmetatable({
    player_mgr = sdk.get_managed_singleton("app.PlayerManager")
  } --[[@as GameState]], GameState)
end

---@return boolean success false if something failed to get initialized
---@return boolean? weapon_changed
function GameState:init()
  if not self.player_mgr then
    self.player_mgr = sdk.get_managed_singleton("app.PlayerManager")
  end
  if not self.player_mgr then return false end

  if not self.player then
    self.player = self.player_mgr:call("getMasterPlayer")
  end
  if not self.player then return false end

  if not self.hunter_character then
    self.hunter_character = self.player:call("get_Character")
  end
  if not self.hunter_character then return false end

  return self:update_weapon()
end

---@return boolean success, boolean changed
function GameState:update_weapon()
  ---@type boolean, integer?
  local _, new_weapon_type = pcall(self.hunter_character.call, self.hunter_character, "get_WeaponType")
  if not new_weapon_type then return false, false end

  local weapon_changed = self.weapon_type ~= new_weapon_type
  if weapon_changed then
    self.weapon_type = new_weapon_type
    self.weapon_handling = self.hunter_character:call("get_WeaponHandling")
    if not self.weapon_handling then return false, weapon_changed end
  end

  return true, weapon_changed
end

---@class Control
---@field final boolean
local Control = {}
Control.__index = Control
function Control.new()
  return setmetatable({
    final = false,
  } --[[@as Control]], Control)
end

---@class ModSettings
---@field enabled boolean
---@field show_editor boolean
---@field show_editor_always boolean Show in on_frame instead of on_draw_ui.
---@field debug boolean

---@class ModState
---@field visible boolean
---@field settings ModSettings
---@field game GameState
---@field manager Manager
---@field editor Editor
---@field external table<string, ExternalMod>
---@field pending_registers boolean
---@field swap_callbacks (fun(swap: Swap): nil)[]
---@field control Control
---@field actions Action[]
---@field swaps integer[]
---@field prev_swap? Swap
local ModState = {}
ModState.__index = ModState
---@return ModState
function ModState.new()
  local manager = Manager.new()
  manager:load_movesets()
  manager:load_config()

  local editor = Editor.new()
  editor:on_save(function(_) manager:reload() end)

  return setmetatable(
    {
      visible = false,
      settings = {
        enabled = true,
        show_editor = false,
        show_editor_always = false,
        debug = false,
      },
      game = GameState.new(),
      manager = manager,
      editor = editor,
      external = {},
      pending_registers = false,
      swap_callbacks = {},
      control = Control.new(),
      actions = {},
      swaps = {},
    } --[[@as ModState]], ModState)
end

---@param mod_name string
---@param attributes table<string, number> Values that need to be exposed to moveswap files.
---@return table<string, number> attributes A reference to the attributes table, just for ergonomic reasons.
function ModState:register_external_mod(mod_name, attributes)
  self.external[mod_name] = { enabled = false, attributes = attributes }
  self.pending_registers = true
  return attributes
end

---Enable/disable external mods based on the current moveset.
function ModState:update_external_mods()
  self.pending_registers = false

  -- Disable everything
  for _, ext in pairs(self.external) do
    ext.enabled = false
  end

  -- Enable just the current moveset's mods
  local mv = self.manager:get_active_moveset(self.game.weapon_type)
  if mv then
    for _, mod in ipairs(mv.required_mods) do
      local ext = self.external[mod]
      if ext then
        ext.enabled = true
      else
      end
    end
  end
end

---@param fn fun(swap: Swap): nil A function to be run every time a swap happens.
---@return nil
function ModState:register_swap_callback(fn)
  self.swap_callbacks[#self.swap_callbacks + 1] = fn
end

---@param action Action
---@return nil
function ModState:log_action(action)
  if #self.actions == 0
      or self.actions[#self.actions][1] ~= action[1]
      or self.actions[#self.actions][2] ~= action[2]
  then
    self.actions[#self.actions + 1] = action
  end
end

---@param swap Swap
---@return nil
function ModState:log_swap(swap)
  self.swaps[#self.swaps + 1] = swap.id
  self.prev_swap = swap
end

return ModState
