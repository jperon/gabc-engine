-- WebP sans perte : décodage VP8L (conteneur VP8X compris), masque de
-- lettrine et erreurs lisibles pour le WebP avec perte et l'AVIF.
-- Références de pixels produites au développement avec `dwebp -pam`
-- (libwebp) : les tests n'en dépendent pas à l'exécution.
package.path = "./?.lua;./?/init.lua;" .. package.path

WebP = require "gabc_webp"

read = (path) ->
  handle = assert io.open path, "rb"
  data = handle\read "*a"
  handle\close!
  data

packed = (r, g, b, a) -> r * 16777216 + g * 65536 + b * 256 + a

check_pixel = (image, x, y, expected, label) ->
  value = image.pixels[(y - 1) * image.width + x]
  assert value == expected,
    "#{label}: pixel (#{x},#{y}) = #{value}, attendu #{expected}"

-- P.webp : VP8X de 864x1152 contenant un VP8L avec alpha (1,1 Mo).
image = assert WebP.decode read "test/fixtures/P.webp"
assert image.width == 864 and image.height == 1152,
  "dimensions P.webp: #{image.width}x#{image.height}"
assert #image.pixels == 864 * 1152, "nombre de pixels P.webp"
check_pixel image, 432, 576, packed(20, 65, 114, 255), "P.webp"
check_pixel image, 100, 200, packed(133, 112, 94, 255), "P.webp"
check_pixel image, 1, 1, 0, "P.webp coin transparent"

-- tiny : prédicteur, transformation de couleur et cache de couleurs, alpha.
tiny = assert WebP.decode read "test/fixtures/tiny_lossless.webp"
assert tiny.width == 16 and tiny.height == 16
check_pixel tiny, 3, 3, packed(32, 32, 32, 128), "tiny semi-transparent"
check_pixel tiny, 5, 2, packed(64, 16, 40, 255), "tiny opaque"
check_pixel tiny, 16, 16, packed(240, 240, 240, 255), "tiny dernier pixel"

-- flat : transformation d'indexation de couleurs (palette).
flat = assert WebP.decode read "test/fixtures/flat_lossless.webp"
assert flat.width == 16 and flat.height == 16
check_pixel flat, 1, 1, packed(255, 0, 0, 255), "flat palette"
check_pixel flat, 5, 5, packed(0, 0, 255, 128), "flat palette alpha"

-- Masque : alpha si l'image en a, sinon 255 - luminance.
mask = WebP.mask read("test/fixtures/tiny_lossless.webp"), 128
assert mask.width == 16 and mask.height == 16
assert mask.rows[3][3] == true, "alpha 128 doit être de l'encre au seuil 128"
assert mask.rows[1][1] == false, "alpha 0 ne doit pas être de l'encre"
mask = WebP.mask read("test/fixtures/flat_lossless.webp"), 128
assert mask.rows[1][1] == true, "rouge opaque = encre"
mask = WebP.mask read("test/fixtures/opaque_lossless.webp"), 128
assert mask.rows[1][1] == true, "luminance du rouge = encre"

-- Erreurs lisibles : WebP avec perte et AVIF renvoient nil + conseil.
lossy, err = WebP.decode read "test/fixtures/tiny_lossy.webp"
assert lossy == nil, "VP8 avec perte décodé?"
assert err\match("VP8") and err\match("PNG"), "erreur VP8: #{err}"
avif, err = WebP.decode read "test/fixtures/tiny.avif"
assert avif == nil, "AVIF décodé?"
assert err\match("AVIF") and err\match("PNG"), "erreur AVIF: #{err}"

print "gabc_webp_spec: ok"
