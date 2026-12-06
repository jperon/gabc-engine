-- Élision <e> d'un GABC réel (« Jesu Redemptor omnium », Vêpres de Noël).
-- exsurge la rend en italique à 90 % du lyrique, dans un style inline. MuPDF
-- lit « font-size: 90% » comme 90 unités absolues : la voyelle prenait la
-- taille de la lettrine et chevauchait le texte. inline_text_styles doit
-- convertir ce pourcentage en taille absolue sans toucher à la mise en page
-- ni dupliquer la lettrine.

Engine = require "gabc_engine"
Exsurge = require "exsurge"

f = assert io.open "test/elision.gabc", "rb"
source = f\read "*a"
f\close!

raw = Exsurge.render_svg source, 400, { useDropCap: true, dropCapLines: 1 }
styled = Engine.inline_text_styles raw, "serif"

-- La lettrine reste unique et garde sa propre taille.
drop_caps = select 2, styled\gsub 'class="dropCap"', ""
assert drop_caps == 1, "attendu une lettrine, obtenu #{drop_caps}"
drop_size = tonumber styled\match '<text[^>]*class="dropCap"[^>]*font%-size="([%d%.]+)"'
assert drop_size and drop_size > 40, "taille de lettrine inattendue: #{drop_size}"

-- Le lyrique est mesuré à sa taille, comme avant le correctif.
lyric_size = tonumber styled\match '<text[^>]*class="lyric"[^>]*font%-size="([%d%.]+)"'
assert lyric_size and lyric_size > 10, "taille du lyrique absente: #{lyric_size}"

-- Une seule balise d'élision, italique, sans pourcentage laissé à MuPDF.
elisions = {}
for attrs, text in styled\gmatch '<tspan([^>]*)>([^<]*)</tspan>'
  elisions[#elisions + 1] = attrs if attrs\match "font%-style:%s*italic"
assert #elisions == 1, "attendu une élision, obtenu #{#elisions}"
elision = elisions[1]
assert (elision\match "font%-style:%s*italic"), "élision non italique"
assert (not elision\match "%%"), "pourcentage de taille laissé à MuPDF"
elision_size = tonumber elision\match "font%-size:%s*([%d%.]+)px"
assert elision_size, "taille d'élision non absolue: #{elision}"
-- Même échelle que les paroles (exsurge : 90 % du lyrique), pas la lettrine.
assert math.abs(elision_size - lyric_size * 0.9) < 0.01,
  "élision #{elision_size} au lieu de 90 % du lyrique #{lyric_size}"
assert elision_size < drop_size / 2, "élision à la taille de la lettrine"

-- L'alignement ne bouge pas : mêmes x/y, mêmes nombres de textes et de spans.
positions = (svg) -> table.concat [v for v in svg\gmatch '%s[xy]="([^"]*)"'], ","
assert positions(styled) == positions(raw), "positions x/y modifiées"
assert select(2, styled\gsub "<text", "") == select(2, raw\gsub "<text", ""),
  "nombre de textes modifié"
assert select(2, styled\gsub "<tspan", "") == select(2, raw\gsub "<tspan", ""),
  "nombre de spans modifié"

print "elision_spec: ok"
