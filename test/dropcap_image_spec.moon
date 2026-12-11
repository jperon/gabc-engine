-- Lettrine image : dessin SVG et habillage adaptatif par ligne. Le décodage
-- n'est pas testé ici (il appartient à l'hôte) : on injecte un masque
-- synthétique, comme le ferait gabc_env.load_image.
package.path = "./?.lua;./?/init.lua;" .. package.path

Exsurge = require "exsurge"
Wrap = require "gabc_dropcap"

body = table.concat ["Al(f)le(g)lu(h)ia(i) " for _ = 1, 20]
source = "name: Probe;\n%%\n(c4) " .. body .. " (::)"

staff_lefts = (svg) ->
  starts = [i for i in svg\gmatch '()<g class="chantLine"']
  out = {}
  for k = 1, #starts
    chunk = svg\sub starts[k], (starts[k + 1] or #svg + 1) - 1
    out[#out + 1] = tonumber chunk\match 'x1="([%d%.%-]+)"[^>]-class="staffLine"'
  out

image_box = (svg) ->
  tag = svg\match "<image[^>]->"
  assert tag, "image absente du SVG"
  {
    x: tonumber tag\match 'x="([%d%.%-]+)"'
    width: tonumber tag\match 'width="([%d%.%-]+)"'
    height: tonumber tag\match 'height="([%d%.%-]+)"'
    href: tag\match 'xlink:href="([^"]*)"'
  }

mask = (width, height, ink) ->
  rows = {}
  for y = 1, height
    row = {}
    for x = 1, width
      row[x] = ink x, y
    rows[y] = row
  { :width, :height, :rows }

close = (a, b, label) ->
  assert math.abs(a - b) < 0.01, "#{label}: #{a} au lieu de #{b}"

-- Le retrait attendu de la ligne i : bord gauche de l'image plus le bord droit
-- de l'encre de la bande, mis à l'échelle.
check_wrap = (label, svg, img, linesBeside, margin = 0) ->
  box = image_box svg
  xs = staff_lefts svg
  scale = box.width / img.width
  offsets = Wrap.wrap_offsets img, img.height / linesBeside, margin / scale
  assert #xs >= linesBeside + 1, "#{label}: systèmes insuffisants"
  for i = 1, linesBeside
    expected = if offsets[i] > 0 then box.x + offsets[i] * scale else 0
    close xs[i], expected, "#{label} ligne #{i}"
  assert xs[linesBeside + 1] == 0, "#{label}: ligne #{linesBeside + 1} en retrait"

triangle = mask 12, 12, (x, y) -> x <= y
triangle_image = { width: 12, height: 12, rows: triangle.rows, href: "data:image/png;base64,AAAA" }

-- Triangle sur 3 lignes : le retrait croît avec la bande.
svg = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 3, dropCapImage: triangle_image, dropCapImageMargin: 0 }
box = image_box svg
assert box.href == triangle_image.href, "href non transmis"
assert box.height > 0 and box.width > 0, "boîte image vide"
check_wrap "triangle 3 lignes", svg, triangle_image, 3
xs = staff_lefts svg
assert xs[1] < xs[2] and xs[2] < xs[3], "retraits non croissants: #{xs[1]},#{xs[2]},#{xs[3]}"

-- Une seule ligne : l'image se règle sur la hauteur de la ligne.
svg = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 1, dropCapImage: triangle_image, dropCapImageMargin: 0 }
box = image_box svg
xs = staff_lefts svg
assert box.height > 0 and box.height < 200, "hauteur d'une ligne inattendue: #{box.height}"
assert xs[1] > 0, "première ligne non en retrait"
assert xs[2] == 0, "deuxième ligne en retrait pour une lettrine d'une ligne"

-- Rectangle : toutes les bandes ont le même bord droit.
rectangle = mask 8, 12, -> true
rectangle_image = { width: 8, height: 12, rows: rectangle.rows, href: "rect.png" }
svg = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 3, dropCapImage: rectangle_image, dropCapImageMargin: 0 }
check_wrap "rectangle 3 lignes", svg, rectangle_image, 3
xs = staff_lefts svg
box = image_box svg
close xs[1], box.x + box.width, "rectangle ligne 1"

-- Une ligne qui dépasse le bas de l'image reprend la pleine largeur :
-- hauteur explicite de 2 lignes avec dropCapLines 3.
svg = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 3, dropCapImage: triangle_image,
    dropCapImageHeight: 2, dropCapImageMargin: 0 }
xs = staff_lefts svg
assert xs[1] > 0 and xs[2] > 0, "deux premières lignes non en retrait"
assert xs[3] == 0, "ligne 3 encore en retrait (#{xs[3]})"

-- Hauteur explicite plus grande que dropCapLines : plus de lignes en retrait.
svg = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 1, dropCapImage: triangle_image,
    dropCapImageHeight: 3, dropCapImageMargin: 0 }
xs = staff_lefts svg
assert xs[1] > 0 and xs[2] > 0 and xs[3] > 0, "3 lignes attendues en retrait"
assert xs[4] == 0, "ligne 4 en retrait"

-- Intégration gabc_engine : en-tête initial-image, décodage par l'hôte.
Engine = require "gabc_engine"
Env = require "gabc_env"
Pure = require "gabc_pure"
adapter = {}
for k, v in pairs Pure
  adapter[k] = v
adapter.load_image = (path) -> triangle_image if path == "lettrine.png"
Env.set adapter
svg = Engine.render "name: Probe;\ninitial-image: lettrine.png;\n%%\n(c4) " .. body .. " (::)",
  400, { dropCapLines: 2, dropCapMargin: 0 }
assert (svg\match 'class="dropCapImage"'), "lettrine image absente"
assert (svg\match 'xlink:href="data:image/png;base64,AAAA"'), "href absent"
check_wrap "moteur 2 lignes", svg, triangle_image, 2

-- Sans décodeur, on retombe sur la lettrine texte.
Env.set Pure
svg = Engine.render "name: Probe;\ninitial-image: lettrine.png;\n%%\n(c4) " .. body .. " (::)",
  400, { dropCapLines: 1 }
assert not (svg\match 'class="dropCapImage"'), "image sans décodeur"
assert (svg\match 'class="dropCap"'), "lettrine texte de repli absente"

print "dropcap_image_spec: ok"
