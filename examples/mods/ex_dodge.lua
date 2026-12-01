local mod_name = "ex_dodge"
local LS_ID = 3

local max_dodges = 5
local charge_per_dodge = 10
local colors = {
  background = 0x77444444,
  partial = 0xffff0000,
  fill = 0xff339bff,
  border = 0xff45b8ff,
}

---Tracks when a charges were used to play an animation.
---@type {time: integer, index: integer}[]
local used_charges = {}
local animation_duration = 2.

---@type MovesetManagerState
local state = nil

---@class Attributes
---@field dodges integer
---@field dodge_charge integer

---Is technically nil for a short while but it's not worth the trouble.
---@type Attributes
local attributes = nil
---@type Vector2f?
local screen_size = nil

---@return Vector2f? size in pixels
local function get_screen_size()
  local scene_manager = sdk.get_native_singleton("via.SceneManager")
  if not scene_manager then return end

  local scene_view = sdk.call_native_func(
    scene_manager,
    sdk.find_type_definition("via.SceneManager") --[[@as RETypeDefinition]],
    "get_MainView"
  )
  if not scene_view then return end

  local size = scene_view:call("get_Size")
  if not size then return end

  return Vector2f.new(size:get_field("w"), size:get_field("h"))
end

---@return boolean
local function enabled()
  return state.external[mod_name] ~= nil
      and state.external[mod_name].enabled
end

---@return boolean initialized
local function init()
  if not screen_size then
    screen_size = get_screen_size()
  end

  -- Initialize our mod's attributes that need to be available from within a moveswap
  if not state and MovesetManagerState then
    state = MovesetManagerState --[[@as MovesetManagerState]]
    attributes = state:register_external_mod(mod_name, { dodges = max_dodges, dodge_charge = 0 })
    state:register_swap_callback(function(swap)
      if not init() or not enabled() then return end

      if swap.to[1] == 1 and swap.to[2] == 167 then
        used_charges[#used_charges + 1] = { time = os.clock(), index = attributes.dodges }
      end
    end)
  end

  return MovesetManagerState ~= nil
end

sdk.hook(
  sdk.find_type_definition("app.cEnemyStockDamage")
  :get_method("stockDamageDetail") --[[@as REMethodDefinition]],
  function(args)
    if not init()
        or not state.game.hunter_character
        or state.game.weapon_type ~= LS_ID
        or not enabled() then
      return
    end

    local hit_info = sdk.to_managed_object(args[3])
    if not hit_info then return end

    if hit_info:call("get_AttackOwner") ~= state.game.hunter_character:call("get_GameObject") then
      return
    end

    if attributes.dodges < max_dodges then
      attributes.dodge_charge = attributes.dodge_charge + 1
    end
    if attributes.dodge_charge >= charge_per_dodge then
      attributes.dodges = attributes.dodges + 1
      attributes.dodge_charge = attributes.dodge_charge - charge_per_dodge
    end
  end
)

re.on_frame(function()
  if not init() or not enabled() or not screen_size then return end

  -- Pixel size of a square on a 1440p monitor
  local u = 50 * screen_size.x / 2560

  -- Starting top-left corner coordinates
  local sx = screen_size.x / 2 - (max_dodges * u * 1.1) / 2
  local sy = screen_size.y - u * 1.5

  -- Draw the bar's background
  draw.filled_rect(sx, sy, u * 1.1 * (max_dodges - 1) + u, u, colors.background)

  -- Draw the used charge animations
  local delete_charges = 0
  for _, charge in ipairs(used_charges) do
    local progress = (os.clock() - charge.time) / animation_duration
    if progress > 1 then
      delete_charges = delete_charges + 1
    else
      local x = sx + u * 1.1 * (charge.index - 1)
      local c = math.floor(0xaa * (1 - progress)) << (4 * 6)
      draw.filled_rect(x, sy, u, u, c + 0xffffff)
    end
  end
  for _ = 1, delete_charges do
    table.remove(used_charges, 1)
  end

  local i = 1
  -- Draw the bordered squares for available dodges
  while i <= math.floor(attributes.dodges) do
    if i > max_dodges then break end -- sanity check
    local x = sx + u * 1.1 * (i - 1)
    local y = sy
    -- Border Offset
    local bo = u / 25
    draw.filled_rect(x - bo, y - bo, u + 2 * bo, u + 2 * bo, colors.border)
    draw.filled_rect(x, y, u, u, colors.fill)
    i = i + 1
  end
  -- Draw the current progress to the next square
  if attributes.dodge_charge > 0 then
    local progress = attributes.dodge_charge / charge_per_dodge
    draw.filled_rect(sx + u * 1.1 * (i - 1), sy, progress * u, u, colors.partial)
  end
end)

re.on_draw_ui(function()
  if not imgui.tree_node("EX Dodge") then return end

  imgui.text("Example mod to illustrate Moveset Manager mod integration.")
  imgui.text("Replaces post-attack dodges with evade mantle dodges. Charges build up with each attack.")
  if attributes then
    imgui.separator()
    imgui.text(string.format("Enabled: %s", state.external[mod_name].enabled))
    imgui.text(string.format("Dodges: %s / %s", attributes.dodges, max_dodges))
    imgui.text(string.format("Dodge charge: %s / %s", attributes.dodge_charge, charge_per_dodge))
    imgui.text(string.format("Weapon Type: %s (expected %s)", state.game.weapon_type, LS_ID))
  end

  imgui.tree_pop()
end)
