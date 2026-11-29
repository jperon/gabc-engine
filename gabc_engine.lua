local Exsurge = nil
local Mupdf = nil
local DrawContext = nil
local load_mupdf
load_mupdf = function()
  if not (Mupdf) then
    require("ffi/loadlib")
    Mupdf = require("ffi/mupdf")
    DrawContext = require("ffi/drawcontext")
  end
  return Mupdf, DrawContext
end
local parse_size
parse_size = function(svg)
  local w = tonumber((svg:match('<svg[^>]-width="([%d%.]+)"')))
  local h = tonumber((svg:match('<svg[^>]-height="([%d%.]+)"')))
  local vb = svg:match('<svg[^>]-viewBox="([^"]+)"')
  if vb then
    local nums
    do
      local _accum_0 = { }
      local _len_0 = 1
      for n in vb:gmatch("[%-%d%.]+") do
        _accum_0[_len_0] = tonumber(n)
        _len_0 = _len_0 + 1
      end
      nums = _accum_0
    end
    if not (w or #nums < 3) then
      w = nums[3]
    end
    if not (h or #nums < 4) then
      h = nums[4]
    end
  end
  if not (w and w > 0) then
    w = 400
  end
  if not (h and h > 0) then
    h = 0
  end
  return w, h
end
local line_positions
line_positions = function(svg)
  local ys = { }
  local seen = { }
  for tag in svg:gmatch("<g[^>]*>") do
    local _continue_0 = false
    repeat
      local cls = tag:match('class="([^"]*)"')
      if not (cls and cls:match("[Cc]hantLine")) then
        _continue_0 = true
        break
      end
      local t = tag:match("translate%([^%,]-,%s*([%-]?[%d%.]+)")
      if not (t) then
        _continue_0 = true
        break
      end
      local y = tonumber(t)
      if not (y and not seen[y]) then
        _continue_0 = true
        break
      end
      seen[y] = true
      table.insert(ys, y)
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  table.sort(ys)
  return ys
end
local page_bounds
page_bounds = function(svg, screen_w, screen_h, reserve)
  local svg_w, svg_h = parse_size(svg)
  local zoom = screen_w / svg_w
  if zoom <= 0 then
    zoom = 0.01
  end
  local capacity = (screen_h - (reserve or 0)) / zoom
  if capacity < 1 then
    capacity = 1
  end
  local lines = line_positions(svg)
  local cuts = {
    0
  }
  local i = 1
  while i < #lines do
    table.insert(cuts, (lines[i] + lines[i + 1]) / 2)
    i = i + 1
  end
  table.insert(cuts, svg_h)
  local expanded = {
    0
  }
  for _index_0 = 1, #cuts do
    local _continue_0 = false
    repeat
      local cut = cuts[_index_0]
      if cut <= 0 then
        _continue_0 = true
        break
      end
      local prev = expanded[#expanded]
      while cut - prev > capacity do
        prev = prev + capacity
        table.insert(expanded, prev)
      end
      if cut > expanded[#expanded] then
        table.insert(expanded, cut)
      end
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  if expanded[#expanded] < svg_h then
    table.insert(expanded, svg_h)
  end
  local bounds = { }
  local start = 0
  while start < svg_h do
    local best = start
    for _index_0 = 1, #expanded do
      local cut = expanded[_index_0]
      if cut > start + capacity then
        break
      end
      if cut > start then
        best = cut
      end
    end
    if best <= start then
      best = math.min(svg_h, start + capacity)
    end
    table.insert(bounds, {
      start,
      best
    })
    start = best
  end
  return bounds
end
local svg_for_page
svg_for_page = function(svg, y0, y1)
  local svg_w = parse_size(svg)
  local hh = y1 - y0
  local head = svg:match("<svg[^>]*>")
  if not (head) then
    return svg
  end
  local new_head = head:gsub('height="[^"]*"', 'height="' .. hh .. '"', 1)
  local vb = 'viewBox="([^"]+)"'
  local old = new_head:match(vb)
  if old then
    local nums
    do
      local _accum_0 = { }
      local _len_0 = 1
      for n in old:gmatch("[%-%d%.]+") do
        _accum_0[_len_0] = tonumber(n)
        _len_0 = _len_0 + 1
      end
      nums = _accum_0
    end
    local minx = nums[1] or 0
    local miny = nums[2] or 0
    new_head = new_head:gsub(vb, 'viewBox="' .. minx .. ' ' .. miny + y0 .. ' ' .. svg_w .. ' ' .. hh .. '"', 1)
  else
    new_head = new_head:gsub('>$', ' viewBox="0 ' .. y0 .. ' ' .. svg_w .. ' ' .. hh .. '">', 1)
  end
  local i, j = svg:find(head, 1, true)
  return svg:sub(1, i - 1) .. new_head .. svg:sub(j + 1)
end
local M = {
  parse_size = parse_size,
  line_positions = line_positions,
  page_bounds = page_bounds,
  svg_for_page = svg_for_page,
  path = nil,
  svg = nil,
  svg_w = 400,
  svg_h = 0,
  zoom = 1,
  bounds = { },
  pages = 0,
  w = 0,
  h = 0,
  reserve = 0,
  note_scale = 1,
  text_scale = 1,
  cached_index = -1,
  cached_bb = nil,
  cached_h = 0,
  last_error = nil
}
M.set_sizes = function(self, note, text)
  if note then
    self.note_scale = note
  end
  if text then
    self.text_scale = text
  end
end
M.open = function(self, path, w, h, reserve)
  self:close()
  self.path = path
  self.w = w
  self.h = h
  self.reserve = reserve or 0
  local f = io.open(path, "rb")
  if not (f) then
    self.last_error = "cannot read " .. tostring(path)
    return nil, self.last_error
  end
  local source = f:read("*a")
  f:close()
  if not (Exsurge) then
    Exsurge = require("exsurge")
  end
  local ok, svg = pcall(Exsurge.render_svg, source, w, {
    font = "Fake",
    note_scale = self.note_scale,
    text_scale = self.text_scale,
    path = path
  })
  if not (ok) then
    self.last_error = tostring(svg)
    return nil, self.last_error
  end
  self.svg = svg
  self.svg_w, self.svg_h = parse_size(svg)
  self.zoom = w / self.svg_w
  self.bounds = page_bounds(svg, w, h, self.reserve)
  self.pages = #self.bounds
  self.cached_index = -1
  self.cached_bb = nil
  self.last_error = nil
  return self.pages, nil
end
M.page = function(self, index, w, h)
  if not (self.svg) then
    return nil, self.last_error
  end
  if not (w) then
    w = self.w
  end
  if not (h) then
    h = self.h
  end
  if index == self.cached_index and self.cached_bb then
    return self.cached_bb, self.cached_h
  end
  local bounds = self.bounds[index + 1]
  if not (bounds) then
    return nil, "page out of range"
  end
  local y0, y1 = bounds[1], bounds[2]
  local piece = svg_for_page(self.svg, y0, y1)
  Mupdf, DrawContext = load_mupdf()
  local ok, doc = pcall(Mupdf.openDocumentFromText, piece, "svg")
  if not (ok) then
    self.last_error = tostring(doc)
    return nil, self.last_error
  end
  local result
  ok, result = pcall(function()
    local p = doc:openPage(1)
    local dc = DrawContext.new()
    dc:setZoom(self.zoom)
    local ph = math.ceil((y1 - y0) * self.zoom)
    local bb = p:draw_new(dc, w, ph, 0, 0)
    p:close()
    return bb, ph
  end)
  if not (ok) then
    self.last_error = tostring(result)
    doc:close()
    return nil, self.last_error
  end
  local bb, ph = result
  doc:close()
  if self.cached_bb then
    self.cached_bb:free()
  end
  self.cached_bb = bb
  self.cached_h = ph
  self.cached_index = index
  return bb, ph
end
M.close = function(self)
  if self.cached_bb then
    self.cached_bb:free()
  end
  self.cached_bb = nil
  self.cached_index = -1
  self.cached_h = 0
  self.svg = nil
  self.path = nil
  self.pages = 0
  self.bounds = { }
  return true
end
M.version = function()
  return "gabc viewer"
end
return M
