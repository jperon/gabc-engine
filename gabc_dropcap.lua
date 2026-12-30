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
M.band_rightmosts = function(mask, lines, shift, overlap)
  if not (lines and lines > 0) then
    error("gabc_dropcap: lines doit être positive")
  end
  shift = shift or 0
  overlap = overlap or 0
  local width = mask.width or (mask.rows[1] and #mask.rows[1]) or 0
  local height = mask.height or #mask.rows
  if not (height > 0) then
    return { }
  end
  local band = height / lines
  local row_rightmosts = mask.rightmosts
  local rightmosts = { }
  for band_index = 1, lines do
    local lower = (band_index - 1) * band - shift - overlap
    local upper = band_index * band - shift + overlap
    local y0 = math.max(1, math.floor(lower) + 1)
    local y1 = math.min(height, math.ceil(upper))
    if band_index == lines then
      y1 = height
    end
    local rightmost = 0
    for y = y0, y1 do
      local x = row_rightmosts and row_rightmosts[y] or row_rightmost(mask.rows[y], width)
      rightmost = math.max(rightmost, x)
    end
    rightmosts[band_index] = rightmost
  end
  return rightmosts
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
