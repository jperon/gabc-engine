local env = require("gabc_env")
local Gabc_ortho = require("gabc_ortho")
local Exsurge = nil
local Mupdf = nil
local DrawContext = nil
local load_mupdf
load_mupdf = function()
  if not (Mupdf) then
    Mupdf, DrawContext = (env.get()).load_mupdf()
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
local split_header
split_header = function(source)
  local header = source
  local body = source
  local pos = 1
  while pos <= #source do
    local nl = source:find("\n", pos, true)
    local stop = nl or (#source + 1)
    local line = source:sub(pos, stop - 1)
    if line:match("^[ \t]*%%+[ \t\r]*$") then
      header = source:sub(1, pos - 1)
      body = source:sub(stop, #source)
      break
    end
    if not (nl) then
      break
    end
    pos = nl + 1
  end
  return header, body
end
local initial_style
initial_style = function(source)
  local header = split_header(source)
  for line in header:gmatch("[^\n]+") do
    local value = line:match("^[ \t]*initial%-style[ \t]*:[ \t]*([%d]+)[ \t]*;")
    if value then
      return tonumber(value)
    end
  end
  return 1
end
local header_values
header_values = function(source, key)
  local header = split_header(source)
  local pattern = key:gsub("([^%w])", "%%%1")
  local values = { }
  for line in header:gmatch("[^\n]+") do
    local value = line:match("^[ \t]*" .. pattern .. "[ \t]*:[ \t]*(.-)[ \t\r]*$")
    if value then
      value = (value:match("^(.-)[ \t]*;[ \t]*$")) or value
      value = (value:match("^%s*(.-)%s*$")) or value
      if value ~= "" then
        values[#values + 1] = value
      end
    end
  end
  return values
end
local annotation_mode
annotation_mode = function(mode)
  if not (mode) then
    return nil
  end
  mode = (tostring(mode)):match("^%s*(.-)%s*$")
  if not (mode and mode ~= "") then
    return nil
  end
  if mode:match("^[1-8]") then
    return mode
  end
  return nil
end
local annotation_for
annotation_for = function(source, style, fallback_mode)
  if style == 0 then
    return nil
  end
  local lines = header_values(source, "annotation")
  if #lines > 0 then
    local annotations = { }
    local limit = math.min(2, #lines)
    for i = 1, limit do
      annotations[#annotations + 1] = lines[i]
    end
    return {
      annotations = annotations
    }
  end
  local modes = header_values(source, "mode")
  local mode = annotation_mode(modes[1])
  if not (mode) then
    mode = annotation_mode(fallback_mode)
  end
  if not (mode) then
    return nil
  end
  local modifiers = header_values(source, "mode-modifier")
  local differentias = header_values(source, "mode-differentia")
  return {
    mode = mode,
    modifier = modifiers[1],
    differentia = differentias[1]
  }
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
local system_bounds
system_bounds = function(lines, svg_h)
  svg_h = tonumber(svg_h) or 0
  if svg_h <= 0 then
    svg_h = 1
  end
  local ordered = { }
  local source_lines = lines or { }
  for _index_0 = 1, #source_lines do
    local line = source_lines[_index_0]
    if line and line.top and line.bottom then
      ordered[#ordered + 1] = line
    end
  end
  table.sort(ordered, function(a, b)
    return a.top < b.top
  end)
  if #ordered == 0 then
    return {
      {
        0,
        svg_h
      }
    }
  end
  local bounds = { }
  for i = 1, #ordered do
    local prev = ordered[i - 1]
    local nxt = ordered[i + 1]
    local top
    if prev then
      top = (prev.bottom + ordered[i].top) / 2
    else
      top = 0
    end
    local bottom
    if nxt then
      bottom = (ordered[i].bottom + nxt.top) / 2
    else
      bottom = svg_h
    end
    if top < 0 then
      top = 0
    end
    if bottom > svg_h then
      bottom = svg_h
    end
    if bottom <= top then
      bottom = top + 0.001
    end
    bounds[#bounds + 1] = {
      top,
      bottom
    }
  end
  return bounds
end
local line_page_bounds
line_page_bounds = function(lines, svg_h, capacity)
  if not capacity or capacity < 1 then
    capacity = 1
  end
  if not svg_h or svg_h < 0 then
    svg_h = 0
  end
  local bounds = { }
  local start = 0
  local i = 1
  local guard = 0
  while start < svg_h - 0.001 and guard < 10000 do
    guard = guard + 1
    while i <= #lines and lines[i].bottom <= start + 0.001 do
      i = i + 1
    end
    local fit = nil
    local j = i
    while j <= #lines and lines[j].bottom - start <= capacity + 0.001 do
      fit = j
      j = j + 1
    end
    local cut = nil
    if fit then
      if fit < #lines then
        cut = math.min(lines[fit + 1].top, start + capacity)
        cut = math.max(cut, lines[fit].bottom)
      else
        cut = svg_h
      end
    else
      local line = lines[i]
      if line then
        cut = math.max(line.bottom, start + 0.001)
      else
        cut = start + capacity
      end
    end
    cut = math.min(cut, svg_h)
    if cut <= start then
      cut = svg_h
    end
    table.insert(bounds, {
      start,
      cut
    })
    start = cut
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
local has_note_group
has_note_group = function(source)
  local body = select(2, split_header(source))
  for group in body:gmatch("%(([^%)]*)%)") do
    if group:match("[a-mA-M]") then
      return true
    end
  end
  return false
end
local with_nabc_header
with_nabc_header = function(source)
  local header, body = split_header(source)
  if header:match("nabc%-lines%s*:") then
    return source, false
  end
  for group in body:gmatch("%(([^%)]*)%)") do
    if group:match("|") then
      return "nabc-lines: 1;\n" .. source, true
    end
  end
  return source, false
end
local nabc_segments
nabc_segments = function(source)
  local _, body = split_header(source)
  local segments = { }
  for group in body:gmatch("%(([^%)]*)%)") do
    local part = 0
    local pos = 1
    while pos <= #group do
      local sep = group:find("|", pos, true)
      if not (sep) then
        sep = #group + 1
      end
      part = part + 1
      if part % 2 == 0 then
        segments[#segments + 1] = group:sub(pos, sep - 1)
      end
      pos = sep + 1
    end
  end
  return segments
end
local nabc_font_for
nabc_font_for = function(source)
  local countNabcErrors
  countNabcErrors = require("exsurge.nabc").countNabcErrors
  local gregall = require("exsurge.nabc.gregall")
  local grelaon = require("exsurge.nabc.grelaon")
  local st_gall = 0
  local laon = 0
  local _list_0 = nabc_segments(source)
  for _index_0 = 1, #_list_0 do
    local segment = _list_0[_index_0]
    st_gall = st_gall + countNabcErrors(segment, gregall)
    laon = laon + countNabcErrors(segment, grelaon)
  end
  return laon < st_gall and "grelaon" or "gregall"
end
local resolve_percent_font_sizes
resolve_percent_font_sizes = function(content, size)
  return content:gsub("font%-size%s*:%s*([%d%.]+)%%", function(pct)
    local value = size * (tonumber(pct)) / 100
    return "font-size: " .. (string.format("%.6g", value)) .. "px"
  end)
end
local inline_text_styles
inline_text_styles = function(svg, family)
  local styles = { }
  local css = svg:gsub("{}", "")
  for cls, body in css:gmatch("%.([%w_%-]+)%{([^}]*)}") do
    local size = body:match("font%-size:%s*([%d%.]+)")
    if size then
      styles[cls] = {
        size = size,
        family = body:match("font%-family:%s*([^;]+)")
      }
    end
  end
  svg = svg:gsub("<text([^>]*)>", function(attrs)
    if attrs:match("font%-size%s*=") then
      return "<text" .. attrs .. ">"
    end
    local cls = attrs:match('class="([^"]*)"')
    local style = nil
    if cls then
      for name in cls:gmatch("%S+") do
        style = styles[name] or style
      end
    end
    if not (style) then
      return "<text" .. attrs .. ">"
    end
    local fam = family or style.family or "serif"
    return '<text' .. attrs .. ' font-family="' .. fam .. '" font-size="' .. style.size .. '">'
  end)
  svg = svg:gsub("(<text[^>]*>)(.-)(</text>)", function(open, content, close)
    local size = tonumber(open:match('font%-size="([%d%.]+)"'))
    if size then
      content = resolve_percent_font_sizes(content, size)
    end
    return open .. content .. close
  end)
  return svg
end
local gabc_fragment
gabc_fragment = function(source, msg)
  if not (source) then
    return nil
  end
  local needle = msg:match("Invalid note data: ([^\n]+)")
  if needle then
    needle = (needle:match("^(.-)%s*%(source")) or needle
    local n = 0
    for line in source:gmatch("[^\n]+") do
      n = n + 1
      if line:find(needle, 1, true) then
        local text = (line:gsub("^%s+", "")):gsub("%s+$", "")
        return n, text
      end
    end
  end
  local n = 0
  local body = false
  for line in source:gmatch("[^\n]+") do
    local _continue_0 = false
    repeat
      do
        n = n + 1
        if line:match("^[ \t]*%%+[ \t\r]*$") then
          body = true
        end
        if not (body and line:match("%(")) then
          _continue_0 = true
          break
        end
        local text = (line:gsub("^%s+", "")):gsub("%s+$", "")
        return n, text
      end
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  return nil
end
local readable_error
readable_error = function(err, source)
  local msg = tostring(err)
  msg = msg:gsub("^[^\n]-%:%d+%:%s*", "")
  local first = msg:match("^([^\n]*)")
  msg = first or msg
  if msg:match("^GABC invalide") then
    return msg
  elseif msg:match("NABC") then
    return "NABC non pris en charge : seul le GABC est rendu"
  elseif msg:match("police MuPDF introuvable") then
    return "police de rendu introuvable : fonts/urw manque dans KOReader"
  elseif (msg:match("cannot read")) or (msg:match("impossible de lire")) then
    return msg
  elseif (msg:match("attempt to")) or (msg:match("exsurge/")) then
    local n, text = gabc_fragment(source, msg)
    if n then
      return "GABC invalide : la syntaxe du fichier n'est pas reconnue (ligne " .. tostring(n) .. " : « " .. tostring(text) .. " »)"
    else
      return "GABC invalide : la syntaxe du fichier n'est pas reconnue"
    end
  else
    return "GABC invalide : " .. msg
  end
end
local normalize_targetlines
normalize_targetlines = function(value)
  if value == nil then
    return nil
  end
  local list
  if type(value) == "table" then
    list = value
  else
    list = {
      value
    }
  end
  local targets = { }
  local seen = { }
  for _index_0 = 1, #list do
    local item = list[_index_0]
    local n = tonumber(item)
    if n and n > 0 and n == math.floor(n) and not seen[n] then
      seen[n] = true
      targets[#targets + 1] = n
    end
  end
  if #targets > 0 then
    return targets
  else
    return nil
  end
end
local targetlines_bounds
targetlines_bounds = function(render_opts)
  local lo = tonumber(render_opts.targetlines_min_scale)
  local hi = tonumber(render_opts.targetlines_max_scale)
  if lo == nil or lo ~= lo then
    lo = 0.94
  end
  if hi == nil or hi ~= hi then
    hi = 1.03
  end
  if lo > hi then
    lo, hi = hi, lo
  end
  lo = math.max(0.01, math.min(4, lo))
  hi = math.max(0.01, math.min(4, hi))
  return lo, hi
end
local scale_key
scale_key = function(scale)
  return string.format("%.9f", scale)
end
local search_state
search_state = function(render_at, targets, base_scale)
  local rank = { }
  for i, target in ipairs(targets) do
    rank[target] = i
  end
  return {
    render_at = render_at,
    base_scale = base_scale,
    rank = rank,
    cache = { },
    passes = 0,
    best = nil
  }
end
local search_consider
search_consider = function(st, scale, svg, lines)
  local count = #lines
  local r = st.rank[count]
  if not (r) then
    return nil
  end
  local best = st.best
  if not best or r < best.rank or (r == best.rank and math.abs(scale - st.base_scale) < math.abs(best.scale - st.base_scale)) then
    st.best = {
      scale = scale,
      svg = svg,
      lines = lines,
      count = count,
      rank = r
    }
  end
end
local search_evaluate
search_evaluate = function(st, scale, limit, keep)
  if keep == nil then
    keep = true
  end
  local key = scale_key(scale)
  if st.cache[key] then
    return st.cache[key]
  end
  if st.passes >= limit then
    return nil
  end
  st.passes = st.passes + 1
  local svg, lines, err = st.render_at(scale)
  if not (svg) then
    return nil, err
  end
  local entry = {
    scale = scale,
    svg = svg,
    lines = lines,
    count = #lines
  }
  st.cache[key] = entry
  if keep then
    search_consider(st, scale, svg, lines)
  end
  return entry
end
local try_start_scale
try_start_scale = function(st, target, limit, start_scale, lo, hi)
  if not (start_scale and start_scale >= lo and start_scale <= hi) then
    return false
  end
  local key = scale_key(start_scale)
  local saved = st.passes
  local existed = st.cache[key] ~= nil
  local entry = search_evaluate(st, start_scale, limit, false)
  if entry and entry.count == target then
    search_consider(st, entry.scale, entry.svg, entry.lines)
    return true
  end
  if not (existed) then
    st.cache[key] = nil
  end
  st.passes = saved
  return false
end
local bisect
bisect = function(st, left, right, target, limit, upper)
  while st.passes < limit and right - left > 0.0001 do
    local mid = (left + right) / 2
    local entry = search_evaluate(st, mid, limit)
    if not (entry) then
      break
    end
    if upper then
      if entry.count < target then
        left = mid
      else
        right = mid
      end
    else
      if entry.count > target then
        right = mid
      else
        left = mid
      end
    end
  end
end
local search_targetlines
search_targetlines = function(render_at, targets, base_scale, lo, hi, max_passes, start_scale)
  local st = search_state(render_at, targets, base_scale)
  local base, err = search_evaluate(st, base_scale, max_passes)
  if not (base) then
    return nil, err
  end
  for index, target in ipairs(targets) do
    local _continue_0 = false
    repeat
      if st.best and st.best.rank < index then
        break
      end
      local remaining = max_passes - st.passes
      local reserve = 2 * (#targets - index)
      local budget = math.max(2, remaining - reserve)
      local limit = math.min(max_passes, st.passes + budget)
      if index == 1 and try_start_scale(st, target, limit, start_scale, lo, hi) then
        _continue_0 = true
        break
      end
      if target < base.count then
        local far = search_evaluate(st, lo, limit)
        if far and far.count <= target then
          bisect(st, lo, base_scale, target, limit, false)
        end
      elseif target > base.count then
        local far = search_evaluate(st, hi, limit)
        if far and far.count >= target then
          bisect(st, base_scale, hi, target, limit, true)
        end
      end
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  if st.best then
    return st.best.svg, st.best.lines, st.best.scale, true, st.passes
  end
  return base.svg, base.lines, base.scale, false, st.passes
end
local SURVEY_TOLERANCE = 0.001
local SURVEY_MAX_PASSES = 24
local survey_state
survey_state = function(render_at, base_scale, max_passes, breaks)
  max_passes = math.floor((tonumber(max_passes) or SURVEY_MAX_PASSES))
  max_passes = math.max(1, math.min(64, max_passes))
  return {
    render_at = render_at,
    max_passes = max_passes,
    breaks = breaks,
    base_key = scale_key(base_scale),
    cache = { },
    entries = { },
    passes = 0,
    sample_passes = 0,
    failure = nil
  }
end
local survey_evaluate
survey_evaluate = function(st, scale, sample_budget)
  local key = scale_key(scale)
  if st.cache[key] then
    return st.cache[key]
  end
  if sample_budget then
    if st.sample_passes >= sample_budget or st.failure then
      return nil
    end
    st.sample_passes = st.sample_passes + 1
  else
    if st.passes >= st.max_passes or st.failure then
      return nil
    end
    st.passes = st.passes + 1
  end
  local svg, lines, err = st.render_at(scale)
  if not (svg) then
    st.failure = err or "rendu impossible"
    return nil
  end
  local width, height = parse_size(svg)
  local entry = {
    scale = scale,
    count = #lines,
    width = width,
    height = height
  }
  if key == st.base_key then
    entry.svg = svg
    entry.lines = lines
  end
  if st.breaks then
    entry.breaks = st.breaks(svg, lines)
  end
  st.cache[key] = entry
  st.entries[#st.entries + 1] = entry
  return entry
end
local survey_refine
survey_refine = function(st, lo, hi)
  if lo <= 1 and 1 <= hi then
    survey_evaluate(st, 1)
  end
  local left = survey_evaluate(st, lo)
  local right = survey_evaluate(st, hi)
  local queue = { }
  if left and right and lo ~= hi then
    queue[1] = {
      lo,
      left.count,
      hi,
      right.count
    }
  end
  local index = 1
  while index <= #queue and not st.failure and st.passes < st.max_passes do
    local a, ca, b, cb = queue[index][1], queue[index][2], queue[index][3], queue[index][4]
    index = index + 1
    if math.abs(ca - cb) >= 1 and b - a > SURVEY_TOLERANCE then
      local mid = (a + b) / 2
      local entry = survey_evaluate(st, mid)
      if not (entry) then
        break
      end
      if entry.count == ca then
        queue[#queue + 1] = {
          mid,
          entry.count,
          b,
          cb
        }
      elseif entry.count == cb then
        queue[#queue + 1] = {
          a,
          ca,
          mid,
          entry.count
        }
      else
        queue[#queue + 1] = {
          a,
          ca,
          mid,
          entry.count
        }
        queue[#queue + 1] = {
          mid,
          entry.count,
          b,
          cb
        }
      end
    end
  end
end
local survey_sample_scales
survey_sample_scales = function(lo, hi, count)
  count = math.floor((tonumber(count) or 0))
  if count <= 0 then
    return { }
  end
  if count == 1 then
    return {
      lo
    }
  end
  local step = (hi - lo) / (count - 1)
  local scales = { }
  for index = 0, count - 1 do
    if index == count - 1 then
      scales[#scales + 1] = hi
    else
      scales[#scales + 1] = lo + step * index
    end
  end
  return scales
end
local survey_sample
survey_sample = function(st, lo, hi, count)
  local scales = survey_sample_scales(lo, hi, count)
  for _index_0 = 1, #scales do
    local scale = scales[_index_0]
    if not (survey_evaluate(st, scale, #scales)) then
      break
    end
  end
end
local survey_series_entry
survey_series_entry = function(st, entry, extra)
  local item = {
    lines = entry.count,
    scale = entry.scale,
    width = entry.width,
    height = entry.height
  }
  if st.breaks then
    item.breaks = #(entry.breaks or { })
    if extra then
      item.extra = true
    end
  end
  return item
end
local survey_base_entries
survey_base_entries = function(st)
  local best = { }
  local _list_0 = st.entries
  for _index_0 = 1, #_list_0 do
    local entry = _list_0[_index_0]
    local current = best[entry.count]
    if not current or math.abs(entry.scale - 1) < math.abs(current.scale - 1) or (math.abs(entry.scale - 1) == math.abs(current.scale - 1) and entry.scale < current.scale) then
      best[entry.count] = entry
    end
  end
  local counts = { }
  for count in pairs(best) do
    counts[#counts + 1] = count
  end
  table.sort(counts)
  return counts, best
end
local survey_adds_break
survey_adds_break = function(entry, covered)
  local list = entry.breaks or { }
  for _index_0 = 1, #list do
    local index = list[_index_0]
    if not (covered[index]) then
      return true
    end
  end
  return false
end
local survey_preferred
survey_preferred = function(entry, best)
  if not (best) then
    return true
  end
  local score = #(entry.breaks or { })
  local best_score = #(best.breaks or { })
  if score > best_score then
    return true
  end
  if score < best_score then
    return false
  end
  local distance = math.abs(entry.scale - 1)
  local best_distance = math.abs(best.scale - 1)
  if distance < best_distance then
    return true
  end
  if distance > best_distance then
    return false
  end
  return entry.scale < best.scale
end
local survey_extras
survey_extras = function(st, count, base, limit)
  local extras = { }
  if not (st.breaks and limit > 0) then
    return extras
  end
  local covered = { }
  local kept = { }
  kept[base] = true
  local list = base.breaks or { }
  for _index_0 = 1, #list do
    local index = list[_index_0]
    covered[index] = true
  end
  while #extras < limit do
    local best = nil
    local _list_0 = st.entries
    for _index_0 = 1, #_list_0 do
      local _continue_0 = false
      repeat
        local entry = _list_0[_index_0]
        if entry.count ~= count or kept[entry] then
          _continue_0 = true
          break
        end
        if not (survey_adds_break(entry, covered)) then
          _continue_0 = true
          break
        end
        if survey_preferred(entry, best) then
          best = entry
        end
        _continue_0 = true
      until true
      if not _continue_0 then
        break
      end
    end
    if not (best) then
      break
    end
    extras[#extras + 1] = best
    kept[best] = true
    list = best.breaks or { }
    for _index_0 = 1, #list do
      local index = list[_index_0]
      covered[index] = true
    end
  end
  return extras
end
local survey_series_of
survey_series_of = function(st, bar_variants)
  local counts, best = survey_base_entries(st)
  local series = { }
  for _index_0 = 1, #counts do
    local count = counts[_index_0]
    local base = best[count]
    series[#series + 1] = survey_series_entry(st, base, false)
    local _list_0 = survey_extras(st, count, base, bar_variants)
    for _index_1 = 1, #_list_0 do
      local extra = _list_0[_index_1]
      series[#series + 1] = survey_series_entry(st, extra, true)
    end
  end
  return series
end
local survey_series
survey_series = function(render_at, base_scale, lo, hi, max_passes, breaks, bar_variants, samples)
  bar_variants = math.max(0, math.floor((tonumber(bar_variants) or 0)))
  if not (bar_variants > 0) then
    breaks = nil
  end
  local st = survey_state(render_at, base_scale, max_passes, breaks)
  local base = survey_evaluate(st, base_scale)
  if not (base) then
    return nil, st.passes + st.sample_passes, nil, st.failure
  end
  survey_refine(st, lo, hi)
  if st.failure then
    return nil, st.passes + st.sample_passes, nil, st.failure
  end
  if st.breaks then
    survey_sample(st, lo, hi, samples)
    if st.failure then
      return nil, st.passes + st.sample_passes, nil, st.failure
    end
  end
  return survey_series_of(st, bar_variants), st.passes + st.sample_passes, base
end
local M = {
  parse_size = parse_size,
  split_header = split_header,
  initial_style = initial_style,
  header_values = header_values,
  annotation_mode = annotation_mode,
  annotation_for = annotation_for,
  line_positions = line_positions,
  system_bounds = system_bounds,
  page_bounds = page_bounds,
  line_page_bounds = line_page_bounds,
  svg_for_page = svg_for_page,
  readable_error = readable_error,
  inline_text_styles = inline_text_styles,
  normalize_targetlines = normalize_targetlines,
  targetlines_bounds = targetlines_bounds,
  search_targetlines = search_targetlines,
  survey_series = survey_series,
  path = nil,
  svg = nil,
  svg_w = 400,
  svg_h = 0,
  zoom = 1,
  margin_x = 0,
  margin_y = 0,
  page_w = 400,
  bounds = { },
  lines = { },
  pages = 0,
  w = 0,
  h = 0,
  reserve = 0,
  note_scale = 1,
  text_scale = 1,
  nabc_scale = 1,
  staff_line_color = nil,
  orthography_1962 = true,
  base_staff = nil,
  base_text = nil,
  cached_index = -1,
  cached_bb = nil,
  cached_h = 0,
  line_count = 0,
  lyric_width_scale = 1,
  targetlines_achieved = false,
  targetlines_passes = 0,
  dropcap_geometry = nil,
  left_overflow = 0,
  targetlines_series = nil,
  last_error = nil
}
M.set_sizes = function(note, text, nabc)
  if note then
    M.note_scale = note
  end
  if text then
    M.text_scale = text
  end
  if nabc then
    M.nabc_scale = nabc
  end
end
M.set_staff_line_color = function(color)
  M.staff_line_color = color
end
M.set_orthography_1962 = function(enabled)
  M.orthography_1962 = enabled ~= false
end
M.set_base_sizes = function(staff, text)
  M.base_staff = staff
  M.base_text = text
end
local base_opts
base_opts = function(font, staff_interval, text_size)
  local opts = {
    font = font.dictionary.Regular,
    font_family = font.family,
    font_dictionary = font.dictionary,
    staff_interval = staff_interval / 2,
    note_scale = M.note_scale,
    text_size = text_size,
    text_scale = M.text_scale,
    nabc_scale = M.nabc_scale,
    path = M.path,
    minimumDividerSpace = true,
    explicitSpanSpaces = true,
    keepLyricsWithinStaffRight = true
  }
  return opts
end
local configure_colors
configure_colors = function(opts, render_opts)
  local staff_color = render_opts.staff_line_color or M.staff_line_color
  if staff_color then
    opts.staff_line_color = staff_color
  end
  if render_opts.annotation_color then
    opts.annotation_color = render_opts.annotation_color
  end
  if render_opts.dimensions then
    opts.dimensions = render_opts.dimensions
  end
end
local configure_breaks
configure_breaks = function(opts, render_opts)
  if render_opts.unison_break_behavior then
    opts.unisonBreakBehavior = render_opts.unison_break_behavior
  end
  if render_opts.unbreakable_syllable_notes ~= nil then
    opts.unbreakableSyllableNotes = render_opts.unbreakable_syllable_notes
  end
  if render_opts.unbreakable_initial_notes ~= nil then
    opts.unbreakableInitialNotes = render_opts.unbreakable_initial_notes
  end
  if render_opts.unbreakable_final_notes ~= nil then
    opts.unbreakableFinalNotes = render_opts.unbreakable_final_notes
  end
  if render_opts.hyphen_threshold ~= nil then
    opts.hyphenThreshold = render_opts.hyphen_threshold
  end
  if render_opts.bar_break_preference ~= nil then
    opts.barBreakPreference = render_opts.bar_break_preference
  end
  if render_opts.line_breaking ~= nil then
    opts.lineBreaking = render_opts.line_breaking
  end
  if render_opts.greedy_stretch_limit ~= nil then
    opts.greedyStretchLimit = render_opts.greedy_stretch_limit
  end
  local justify
  if render_opts.justify_between_syllables ~= nil then
    justify = render_opts.justify_between_syllables
  else
    justify = render_opts.justify_within_words
  end
  if justify ~= nil then
    opts.justifyBetweenSyllables = justify
  end
  if render_opts.hyphenate_within_syllables ~= nil then
    opts.hyphenate_within_syllables = render_opts.hyphenate_within_syllables
  end
end
local configure_lyrics
configure_lyrics = function(opts, render_opts)
  if render_opts.rubric_italics ~= nil then
    opts.rubric_italics = render_opts.rubric_italics
  end
  if render_opts.rubric_alt_scale ~= nil then
    opts.rubricAltScale = render_opts.rubric_alt_scale
  end
  if render_opts.lyricWidthScale ~= nil then
    opts.lyricWidthScale = render_opts.lyricWidthScale
  end
  if render_opts.lyricWidthScaleBounds ~= nil then
    opts.lyricWidthScaleBounds = render_opts.lyricWidthScaleBounds
  end
  if render_opts.lyricLetterSpacing ~= nil then
    opts.lyricLetterSpacing = render_opts.lyricLetterSpacing
  end
  if render_opts.annotationScale ~= nil then
    opts.annotationScale = render_opts.annotationScale
  end
end
local configure_widow
configure_widow = function(opts, render_opts)
  if render_opts.avoid_final_widow ~= nil then
    opts.avoidFinalWidow = render_opts.avoid_final_widow
  end
  if render_opts.widow_neumes ~= nil then
    opts.widowNeumes = render_opts.widow_neumes
  end
  if render_opts.widow_width ~= nil then
    opts.widowWidth = render_opts.widow_width
  end
  if render_opts.widow_max_compression ~= nil then
    opts.widowMaxCompression = render_opts.widow_max_compression
  end
end
local configure_dropcap_image
configure_dropcap_image = function(opts, source, render_opts, deps, style)
  local image_source = render_opts.dropCapImage
  if not (image_source) then
    local images = header_values(source, "initial-image")
    image_source = images[1]
  end
  if not (image_source and style ~= 0) then
    return 
  end
  local image = nil
  if deps.load_image then
    local ok, decoded = pcall(deps.load_image, image_source)
    if ok and type(decoded) == "table" and decoded.width and decoded.height and decoded.rows and decoded.href then
      image = decoded
    else
      deps.log.warn("gabc: lettrine image ignorée : " .. tostring((function()
        if ok then
          return "décodage vide ou incomplet"
        else
          return decoded
        end
      end)()))
    end
  else
    deps.log.warn("gabc: lettrine image ignorée : l'adaptateur ne fournit pas load_image")
  end
  if image then
    opts.dropCapImage = image
    opts.dropCapImageHeight = render_opts.dropCapImageHeight
    opts.dropCapImageMargin = render_opts.dropCapMargin
    opts.dropCapImageScale = render_opts.dropCapImageScale
    opts.dropCapImageX = render_opts.dropCapImageX
    opts.dropCapImageY = render_opts.dropCapImageY
  end
end
local configure_dropcap
configure_dropcap = function(opts, source, render_opts, deps)
  local style = initial_style(source)
  if render_opts.dropCapLines ~= nil then
    style = render_opts.dropCapLines
  end
  style = math.floor(style)
  if style < 0 then
    style = 0
  end
  opts.useDropCap = style ~= 0
  opts.dropCapLines = style
  configure_dropcap_image(opts, source, render_opts, deps, style)
  return style
end
local configure_annotation
configure_annotation = function(opts, source, render_opts, style)
  local annotation = annotation_for(source, style, render_opts.mode)
  if annotation then
    if annotation.annotations then
      opts.annotation = annotation.annotations
    else
      opts.mode = annotation.mode
      opts.mode_modifier = annotation.modifier
      opts.mode_differentia = annotation.differentia
    end
  end
end
local configure_nabc_font
configure_nabc_font = function(opts, source, nabc_added)
  if nabc_added or (source:match("nabc%-lines%s*:%s*[1-9]")) then
    opts.nabcFont = nabc_font_for(source)
  end
end
local configure_opts
configure_opts = function(opts, source, render_opts, deps, nabc_added)
  configure_colors(opts, render_opts)
  configure_breaks(opts, render_opts)
  configure_lyrics(opts, render_opts)
  configure_widow(opts, render_opts)
  local style = configure_dropcap(opts, source, render_opts, deps)
  configure_annotation(opts, source, render_opts, style)
  opts.mode_number_system = "arabic"
  configure_nabc_font(opts, source, nabc_added)
  return opts
end
local render_score
render_score = function(source, w, opts, render_opts, original_source)
  local svg, lines = nil, nil
  M.targetlines_series = nil
  local last_layout = nil
  M.dropcap_geometry = nil
  M.left_overflow = 0
  local targets = normalize_targetlines(render_opts.targetlines)
  local lo, hi, base_scale, render_at = nil, nil, nil, nil
  if targets or render_opts.targetlines_survey then
    lo, hi = targetlines_bounds(render_opts)
    base_scale = tonumber(render_opts.lyricWidthScale)
    if base_scale == nil or base_scale ~= base_scale then
      base_scale = 1
    end
    base_scale = math.max(lo, math.min(hi, base_scale))
    render_at = function(scale)
      opts.lyricWidthScale = scale
      opts.lyricWidthScaleBounds = {
        lo,
        hi
      }
      local render_ok, rendered, rendered_lines, extras = pcall(Exsurge.render_svg, source, w, opts)
      if not (render_ok) then
        return nil, nil, readable_error(tostring(rendered), original_source)
      end
      last_layout = extras
      return rendered, rendered_lines
    end
  end
  if render_opts.targetlines_survey then
    local max_passes = tonumber(render_opts.survey_max_passes)
    if max_passes == nil or max_passes ~= max_passes then
      max_passes = SURVEY_MAX_PASSES
    end
    local bar_variants = tonumber(render_opts.survey_bar_variants)
    if bar_variants == nil or bar_variants ~= bar_variants then
      bar_variants = 0
    end
    local samples = tonumber(render_opts.survey_samples)
    if samples == nil or samples ~= samples then
      samples = 0
    end
    local series, passes, base, failure = survey_series(render_at, base_scale, lo, hi, max_passes, render_opts.survey_breaks, bar_variants, samples)
    if not (base) then
      return nil, nil, failure
    end
    svg, lines = base.svg, base.lines
    opts.lyricWidthScale = base.scale
    M.line_count = base.count
    M.lyric_width_scale = base.scale
    M.targetlines_achieved = false
    M.targetlines_passes = passes
    M.targetlines_series = series
  elseif targets then
    local max_passes = tonumber(render_opts.targetlines_max_passes)
    if max_passes == nil or max_passes ~= max_passes then
      max_passes = 12
    end
    max_passes = math.max(1, math.min(64, math.floor(max_passes)))
    local scale, achieved, passes
    svg, lines, scale, achieved, passes = search_targetlines(render_at, targets, base_scale, lo, hi, max_passes, render_opts.targetlines_start_scale)
    if not (svg) then
      return nil, nil, lines
    end
    opts.lyricWidthScale = scale
    M.line_count = #(lines or { })
    M.lyric_width_scale = scale
    M.targetlines_achieved = achieved
    M.targetlines_passes = passes
  else
    local render_ok, extras
    render_ok, svg, lines, extras = pcall(Exsurge.render_svg, source, w, opts)
    if not (render_ok) then
      return nil, nil, readable_error(tostring(svg), original_source)
    end
    last_layout = extras
    M.line_count = #(lines or { })
    local requested_scale = tonumber(render_opts.lyricWidthScale)
    if requested_scale == nil or requested_scale ~= requested_scale then
      requested_scale = 1
    end
    local bound_lo = Exsurge.Drawing.LYRIC_WIDTH_MIN or 0.9
    local bound_hi = Exsurge.Drawing.LYRIC_WIDTH_MAX or 1.1
    local width_bounds = render_opts.lyricWidthScaleBounds
    if width_bounds and width_bounds[1] and width_bounds[2] then
      bound_lo = math.min(width_bounds[1], width_bounds[2])
      bound_hi = math.max(width_bounds[1], width_bounds[2])
      bound_lo = math.max(0.01, bound_lo)
      bound_hi = math.max(bound_lo, bound_hi)
    end
    M.lyric_width_scale = math.max(bound_lo, math.min(bound_hi, requested_scale))
    M.targetlines_achieved = false
    M.targetlines_passes = 0
  end
  if last_layout then
    M.dropcap_geometry = last_layout.dropcap_geometry
    M.left_overflow = last_layout.left_overflow or 0
  end
  return svg, lines
end
local finish_svg
finish_svg = function(svg, opts, render_opts, deps, font)
  svg = inline_text_styles(svg, opts.font_family)
  if render_opts.text_font and font.outline then
    local ok, outlined = pcall(font.outline, svg)
    if ok and type(outlined) == "string" then
      svg = outlined
    else
      deps.log.warn("gabc: texte gravé sans la police demandée : " .. tostring(outlined))
    end
  end
  return svg
end
local render
render = function(source, w, render_opts)
  if not (render_opts) then
    render_opts = { }
  end
  source = source:gsub("\r\n?", "\n")
  local deps = env.get()
  if not (has_note_group(source)) then
    return nil, nil, (deps.tr)("GABC invalide : aucune note dans le GABC")
  end
  local original_source = source
  local orthography = render_opts.orthography_1962
  if orthography == nil then
    orthography = M.orthography_1962
  end
  if orthography then
    source = Gabc_ortho.apply(source)
  end
  local nabc_added
  source, nabc_added = with_nabc_header(source)
  if not (Exsurge) then
    Exsurge = require("exsurge.init")
  end
  local font = deps.load_font(render_opts.text_font)
  local staff_interval = M.base_staff
  local text_size = M.base_text
  if not (staff_interval) then
    staff_interval, text_size = deps.font_sizes()
    staff_interval = deps.scale(staff_interval)
    text_size = deps.scale(text_size)
  end
  local opts = base_opts(font, staff_interval, text_size)
  configure_opts(opts, source, render_opts, deps, nabc_added)
  local svg, lines, err = render_score(source, w, opts, render_opts, original_source)
  if err then
    return nil, nil, err
  end
  svg = finish_svg(svg, opts, render_opts, deps, font)
  return svg, lines, nil
end
M.render = render
M.with_nabc_header = with_nabc_header
M.line_counts = function(source, w, render_opts)
  render_opts = render_opts or { }
  local opts = { }
  for name, value in pairs(render_opts) do
    opts[name] = value
  end
  opts.targetlines_survey = true
  local svg, lines, err = render(source, w, opts)
  if not (svg) then
    return nil, err
  end
  return M.targetlines_series, M.targetlines_passes
end
M.open = function(path, w, h, reserve, margin_x, margin_y, render_opts)
  M.path = path
  M.w = w
  M.h = h
  M.reserve = reserve or 0
  M.margin_x = margin_x or 0
  M.margin_y = margin_y or 0
  local f = io.open(path, "rb")
  if not (f) then
    M.last_error = "impossible de lire " .. tostring(path)
    return nil, M.last_error
  end
  local source = f:read("*a")
  f:close()
  local engrave_w = math.max(1, w - 2 * M.margin_x)
  local svg, lines, err = render(source, engrave_w, render_opts)
  if not (svg) then
    M.last_error = readable_error(err)
    return nil, M.last_error
  end
  M.svg = svg
  M.lines = lines or { }
  M.svg_w, M.svg_h = parse_size(svg)
  M.zoom = engrave_w / M.svg_w
  if M.zoom <= 0 then
    M.zoom = 0.01
  end
  M.page_w = math.max(1, math.ceil(M.svg_w * M.zoom))
  local capacity = (h - M.reserve - 2 * M.margin_y) / M.zoom
  if #M.lines > 0 then
    M.bounds = line_page_bounds(M.lines, M.svg_h, capacity)
  else
    M.bounds = page_bounds(svg, M.page_w, h - 2 * M.margin_y, M.reserve)
  end
  M.pages = #M.bounds
  M.cached_index = -1
  M.last_error = nil
  return M.pages, nil
end
M.page = function(index, w, h)
  if not (M.svg) then
    return nil, M.last_error
  end
  if not (w) then
    w = M.w
  end
  if not (h) then
    h = M.h
  end
  if index == M.cached_index and M.cached_bb then
    return M.cached_bb, M.cached_h
  end
  local bounds = M.bounds[index + 1]
  if not (bounds) then
    return nil, "page hors limites"
  end
  local y0, y1 = bounds[1], bounds[2]
  local piece = svg_for_page(M.svg, y0, y1)
  Mupdf, DrawContext = load_mupdf()
  if not (Mupdf) then
    M.last_error = tostring(DrawContext or "MuPDF absent")
    return nil, M.last_error
  end
  local ok, doc = pcall(Mupdf.openDocumentFromText, piece, "svg")
  if not (ok) then
    M.last_error = tostring(doc)
    return nil, M.last_error
  end
  local bb, ph
  ok, bb, ph = pcall(function()
    local p = doc:openPage(1)
    local dc = DrawContext.new()
    dc:setZoom(M.zoom)
    ph = math.ceil((y1 - y0) * M.zoom)
    bb = p:draw_new(dc, M.page_w, ph, 0, 0)
    p:close()
    return bb, ph
  end)
  if not (ok) then
    M.last_error = tostring(bb)
    doc:close()
    return nil, M.last_error
  end
  doc:close()
  if M.cached_bb then
    M.cached_bb:free()
  end
  M.cached_bb = bb
  M.cached_h = ph
  M.cached_index = index
  return bb, ph
end
M.close = function()
  if M.cached_bb then
    M.cached_bb:free()
  end
  M.cached_bb = nil
  M.cached_index = -1
  M.cached_h = 0
  M.svg = nil
  M.path = nil
  M.pages = 0
  M.bounds = { }
  M.lines = { }
  return true
end
M.version = function()
  return "gabc viewer"
end
return M
