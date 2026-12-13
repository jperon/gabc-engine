-- Astérisque de chœur : taille relative aux paroles, descente à la hauteur x
-- et anticollision avec la syllabe précédente (document SILE à grande taille).
Engine = require "gabc_engine"
require("gabc_env").set require "gabc_pure"

source = [[name: T;
%%
(c3) no(ji)vum :(ij..) *(:) qui(ig)a(hi) mi(i)ra(i)bí(i!jwk)li(i')a(h) fe(hhh)cit.(fe..)]]

-- Même extrait avec un espace explicite avant « vum » : le système a de quoi
-- se comprimer quand la barre « * » termine la ligne.
gapSource = [[name: T;
%%
(c3) no(ji) / / vum :(ij..) *(:) qui(ig)a(hi) mi(i)ra(i)bí(i!jwk)li(i')a(h) fe(hhh)cit.(fe..)]]

-- Encore plus d'espace : le recul doit traverser la notation « vum : » elle-même.
gapSource3 = [[name: T;
%%
(c3) no(ji) / / / vum :(ij..) *(:) qui(ig)a(hi) mi(i)ra(i)bí(i!jwk)li(i')a(h) fe(hhh)cit.(fe..)]]

-- Abscisse du groupe, abscisse du <text> qu'il porte, taille de police et
-- contenu des tspans, pour le premier groupe `groupClass` dont le texte
-- contient `needle`.
findText = (svg, groupClass, needle) ->
  pattern = '<g class="ChantNotationElement ' .. groupClass ..
    '" transform="translate%(([%d%.%-]+),0%)" ><text[^>]- x="([%d%.%-]+)"[^>]-font%-size="([%d%.]+)"[^>]->(.-)</text>'
  for gx, tx, size, body in svg\gmatch pattern
    if body\find needle, 1, true
      return tonumber(gx), tonumber(tx), tonumber(size), body
  nil

-- Taille effective du premier tspan, en tenant compte d'un font-size en px
-- (attribut ou style) ou en % (style).
effectiveSize = (size, body) ->
  px = body\match 'font%-size="([%d%.]+)"'
  return tonumber px if px
  pct = body\match "font%-size:%s*([%d%.]+)%%"
  return size * tonumber(pct) / 100 if pct
  px = body\match "font%-size:%s*([%d%.]+)px"
  if px then tonumber px else size

-- Boîtes des paroles d'un système, dans l'ordre du document : abscisse
-- absolue (groupe + texte) et largeur en police factice (0,5 em par unité).
lyricBoxes = (line) ->
  boxes = {}
  pattern = '<g class="ChantNotationElement [^"]*" transform="translate%(([%d%.%-]+),0%)" ><text[^>]- x="([%d%.%-]+)" y="([%d%.%-]+)"[^>]-font%-size="([%d%.]+)"[^>]->(.-)</text>'
  for gx, tx, ty, size, body in line\gmatch pattern
    text = body\gsub('<tspan[^>]->', '')\gsub('</tspan>', '')
    left = tonumber(gx) + tonumber(tx)
    boxes[#boxes + 1] = {
      :left
      right: left + #text * tonumber(size) / 2
      y: tonumber ty
    }
  boxes

-- Aucune paire de paroles consécutives d'un même système (même ligne de
-- paroles) ne se chevauche.
checkNoOverlap = (svg, label) ->
  pos = 1
  while true
    start = svg\find '<g class="chantLine"', pos, true
    break unless start
    nextStart = svg\find '<g class="chantLine"', start + 1, true
    chunk = svg\sub start, (nextStart or #svg + 1) - 1
    boxes = lyricBoxes chunk
    for j = 1, #boxes - 1
      a, b = boxes[j], boxes[j + 1]
      if a.y == b.y
        assert a.right <= b.left + 0.0001,
          "#{label} : paroles chevauchées (#{a.right} > #{b.left})"
    pos = nextStart or #svg + 1

-- 1. L'astérisque est nettement plus grand que les paroles (≥ 130 %) et
-- descendu (dy), à la taille par défaut comme à grande taille.
checkSize = (label, staff, text) ->
  Engine.set_base_sizes staff, text
  svg, _, err = Engine.render source, 1000
  assert svg, "rendu impossible : #{label} (#{err})"
  _, _, size, body = findText svg, "FullBar", ">*<"
  assert size, "astérisque introuvable : #{label}"
  effective = effectiveSize size, body
  assert effective >= 1.3 * size,
    "#{label} : astérisque #{effective} < 130 % des paroles #{size}"
  assert body\match('dy="[^"]+"'), "#{label} : astérisque sans descente dy"

checkSize "taille par défaut", nil, nil
checkSize "grande taille", 40.889, 61.333

-- 2. Anticollision : l'astérisque reste à droite de la syllabe précédente,
-- avec au moins l'espace minimal d'un mot, à taille par défaut et à grande
-- taille. Largeur 475 : la barre est gardée en fin de ligne et recentrée.
checkGap = (label, staff, text, gapSrc = gapSource, gapWidth = 475) ->
  Engine.set_base_sizes staff, text
  svg, _, err = Engine.render gapSrc, gapWidth
  assert svg, "rendu impossible : #{label} (#{err})"
  checkNoOverlap svg, label if staff
  vx, vtx, vsize = findText svg, "Podatus", "vum :"
  assert vx, "« vum : » introuvable : #{label}"
  bx, btx, bsize, body = findText svg, "FullBar", ">*<"
  assert bx, "astérisque introuvable : #{label}"
  vright = vx + vtx + 5 * vsize / 2
  astleft = bx + btx
  astright = astleft + effectiveSize(bsize, body) / 2
  margin = bsize / 2
  assert astleft >= vright + margin,
    "#{label} : astérisque à #{astleft}, « vum : » finit à #{vright} (marge #{margin})"
  assert astright <= gapWidth + 0.0001,
    "#{label} : astérisque déborde du système (#{astright} > #{gapWidth})"

checkGap "taille par défaut", nil, nil
checkGap "grande taille", 40.889, 61.333
checkGap "recul à travers une parole", 40.889, 61.333, gapSource3, 485

-- 3. Barre « * » en fin de système : elle reste avant le custos avec un peu
-- d'espace, l'astérisque est centré dessous, dans la portée, et ne chevauche
-- pas la parole précédente. Largeur étroite : la barre était poussée sur le
-- custos par le décalage de l'astérisque.
eolSource = [[name: T;
%%
(c3) no(g)a(h) *(:) (z) qui(i)a(j)]]

findCustos = (svg) ->
  for x in svg\gmatch '<g class="ChantNotationElement Custos" transform="translate%(([%d%.%-]+),0%)" >'
    return tonumber x
  nil

findBarWidth = (svg) ->
  for w in svg\gmatch '<g class="ChantNotationElement FullBar" .-width="([%d%.]+)"'
    return tonumber w
  0

checkEol = (label, staff, text, src, width, clearPrev = false, noOverlap = true) ->
  Engine.set_base_sizes staff, text
  svg, _, err = Engine.render src, width
  assert svg, "rendu impossible : #{label} (#{err})"
  checkNoOverlap svg, label if noOverlap
  bx, btx, bsize, body = findText svg, "FullBar", ">*<"
  assert bx, "astérisque introuvable : #{label}"
  custos = findCustos svg
  assert custos, "custos introuvable : #{label}"
  barWidth = findBarWidth svg
  space = bsize / 4
  assert bx + barWidth <= custos - space + 0.0001,
    "#{label} : barre finit à #{bx + barWidth}, custos à #{custos} (espace #{space})"
  astleft = bx + btx
  astright = astleft + effectiveSize(bsize, body) / 2
  assert astright <= width + 0.0001,
    "#{label} : astérisque déborde du système (#{astright} > #{width})"
  if clearPrev
    -- Le recul doit avoir traversé les notations à paroles pour dégager
    -- l'astérisque de la parole précédente.
    barPos = svg\find '<g class="ChantNotationElement FullBar"', 1, true
    boxes = lyricBoxes svg\sub(1, barPos - 1)
    prev = boxes[#boxes]
    assert prev, "parole précédente introuvable : #{label}"
    assert astleft >= prev.right + bsize / 2 - 0.05,
      "#{label} : astérisque à #{astleft}, parole précédente finit à #{prev.right}"

checkEol "fin de système, taille par défaut", nil, nil, eolSource, 105

-- 4. Le recul pour dégager l'astérisque doit pouvoir traverser une notation
-- à paroles (ici « b ») quand l'écart immédiat ne suffit pas.
eolRecoilSource = [[name: T;
%%
(c3) a(f) (,) b(g) c(h) *(:) (z) d(i)]]

checkEol "recul à travers une notation à paroles", nil, nil, eolRecoilSource, 142, true

-- 5. Ligne réelle « ... no-vum : * » : la place de l'astérisque à droite de
-- « : » doit être réservée, la barre restant avant le custos.
eolWideSource = [[name: T;
%%
(c3) Can(ehg)tá(hi)te(i) Dó(i)mi(i)no(i) cán(ik)ti(j)cum(j) no(ji)vum:(ij) *(:) qui(ig)a(hi) mi(i)ra(i)bí(i!jwk)li(i)a(h) fe(hhh)cit.(fe) (::)]]

checkEol "astérisque après une parole longue", nil, nil, eolWideSource, 400, true, false

-- 6. La descente de l'astérisque ne doit pas entraîner la syllabe qui le suit
-- dans le même élément de texte (« * et ») : « et » garde la ligne de base des
-- paroles, comme « sé ».
coupledSource = [[name: T;
%%
(c4) mi(jk)hi :(j.) (:) * et(jh~) sé(hj)mi(j)tas(j)]]

-- Ligne de base effective de chaque tspan d'un <text> de paroles : dy est
-- relatif et se cumule sur les tspans suivants, et un font-size en % ou px
-- change la valeur d'un em.
spanBaselines = (svg, needle) ->
  pattern = '<g class="ChantNotationElement [^"]*" transform="translate%(([%d%.%-]+),0%)" ><text[^>]- x="([%d%.%-]+)" y="([%d%.%-]+)"[^>]-font%-size="([%d%.]+)"[^>]->(.-)</text>'
  for gx, tx, ty, size, body in svg\gmatch pattern
    if body\find needle, 1, true
      base = tonumber ty
      shift = 0
      out = {}
      for attrs, txt in body\gmatch '<tspan([^>]*)>(.-)</tspan>'
        fs = tonumber size
        pct = attrs\match "font%-size:%s*([%d%.]+)%%"
        px = attrs\match "font%-size:%s*([%d%.]+)px"
        if pct then fs = fs * tonumber(pct) / 100
        elseif px then fs = tonumber px
        dy = attrs\match 'dy="([%d%.%-]+)em"'
        shift += tonumber(dy) * fs if dy
        out[#out + 1] = { text: txt, baseline: base + shift }
      return out
  nil

Engine.set_base_sizes nil, nil
svg, _, err = Engine.render coupledSource, 800
assert svg, "rendu impossible : astérisque et syllabe liés (#{err})"
etSpans = spanBaselines svg, "et"
seSpans = spanBaselines svg, "sé"
assert etSpans and seSpans, "« et » ou « sé » introuvable"
ast, et, se = nil, nil, nil
for s in *etSpans
  ast = s if s.text\find "*", 1, true
  et = s if s.text\find "et", 1, true
for s in *seSpans
  se = s if s.text\find "sé", 1, true
assert ast and et and se, "tspan « * », « et » ou « sé » introuvable"
assert ast.baseline > et.baseline + 0.0001, "l'astérisque n'est pas descendu"
assert math.abs(et.baseline - se.baseline) < 0.0001,
  "« et » (#{et.baseline}) n'est pas sur la ligne de base de « sé » (#{se.baseline})"

print "star_spec: ok"
