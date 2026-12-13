-- Paroles : tirets de syllabe et espaces de mot, à taille normale et à
-- grande taille (set_base_sizes du paquet SILE).
Engine = require "gabc_engine"
require("gabc_env").set require "gabc_pure"

source = [[name: T;
%%
(c3) A(g) <i>Ps.</i> Can(ehg)tá(hi)te(i) Dó(i)mi(i)no(i) cán(ik)ti(j)cum(j) no(ji)vum :(ij..) (::)
]]

-- Chaque <text> lyrique : son contenu (tspans concaténés) et la présence
-- d'un tiret de connecteur.
lyrics = (svg) ->
  out = {}
  for body in svg\gmatch '<text[^>]-class="lyric"[^>]->(.-)</text>'
    content = table.concat [span for span in body\gmatch "<tspan[^>]->(.-)</tspan>"]
    out[#out + 1] = { :content, connector: body\match("<tspan[^>]->%-</tspan>") != nil }
  out

has_connector = (svg, syllable) ->
  for lyric in *lyrics svg
    if lyric.content\find syllable, 1, true
      return true if lyric.connector
  false

render = ->
  svg, lines, err = Engine.render source, 1000
  assert svg, "rendu impossible : #{err}"
  svg

-- 1. Grande taille (cas réel : texte 46 pt) : le tiret, large comme le texte,
-- n'est dessiné que là où il tient entre deux syllabes (règle du GR) ; ailleurs
-- les syllabes du mot se lisent d'un bloc, sans tiret.
Engine.set_base_sizes 40.889, 61.333
big = render!
for syllable in *{ "Can", "cán" }
  assert has_connector(big, syllable), "tiret absent après « #{syllable} » à grande taille"
for syllable in *{ "tá", "Dó", "mi", "ti" }
  assert not has_connector(big, syllable), "tiret dessiné sans place après « #{syllable} » à grande taille"

-- 2. Taille normale : même règle, le tiret apparaît quand l'écart le permet.
Engine.set_base_sizes nil, nil
normal = render!
assert has_connector(normal, "no"), "tiret absent après « no » à taille normale"
assert not has_connector(normal, "Dó"), "tiret dessiné sans place après « Dó » à taille normale"

-- 3. « Ps. » en italique sans note : l'espace de mot qui le sépare de la
-- syllabe suivante est rendu par l'abscisse de « Can » (les rendeurs
-- suppriment un espace en tête de tspan).
check_ps_space = (svg, label) ->
  text_x, size, can_x = svg\match '<text[^>]- x="([%d%.%-]+)"[^>]-font%-size="([%d%.]+)"[^>]-><tspan[^>]->Ps%.</tspan><tspan[^>]- x="([%d%.%-]+)"[^>]->Can</tspan>'
  assert text_x, "#{label} : « Ps. Can » introuvable"
  assert tonumber(can_x) >= tonumber(text_x) + 2 * tonumber(size) - 1e-6,
    "#{label} : « Can » sans espace de mot après « Ps. »"
  assert not (svg\match '<tspan[^>]-> Can</tspan>'), "#{label} : espace de mot en tête de tspan"

check_ps_space big, "grande taille"
check_ps_space normal, "taille normale"

print "lyrics_spec: ok"
