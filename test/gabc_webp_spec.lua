package.path = "./?.lua;./?/init.lua;" .. package.path
local WebP = require("gabc_webp")
local read
read = function(path)
  local handle = assert(io.open(path, "rb"))
  local data = handle:read("*a")
  handle:close()
  return data
end
local packed
packed = function(r, g, b, a)
  return r * 16777216 + g * 65536 + b * 256 + a
end
local check_pixel
check_pixel = function(image, x, y, expected, label)
  local value = image.pixels[(y - 1) * image.width + x]
  return assert(value == expected, tostring(label) .. ": pixel (" .. tostring(x) .. "," .. tostring(y) .. ") = " .. tostring(value) .. ", attendu " .. tostring(expected))
end
local image = assert(WebP.decode(read("test/fixtures/P.webp")))
assert(image.width == 864 and image.height == 1152, "dimensions P.webp: " .. tostring(image.width) .. "x" .. tostring(image.height))
assert(#image.pixels == 864 * 1152, "nombre de pixels P.webp")
check_pixel(image, 432, 576, packed(20, 65, 114, 255), "P.webp")
check_pixel(image, 100, 200, packed(133, 112, 94, 255), "P.webp")
check_pixel(image, 1, 1, 0, "P.webp coin transparent")
local tiny = assert(WebP.decode(read("test/fixtures/tiny_lossless.webp")))
assert(tiny.width == 16 and tiny.height == 16)
check_pixel(tiny, 3, 3, packed(32, 32, 32, 128), "tiny semi-transparent")
check_pixel(tiny, 5, 2, packed(64, 16, 40, 255), "tiny opaque")
check_pixel(tiny, 16, 16, packed(240, 240, 240, 255), "tiny dernier pixel")
local flat = assert(WebP.decode(read("test/fixtures/flat_lossless.webp")))
assert(flat.width == 16 and flat.height == 16)
check_pixel(flat, 1, 1, packed(255, 0, 0, 255), "flat palette")
check_pixel(flat, 5, 5, packed(0, 0, 255, 128), "flat palette alpha")
local mask = WebP.mask(read("test/fixtures/tiny_lossless.webp"), 128)
assert(mask.width == 16 and mask.height == 16)
assert(mask.rows[3][3] == true, "alpha 128 doit être de l'encre au seuil 128")
assert(mask.rows[1][1] == false, "alpha 0 ne doit pas être de l'encre")
mask = WebP.mask(read("test/fixtures/flat_lossless.webp"), 128)
assert(mask.rows[1][1] == true, "rouge opaque = encre")
mask = WebP.mask(read("test/fixtures/opaque_lossless.webp"), 128)
assert(mask.rows[1][1] == true, "luminance du rouge = encre")
local lossy, err = WebP.decode(read("test/fixtures/tiny_lossy.webp"))
assert(lossy == nil, "VP8 avec perte décodé?")
assert(err:match("VP8") and err:match("PNG"), "erreur VP8: " .. tostring(err))
local avif
avif, err = WebP.decode(read("test/fixtures/tiny.avif"))
assert(avif == nil, "AVIF décodé?")
assert(err:match("AVIF") and err:match("PNG"), "erreur AVIF: " .. tostring(err))
return print("gabc_webp_spec: ok")
