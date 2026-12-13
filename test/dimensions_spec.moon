-- Dimensions nommées : défauts identiques au rendu historique, effet des
-- options et erreurs lisibles pour un nom ou une unité inconnus.

init = require "exsurge.init"
D = require "exsurge.drawing"

source = "name: T;\n%%\n(c4) Ký(f)ri(g) san(g)ctus(gh) an(h)ge(hg)lus(gh) (::)\n"

render = (opts) -> select 1, init.render_svg source, 500, opts
auto_width = (opts) ->
  svg = select 1, init.render_svg source, 0, opts
  tonumber svg\match '<svg[^>]-width="([%d%.]+)"'

-- 1. Options vides : SVG identique au rendu sans option.
assert render! == render { dimensions: {} }

-- 2. staffsize doublé : l'écartement des lignes double.
line_spacings = (svg) ->
  ys = {}
  for y in svg\gmatch '<line[^>]-y1="([^"]+)"'
    table.insert ys, tonumber y
  gaps = {}
  for i = 2, #ys
    table.insert gaps, ys[i] - ys[i - 1]
  gaps
default_gaps = line_spacings render!
scaled_gaps = line_spacings render { dimensions: { staffsize: 2 } }
assert #default_gaps > 0 and #scaled_gaps == #default_gaps
for i = 1, #default_gaps
  assert math.abs(scaled_gaps[i] - 2 * default_gaps[i]) < 1e-9

-- 3. interwordspacenotes plus grand : la largeur augmente.
wider = auto_width { dimensions: { interwordspacenotes: 2 } }
assert wider > auto_width!

-- 4. Unités : les longueurs TeX sont converties en interlignes (même référence
-- que texlengths), « % » est un pourcentage.
ctxt = D.ChantContext.new!
ctxt\setDimensions { interglyphspace: "2.54cm" }
assert math.abs(ctxt.dimensions.interglyphspace - 17.689212773109244) < 1e-9
ctxt\setDimensions { staffsize: "200%" }
assert ctxt.dimensions.staffsize == 2

-- 5. Espaces de barres (bar@..., GregorioTeX) : noms acceptés et défauts
-- fidèles à gsp-default.tex (0.1823 cm et 0.29169 cm).
ctxt = D.ChantContext.new!
assert math.abs(ctxt.dimensions["bar@minima"] - 1.2696) < 0.001
assert math.abs(ctxt.dimensions["bar@finalfinalis"] - 2.0314) < 0.001
assert (auto_width { dimensions: { ["bar@finalfinalis"]: 4 } }) > auto_width!

-- 6. Erreurs lisibles pour un nom ou une unité inconnus.
ok, err = pcall -> ctxt\setDimensions { inconnue: 1 }
assert not ok and err\match "dimension inconnue" and err\match "inconnue"
ok, err = pcall -> ctxt\setDimensions { interglyphspace: "3zz" }
assert not ok and err\match "unité inconnue" and err\match "interglyphspace"

-- 7. Lettrine texte : dropcapscale est le multiple de la taille du texte
-- (défaut 4, rendu inchangé) ; l'annotation au-dessus de la lettrine suit sa
-- hauteur (y croît vers le bas : facteur 3 la place plus bas).
dropcap_font_size = (svg) -> tonumber svg\match '%.dropCap{[^}]-font%-size:([%d%.]+)px'
annotation_y = (svg) -> tonumber svg\match 'y="([%d%.%-]+)"[^>]-class="annotation"'
one_line_dropcap = (dimensions) ->
  render { useDropCap: true, dropCapLines: 1, annotation: "VIII", :dimensions }
default_dropcap = one_line_dropcap!
scaled_dropcap = one_line_dropcap { dropcapscale: 3 }
assert dropcap_font_size(default_dropcap) == 64
assert dropcap_font_size(scaled_dropcap) == 48
assert annotation_y(scaled_dropcap) > annotation_y(default_dropcap)
ctxt = D.ChantContext.new!
ctxt\setDimensions { dropcapscale: 3 }
assert ctxt.textStyles.dropCap.size == 48

-- 8. Non-régression : setGlyphScaling ne réécrit pas les tailles de texte
-- fixées après setFont (l'hôte règle le texte, p. ex. textscale de sile-gabc).
ctxt = D.ChantContext.new!
ctxt\setFont "Fake", 16
ctxt.textStyles.lyric.size = 7
ctxt\setGlyphScaling 1
assert ctxt.textStyles.lyric.size == 7
-- La lettrine garde de même une taille fixée par l'hôte.
ctxt.textStyles.dropCap.size = 99
ctxt\setDimensions { dropcapscale: 3 }
assert ctxt.textStyles.dropCap.size == 99

-- 9. Espace inter-syllabique : un interligne par défaut, calibré sur le
-- Graduale Romanum de 1961 (blanc minimal entre deux neumes de syllabes
-- différentes ≈ 0,85 interligne, médiane ≈ 1,07). Les lignes de portée sont
-- espacées de deux staffInterval : DefaultTrailingSpace = 2 * staffInterval.
ctxt = D.ChantContext.new!
assert ctxt.dimensions.intersyllablespacenotes == 2
assert D.DefaultTrailingSpace(ctxt) == 2 * ctxt.staffInterval

print "dimensions_spec: ok"
