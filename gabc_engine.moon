-- GABC → SVG → paginated MuPDF blitbuffers.
--
-- Le moteur exsurge est appelé ici et nulle part ailleurs (render_svg).
-- Le SVG produit est gravé à la largeur utile de l'écran (largeur écran moins
-- les marges, unités SVG = pixels / zoom) et le moteur fournit les bornes
-- verticales de chaque ligne de chant, ce qui permet de couper les pages entre
-- deux portées sans jamais trancher une ligne. MuPDF rend chaque tranche dans
-- un BlitBuffer ; un seul tampon de page est conservé.

env = require "gabc_env"
Gabc_ortho = require "gabc_ortho"

Exsurge = nil
Mupdf = nil
DrawContext = nil

load_mupdf = ->
  unless Mupdf
    Mupdf, DrawContext = (env.get!).load_mupdf!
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

-- L'en-tête GABC s'arrête à la première ligne %% ; tout ce qui suit est la
-- notation et ne doit pas être pris pour un en-tête. Sans %% le source entier
-- reste corps et en-tête, comme le faisaient initial_style et has_note_group.
split_header = (source) ->
  header = source
  body = source
  pos = 1
  while pos <= #source
    nl = source\find "\n", pos, true
    stop = nl or (#source + 1)
    line = source\sub pos, stop - 1
    if line\match "^[ \t]*%%+[ \t\r]*$"
      header = source\sub 1, pos - 1
      body = source\sub stop, #source
      break
    break unless nl
    pos = nl + 1
  header, body

-- initial-style : 0 = sans lettrine, N = lettrine de N lignes. Gregorio n'en
-- connaît que 0 à 2 ; N plus grand est une extension du moteur. En-tête
-- absent ou valeur non numérique = 1 (défaut).
initial_style = (source) ->
  header = split_header source
  for line in header\gmatch "[^\n]+"
    value = line\match "^[ \t]*initial%-style[ \t]*:[ \t]*([%d]+)[ \t]*;"
    return tonumber value if value
  1

-- Valeurs d'un champ d'en-tête GABC (avant le premier %%), dans l'ordre.
-- Le point-virgule final est retiré et les valeurs vides ignorées.
header_values = (source, key) ->
  header = split_header source
  pattern = key\gsub "([^%w])", "%%%1"
  values = {}
  for line in header\gmatch "[^\n]+"
    value = line\match "^[ \t]*" .. pattern .. "[ \t]*:[ \t]*(.-)[ \t\r]*$"
    if value
      value = (value\match "^(.-)[ \t]*;[ \t]*$") or value
      value = (value\match "^%s*(.-)%s*$") or value
      values[#values + 1] = value if value != ""
  values

-- Mode d'une annotation : un chiffre 1–8, éventuellement suivi d'un suffixe
-- (« 8g », « 4A »). Les valeurs p, e, d et vides sont inconnues et n'en
-- reçoivent pas.
annotation_mode = (mode) ->
  return nil unless mode
  mode = (tostring mode)\match "^%s*(.-)%s*$"
  return nil unless mode and mode != ""
  return mode if mode\match "^[1-8]"
  nil

-- Annotation au-dessus de la lettrine, comme dans les livres de Solesmes :
-- les lignes `annotation:` (deux au plus, comme Gregorio) l'emportent ; sinon
-- le mode en chiffres arabes, avec son modificateur et sa différentia. Rien
-- sans lettrine (initial-style: 0).
annotation_for = (source, style, fallback_mode) ->
  return nil if style == 0
  lines = header_values source, "annotation"
  if #lines > 0
    annotations = {}
    limit = math.min 2, #lines
    for i = 1, limit
      annotations[#annotations + 1] = lines[i]
    return { annotations: annotations }
  modes = header_values source, "mode"
  mode = annotation_mode modes[1]
  mode = annotation_mode(fallback_mode) unless mode
  return nil unless mode
  modifiers = header_values source, "mode-modifier"
  differentias = header_values source, "mode-differentia"
  {
    mode: mode
    modifier: modifiers[1]
    differentia: differentias[1]
  }

-- Positions verticales des groupes de lignes de chant, en unités SVG.
-- Conservé pour les SVG sans bornes fournies par le moteur (et les tests).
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

-- Bornes d'une image par système (ligne de chant), en unités SVG : une
-- frontière tombe au milieu du blanc entre deux systèmes, la première image
-- commence à 0 (annotation, lettrine et marge haute comprises) et la dernière
-- finit à svg_h (marge basse comprise). La somme des hauteurs vaut donc la
-- hauteur entière du SVG. Sans bornes connues, une seule image couvre tout.
system_bounds = (lines, svg_h) ->
  svg_h = tonumber(svg_h) or 0
  svg_h = 1 if svg_h <= 0
  ordered = {}
  source_lines = lines or {}
  for line in *source_lines
    ordered[#ordered + 1] = line if line and line.top and line.bottom
  table.sort ordered, (a, b) -> a.top < b.top
  return {{0, svg_h}} if #ordered == 0
  bounds = {}
  for i = 1, #ordered
    prev = ordered[i - 1]
    nxt = ordered[i + 1]
    top = if prev then (prev.bottom + ordered[i].top) / 2 else 0
    bottom = if nxt then (ordered[i].bottom + nxt.top) / 2 else svg_h
    top = 0 if top < 0
    bottom = svg_h if bottom > svg_h
    bottom = top + 0.001 if bottom <= top
    bounds[#bounds + 1] = {top, bottom}
  bounds

-- Découpes à partir des bornes {top, bottom} de chaque ChantLine, en unités
-- SVG. Une ligne n'est jamais coupée : la frontière tombe dans le blanc qui
-- la sépare de la suivante (au plus tôt à sa fin, au plus tard à la hauteur
-- disponible). Une ligne plus haute que la page déborde seule.
line_page_bounds = (lines, svg_h, capacity) ->
  capacity = 1 if not capacity or capacity < 1
  svg_h = 0 if not svg_h or svg_h < 0
  bounds = {}
  start = 0
  i = 1
  guard = 0
  while start < svg_h - 0.001 and guard < 10000
    guard += 1
    while i <= #lines and lines[i].bottom <= start + 0.001
      i += 1
    fit = nil
    j = i
    while j <= #lines and lines[j].bottom - start <= capacity + 0.001
      fit = j
      j += 1
    cut = nil
    if fit
      if fit < #lines
        cut = math.min lines[fit + 1].top, start + capacity
        cut = math.max cut, lines[fit].bottom
      else
        cut = svg_h
    else
      line = lines[i]
      if line
        cut = math.max line.bottom, start + 0.001
      else
        cut = start + capacity
    cut = math.min cut, svg_h
    cut = svg_h if cut <= start
    table.insert bounds, {start, cut}
    start = cut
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

-- Exsurge rend sans erreur un texte qui ne contient aucune notation : c'est
-- le visualiseur qui refuse un tel fichier (README.md:50). On regarde le
-- corps après %% (ou tout le source s'il n'y a pas d'en-tête) et on exige un
-- groupe de neumes contenant au moins une note.
has_note_group = (source) ->
  body = select 2, split_header source
  for group in body\gmatch "%(([^%)]*)%)"
    return true if group\match "[a-mA-M]"
  false

-- Exsurge ne découpe le NABC que si l'en-tête annonce des lignes (splitNabc
-- sépare le groupe de notes sur `|`). Un `|` hors des parenthèses n'est pas du
-- NABC : on ne regarde que les groupes du corps.
with_nabc_header = (source) ->
  header, body = split_header source
  return source, false if header\match "nabc%-lines%s*:"
  for group in body\gmatch "%(([^%)]*)%)"
    return "nabc-lines: 1;\n" .. source, true if group\match "|"
  source, false

-- Dans chaque groupe de notes, les parties NABC sont aux positions paires :
-- (gabc|nabc|gabc|nabc).
nabc_segments = (source) ->
  _, body = split_header source
  segments = {}
  for group in body\gmatch "%(([^%)]*)%)"
    part = 0
    pos = 1
    while pos <= #group
      sep = group\find "|", pos, true
      sep = #group + 1 unless sep
      part += 1
      if part % 2 == 0
        segments[#segments + 1] = group\sub pos, sep - 1
      pos = sep + 1
  segments

-- Une seule mesure par rendu : la police qui laisse le moins de neumes en
-- erreur, gregall (St-Gall) en cas d'égalité.
nabc_font_for = (source) ->
  import countNabcErrors from require "exsurge.nabc"
  gregall = require "exsurge.nabc.gregall"
  grelaon = require "exsurge.nabc.grelaon"
  st_gall = 0
  laon = 0
  for segment in *nabc_segments source
    st_gall += countNabcErrors segment, gregall
    laon += countNabcErrors segment, grelaon
  laon < st_gall and "grelaon" or "gregall"

-- MuPDF lit « font-size: 90% » d'un style inline comme 90 unités (il
-- l'analyse avec fz_strtof et ignore le signe pour cent), d'où des élisions
-- grosses comme la lettrine. On remplace le pourcentage par la taille absolue
-- calculée sur celle du <text> qui contient le <tspan>.
resolve_percent_font_sizes = (content, size) ->
  content\gsub "font%-size%s*:%s*([%d%.]+)%%", (pct) ->
    value = size * (tonumber pct) / 100
    "font-size: " .. (string.format "%.6g", value) .. "px"

-- MuPDF ne lit pas la feuille <style> de l'SVG : sans taille explicite il
-- dessine chaque texte à sa taille par défaut, d'où des syllabes minuscules
-- (et une mesure FreeType qui ne correspond plus au dessin). On recopie donc
-- la taille et la famille déclarées pour chaque classe CSS sur les éléments
-- <text> correspondants. Le SVG de référence de l'oracle n'est pas touché :
-- ce chemin n'est utilisé que par le visualiseur, via gabc_engine.
inline_text_styles = (svg, family) ->
  styles = {}
  -- La famille peut porter le gabarit de style d'exsurge (« … O{} ») : ses
  -- accolades fermeraient la règle CSS avant la taille et toutes les classes
  -- perdraient leur font-size. On les retire pour la seule lecture.
  css = svg\gsub "{}", ""
  for cls, body in css\gmatch "%.([%w_%-]+)%{([^}]*)}"
    size = body\match "font%-size:%s*([%d%.]+)"
    if size
      styles[cls] = {
        size: size
        family: body\match "font%-family:%s*([^;]+)"
      }
  svg = svg\gsub "<text([^>]*)>", (attrs) ->
    if attrs\match "font%-size%s*="
      return "<text" .. attrs .. ">"
    cls = attrs\match 'class="([^"]*)"'
    style = nil
    if cls
      for name in cls\gmatch "%S+"
        style = styles[name] or style
    return "<text" .. attrs .. ">" unless style
    fam = family or style.family or "serif"
    '<text' .. attrs .. ' font-family="' .. fam .. '" font-size="' ..
      style.size .. '">'
  svg = svg\gsub "(<text[^>]*>)(.-)(</text>)", (open, content, close) ->
    size = tonumber open\match 'font%-size="([%d%.]+)"'
    content = resolve_percent_font_sizes content, size if size
    open .. content .. close
  svg

-- Passage du GABC à citer dans un message d'erreur. Exsurge ne joint pas sa
-- position au message : quand il signale une donnée de note, on cherche cette
-- donnée dans le source ; sinon on cite la première ligne de notation (celle
-- où l'analyse s'est arrêtée). Les numéros de ligne comptent à partir de 1,
-- en-tête compris, comme dans l'éditeur.
gabc_fragment = (source, msg) ->
  return nil unless source
  needle = msg\match "Invalid note data: ([^\n]+)"
  if needle
    needle = (needle\match "^(.-)%s*%(source") or needle
    n = 0
    for line in source\gmatch "[^\n]+"
      n += 1
      if line\find needle, 1, true
        text = (line\gsub "^%s+", "")\gsub "%s+$", ""
        return n, text
  n = 0
  body = false
  for line in source\gmatch "[^\n]+"
    n += 1
    body = true if line\match "^[ \t]*%%+[ \t\r]*$"
    continue unless body and line\match "%("
    text = (line\gsub "^%s+", "")\gsub "%s+$", ""
    return n, text
  nil

-- Message lisible : le préfixe « fichier:ligne: » et les traces Lua ne
-- doivent pas apparaître dans le visualiseur. Quand un source est fourni, le
-- message cite la ligne du GABC plutôt qu'une trace interne.
readable_error = (err, source) ->
  msg = tostring err
  msg = msg\gsub "^[^\n]-%:%d+%:%s*", ""
  first = msg\match "^([^\n]*)"
  msg = first or msg
  -- render renvoie déjà un message traduit et lisible : ne pas le préfixer
  -- une seconde fois.
  if msg\match "^GABC invalide"
    msg
  elseif msg\match "NABC"
    "NABC non pris en charge : seul le GABC est rendu"
  elseif msg\match "police MuPDF introuvable"
    "police de rendu introuvable : fonts/urw manque dans KOReader"
  elseif (msg\match "cannot read") or (msg\match "impossible de lire")
    msg
  elseif (msg\match "attempt to") or (msg\match "exsurge/")
    n, text = gabc_fragment source, msg
    if n
      "GABC invalide : la syntaxe du fichier n'est pas reconnue (ligne #{n} : « #{text} »)"
    else
      "GABC invalide : la syntaxe du fichier n'est pas reconnue"
  else
    "GABC invalide : " .. msg

-- targetlines : nombre de systèmes idéal, ou liste ordonnée du préféré au
-- moins préféré. On ne garde que les entiers positifs, sans doublon ; une
-- valeur vide ou invalide désactive la recherche.
normalize_targetlines = (value) ->
  return nil if value == nil
  list = if type(value) == "table" then value else { value }
  targets = {}
  seen = {}
  for item in *list
    n = tonumber item
    if n and n > 0 and n == math.floor(n) and not seen[n]
      seen[n] = true
      targets[#targets + 1] = n
  if #targets > 0 then targets else nil

-- Bornes de l'échelle des paroles pour targetlines : par défaut 0,94–1,03
-- (condensation légère, notes et neumes intacts). Une borne inversée est
-- remise dans l'ordre et la plage est ramenée à des valeurs positives.
targetlines_bounds = (render_opts) ->
  lo = tonumber render_opts.targetlines_min_scale
  hi = tonumber render_opts.targetlines_max_scale
  lo = 0.94 if lo == nil or lo != lo
  hi = 1.03 if hi == nil or hi != hi
  lo, hi = hi, lo if lo > hi
  lo = math.max 0.01, math.min 4, lo
  hi = math.max 0.01, math.min 4, hi
  lo, hi

-- Clé de cache d'une échelle : assez de chiffres pour distinguer deux
-- évaluations voisines de la dichotomie.
scale_key = (scale) ->
  string.format "%.9f", scale

-- État de la recherche : cache des rendus par échelle, passes consommées,
-- meilleur rendu et rang des cibles (du plus préféré au moins préféré).
search_state = (render_at, targets, base_scale) ->
  rank = {}
  for i, target in ipairs targets
    rank[target] = i
  { :render_at, :base_scale, :rank, cache: {}, passes: 0, best: nil }

-- Retient le rendu s'il atteint une cible, en préférant la cible la plus
-- préférée puis l'échelle la plus proche de l'échelle de base.
search_consider = (st, scale, svg, lines) ->
  count = #lines
  r = st.rank[count]
  return nil unless r
  best = st.best
  if not best or r < best.rank or
      (r == best.rank and math.abs(scale - st.base_scale) < math.abs(best.scale - st.base_scale))
    st.best = { :scale, :svg, :lines, :count, rank: r }

-- Évalue une échelle, une fois par clé et dans la limite des passes.
search_evaluate = (st, scale, limit, keep = true) ->
  key = scale_key scale
  return st.cache[key] if st.cache[key]
  return nil if st.passes >= limit
  st.passes += 1
  svg, lines, err = st.render_at scale
  return nil, err unless svg
  entry = { :scale, :svg, :lines, count: #lines }
  st.cache[key] = entry
  search_consider st, scale, svg, lines if keep
  entry

-- Échelle déjà connue pour la première cible : évaluée sans trace (ni
-- meilleur rendu, ni passe consommée). Renvoie true si elle atteint la cible,
-- auquel cas elle évite la dichotomie ; sinon cache et passes sont restaurés.
try_start_scale = (st, target, limit, start_scale, lo, hi) ->
  return false unless start_scale and start_scale >= lo and start_scale <= hi
  key = scale_key start_scale
  saved = st.passes
  existed = st.cache[key] != nil
  entry = search_evaluate st, start_scale, limit, false
  if entry and entry.count == target
    search_consider st, entry.scale, entry.svg, entry.lines
    return true
  st.cache[key] = nil unless existed
  st.passes = saved
  false

-- Dichotomie entre deux échelles connues, vers le côté où le compte s'éloigne
-- de `target` : `upper` quand la cible est au-dessus du compte de base.
bisect = (st, left, right, target, limit, upper) ->
  while st.passes < limit and right - left > 0.0001
    mid = (left + right) / 2
    entry = search_evaluate st, mid, limit
    break unless entry
    if upper
      if entry.count < target
        left = mid
      else
        right = mid
    else
      if entry.count > target
        right = mid
      else
        left = mid

-- Recherche dichotomique bornée de l'échelle des paroles pour atteindre un des
-- nombres de systèmes de `targets` (du plus préféré au moins préféré).
-- `render_at(scale)` rend le score et renvoie svg, lines (ou nil, nil, err).
-- `start_scale` (facultatif) est une échelle déjà connue pour la première
-- cible : évaluée d'abord, elle évite la dichotomie quand elle l'atteint. Si
-- elle la manque (ou sort des bornes), elle ne laisse aucune trace : ni
-- meilleur rendu, ni passe consommée, la recherche reste celle sans graine.
-- Renvoie le meilleur rendu (le plus préféré, puis l'échelle la plus proche de
-- l'échelle de base), l'échelle retenue, si une cible est atteinte et le nombre
-- de passes. Déterministe : mêmes entrées, mêmes évaluations, même résultat.
search_targetlines = (render_at, targets, base_scale, lo, hi, max_passes, start_scale) ->
  st = search_state render_at, targets, base_scale
  base, err = search_evaluate st, base_scale, max_passes
  return nil, err unless base
  for index, target in ipairs targets
    -- Une cible plus préférée déjà atteinte rend les suivantes inutiles ; une
    -- cible moins préférée trouvée par hasard est encore affinée à son tour.
    break if st.best and st.best.rank < index
    -- Réserve au moins deux passes pour chaque cible suivante.
    remaining = max_passes - st.passes
    reserve = 2 * (#targets - index)
    budget = math.max 2, remaining - reserve
    limit = math.min max_passes, st.passes + budget
    if index == 1 and try_start_scale(st, target, limit, start_scale, lo, hi)
      continue
    if target < base.count
      far = search_evaluate st, lo, limit
      if far and far.count <= target
        bisect st, lo, base_scale, target, limit, false
    elseif target > base.count
      far = search_evaluate st, hi, limit
      if far and far.count >= target
        bisect st, base_scale, hi, target, limit, true
  if st.best
    return st.best.svg, st.best.lines, st.best.scale, true, st.passes
  base.svg, base.lines, base.scale, false, st.passes

-- Sonde targetlines : tolérance de l'échelle (la série est une fonction en
-- marches du compte, 0,001 suffit à séparer deux plateaux voisins) et budget
-- de rendus par défaut (assez pour plusieurs frontières de compte).
SURVEY_TOLERANCE = 0.001
SURVEY_MAX_PASSES = 24

-- État de la sonde : cache par échelle, entrées évaluées, passes consommées,
-- échec éventuel du rendu et clé de l'échelle de base (seule à garder son svg
-- et ses lines). `breaks` (facultatif) note les bonnes coupures de chaque
-- évaluation ; `sample_passes` compte l'échantillon, hors budget du
-- raffinement.
survey_state = (render_at, base_scale, max_passes, breaks) ->
  max_passes = math.floor (tonumber(max_passes) or SURVEY_MAX_PASSES)
  max_passes = math.max 1, math.min 64, max_passes
  {
    :render_at
    :max_passes
    :breaks
    base_key: scale_key base_scale
    cache: {}
    entries: {}
    passes: 0
    sample_passes: 0
    failure: nil
  }

-- Évalue une échelle, une fois par clé : compte de systèmes, taille du SVG et,
-- quand la sonde les demande, bonnes coupures. `sample_budget` (facultatif)
-- puise dans le budget de l'échantillon au lieu de celui du raffinement.
survey_evaluate = (st, scale, sample_budget) ->
  key = scale_key scale
  return st.cache[key] if st.cache[key]
  if sample_budget
    return nil if st.sample_passes >= sample_budget or st.failure
    st.sample_passes += 1
  else
    return nil if st.passes >= st.max_passes or st.failure
    st.passes += 1
  svg, lines, err = st.render_at scale
  unless svg
    st.failure = err or "rendu impossible"
    return nil
  width, height = parse_size svg
  entry = { :scale, count: #lines, :width, :height }
  if key == st.base_key
    entry.svg = svg
    entry.lines = lines
  entry.breaks = st.breaks svg, lines if st.breaks
  st.cache[key] = entry
  st.entries[#st.entries + 1] = entry
  entry

-- Coupe chaque intervalle dont les bornes diffèrent d'au moins un système,
-- jusqu'à la tolérance ou l'épuisement de `max_passes`.
survey_refine = (st, lo, hi) ->
  -- Ancre : l'échelle 1 exacte, référence de « la plus proche de 1 ».
  survey_evaluate st, 1 if lo <= 1 and 1 <= hi
  left = survey_evaluate st, lo
  right = survey_evaluate st, hi
  queue = {}
  if left and right and lo != hi
    queue[1] = { lo, left.count, hi, right.count }
  index = 1
  while index <= #queue and not st.failure and st.passes < st.max_passes
    a, ca, b, cb = queue[index][1], queue[index][2], queue[index][3], queue[index][4]
    index += 1
    -- Même pour deux comptes voisins : la frontière est raffinée jusqu'à la
    -- tolérance, pour que l'échelle gardée soit bien la plus proche de 1.
    if math.abs(ca - cb) >= 1 and b - a > SURVEY_TOLERANCE
      mid = (a + b) / 2
      entry = survey_evaluate st, mid
      break unless entry
      if entry.count == ca
        -- Rien de neuf à gauche ; des comptes intermédiaires peuvent rester
        -- entre l'évaluation et la borne haute.
        queue[#queue + 1] = { mid, entry.count, b, cb }
      elseif entry.count == cb
        queue[#queue + 1] = { a, ca, mid, entry.count }
      else
        queue[#queue + 1] = { a, ca, mid, entry.count }
        queue[#queue + 1] = { mid, entry.count, b, cb }

-- Échelles régulièrement espacées de `lo` à `hi`, bornes comprises : la
-- grille de `count` points qui complète les évaluations du raffinement.
survey_sample_scales = (lo, hi, count) ->
  count = math.floor (tonumber(count) or 0)
  return {} if count <= 0
  return { lo } if count == 1
  step = (hi - lo) / (count - 1)
  scales = {}
  for index = 0, count - 1
    scales[#scales + 1] = if index == count - 1 then hi else lo + step * index
  scales

-- Échantillonne la grille après le raffinement. `survey_max_passes` borne le
-- raffinement ; une grille de 11 points serait coupée par ce budget déjà
-- entamé, donc l'échantillon a son propre budget (au plus un rendu par point :
-- les échelles déjà évaluées sortent du cache, sans coût).
survey_sample = (st, lo, hi, count) ->
  scales = survey_sample_scales lo, hi, count
  for scale in *scales
    break unless survey_evaluate st, scale, #scales

-- Entrée de série d'une évaluation : `breaks` (nombre de bonnes coupures)
-- n'apparaît que si la sonde les a demandées ; `extra` marque les entrées
-- supplémentaires choisies pour leurs barres.
survey_series_entry = (st, entry, extra) ->
  item = {
    lines: entry.count
    scale: entry.scale
    width: entry.width
    height: entry.height
  }
  if st.breaks
    item.breaks = #(entry.breaks or {})
    item.extra = true if extra
  item

-- Meilleure entrée par compte selon la règle historique : échelle la plus
-- proche de 1, à égalité la plus petite. Renvoie les comptes triés et la table.
survey_base_entries = (st) ->
  best = {}
  for entry in *st.entries
    current = best[entry.count]
    if not current or
        math.abs(entry.scale - 1) < math.abs(current.scale - 1) or
        (math.abs(entry.scale - 1) == math.abs(current.scale - 1) and
          entry.scale < current.scale)
      best[entry.count] = entry
  counts = {}
  for count in pairs best
    counts[#counts + 1] = count
  table.sort counts
  counts, best

-- Cette évaluation apporte-t-elle une bonne coupure encore absente ?
survey_adds_break = (entry, covered) ->
  list = entry.breaks or {}
  for index in *list
    return true unless covered[index]
  false

-- `entry` est-elle préférée à `best` : plus de bonnes coupures en tout, puis
-- l'échelle la plus proche de 1, puis la plus petite.
survey_preferred = (entry, best) ->
  return true unless best
  score = #(entry.breaks or {})
  best_score = #(best.breaks or {})
  return true if score > best_score
  return false if score < best_score
  distance = math.abs entry.scale - 1
  best_distance = math.abs best.scale - 1
  return true if distance < best_distance
  return false if distance > best_distance
  entry.scale < best.scale

-- Entrées supplémentaires d'un compte, choisies gloutonnement : à chaque tour,
-- parmi les évaluations qui apportent une bonne coupure encore absente, celle
-- qui en a le plus en tout (à égalité la plus proche de 1, puis la plus
-- petite). S'arrête quand aucune n'apporte rien de neuf.
survey_extras = (st, count, base, limit) ->
  extras = {}
  return extras unless st.breaks and limit > 0
  covered = {}
  kept = {}
  kept[base] = true
  list = base.breaks or {}
  for index in *list
    covered[index] = true
  while #extras < limit
    best = nil
    for entry in *st.entries
      continue if entry.count != count or kept[entry]
      continue unless survey_adds_break entry, covered
      best = entry if survey_preferred entry, best
    break unless best
    extras[#extras + 1] = best
    kept[best] = true
    list = best.breaks or {}
    for index in *list
      covered[index] = true
  extras

-- Série triée par compte : l'entrée de base de chaque compte (inchangée), puis
-- ses entrées supplémentaires dans l'ordre du choix glouton.
survey_series_of = (st, bar_variants) ->
  counts, best = survey_base_entries st
  series = {}
  for count in *counts
    base = best[count]
    series[#series + 1] = survey_series_entry st, base, false
    for extra in *survey_extras st, count, base, bar_variants
      series[#series + 1] = survey_series_entry st, extra, true
  series

-- Sonde la série des nombres de systèmes atteignables dans [lo, hi].
-- `render_at(scale)` rend le score et renvoie svg, lines (ou nil, nil, err).
-- Avec `breaks` (bonnes coupures d'un rendu) et `bar_variants` > 0, la série
-- garde en plus, par compte, des échelles choisies pour leurs barres, et les
-- `samples` échelles régulières sont évaluées après le raffinement.
-- Le compte décroît presque monotone en l'échelle. Renvoie la série triée par
-- compte, le nombre de passes et l'évaluation de l'échelle de base (svg et
-- lines conservés) ; en cas d'échec de rendu, nil, passes, nil, err.
survey_series = (render_at, base_scale, lo, hi, max_passes, breaks, bar_variants, samples) ->
  bar_variants = math.max 0, math.floor (tonumber(bar_variants) or 0)
  breaks = nil unless bar_variants > 0
  st = survey_state render_at, base_scale, max_passes, breaks
  base = survey_evaluate st, base_scale
  return nil, st.passes + st.sample_passes, nil, st.failure unless base
  survey_refine st, lo, hi
  return nil, st.passes + st.sample_passes, nil, st.failure if st.failure
  if st.breaks
    survey_sample st, lo, hi, samples
    return nil, st.passes + st.sample_passes, nil, st.failure if st.failure
  survey_series_of(st, bar_variants), st.passes + st.sample_passes, base

M = {
  :parse_size
  :split_header
  :initial_style
  :header_values
  :annotation_mode
  :annotation_for
  :line_positions
  :system_bounds
  :page_bounds
  :line_page_bounds
  :svg_for_page
  :readable_error
  :inline_text_styles
  :normalize_targetlines
  :targetlines_bounds
  :search_targetlines
  :survey_series

  path: nil
  svg: nil
  svg_w: 400
  svg_h: 0
  zoom: 1
  margin_x: 0
  margin_y: 0
  page_w: 400
  bounds: {}
  lines: {}
  pages: 0
  w: 0
  h: 0
  reserve: 0
  note_scale: 1
  text_scale: 1
  nabc_scale: 1
  staff_line_color: nil
  orthography_1962: true
  base_staff: nil
  base_text: nil
  cached_index: -1
  cached_bb: nil
  cached_h: 0
  -- Résultat du dernier rendu : nombre de systèmes, échelle des paroles
  -- effectivement retenue (targetlines ou lyricWidthScale), cible atteinte,
  -- géométrie de la lettrine dessinée ({x, y, width, height} en unités SVG,
  -- nil sans image) et débordement à gauche (>= 0).
  line_count: 0
  lyric_width_scale: 1
  targetlines_achieved: false
  targetlines_passes: 0
  dropcap_geometry: nil
  left_overflow: 0
  -- Série de la dernière sonde (targetlines_survey) : { lines, scale,
  -- width, height } par compte atteint, triée par nombre de systèmes.
  targetlines_series: nil
  last_error: nil
}

-- Facteurs transmis à exsurge : 100 % = 1.0.
M.set_sizes = (note, text, nabc) ->
  M.note_scale = note if note
  M.text_scale = text if text
  M.nabc_scale = nabc if nabc

-- Couleur des lignes de portée (et des lignes supplémentaires) ; nil garde
-- le noir du contexte exsurge. Les neumes et les clés restent noirs ; les
-- accents rouges (rubriques, astérisques, annotation) suivent cette couleur.
-- Appelé par le greffon KOReader.
M.set_staff_line_color = (color) ->
  M.staff_line_color = color

-- Orthographe des livres de 1962 à l'affichage (activée par défaut) : le
-- texte des syllabes est converti, jamais le GABC sur disque ni la base.
-- Appelé par le greffon KOReader.
M.set_orthography_1962 = (enabled) ->
  M.orthography_1962 = enabled != false

-- Force les tailles de base (dp) au lieu de les déduire de l'écran : utilisé
-- par test/perf.lua pour reproduire un écran donné sans charger Device.
M.set_base_sizes = (staff, text) ->
  M.base_staff = staff
  M.base_text = text

-- Options de base du contexte exsurge : polices, tailles et extensions
-- activées par le portage.
base_opts = (font, staff_interval, text_size) ->
  opts = {
    font: font.dictionary.Regular
    font_family: font.family
    font_dictionary: font.dictionary
    -- exsurge nomme staffInterval le demi-écart entre deux lignes : le
    -- réglage « notes » est un interligne, d'où la division par deux.
    staff_interval: staff_interval / 2
    note_scale: M.note_scale
    text_size: text_size
    text_scale: M.text_scale
    nabc_scale: M.nabc_scale
    path: M.path
    -- Extension du plugin : une barre de division garde au moins l'espace
    -- d'une grande coupure neumatique (« // ») après la notation précédente.
    -- Désactivé par défaut dans exsurge, donc l'oracle svg_spec reste amont.
    minimumDividerSpace: true
    -- Tiret de syllabe : le seuil du GR (hyphenThreshold) décide s'il tient ;
    -- un tiret explicite du GABC reste forcé (forceConnector).
    -- Espace en tête d'un tspan rendu par une abscisse explicite : MuPDF et
    -- librsvg suppriment cet espace, « Ps. » collait à « Can ».
    explicitSpanSpaces: true
    -- L'astérisque de chœur agrandi doit rester dans le système : sa largeur
    -- réelle compte dans le bord droit et dans la compression.
    keepLyricsWithinStaffRight: true
  }
  opts

-- Couleurs et dimensions : l'option de rendu prime sur le réglage mémorisé
-- par le visualiseur.
configure_colors = (opts, render_opts) ->
  -- Le noir est transmis aussi : les lignes gardent leur défaut, mais
  -- l'annotation s'aligne sur la couleur demandée.
  staff_color = render_opts.staff_line_color or M.staff_line_color
  opts.staff_line_color = staff_color if staff_color
  -- Couleur de l'annotation seule : ne touche ni aux lignes de portée ni aux
  -- autres accents (rubriques, astérisques).
  opts.annotation_color = render_opts.annotation_color if render_opts.annotation_color
  -- Dimensions nommées (noms Gregorio) transmises telles quelles à exsurge.
  opts.dimensions = render_opts.dimensions if render_opts.dimensions

-- Coupures de syllabe, justification et préférences de ligne (exsurge).
configure_breaks = (opts, render_opts) ->
  -- Coupures de syllabe (exsurge) : par défaut unisson insécable et
  -- 10/4/4 notes ; ces réglages optionnels rétablissent l'ancien comportement
  -- ou changent les seuils.
  opts.unisonBreakBehavior = render_opts.unison_break_behavior if render_opts.unison_break_behavior
  opts.unbreakableSyllableNotes = render_opts.unbreakable_syllable_notes if render_opts.unbreakable_syllable_notes != nil
  opts.unbreakableInitialNotes = render_opts.unbreakable_initial_notes if render_opts.unbreakable_initial_notes != nil
  opts.unbreakableFinalNotes = render_opts.unbreakable_final_notes if render_opts.unbreakable_final_notes != nil
  -- Seuil du tiret de syllabe (multiple de sa largeur naturelle) : en dessous,
  -- pas de tiret et les paroles se rapprochent (règle du GR par défaut).
  opts.hyphenThreshold = render_opts.hyphen_threshold if render_opts.hyphen_threshold != nil
  -- Préférence de coupure après une barre (exsurge) : 0 = comportement
  -- historique, 1 = barème par importance de barre, au-delà plus forte.
  opts.barBreakPreference = render_opts.bar_break_preference if render_opts.bar_break_preference != nil
  -- Mode de coupure de ligne (exsurge) : glouton par défaut, « optimal »
  -- pour des sauts choisis sur tout le score.
  opts.lineBreaking = render_opts.line_breaking if render_opts.line_breaking != nil
  -- Glouton sans ligne étalée : refuser une coupure qui laisse un écart de
  -- justification au-delà du plafond (défaut moteur true).
  opts.greedyStretchLimit = render_opts.greedy_stretch_limit if render_opts.greedy_stretch_limit != nil
  -- Justification entre syllabes bornée (exsurge) : tous les écarts entre
  -- syllabes deviennent élastiques, plafond maxextraspace par écart. Défaut
  -- false côté moteur ; `justify_within_words` reste accepté comme ancien nom.
  justify = if render_opts.justify_between_syllables != nil
    render_opts.justify_between_syllables
  else
    render_opts.justify_within_words
  opts.justifyBetweenSyllables = justify if justify != nil
  -- Césure intra-syllabe (exsurge) : option opt-in, défaut false ; le neume
  -- reste avec la dernière partie du mot, le préfixe finit la ligne précédente.
  opts.hyphenate_within_syllables = render_opts.hyphenate_within_syllables if render_opts.hyphenate_within_syllables != nil

-- Rubriques, paroles et annotation : coloration implicite, condensation
-- horizontale des glyphes et interlettrage (voir docs/agents/lyric-width.md).
configure_lyrics = (opts, render_opts) ->
  -- Rubriques implicites (exsurge) : colorées comme <c> à la gravure, défaut
  -- true ; false les laisse noires (voir docs/agents/rubrics.md).
  opts.rubric_italics = render_opts.rubric_italics if render_opts.rubric_italics != nil
  opts.rubricAltScale = render_opts.rubric_alt_scale if render_opts.rubric_alt_scale != nil
  -- Paroles seulement : condensation/dilatation horizontale des glyphes
  -- (0,9–1,1 par défaut, bornes élargissables) et interlettrage en fraction
  -- du corps (±0,02) ; notes et rubriques au-dessus de la portée inchangées.
  opts.lyricWidthScale = render_opts.lyricWidthScale if render_opts.lyricWidthScale != nil
  opts.lyricWidthScaleBounds = render_opts.lyricWidthScaleBounds if render_opts.lyricWidthScaleBounds != nil
  opts.lyricLetterSpacing = render_opts.lyricLetterSpacing if render_opts.lyricLetterSpacing != nil
  -- Annotation au-dessus de la lettrine : facteur de taille (défaut 1).
  opts.annotationScale = render_opts.annotationScale if render_opts.annotationScale != nil

-- Veuve finale : seuils de reliquat et compression maximale (exsurge).
configure_widow = (opts, render_opts) ->
  opts.avoidFinalWidow = render_opts.avoid_final_widow if render_opts.avoid_final_widow != nil
  opts.widowNeumes = render_opts.widow_neumes if render_opts.widow_neumes != nil
  opts.widowWidth = render_opts.widow_width if render_opts.widow_width != nil
  opts.widowMaxCompression = render_opts.widow_max_compression if render_opts.widow_max_compression != nil

-- Lettrine image : option de rendu, sinon en-tête initial-image. L'image
-- est décodée par l'hôte (gabc_env.load_image) ; sans décodeur ou en cas
-- d'échec, on garde la lettrine texte avec un avertissement.
configure_dropcap_image = (opts, source, render_opts, deps, style) ->
  image_source = render_opts.dropCapImage
  unless image_source
    images = header_values source, "initial-image"
    image_source = images[1]
  return unless image_source and style != 0
  image = nil
  if deps.load_image
    ok, decoded = pcall deps.load_image, image_source
    if ok and type(decoded) == "table" and decoded.width and decoded.height and
        decoded.rows and decoded.href
      image = decoded
    else
      deps.log.warn "gabc: lettrine image ignorée : " ..
        tostring(if ok then "décodage vide ou incomplet" else decoded)
  else
    deps.log.warn "gabc: lettrine image ignorée : l'adaptateur ne fournit pas load_image"
  if image
    opts.dropCapImage = image
    opts.dropCapImageHeight = render_opts.dropCapImageHeight
    opts.dropCapImageMargin = render_opts.dropCapMargin
    -- Échelle et décalages du dessin (le paquet les résout depuis
    -- initialscale / initialxoffset / initialyoffset).
    opts.dropCapImageScale = render_opts.dropCapImageScale
    opts.dropCapImageX = render_opts.dropCapImageX
    opts.dropCapImageY = render_opts.dropCapImageY

-- Lettrine : initial-style 0 la supprime, N fixe sa hauteur en lignes.
-- L'option de rendu dropCapLines prime sur l'en-tête (0 la supprime aussi).
-- Renvoie la hauteur retenue, relue par l'annotation.
configure_dropcap = (opts, source, render_opts, deps) ->
  style = initial_style source
  style = render_opts.dropCapLines if render_opts.dropCapLines != nil
  style = math.floor style
  style = 0 if style < 0
  opts.useDropCap = style != 0
  opts.dropCapLines = style
  configure_dropcap_image opts, source, render_opts, deps, style
  style

-- Annotation au-dessus de la lettrine (mode ou en-tête annotation).
configure_annotation = (opts, source, render_opts, style) ->
  annotation = annotation_for source, style, render_opts.mode
  if annotation
    if annotation.annotations
      opts.annotation = annotation.annotations
    else
      opts.mode = annotation.mode
      opts.mode_modifier = annotation.modifier
      opts.mode_differentia = annotation.differentia

-- NABC : le GABC ne nomme pas sa police, on prend celle qui dessine le
-- mieux ses neumes (St-Gall à égalité) quand l'en-tête l'annonce ou quand
-- on vient de l'ajouter au vu des notes.
configure_nabc_font = (opts, source, nabc_added) ->
  if nabc_added or (source\match "nabc%-lines%s*:%s*[1-9]")
    opts.nabcFont = nabc_font_for source

-- Réglages de l'hôte, lettrine et annotation, posés sur la table d'options.
configure_opts = (opts, source, render_opts, deps, nabc_added) ->
  configure_colors opts, render_opts
  configure_breaks opts, render_opts
  configure_lyrics opts, render_opts
  configure_widow opts, render_opts
  style = configure_dropcap opts, source, render_opts, deps
  configure_annotation opts, source, render_opts, style
  opts.mode_number_system = "arabic"
  configure_nabc_font opts, source, nabc_added
  opts

-- Rendu du score : nominal, ou sonde/recherche du nombre de systèmes.
-- Renseigne les champs M.* du résultat ; renvoie svg, lines et l'erreur.
render_score = (source, w, opts, render_opts, original_source) ->
  svg, lines = nil, nil
  M.targetlines_series = nil
  -- Résultat de la dernière mise en page : remis à zéro à chaque rendu, puis
  -- écrasé par chaque appel effectif à Exsurge.render_svg (voir plus bas).
  last_layout = nil
  M.dropcap_geometry = nil
  M.left_overflow = 0
  targets = normalize_targetlines render_opts.targetlines
  -- Déclarés hors du if : la branche suivante (sonde ou cible) les relit.
  lo, hi, base_scale, render_at = nil, nil, nil, nil
  if targets or render_opts.targetlines_survey
    lo, hi = targetlines_bounds render_opts
    base_scale = tonumber render_opts.lyricWidthScale
    base_scale = 1 if base_scale == nil or base_scale != base_scale
    base_scale = math.max lo, math.min hi, base_scale
    render_at = (scale) ->
      opts.lyricWidthScale = scale
      opts.lyricWidthScaleBounds = { lo, hi }
      render_ok, rendered, rendered_lines, extras = pcall Exsurge.render_svg, source, w, opts
      unless render_ok
        return nil, nil, readable_error tostring(rendered), original_source
      last_layout = extras
      rendered, rendered_lines
  if render_opts.targetlines_survey
    -- Sonde : tous les comptes atteignables dans les bornes, avec pour
    -- chacun l'échelle la plus proche de 1. Le rendu renvoyé est celui de
    -- l'échelle de base ; l'hôte lit la série dans M.targetlines_series.
    max_passes = tonumber render_opts.survey_max_passes
    max_passes = SURVEY_MAX_PASSES if max_passes == nil or max_passes != max_passes
    bar_variants = tonumber render_opts.survey_bar_variants
    bar_variants = 0 if bar_variants == nil or bar_variants != bar_variants
    samples = tonumber render_opts.survey_samples
    samples = 0 if samples == nil or samples != samples
    series, passes, base, failure = survey_series render_at, base_scale, lo, hi,
      max_passes, render_opts.survey_breaks, bar_variants, samples
    unless base
      return nil, nil, failure
    svg, lines = base.svg, base.lines
    opts.lyricWidthScale = base.scale
    M.line_count = base.count
    M.lyric_width_scale = base.scale
    M.targetlines_achieved = false
    M.targetlines_passes = passes
    M.targetlines_series = series
  elseif targets
    max_passes = tonumber render_opts.targetlines_max_passes
    max_passes = 12 if max_passes == nil or max_passes != max_passes
    max_passes = math.max 1, math.min 64, math.floor max_passes
    svg, lines, scale, achieved, passes = search_targetlines render_at, targets,
      base_scale, lo, hi, max_passes, render_opts.targetlines_start_scale
    unless svg
      return nil, nil, lines
    opts.lyricWidthScale = scale
    M.line_count = #(lines or {})
    M.lyric_width_scale = scale
    M.targetlines_achieved = achieved
    M.targetlines_passes = passes
  else
    render_ok, svg, lines, extras = pcall Exsurge.render_svg, source, w, opts
    unless render_ok
      return nil, nil, readable_error tostring(svg), original_source
    last_layout = extras
    M.line_count = #(lines or {})
    requested_scale = tonumber render_opts.lyricWidthScale
    requested_scale = 1 if requested_scale == nil or requested_scale != requested_scale
    -- Même plage que le contexte (les bornes explicites l'élargissent), pour
    -- que l'échelle rapportée soit celle réellement appliquée.
    bound_lo = Exsurge.Drawing.LYRIC_WIDTH_MIN or 0.9
    bound_hi = Exsurge.Drawing.LYRIC_WIDTH_MAX or 1.1
    width_bounds = render_opts.lyricWidthScaleBounds
    if width_bounds and width_bounds[1] and width_bounds[2] then
      bound_lo = math.min width_bounds[1], width_bounds[2]
      bound_hi = math.max width_bounds[1], width_bounds[2]
      bound_lo = math.max 0.01, bound_lo
      bound_hi = math.max bound_lo, bound_hi
    M.lyric_width_scale = math.max bound_lo, math.min bound_hi, requested_scale
    M.targetlines_achieved = false
    M.targetlines_passes = 0
  -- Dernière mise en page effective : géométrie de la lettrine dessinée et
  -- débordement à gauche. Avec targetlines ou une sonde, plusieurs mises en
  -- page ont lieu ; c'est la dernière qui est rapportée, comme l'état du
  -- dessin.
  if last_layout
    M.dropcap_geometry = last_layout.dropcap_geometry
    M.left_overflow = last_layout.left_overflow or 0
  svg, lines

-- Retouches finales du SVG : styles de texte en ligne, puis texte en
-- tracés quand une police non générique est demandée.
finish_svg = (svg, opts, render_opts, deps, font) ->
  svg = inline_text_styles svg, opts.font_family
  -- MuPDF ne sait dessiner que les polices génériques (Times, Helvetica,
  -- Courier) d'un SVG : quand une autre police est demandée, le texte est
  -- converti en tracés avec la même police que la mesure. En cas d'échec,
  -- le SVG reste tel quel (MuPDF retombe sur Times) plutôt que de perdre la
  -- partition entière.
  if render_opts.text_font and font.outline
    ok, outlined = pcall font.outline, svg
    if ok and type(outlined) == "string"
      svg = outlined
    else
      deps.log.warn "gabc: texte gravé sans la police demandée : " .. tostring outlined
  svg

-- Le moteur grave à la largeur utile de l'écran (hors marges), avec la mesure
-- FreeType de la police que MuPDF dessine (famille serif = Times/Nimbus
-- Roman). `render_opts.mode` sert de repli quand l'en-tête n'a pas de mode
-- (l'API render_png y passe chants.mode).
render = (source, w, render_opts) ->
  render_opts = {} unless render_opts
  -- Normalisation unique des fins de ligne à l'entrée : exsurge découpe
  -- l'en-tête sur "\n" et ne tolère pas le "\r" final d'une ligne CRLF, ce
  -- qui perdrait annotation, lignes NABC et mode. CRLF et CR isolé → LF.
  source = source\gsub "\r\n?", "\n"
  deps = env.get!
  -- Refus avant toute charge de police : un GABC sans note n'a pas à être gravé.
  unless has_note_group source
    return nil, nil, (deps.tr) "GABC invalide : aucune note dans le GABC"
  original_source = source
  orthography = render_opts.orthography_1962
  orthography = M.orthography_1962 if orthography == nil
  source = Gabc_ortho.apply source if orthography
  source, nabc_added = with_nabc_header source
  Exsurge = require "exsurge.init" unless Exsurge
  -- La police demandée (office cum cantu) est mesurée ET dessinée par le
  -- même fichier ; sans elle, la police que MuPDF dessine (Times/Nimbus).
  font = deps.load_font render_opts.text_font
  -- Tailles de référence en dp : KOReader les convertit avec
  -- Device.screen:scaleBySize (facteur lié à la taille de l'écran, ou au DPI
  -- s'il est forcé), pour que 100 % garde une taille physique comparable.
  -- Hors KOReader l'adaptateur pur fournit 12/18 et une échelle identité.
  staff_interval = M.base_staff
  text_size = M.base_text
  unless staff_interval
    staff_interval, text_size = deps.font_sizes!
    staff_interval = deps.scale staff_interval
    text_size = deps.scale text_size
  opts = base_opts font, staff_interval, text_size
  configure_opts opts, source, render_opts, deps, nabc_added
  svg, lines, err = render_score source, w, opts, render_opts, original_source
  return nil, nil, err if err
  svg = finish_svg svg, opts, render_opts, deps, font
  svg, lines, nil

M.render = render
M.with_nabc_header = with_nabc_header

-- Sonde en un appel : renvoie la série des nombres de systèmes atteignables
-- (voir targetlines_survey) et le nombre de passes, ou nil et l'erreur. Le
-- rendu de base reste dans M.svg/M.lines comme après un render ordinaire.
M.line_counts = (source, w, render_opts) ->
  render_opts = render_opts or {}
  opts = {}
  for name, value in pairs render_opts
    opts[name] = value
  opts.targetlines_survey = true
  svg, lines, err = render source, w, opts
  unless svg
    return nil, err
  M.targetlines_series, M.targetlines_passes

-- `render_opts` (facultatif) est transmis tel quel à `render` : les hôtes qui
-- paginent (gabc.koplugin) y passent leurs options de rendu (lettrine,
-- orthographe, police…) sans réécrire le GABC.
M.open = (path, w, h, reserve, margin_x, margin_y, render_opts) ->
  -- Le tampon courant reste valide jusqu'à ce que la nouvelle page soit
  -- rendue : une ouverture ratée ne doit pas laisser le visualiseur lire
  -- une blitbuffer libérée.
  M.path = path
  M.w = w
  M.h = h
  M.reserve = reserve or 0
  M.margin_x = margin_x or 0
  M.margin_y = margin_y or 0
  f = io.open path, "rb"
  unless f
    M.last_error = "impossible de lire " .. tostring path
    return nil, M.last_error
  source = f\read "*a"
  f\close!
  engrave_w = math.max 1, w - 2 * M.margin_x
  svg, lines, err = render source, engrave_w, render_opts
  unless svg
    M.last_error = readable_error err
    return nil, M.last_error
  M.svg = svg
  M.lines = lines or {}
  M.svg_w, M.svg_h = parse_size svg
  M.zoom = engrave_w / M.svg_w
  M.zoom = 0.01 if M.zoom <= 0
  M.page_w = math.max 1, math.ceil(M.svg_w * M.zoom)
  capacity = (h - M.reserve - 2 * M.margin_y) / M.zoom
  if #M.lines > 0
    M.bounds = line_page_bounds M.lines, M.svg_h, capacity
  else
    M.bounds = page_bounds svg, M.page_w, h - 2 * M.margin_y, M.reserve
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
    return nil, "page hors limites"
  y0, y1 = bounds[1], bounds[2]
  piece = svg_for_page M.svg, y0, y1
  Mupdf, DrawContext = load_mupdf!
  unless Mupdf
    M.last_error = tostring DrawContext or "MuPDF absent"
    return nil, M.last_error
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
    bb = p\draw_new dc, M.page_w, ph, 0, 0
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
  M.lines = {}
  true

M.version = -> "gabc viewer"

return M
