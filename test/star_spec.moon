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
(c3) no(ji) / vum :(ij..) *(:) qui(ig)a(hi) mi(i)ra(i)bí(i!jwk)li(i')a(h) fe(hhh)cit.(fe..)]]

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
checkGap = (label, staff, text) ->
  Engine.set_base_sizes staff, text
  svg, _, err = Engine.render gapSource, 475
  assert svg, "rendu impossible : #{label} (#{err})"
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
  assert astright <= 475 + 0.0001,
    "#{label} : astérisque déborde du système (#{astright} > 475)"

checkGap "taille par défaut", nil, nil
checkGap "grande taille", 40.889, 61.333

print "star_spec: ok"
