local modifier_lib = require("lib.modifiers._mod")
local table_ext = require("lib.utils.table_ext")
local parsing = require("lib.utils.parsing")
local pprint = require("lib.utils.pprint")
local data = require("lib.data")

---@class Sections
---@field main boolean
---@field parameters boolean
---@field description boolean
---@field example boolean
---@field counter_example boolean

---@class Tree
---@field enabled boolean
---@field private general boolean
---@field private external boolean
---@field private special boolean
---@field private weapon_category boolean
---@field private weapons table<string, boolean>
---@field private sections table<string, Sections>
local Tree = {}
Tree.__index = Tree

---@return Tree
function Tree.new()
  local weapons = table_ext.map_dict(
    modifier_lib.weapon,
    function(_, _) return true end
  ) --[[@as table<string, boolean>]]

  return setmetatable({
    enabled = true,
    general = true,
    external = true,
    special = true,
    weapon_category = true,
    weapons = weapons,
    sections = {},
  } --[[@as Tree]], Tree)
end

-- TODO: factor this with the documentation in editor.lua
---@param modifier Modifier
---@return nil
function Tree:draw_modifier(modifier)
  local name = modifier.name()

  if not self.sections[name] then
    self.sections[name] = {
      main = false,
      parameters = true,
      description = true,
      example = true,
      counter_example = true,
    } --[[@as Sections]]
  end

  imgui.begin_rect()

  imgui.set_next_item_open(self.sections[name].main)
  self.sections[name].main = imgui.tree_node(name)
  if not self.sections[name].main then
    imgui.end_rect(2, 0)
    return
  end

  local documentation = modifier.documentation()

  imgui.set_next_item_open(self.sections[name].description)
  self.sections[name].description = imgui.tree_node("Description##" .. name)
  if self.sections[name].description then
    imgui.text(documentation.description)
    imgui.tree_pop()
  end

  if #documentation.args > 0 then
    imgui.set_next_item_open(self.sections[name].parameters)
    self.sections[name].parameters = imgui.tree_node("Parameters##" .. name)
    if self.sections[name].parameters then
      for _, arg in ipairs(documentation.args) do
        local types = parsing.decompose_arg_type(arg.type)
        local str_types = {}
        for i, type in ipairs(types) do
          str_types[i] = parsing.arg_type_name[type]
        end
        local full_type = pprint.join(str_types, " | ")

        imgui.text(arg.name .. " : ")
        imgui.same_line()
        imgui.text_colored(full_type, 0xff007fff)
        if arg.description then
          imgui.text_colored(arg.description, 0xffaaaaaa)
        end
      end
      imgui.tree_pop()
    end
  end

  imgui.set_next_item_open(self.sections[name].example)
  self.sections[name].example = imgui.tree_node("Example##" .. name)
  if self.sections[name].example then
    imgui.text(documentation.example)
    imgui.tree_pop()
  end

  if documentation.counter_example then
    imgui.set_next_item_open(self.sections[name].counter_example)
    self.sections[name].counter_example = imgui.tree_node("Erroneous usage example##" .. name)
    if self.sections[name].counter_example then
      imgui.text(documentation.counter_example)
      imgui.tree_pop()
    end
  end

  imgui.tree_pop()
  imgui.end_rect(2, 0)
end

---@param category_name string
---@param category ModifierCategory
---@param open boolean
---@return boolean open
function Tree:draw_category(category_name, category, open)
  imgui.set_next_item_open(open)
  open = imgui.tree_node(category_name)
  if open then
    local names = {}
    for name, _ in pairs(category) do
      names[#names + 1] = name
    end
    table.sort(names)
    for _, name in ipairs(names) do
      self:draw_modifier(category[name])
    end
    imgui.tree_pop()
  end
  return open
end

---@return nil
function Tree:on_draw_ui()
  -- imgui.begin_window("Modifiers", self.enabled, 64 | 40)

  if imgui.button("Collapse All") then
    self.general = false
    self.external = false
    self.special = false
    self.weapon_category = false
  end

  self.general = self:draw_category("General", modifier_lib.general, self.general)
  self.external = self:draw_category("External", modifier_lib.external, self.external)
  self.special = self:draw_category("Special", modifier_lib.special, self.special)

  imgui.set_next_item_open(self.weapon_category)
  self.weapon_category = imgui.tree_node("Weapons")
  if self.weapon_category then
    for weapon, open in pairs(self.weapons) do
      self.weapons[weapon] = self:draw_category(data.weapon_name[weapon], modifier_lib.weapon[weapon], open)
    end
    imgui.tree_pop()
  end

  -- imgui.end_window()
end

---@param name string
---@param open boolean
---@return nil
-- WARN: janky because it relies on unchecked field names
function Tree:toggle(name, open)
  local modifier, path = modifier_lib:get(name)
  if not modifier or not path then return end

  self.sections[modifier:name()].main = open
end

---@return nil
function Tree:close_all_modifiers()
  for _, section in pairs(self.sections) do
    section.main = false
  end
end

---@param name string
---@return nil
-- WARN: janky because it relies on unchecked field names
function Tree:focus(name)
  local modifier, path = modifier_lib:get(name)
  if not modifier or not path then return end

  self:close_all_modifiers()

  if path[1] == "weapon_category" and #path == 2 then
    self:only_weapon(data.Weapon[path[2]])
  else
    self[path[1]] = true
  end

  self.sections[modifier:name()].main = true
end

---@param weapon Weapon
---@return nil
function Tree:only_weapon(weapon)
  self.weapon_category = true
  self.weapons[weapon] = true

  for wp, _ in pairs(self.weapons) do
    if wp ~= weapon then
      self.weapons[wp] = false
    end
  end
end

return Tree
