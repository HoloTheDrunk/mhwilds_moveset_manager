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
  local start = 1
  for i = 1, #tbl, 1 do
    start = i
    if not predicate(tbl[i]) then break end
  end

  local finish = #tbl
  for i = #tbl, start, -1 do
    finish = i
    if not predicate(tbl[i]) then break end
  end

  if start == finish then return {} end
  if start == 1 and finish == #tbl then return tbl end

  local res = {}
  for i = start, finish do
    res[i - start + 1] = tbl[i]
  end

  return res
end

return {
  min_by_key = min_by_key,
  trim = trim,
}
