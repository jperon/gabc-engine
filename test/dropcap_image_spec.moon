-- Lettrine image : dessin SVG et habillage adaptatif par ligne. Le décodage
-- n'est pas testé ici (il appartient à l'hôte) : on injecte un masque
-- synthétique, comme le ferait gabc_env.load_image.
package.path = "./?.lua;./?/init.lua;" .. package.path

Exsurge = require "exsurge"
Drawing = Exsurge.Drawing
DropCapImage = Drawing.DropCapImage

-- Dernière lettrine construite (et son contexte), pour lire sa géométrie et
-- ses retraits.
last_dropcap = nil
last_ctxt = nil
original_dropcap_init = DropCapImage.init
DropCapImage.init = (self, ctxt, text, source_index) ->
  original_dropcap_init self, ctxt, text, source_index
  last_dropcap = self
  last_ctxt = ctxt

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
    y: tonumber tag\match 'y="([%d%.%-]+)"'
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

-- Bord droit de l'encre de chaque bande, avec la découpe du moteur :
-- recouvrement de 10 % de bande, décalage vertical en lignes, dernière bande
-- prolongée jusqu'au bas de l'image.
expected_rightmosts = (img, lines, shift = 0) ->
  band = img.height / lines
  overlap = band * 0.1
  out = {}
  for band_index = 1, lines
    lower = (band_index - 1) * band - shift - overlap
    upper = band_index * band - shift + overlap
    y0 = math.max 1, math.floor(lower) + 1
    y1 = math.min img.height, math.ceil upper
    y1 = img.height if band_index == lines
    rightmost = 0
    for y = y0, y1
      row = img.rows[y]
      if row
        for x = img.width, 1, -1
          if row[x]
            rightmost = math.max rightmost, x
            break
    out[band_index] = rightmost
  out

-- Le retrait attendu de la ligne i : bord gauche de l'image plus le bord droit
-- de l'encre de la bande, mis à l'échelle, plus la marge.
check_wrap = (label, svg, img, linesBeside, margin = 0, yoffset = 0) ->
  box = image_box svg
  xs = staff_lefts svg
  scale = box.width / img.width
  offsets = expected_rightmosts img, linesBeside, yoffset / scale
  assert #xs >= linesBeside + 1, "#{label}: systèmes insuffisants"
  for i = 1, linesBeside
    expected = if offsets[i] > 0 then math.max(0, box.x + offsets[i] * scale + margin) else 0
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

-- Échelle et décalages : l'image est dessinée plus grande et décalée, la boîte
-- de mise en page (bounds, origin) ne bouge pas.
svg, _, extras = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 2, dropCapImage: triangle_image,
    dropCapImageMargin: 0, dropCapImageScale: 2,
    dropCapImageX: { value: 1, unit: "staff" },
    dropCapImageY: { value: 0.5, unit: "fraction" } }
dropcap = last_dropcap
geometry = extras.dropcap_geometry
assert geometry, "géométrie absente"
assert dropcap.drawScale == 2, "échelle non transmise"
assert dropcap.drawX.unit == "staff" and dropcap.drawY.unit == "fraction", "décalages non transmis"
close geometry.width, dropcap.bounds.width * 2, "largeur dessinée"
close geometry.height, dropcap.bounds.height * 2, "hauteur dessinée"
close geometry.x, dropcap.padding + dropcap.staffInterval, "décalage x"
close geometry.y,
  dropcap.bounds.y - dropcap.origin.y * 2 + dropcap.bounds.height, "décalage y"
box = image_box svg
close box.x, geometry.x, "x de l'image"
close box.y, geometry.y, "y de l'image"
close box.width, geometry.width, "largeur de l'image"
close box.height, geometry.height, "hauteur de l'image"
-- Le recouvrement des bandes suit le décalage vertical (0,5 de la hauteur
-- dessinée pour une unité « fraction »).
check_wrap "triangle 2 lignes échelle 2", svg, triangle_image, 2, 0, 0.5 * geometry.height

-- Décalage x exprimé en unités SVG et en fraction, y en unités SVG.
svg, _, extras = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 2, dropCapImage: triangle_image,
    dropCapImageMargin: 0, dropCapImageX: { value: 7, unit: "svg" },
    dropCapImageY: { value: 3, unit: "svg" } }
dropcap = last_dropcap
geometry = extras.dropcap_geometry
close geometry.x, dropcap.padding + 7, "x en unités SVG"
close geometry.y,
  dropcap.bounds.y - dropcap.origin.y + 3, "y en unités SVG"
svg, _, extras = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 2, dropCapImage: triangle_image,
    dropCapImageMargin: 0, dropCapImageX: { value: 0.5, unit: "fraction" } }
dropcap = last_dropcap
geometry = extras.dropcap_geometry
close geometry.x, dropcap.padding + 0.5 * dropcap.bounds.width, "x en fraction"

-- Débordement à gauche : x négatif dépasse le cadre et le retrait est borné à 0.
narrow_image = { width: 4, height: 12,
  rows: (mask 4, 12, (x, y) -> x <= 2).rows, href: "narrow.png" }
svg, _, extras = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 2, dropCapImage: narrow_image,
    dropCapImageMargin: 0, dropCapImageX: { value: -10, unit: "staff" } }
assert extras.left_overflow > 0, "débordement gauche non rapporté"
assert extras.dropcap_geometry.x < 0, "image non débordante"
close extras.left_overflow, -extras.dropcap_geometry.x, "débordement = -x"
assert staff_lefts(svg)[1] == 0, "retrait non borné au cadre (" .. tostring(staff_lefts(svg)[1]) .. ")"

-- Marge après l'encre, en unités SVG : elle s'ajoute au retrait.
svg = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 2, dropCapImage: rectangle_image,
    dropCapImageMargin: 1 }
with_margin = staff_lefts svg
staff_interval = last_dropcap.staffInterval
svg = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 2, dropCapImage: rectangle_image,
    dropCapImageMargin: 0 }
without_margin = staff_lefts svg
close with_margin[1], without_margin[1] + staff_interval, "marge non ajoutée"

-- Sans image, l'annotation seule garde son placement et aucune géométrie
-- n'est rapportée.
svg, _, extras = Exsurge.render_svg source, 400, { dropCapLines: 2, mode: "1" }
assert extras.dropcap_geometry == nil, "géométrie sans image"
assert extras.left_overflow >= 0, "débordement négatif"

-- Image sans lignes de masque : géométrie dessinée, retraits nuls.
norows_image = { width: 4, height: 6, rows: {}, href: "norows.png" }
svg, _, extras = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 2, dropCapImage: norows_image, dropCapImageMargin: 0 }
assert extras.dropcap_geometry, "géométrie d'une image sans lignes"
assert #last_dropcap.lineIndents == 2, "deux bandes attendues"
for indent in *last_dropcap.lineIndents
  assert indent == 0, "retrait d'une image sans lignes"

-- Image de hauteur nulle : aucun retrait.
zero_image = { width: 4, height: 0, rows: {}, href: "zero.png" }
svg, _, extras = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 2, dropCapImage: zero_image, dropCapImageMargin: 0 }
assert extras.dropcap_geometry, "géométrie d'une image de hauteur nulle"
assert #last_dropcap.lineIndents == 0, "retraits d'une image de hauteur nulle"

-- Gardes : une géométrie inchangée ne recalcule pas ; href ou largeur
-- manquants restent sans conséquence.
svg, _, extras = Exsurge.render_svg source, 400,
  { useDropCap: true, dropCapLines: 2, dropCapImage: triangle_image, dropCapImageMargin: 0 }
dropcap = last_dropcap
dropcap.indentsKey = nil
dropcap\updateIndents!
key = dropcap.indentsKey
indents = dropcap.lineIndents
dropcap\updateIndents!
assert key == dropcap.indentsKey, "recalcul inutile"
assert indents == dropcap.lineIndents, "retraits recalculés"
href = dropcap.image.href
dropcap.image.href = nil
assert dropcap\createSvgFragment(last_ctxt) == "", "fragment sans href"
dropcap.image.href = href
width = dropcap.image.width
dropcap.image.width = nil
dropcap.indentsKey = nil
dropcap\updateIndents!
assert #dropcap.image.rows[1] == 12, "largeur de repli"
assert dropcap.lineIndents[1], "retrait sans largeur explicite"
dropcap.image.width = width
dropcap.image = nil
dropcap.indentsKey = nil
dropcap\updateIndents!
assert #dropcap.lineIndents == 0, "retraits sans image"

-- Intégration gabc_engine : en-tête initial-image, décodage par l'hôte, et
-- résultat du dernier rendu exposé par le moteur.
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
assert Engine.dropcap_geometry, "géométrie non exposée"
assert Engine.left_overflow >= 0, "débordement non exposé"

-- Annotation en groupe (deux lignes d'en-tête) : chaque ligne reçoit le
-- décalage du groupe, et se centre sur l'image dessinée.
group_source = "name: Probe;\nannotation: Intr.;\nannotation: 5;\n%%\n(c4) " .. body .. " (::)"
svg = Engine.render group_source, 400,
  { dropCapLines: 2, dropCapImage: "lettrine.png", dropCapMargin: 0 }
geometry = Engine.dropcap_geometry
assert geometry, "géométrie de l'annotation en groupe"
xs, ys = {}, {}
for x, y in svg\gmatch '<text x="([^"]+)" y="([^"]+)" class="annotation"'
  xs[#xs + 1] = tonumber x
  ys[#ys + 1] = tonumber y
assert #xs == 2, "deux lignes d'annotation attendues"
centre = geometry.x + geometry.width / 2
close xs[1], centre, "annotation 1 centrée"
close xs[2], centre, "annotation 2 centrée"
assert ys[2] > ys[1], "lignes d'annotation empilées"

-- Un groupe d'annotation sans image garde son placement (décalage du groupe
-- appliqué au dessin, sans centrage sur une image).
svg = Engine.render group_source, 400, { dropCapLines: 2 }
xs = {}
for x in svg\gmatch '<text x="([^"]+)" y="[^"]+" class="annotation"'
  xs[#xs + 1] = tonumber x
assert #xs == 2, "deux lignes d'annotation attendues sans image"
assert xs[1] == xs[2], "lignes d'annotation désalignées"

-- Chaque rendu repart de zéro : un rendu sans image efface le résultat.
Engine.render "name: Probe;\n%%\n(c4) Al(f)le(g)lu(h)ia(i) (::)", 400, {}
assert Engine.dropcap_geometry == nil, "géométrie conservée entre deux rendus"
assert Engine.left_overflow == 0, "débordement conservé entre deux rendus"

-- Sans décodeur, on retombe sur la lettrine texte.
Env.set Pure
svg = Engine.render "name: Probe;\ninitial-image: lettrine.png;\n%%\n(c4) " .. body .. " (::)",
  400, { dropCapLines: 1 }
assert not (svg\match 'class="dropCapImage"'), "image sans décodeur"
assert (svg\match 'class="dropCap"'), "lettrine texte de repli absente"

print "dropcap_image_spec: ok"
