package.path = "./?.lua;./?/init.lua;" .. package.path
local Exsurge = require("exsurge")
local Drawing = Exsurge.Drawing
local DropCapImage = Drawing.DropCapImage
local last_dropcap = nil
local last_ctxt = nil
local original_dropcap_init = DropCapImage.init
DropCapImage.init = function(self, ctxt, text, source_index)
  original_dropcap_init(self, ctxt, text, source_index)
  last_dropcap = self
  last_ctxt = ctxt
end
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
    y = tonumber(tag:match('y="([%d%.%-]+)"')),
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
local expected_rightmosts
expected_rightmosts = function(img, lines, shift)
  if shift == nil then
    shift = 0
  end
  local band = img.height / lines
  local overlap = band * 0.1
  local out = { }
  for band_index = 1, lines do
    local lower = (band_index - 1) * band - shift - overlap
    local upper = band_index * band - shift + overlap
    local y0 = math.max(1, math.floor(lower) + 1)
    local y1 = math.min(img.height, math.ceil(upper))
    if band_index == lines then
      y1 = img.height
    end
    local rightmost = 0
    for y = y0, y1 do
      local row = img.rows[y]
      if row then
        for x = img.width, 1, -1 do
          if row[x] then
            rightmost = math.max(rightmost, x)
            break
          end
        end
      end
    end
    out[band_index] = rightmost
  end
  return out
end
local check_wrap
check_wrap = function(label, svg, img, linesBeside, margin, yoffset)
  if margin == nil then
    margin = 0
  end
  if yoffset == nil then
    yoffset = 0
  end
  local box = image_box(svg)
  local xs = staff_lefts(svg)
  local scale = box.width / img.width
  local offsets = expected_rightmosts(img, linesBeside, yoffset / scale)
  assert(#xs >= linesBeside + 1, tostring(label) .. ": systèmes insuffisants")
  for i = 1, linesBeside do
    local expected
    if offsets[i] > 0 then
      expected = math.max(0, box.x + offsets[i] * scale + margin)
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
local _, extras
svg, _, extras = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 2,
  dropCapImage = triangle_image,
  dropCapImageMargin = 0,
  dropCapImageScale = 2,
  dropCapImageX = {
    value = 1,
    unit = "staff"
  },
  dropCapImageY = {
    value = 0.5,
    unit = "fraction"
  }
})
local dropcap = last_dropcap
local geometry = extras.dropcap_geometry
assert(geometry, "géométrie absente")
assert(dropcap.drawScale == 2, "échelle non transmise")
assert(dropcap.drawX.unit == "staff" and dropcap.drawY.unit == "fraction", "décalages non transmis")
close(geometry.width, dropcap.bounds.width * 2, "largeur dessinée")
close(geometry.height, dropcap.bounds.height * 2, "hauteur dessinée")
close(geometry.x, dropcap.padding + dropcap.staffInterval, "décalage x")
close(geometry.y, dropcap.bounds.y - dropcap.origin.y * 2 + dropcap.bounds.height, "décalage y")
box = image_box(svg)
close(box.x, geometry.x, "x de l'image")
close(box.y, geometry.y, "y de l'image")
close(box.width, geometry.width, "largeur de l'image")
close(box.height, geometry.height, "hauteur de l'image")
check_wrap("triangle 2 lignes échelle 2", svg, triangle_image, 2, 0, 0.5 * geometry.height)
svg, _, extras = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 2,
  dropCapImage = triangle_image,
  dropCapImageMargin = 0,
  dropCapImageX = {
    value = 7,
    unit = "svg"
  },
  dropCapImageY = {
    value = 3,
    unit = "svg"
  }
})
dropcap = last_dropcap
geometry = extras.dropcap_geometry
close(geometry.x, dropcap.padding + 7, "x en unités SVG")
close(geometry.y, dropcap.bounds.y - dropcap.origin.y + 3, "y en unités SVG")
svg, _, extras = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 2,
  dropCapImage = triangle_image,
  dropCapImageMargin = 0,
  dropCapImageX = {
    value = 0.5,
    unit = "fraction"
  }
})
dropcap = last_dropcap
geometry = extras.dropcap_geometry
close(geometry.x, dropcap.padding + 0.5 * dropcap.bounds.width, "x en fraction")
local narrow_image = {
  width = 4,
  height = 12,
  rows = (mask(4, 12, function(x, y)
    return x <= 2
  end)).rows,
  href = "narrow.png"
}
svg, _, extras = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 2,
  dropCapImage = narrow_image,
  dropCapImageMargin = 0,
  dropCapImageX = {
    value = -10,
    unit = "staff"
  }
})
assert(extras.left_overflow > 0, "débordement gauche non rapporté")
assert(extras.dropcap_geometry.x < 0, "image non débordante")
close(extras.left_overflow, -extras.dropcap_geometry.x, "débordement = -x")
assert(staff_lefts(svg)[1] == 0, "retrait non borné au cadre (" .. tostring(staff_lefts(svg)[1]) .. ")")
svg = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 2,
  dropCapImage = rectangle_image,
  dropCapImageMargin = 1
})
local with_margin = staff_lefts(svg)
local staff_interval = last_dropcap.staffInterval
svg = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 2,
  dropCapImage = rectangle_image,
  dropCapImageMargin = 0
})
local without_margin = staff_lefts(svg)
close(with_margin[1], without_margin[1] + staff_interval, "marge non ajoutée")
svg, _, extras = Exsurge.render_svg(source, 400, {
  dropCapLines = 2,
  mode = "1"
})
assert(extras.dropcap_geometry == nil, "géométrie sans image")
assert(extras.left_overflow >= 0, "débordement négatif")
local norows_image = {
  width = 4,
  height = 6,
  rows = { },
  href = "norows.png"
}
svg, _, extras = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 2,
  dropCapImage = norows_image,
  dropCapImageMargin = 0
})
assert(extras.dropcap_geometry, "géométrie d'une image sans lignes")
assert(#last_dropcap.lineIndents == 2, "deux bandes attendues")
local _list_0 = last_dropcap.lineIndents
for _index_0 = 1, #_list_0 do
  local indent = _list_0[_index_0]
  assert(indent == 0, "retrait d'une image sans lignes")
end
local zero_image = {
  width = 4,
  height = 0,
  rows = { },
  href = "zero.png"
}
svg, _, extras = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 2,
  dropCapImage = zero_image,
  dropCapImageMargin = 0
})
assert(extras.dropcap_geometry, "géométrie d'une image de hauteur nulle")
assert(#last_dropcap.lineIndents == 0, "retraits d'une image de hauteur nulle")
svg, _, extras = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 2,
  dropCapImage = triangle_image,
  dropCapImageMargin = 0
})
dropcap = last_dropcap
dropcap.indentsKey = nil
dropcap:updateIndents()
local key = dropcap.indentsKey
local indents = dropcap.lineIndents
dropcap:updateIndents()
assert(key == dropcap.indentsKey, "recalcul inutile")
assert(indents == dropcap.lineIndents, "retraits recalculés")
local href = dropcap.image.href
dropcap.image.href = nil
assert(dropcap:createSvgFragment(last_ctxt) == "", "fragment sans href")
dropcap.image.href = href
local width = dropcap.image.width
dropcap.image.width = nil
dropcap.indentsKey = nil
dropcap:updateIndents()
assert(#dropcap.image.rows[1] == 12, "largeur de repli")
assert(dropcap.lineIndents[1], "retrait sans largeur explicite")
dropcap.image.width = width
dropcap.image = nil
dropcap.indentsKey = nil
dropcap:updateIndents()
assert(#dropcap.lineIndents == 0, "retraits sans image")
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
assert(Engine.dropcap_geometry, "géométrie non exposée")
assert(Engine.left_overflow >= 0, "débordement non exposé")
local group_source = "name: Probe;\nannotation: Intr.;\nannotation: 5;\n%%\n(c4) " .. body .. " (::)"
svg = Engine.render(group_source, 400, {
  dropCapLines = 2,
  dropCapImage = "lettrine.png",
  dropCapMargin = 0
})
geometry = Engine.dropcap_geometry
assert(geometry, "géométrie de l'annotation en groupe")
local ys
xs, ys = { }, { }
for x, y in svg:gmatch('<text x="([^"]+)" y="([^"]+)" class="annotation"') do
  xs[#xs + 1] = tonumber(x)
  ys[#ys + 1] = tonumber(y)
end
assert(#xs == 2, "deux lignes d'annotation attendues")
local centre = geometry.x + geometry.width / 2
close(xs[1], centre, "annotation 1 centrée")
close(xs[2], centre, "annotation 2 centrée")
assert(ys[2] > ys[1], "lignes d'annotation empilées")
svg = Engine.render(group_source, 400, {
  dropCapLines = 2
})
xs = { }
for x in svg:gmatch('<text x="([^"]+)" y="[^"]+" class="annotation"') do
  xs[#xs + 1] = tonumber(x)
end
assert(#xs == 2, "deux lignes d'annotation attendues sans image")
assert(xs[1] == xs[2], "lignes d'annotation désalignées")
Engine.render("name: Probe;\n%%\n(c4) Al(f)le(g)lu(h)ia(i) (::)", 400, { })
assert(Engine.dropcap_geometry == nil, "géométrie conservée entre deux rendus")
assert(Engine.left_overflow == 0, "débordement conservé entre deux rendus")
Env.set(Pure)
svg = Engine.render("name: Probe;\ninitial-image: lettrine.png;\n%%\n(c4) " .. body .. " (::)", 400, {
  dropCapLines = 1
})
assert(not (svg:match('class="dropCapImage"')), "image sans décodeur")
assert((svg:match('class="dropCap"')), "lettrine texte de repli absente")
return print("dropcap_image_spec: ok")
