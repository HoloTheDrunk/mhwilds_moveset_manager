---Finds the element with the lowest mapped value.
---@generic T
---@param tbl T[]
---@param mapping? fun(value: T): number
---@return integer? index
---@return T? value
local function min_by_key(tbl, mapping)
  local min = math.maxinteger
  local resi, resv = nil, nil
  for i, value in ipairs(tbl) do
    local mapped = mapping and mapping(value) or value
    if mapped < min then
      min = mapped
      resi = i
      resv = value
    end
  end
  return resi, resv
end

---Removes leading and trailing elements in a table based on a predicate.
---@generic T
---@param tbl T[]
---@param predicate fun(value: T): boolean A return of `true` means that the element should be removed.
---@return T[]
local function trim(tbl, predicate)
  local len = #tbl

  local start = 1
  for i = 1, len, 1 do
    start = i
    if not predicate(tbl[i]) then break end
  end

  local finish = len
  for i = len, start, -1 do
    finish = i
    if not predicate(tbl[i]) then break end
  end

  if start == 1 and finish == len then return tbl end

  local res = {}
  for i = start, finish do
    res[i - start + 1] = tbl[i]
  end

  return res
end

---@generic T, U
---@param arr T[]
---@param mapping fun(index: integer, value: T): U
---@return U[]
local function map(arr, mapping)
  local res = {}
  for i, value in ipairs(arr) do
    res[i] = mapping(i, value)
  end
  return res
end

---@generic K, V, U
---@param tbl table<K, V>
---@param mapping fun(key: K, value: V): U
---@return table<K, U>
local function map_dict(tbl, mapping)
  local res = {}
  for k, v in pairs(tbl) do
    res[k] = mapping(k, v)
  end
  return res
end

---@generic K, V, U
---@param tbl table<K, V>
---@param mapping fun(key: K, value: V): U
---@return U[]
local function dict_to_arr(tbl, mapping)
  local res = {}
  local i = 1
  for k, v in pairs(tbl) do
    res[i] = mapping(k, v)
    i = i + 1
  end
  return res
end

return {
  min_by_key = min_by_key,
  trim = trim,
  map = map,
  map_dict = map_dict,
  dict_to_arr = dict_to_arr,
}
