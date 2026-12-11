local M = { }
local is_ink
is_ink = function(value)
  local _exp_0 = type(value)
  if "number" == _exp_0 then
    return value > 0
  elseif "string" == _exp_0 then
    return value ~= "" and value ~= "." and value ~= " "
  else
    return value and true or false
  end
end
local row_rightmost
row_rightmost = function(row, width)
  if not (row) then
    return 0
  end
  if type(row) == "string" then
    for x = math.min(width, #row), 1, -1 do
      local char = row:sub(x, x)
      if char ~= " " and char ~= "." then
        return x
      end
    end
  else
    for x = width, 1, -1 do
      if is_ink(row[x]) then
        return x
      end
    end
  end
  return 0
end
M.wrap_offsets = function(mask, band_height, margin)
  if not (band_height and band_height > 0) then
    error("gabc_dropcap: band_height doit être positive")
  end
  margin = margin or 0
  local width = mask.width or 0
  local height = mask.height or #mask.rows
  local bands = math.ceil(height / band_height)
  local rightmost = { }
  for y = 1, height do
    local band = math.floor((y - 1) / band_height) + 1
    local x = row_rightmost(mask.rows[y], width)
    rightmost[band] = math.max(rightmost[band] or 0, x)
  end
  local offsets = { }
  for band = 1, bands do
    local x = rightmost[band] or 0
    if x > 0 then
      offsets[band] = x + margin
    else
      offsets[band] = 0
    end
  end
  return offsets
end
M.mask_from_coverage = function(rows, width, height, threshold)
  if not (threshold) then
    threshold = 128
  end
  local mask = {
    width = width,
    height = height,
    rows = { }
  }
  for y = 1, height do
    local row = { }
    local source = rows[y]
    for x = 1, width do
      local value = source and source[x] or 0
      row[x] = value >= threshold
    end
    mask.rows[y] = row
  end
  return mask
end
return M
