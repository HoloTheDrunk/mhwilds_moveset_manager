local modifier_lib = require("lib.modifiers._mod")
local Parser = require("lib.parser")
local FileSelector = require("lib.editor.file_selector")
local Tree = require("lib.modifiers.tree")

---@class Editor
---@field private pretty_display boolean
---@field private file_selector FileSelector
---@field private modifier_tree Tree
---@field private loaded_moveset Moveset?
---@field private load_err string?
---@field private last_documented_modifier Modifier?
local Editor = {}
Editor.__index = Editor

function Editor.new()
  return setmetatable({
    pretty_display = false,
    file_selector = FileSelector.new("movesets", ".moveswap"),
    modifier_tree = Tree.new(),
    loaded_moveset = nil,
    load_err = nil,
    last_documented_modifier = nil,
  } --[[@as Editor]], Editor)
end

---@return nil
function Editor:parse_moveset()
  if #self.file_selector.text > 0 then
    self.loaded_moveset, self.load_err = Parser.new(self.file_selector.text):parse()
  end
end

---@param input string
---@param pos integer
---@return string?
local function surrounding_word(input, pos)
  local s, e = pos, pos

  while s > 1 and input:sub(s - 1, s - 1):match("%a") do
    s = s - 1
  end

  while e < #input and input:sub(e + 1, e + 1):match("%a") do
    e = e + 1
  end

  local res = input:sub(s, e)

  local check = res:match("%a+")
  if not check or #check < #res then return nil end

  return input:sub(s, e)
end

function Editor:draw_ui()
  imgui.begin_group()

  if self.file_selector:draw_ui() then self:parse_moveset() end

  -- Editor
  local font_size = imgui.get_default_font_size()
  local editor_size = imgui.calc_text_size(self.file_selector.text)
      + Vector2f.new(font_size * 2, font_size * 1.75)

  local changed, s_start, s_end = false, 0, 0
  changed, self.file_selector.text, s_start, s_end = imgui.input_text_multiline(
    "##Editor",
    self.file_selector.text,
    editor_size,
    32
  )

  -- Documentation
  local selected_text = self.file_selector.text:sub(s_start, s_end):trim()
  local modifier = modifier_lib:get(selected_text)
  if not modifier then
    local surround = surrounding_word(self.file_selector.text, s_start)
    modifier = surround and modifier_lib:get(surround)
  end
  if modifier and modifier ~= self.last_documented_modifier then
    self.modifier_tree:focus(modifier.name())
    self.last_documented_modifier = modifier
  end

  -- Validation
  if changed then
    self:parse_moveset()
  end

  if self.load_err then
    imgui.text_colored("Invalid moveset", 0xff7777ff)
    if self.load_err then
      imgui.text(self.load_err)
    end
  elseif self.loaded_moveset then
    imgui.text_colored("Valid moveset", 0xff77ff77)
  end

  imgui.end_group()

  imgui.same_line()

  imgui.begin_group()
  self.modifier_tree:on_draw_ui()
  imgui.end_group()
end

---@return boolean keep_open
function Editor:on_draw_ui()
  imgui.push_style_var(0, 0.95)
  imgui.push_style_var(2, Vector2f.new(10, 10))
  local keep_open = imgui.begin_window("Moveset Manager Editor", true, 64)
  imgui.pop_style_var(2)

  self:draw_ui()

  imgui.end_window()
  return keep_open
end

---@param fn fun(editor: Editor): nil
---@return nil
function Editor:on_save(fn)
  self.file_selector:on_save(function(_) fn(self) end)
end

return Editor
