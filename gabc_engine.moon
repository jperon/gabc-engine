-- GABC → SVG → paginated MuPDF blitbuffers.
--
-- Le moteur exsurge est appelé ici et nulle part ailleurs (render_svg).
-- Le SVG produit est une longue bande : on le découpe entre les lignes de
-- chant repérées par leurs groupes `class="chantLine"`, puis MuPDF rend
-- chaque tranche dans un BlitBuffer. Un seul tampon de page est conservé.

Exsurge = nil
Mupdf = nil
DrawContext = nil

load_mupdf = ->
  unless Mupdf
    require "ffi/loadlib"
    Mupdf = require "ffi/mupdf"
    DrawContext = require "ffi/drawcontext"
  Mupdf, DrawContext

parse_size = (svg) ->
  w = tonumber (svg\match '<svg[^>]-width="([%d%.]+)"')
  h = tonumber (svg\match '<svg[^>]-height="([%d%.]+)"')
  vb = svg\match '<svg[^>]-viewBox="([^"]+)"'
  if vb
    nums = [tonumber n for n in vb\gmatch "[%-%d%.]+"]
    w = nums[3] unless w or #nums < 3
    h = nums[4] unless h or #nums < 4
  w = 400 unless w and w > 0
  h = 0 unless h and h > 0
  w, h

-- Positions verticales des groupes de lignes de chant, en unités SVG.
line_positions = (svg) ->
  ys = {}
  seen = {}
  for tag in svg\gmatch "<g[^>]*>"
    cls = tag\match 'class="([^"]*)"'
    continue unless cls and cls\match "[Cc]hantLine"
    t = tag\match "translate%([^%,]-,%s*([%-]?[%d%.]+)"
    continue unless t
    y = tonumber t
    continue unless y and not seen[y]
    seen[y] = true
    table.insert ys, y
  table.sort ys
  ys

-- Découpes [y0, y1) contiguës, chaque page tenant à l'écran après zoom.
-- Les frontières préférées sont les milieu entre deux lignes de chant ;
-- un intervalle trop grand est subdivisé à la hauteur d'écran.
page_bounds = (svg, screen_w, screen_h, reserve) ->
  svg_w, svg_h = parse_size svg
  zoom = screen_w / svg_w
  zoom = 0.01 if zoom <= 0
  capacity = (screen_h - (reserve or 0)) / zoom
  capacity = 1 if capacity < 1
  lines = line_positions svg
  cuts = {0}
  i = 1
  while i < #lines
    table.insert cuts, (lines[i] + lines[i + 1]) / 2
    i += 1
  table.insert cuts, svg_h
  expanded = {0}
  for cut in *cuts
    continue if cut <= 0
    prev = expanded[#expanded]
    while cut - prev > capacity
      prev += capacity
      table.insert expanded, prev
    table.insert expanded, cut if cut > expanded[#expanded]
  table.insert expanded, svg_h if expanded[#expanded] < svg_h
  bounds = {}
  start = 0
  while start < svg_h
    best = start
    for cut in *expanded
      break if cut > start + capacity
      best = cut if cut > start
    if best <= start
      best = math.min svg_h, start + capacity
    table.insert bounds, {start, best}
    start = best
  bounds

-- Réécrit l'en-tête du SVG pour ne rendre que la tranche [y0, y1).
svg_for_page = (svg, y0, y1) ->
  svg_w = parse_size svg
  hh = y1 - y0
  head = svg\match "<svg[^>]*>"
  return svg unless head
  new_head = head\gsub 'height="[^"]*"', 'height="' .. hh .. '"', 1
  vb = 'viewBox="([^"]+)"'
  old = new_head\match vb
  if old
    nums = [tonumber n for n in old\gmatch "[%-%d%.]+"]
    minx = nums[1] or 0
    miny = nums[2] or 0
    new_head = new_head\gsub vb,
      'viewBox="' .. minx .. ' ' .. miny + y0 .. ' ' .. svg_w .. ' ' .. hh .. '"', 1
  else
    new_head = new_head\gsub '>$',
      ' viewBox="0 ' .. y0 .. ' ' .. svg_w .. ' ' .. hh .. '">', 1
  i, j = svg\find head, 1, true
  svg\sub(1, i - 1) .. new_head .. svg\sub(j + 1)

M = {
  :parse_size
  :line_positions
  :page_bounds
  :svg_for_page

  path: nil
  svg: nil
  svg_w: 400
  svg_h: 0
  zoom: 1
  bounds: {}
  pages: 0
  w: 0
  h: 0
  reserve: 0
  note_scale: 1
  text_scale: 1
  cached_index: -1
  cached_bb: nil
  cached_h: 0
  last_error: nil
}

-- Facteurs transmis à exsurge : 100 % = 1.0.
M.set_sizes = (note, text) ->
  M.note_scale = note if note
  M.text_scale = text if text

M.open = (path, w, h, reserve) ->
  -- Le tampon courant reste valide jusqu'à ce que la nouvelle page soit
  -- rendue : une ouverture ratée ne doit pas laisser le visualiseur lire
  -- une blitbuffer libérée.
  M.path = path
  M.w = w
  M.h = h
  M.reserve = reserve or 0
  f = io.open path, "rb"
  unless f
    M.last_error = "cannot read " .. tostring path
    return nil, M.last_error
  source = f\read "*a"
  f\close!
  -- Le répertoire du plugin est dans package.path, mais pas ses sous-dossiers :
  -- on charge explicitement l'init du module moteur.
  Exsurge = require "exsurge.init" unless Exsurge
  ok, svg = pcall Exsurge.render_svg, source, w, {
    font: "Fake"
    note_scale: M.note_scale
    text_scale: M.text_scale
    path: path
  }
  unless ok
    M.last_error = tostring svg
    return nil, M.last_error
  M.svg = svg
  M.svg_w, M.svg_h = parse_size svg
  M.zoom = w / M.svg_w
  M.bounds = page_bounds svg, w, h, M.reserve
  M.pages = #M.bounds
  M.cached_index = -1
  M.last_error = nil
  M.pages, nil

-- Rend (et met en cache) une seule page. Le tampon appartient au moteur :
-- le visualiseur ne doit pas le libérer lui-même.
M.page = (index, w, h) ->
  return nil, M.last_error unless M.svg
  w = M.w unless w
  h = M.h unless h
  if index == M.cached_index and M.cached_bb
    return M.cached_bb, M.cached_h
  bounds = M.bounds[index + 1]
  unless bounds
    return nil, "page out of range"
  y0, y1 = bounds[1], bounds[2]
  piece = svg_for_page M.svg, y0, y1
  Mupdf, DrawContext = load_mupdf!
  ok, doc = pcall Mupdf.openDocumentFromText, piece, "svg"
  unless ok
    M.last_error = tostring doc
    return nil, M.last_error
  local bb, ph
  ok, bb, ph = pcall ->
    p = doc\openPage 1
    dc = DrawContext.new!
    dc\setZoom M.zoom
    ph = math.ceil (y1 - y0) * M.zoom
    bb = p\draw_new dc, w, ph, 0, 0
    p\close!
    bb, ph
  unless ok
    M.last_error = tostring bb
    doc\close!
    return nil, M.last_error
  doc\close!
  M.cached_bb\free! if M.cached_bb
  M.cached_bb = bb
  M.cached_h = ph
  M.cached_index = index
  bb, ph

M.close = ->
  M.cached_bb\free! if M.cached_bb
  M.cached_bb = nil
  M.cached_index = -1
  M.cached_h = 0
  M.svg = nil
  M.path = nil
  M.pages = 0
  M.bounds = {}
  true

M.version = -> "gabc viewer"

return M
