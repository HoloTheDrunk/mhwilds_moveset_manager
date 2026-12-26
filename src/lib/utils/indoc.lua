local table_ext = require("lib.utils.table_ext")

---@param str string
---@return integer padding
local function count_padding(str)
  for i = 1, #str do
    if str:sub(i, i) ~= " " then return i end
  end
  return #str
end

---Uses the least padded string as the baseline for indentation.
---@param str string
---@return string
local function indoc(str)
  if #str == 0 then return str end

  ---@type string[]
  local lines = {}
  for line in str:gmatch("[^\r\n]+") do
    lines[#lines + 1] = line:gsub("\t", "  ")
  end

  -- Skip empty lines at the start and end
  lines = table_ext.trim(lines, function(line) return #line == 0 or #line:gsub(" ", "") == 0 end)

  ---@type number[]
  local paddings = {}
  for i, line in ipairs(lines) do
    paddings[i] = count_padding(line)
  end

  local _, minv = table_ext.min_by_key(paddings)

  local res = ""
  local last = #lines
  for i, line in ipairs(lines) do
    res = res .. line:sub(minv --[[@as number]])
    if i ~= last then
      res = res .. "\n"
    end
  end

  return res
end

return {
  indoc = indoc,
}
