local pprint = require("lib.utils.pprint")
local FileSelector = require("lib.editor.file_selector")

local state = {
  pretty_display = false,
  pop_out = false,
  file_selector = FileSelector.new("movesets", ".moveswap")
}

---@type string?
local output_cache = nil
---@type function?
local loaded_fn = nil
---@type string?
local load_err = nil
---@type nil | fun(): nil
local display_result = nil

---@return nil
local function load_code()
  loaded_fn, load_err = load(state.file_selector.text)
end
load_code()

---@return nil
local function display_output()
  if not output_cache then return end

  imgui.same_line()
  if imgui.button("Copy output to clipboard") then
    ---@diagnostic disable-next-line: undefined-field
    sdk.copy_to_clipboard(output_cache)
  end
  imgui.text(output_cache)
end

local function draw_ui()
  if state.file_selector:draw_ui() then load_code() end

  local changed = false
  changed, state.file_selector.text = imgui.input_text_multiline(
    "Code",
    state.file_selector.text,
    Vector2f.new(800, 400),
    32
  )

  if changed then
    load_code()
  end

  if loaded_fn then
    if imgui.button("Run") then
      local ok, res = pcall(loaded_fn)
      if ok then
        if res then
          output_cache = pprint.dump(res, state.pretty_display)
          display_result = display_output
        else
          display_result = nil
        end
      else
        display_result = function() imgui.text_colored("Error: " .. res, 0xff7777ff) end
      end
    end
  else
    imgui.text_colored("Invalid code", 0xff7777ff)
    if load_err then
      imgui.text(load_err)
    end
  end

  if display_result then
    pcall(display_result)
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
