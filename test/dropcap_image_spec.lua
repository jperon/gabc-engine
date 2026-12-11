package.path = "./?.lua;./?/init.lua;" .. package.path
local Exsurge = require("exsurge")
local Wrap = require("gabc_dropcap")
local body = table.concat((function()
  local _accum_0 = { }
  local _len_0 = 1
  for _ = 1, 20 do
    _accum_0[_len_0] = "Al(f)le(g)lu(h)ia(i) "
    _len_0 = _len_0 + 1
  end
  return _accum_0
end)())
local source = "name: Probe;\n%%\n(c4) " .. body .. " (::)"
local staff_lefts
staff_lefts = function(svg)
  local starts
  do
    local _accum_0 = { }
    local _len_0 = 1
    for i in svg:gmatch('()<g class="chantLine"') do
      _accum_0[_len_0] = i
      _len_0 = _len_0 + 1
    end
    starts = _accum_0
  end
  local out = { }
  for k = 1, #starts do
    local chunk = svg:sub(starts[k], (starts[k + 1] or #svg + 1) - 1)
    out[#out + 1] = tonumber(chunk:match('x1="([%d%.%-]+)"[^>]-class="staffLine"'))
  end
  return out
end
local image_box
image_box = function(svg)
  local tag = svg:match("<image[^>]->")
  assert(tag, "image absente du SVG")
  return {
    x = tonumber(tag:match('x="([%d%.%-]+)"')),
    width = tonumber(tag:match('width="([%d%.%-]+)"')),
    height = tonumber(tag:match('height="([%d%.%-]+)"')),
    href = tag:match('xlink:href="([^"]*)"')
  }
end
local mask
mask = function(width, height, ink)
  local rows = { }
  for y = 1, height do
    local row = { }
    for x = 1, width do
      row[x] = ink(x, y)
    end
    rows[y] = row
  end
  return {
    width = width,
    height = height,
    rows = rows
  }
end
local close
close = function(a, b, label)
  return assert(math.abs(a - b) < 0.01, tostring(label) .. ": " .. tostring(a) .. " au lieu de " .. tostring(b))
end
local check_wrap
check_wrap = function(label, svg, img, linesBeside, margin)
  if margin == nil then
    margin = 0
  end
  local box = image_box(svg)
  local xs = staff_lefts(svg)
  local scale = box.width / img.width
  local offsets = Wrap.wrap_offsets(img, img.height / linesBeside, margin / scale)
  assert(#xs >= linesBeside + 1, tostring(label) .. ": systèmes insuffisants")
  for i = 1, linesBeside do
    local expected
    if offsets[i] > 0 then
      expected = box.x + offsets[i] * scale
    else
      expected = 0
    end
    close(xs[i], expected, tostring(label) .. " ligne " .. tostring(i))
  end
  return assert(xs[linesBeside + 1] == 0, tostring(label) .. ": ligne " .. tostring(linesBeside + 1) .. " en retrait")
end
local triangle = mask(12, 12, function(x, y)
  return x <= y
end)
local triangle_image = {
  width = 12,
  height = 12,
  rows = triangle.rows,
  href = "data:image/png;base64,AAAA"
}
local svg = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 3,
  dropCapImage = triangle_image,
  dropCapImageMargin = 0
})
local box = image_box(svg)
assert(box.href == triangle_image.href, "href non transmis")
assert(box.height > 0 and box.width > 0, "boîte image vide")
check_wrap("triangle 3 lignes", svg, triangle_image, 3)
local xs = staff_lefts(svg)
assert(xs[1] < xs[2] and xs[2] < xs[3], "retraits non croissants: " .. tostring(xs[1]) .. "," .. tostring(xs[2]) .. "," .. tostring(xs[3]))
svg = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 1,
  dropCapImage = triangle_image,
  dropCapImageMargin = 0
})
box = image_box(svg)
xs = staff_lefts(svg)
assert(box.height > 0 and box.height < 200, "hauteur d'une ligne inattendue: " .. tostring(box.height))
assert(xs[1] > 0, "première ligne non en retrait")
assert(xs[2] == 0, "deuxième ligne en retrait pour une lettrine d'une ligne")
local rectangle = mask(8, 12, function()
  return true
end)
local rectangle_image = {
  width = 8,
  height = 12,
  rows = rectangle.rows,
  href = "rect.png"
}
svg = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 3,
  dropCapImage = rectangle_image,
  dropCapImageMargin = 0
})
check_wrap("rectangle 3 lignes", svg, rectangle_image, 3)
xs = staff_lefts(svg)
box = image_box(svg)
close(xs[1], box.x + box.width, "rectangle ligne 1")
svg = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 3,
  dropCapImage = triangle_image,
  dropCapImageHeight = 2,
  dropCapImageMargin = 0
})
xs = staff_lefts(svg)
assert(xs[1] > 0 and xs[2] > 0, "deux premières lignes non en retrait")
assert(xs[3] == 0, "ligne 3 encore en retrait (" .. tostring(xs[3]) .. ")")
svg = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 1,
  dropCapImage = triangle_image,
  dropCapImageHeight = 3,
  dropCapImageMargin = 0
})
xs = staff_lefts(svg)
assert(xs[1] > 0 and xs[2] > 0 and xs[3] > 0, "3 lignes attendues en retrait")
assert(xs[4] == 0, "ligne 4 en retrait")
local Engine = require("gabc_engine")
local Env = require("gabc_env")
local Pure = require("gabc_pure")
local adapter = { }
for k, v in pairs(Pure) do
  adapter[k] = v
end
adapter.load_image = function(path)
  if path == "lettrine.png" then
    return triangle_image
  end
end
Env.set(adapter)
svg = Engine.render("name: Probe;\ninitial-image: lettrine.png;\n%%\n(c4) " .. body .. " (::)", 400, {
  dropCapLines = 2,
  dropCapMargin = 0
})
assert((svg:match('class="dropCapImage"')), "lettrine image absente")
assert((svg:match('xlink:href="data:image/png;base64,AAAA"')), "href absent")
check_wrap("moteur 2 lignes", svg, triangle_image, 2)
Env.set(Pure)
svg = Engine.render("name: Probe;\ninitial-image: lettrine.png;\n%%\n(c4) " .. body .. " (::)", 400, {
  dropCapLines = 1
})
assert(not (svg:match('class="dropCapImage"')), "image sans décodeur")
assert((svg:match('class="dropCap"')), "lettrine texte de repli absente")
return print("dropcap_image_spec: ok")
