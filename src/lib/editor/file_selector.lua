---@class FileSelectorCallbacks
---@field on_save (fun(fs: FileSelector): nil)[]

---@class FileSelector
---@field private folder string
---@field private extension string
---@field private files table<string, string?> Path to file content mapping. A nil path is the scratch pad.
---@field private path_cache string[]
---@field private selected integer Scratch pad if nil.
---@field private save_as_field string
---@field private discard boolean
---@field private callbacks FileSelectorCallbacks
---@field text string Text contained in the currently selected file.
local FileSelector = {}
FileSelector.__index = FileSelector

local scratch_name = "*-Scratch"

---@param folder string
---@param extension string
---@return FileSelector
function FileSelector.new(folder, extension)
  local res = setmetatable({
    folder = folder,
    extension = extension,
    files = {},
    path_cache = {},
    selected = 1, -- There will always at least be a scratch entry
    save_as_field = "",
    discard = false,
    text = "",
    callbacks = {
      on_save = {},
    },
  } --[[@as FileSelector]], FileSelector)

  res:load_files()

  return res
end

---@param tbl table
function FileSelector:load_config(tbl)
  if tbl.open_file then
    for i, path in ipairs(self.path_cache) do
      if path == tbl.open_file then
        self.selected = i
        self.text = self.files[self.path_cache[self.selected]]
      end
    end
  end
  self.save_as_field = tbl.save_as_field
end

---@param config table
---@return table config
function FileSelector:save_config(config)
  if self.path_cache[self.selected] ~= scratch_name then
    config.open_file = self.path_cache[self.selected]
    config.save_as_field = self.save_as_field
  end
  return config
end

---@private
---@return nil
function FileSelector:load_files()
  local cur_path = self.path_cache[self.selected]

  self.path_cache = fs.glob(self.folder .. "\\\\.*\\" .. self.extension)
  table.sort(self.path_cache)
  self.files = {}
  for _, path in ipairs(self.path_cache) do
    self.files[path] = fs.read(path)
  end
  table.insert(self.path_cache, 1, scratch_name)

  local new_path_id = self:get_path_id(cur_path)
  if new_path_id and self.path_cache[new_path_id] ~= scratch_name then
    self.selected = new_path_id
    self.text = self.files[self.path_cache[self.selected]]
  else
    self.selected = 1
    self.text = ""
  end
end

---@private
---@param path string
---@return integer?
function FileSelector:get_path_id(path)
  for i, p in ipairs(self.path_cache) do
    if p == path then
      return i
    end
  end
end

---@private
---@return boolean updated
function FileSelector:draw_selector_ui()
  local longest_path = ""
  for _, path in ipairs(self.path_cache) do
    if #path > #longest_path then
      longest_path = path
    end
  end

  local path = self.path_cache[self.selected]
  local unsaved = path == scratch_name and #self.text > 0         -- - Scratch is non-empty
      or (path ~= scratch_name and self.text ~= self.files[path]) -- - File has changed

  imgui.begin_disabled(unsaved)

  local changed = false
  imgui.push_item_width(imgui.calc_text_size(longest_path).x + 80)
  changed, self.selected = imgui.combo("File", self.selected, self.path_cache)
  path = self.path_cache[self.selected]
  imgui.pop_item_width()
  if changed then
    if path ~= scratch_name then
      self.text = self.files[path]
    else
      self.text = ""
    end
  end

  imgui.end_disabled()

  if unsaved then
    imgui.same_line()
    imgui.text_colored("UNSAVED", 0xff7777ff)
    imgui.same_line()
    if imgui.button("Discard changes?") then
      self.text = self.files[path]
      changed = true
    end
  end

  return changed
end

---@private
---@return nil
function FileSelector:draw_save_ui()
  imgui.begin_disabled(not self.text or self.path_cache[self.selected] == scratch_name)
  if imgui.button("Save") and self.text then
    fs.write(self.path_cache[self.selected], self.text)
    self.files[self.path_cache[self.selected]] = self.text
    for _, callback in ipairs(self.callbacks.on_save) do callback(self) end
  end
  imgui.end_disabled()
end

---@private
---@return boolean updated
function FileSelector:draw_save_as_ui()
  local full_path = string.format("%s\\%s%s", self.folder, self.save_as_field, self.extension)
  local path_exists = false
  for _, path in ipairs(self.path_cache) do
    if path == full_path then
      path_exists = true
      break
    end
  end

  local updated = false

  imgui.begin_disabled(path_exists or not self.text or #self.save_as_field == 0)
  if imgui.button("Save As New:") and self.text then
    fs.write(full_path, self.text)
    self:load_files()
    self.selected = self:get_path_id(full_path) or self.selected
    self.save_as_field = ""
    updated = true
    for _, callback in ipairs(self.callbacks.on_save) do callback(self) end
  end
  imgui.end_disabled()
  imgui.same_line()

  imgui.text(self.folder .. "\\")
  imgui.same_line()

  local w = imgui.calc_text_size(self.save_as_field).x
  imgui.push_item_width(w + 20)
  _, self.save_as_field = imgui.input_text(self.extension, self.save_as_field, 32768)
  imgui.pop_item_width()

  if path_exists then
    imgui.same_line()
    imgui.text_colored("File exists", 0xff7777ff)
  end

  return updated
end

---@nodiscard
---@return boolean updated
function FileSelector:draw_ui()
  local updated = false
  if imgui.button("Refresh") then
    self:load_files()
    updated = true
  end
  imgui.same_line()

  updated = updated or self:draw_selector_ui()

  self:draw_save_ui()
  imgui.same_line()
  updated = updated or self:draw_save_as_ui()

  return updated
end

---@param fn fun(fs: FileSelector): nil
---@return nil
function FileSelector:on_save(fn)
  self.callbacks.on_save[#self.callbacks.on_save + 1] = fn
end

return FileSelector
