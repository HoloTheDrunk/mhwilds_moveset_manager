local modifier_lib = require("lib.modifiers._mod")
local Parser = require("lib.parser")
local FileSelector = require("lib.editor.file_selector")
local pprint = require("lib.utils.pprint")
local parsing = require("lib.utils.parsing")

local state = {
  pretty_display = false,
  pop_out = false,
  file_selector = FileSelector.new("movesets", ".moveswap")
}

---@type Moveset?
local loaded_moveset = nil
---@type string?
local load_err = nil

---@type Modifier?
local last_documented_modifier = nil

local documentation_open = true

---@return nil
local function parse_moveset()
  if #state.file_selector.text > 0 then
    loaded_moveset, load_err = Parser.new(state.file_selector.text):parse()
  end
end
parse_moveset()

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

---@param modifier Modifier
---@return nil
local function draw_modifier_documentation(modifier)
  local documentation = modifier.documentation()

  imgui.set_next_item_open(documentation_open)
  documentation_open = imgui.tree_node(documentation.name)
  if documentation_open then
    imgui.set_next_item_open(true)
    if #documentation.args > 0 and imgui.tree_node("Parameters") then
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

    imgui.set_next_item_open(true)
    if imgui.tree_node("Description") then
      imgui.text(documentation.description)
      imgui.tree_pop()
    end

    imgui.set_next_item_open(true)
    if imgui.tree_node("Example") then
      imgui.begin_rect()
      imgui.text(documentation.example)
      imgui.end_rect(0, 0)
      imgui.tree_pop()
    end

    if documentation.counter_example then
      imgui.set_next_item_open(true)
      if imgui.tree_node("Wrong usage") then
        imgui.begin_rect()
        imgui.text(documentation.counter_example)
        imgui.end_rect(0, 0)
        imgui.tree_pop()
      end
    end

    imgui.tree_pop()
  end
end

local function draw_ui()
  if state.file_selector:draw_ui() then parse_moveset() end

  -- Editor
  local font_size = imgui.get_default_font_size()
  local editor_size = imgui.calc_text_size(state.file_selector.text)
      + Vector2f.new(font_size * 2, font_size * 1.75)

  local changed, s_start, s_end = false, 0, 0
  changed, state.file_selector.text, s_start, s_end = imgui.input_text_multiline(
    "##Editor",
    state.file_selector.text,
    editor_size,
    32
  )

  -- Documentation
  local selected_text = state.file_selector.text:sub(s_start, s_end):trim()
  local modifier = modifier_lib:get(selected_text)
  if not modifier then
    local surround = surrounding_word(state.file_selector.text, s_start)
    modifier = surround and modifier_lib:get(surround)
  end
  if not modifier then
    modifier = last_documented_modifier
  else
    last_documented_modifier = modifier
  end

  if modifier then
    imgui.begin_rect()
    draw_modifier_documentation(modifier)
    imgui.end_rect(0, 0)
  end

  -- Validation
  if changed then
    parse_moveset()
  end

  if load_err then
    imgui.text_colored("Invalid moveset", 0xff7777ff)
    if load_err then
      imgui.text(load_err)
    end
  elseif loaded_moveset then
    imgui.text_colored("Valid moveset", 0xff77ff77)
  end
end

re.on_draw_ui(function()
  if imgui.tree_node("Moveset Manager Editor") then
    _, state.pop_out = imgui.checkbox("Pop out", state.pop_out)

    if state.pop_out then
      imgui.begin_window("Moveset Manager Editor", state.pop_out)
      draw_ui()
      imgui.end_window()
    else
      draw_ui()
    end

    imgui.tree_pop()
  end
end)
