package.path = "./?.lua;./?/init.lua;" .. package.path
local Engine = require("gabc_engine")
require("gabc_env").set(require("gabc_pure"))
local source = table.concat({
  "name: Probe;",
  "annotation: Comm.;",
  "%%",
  "(c4) Al(f)le(g)lu(h)ia(i) (::)"
}, "\n")
source = source .. "\n"
local render
render = function(opts)
  local svg, err = Engine.render(source, 400, opts)
  assert(svg, "rendu impossible: " .. tostring(err))
  return svg
end
local annotation_x
annotation_x = function(svg)
  local x = svg:match('<text x="([%d%.%-]+)"[^>]-class="annotation"')
  assert(x, "annotation absente du SVG")
  return tonumber(x)
end
local staff_left
staff_left = function(svg)
  local x = svg:match('x1="([%d%.%-]+)"[^>]-class="staffLine"')
  assert(x, "ligne de portée absente du SVG")
  return tonumber(x)
end
local annotation_width
annotation_width = function(svg)
  local size = tonumber(svg:match('<text[^>]-class="annotation"[^>]-font%-size="([%d%.]+)"'))
  local text = svg:match('<text[^>]-class="annotation"[^>]*>(.-)</text>')
  assert(size and text, "annotation absente du SVG")
  text = text:gsub("<[^>]->", "")
  assert((text:match("^[%z\1-\127]*$")), "texte non ASCII : largeur UTF-16 à ajuster")
  return 0.5 * size * #text
end
local svg = render({
  dimensions = {
    dropcapscale = 2,
    annotationpadding = 0
  }
})
local x = annotation_x(svg)
local width = annotation_width(svg)
local left = staff_left(svg)
assert(width > 0, "annotation vide")
local reserve = 0.04
assert(x - width / 2 >= reserve * width, "annotation collée au bord gauche : x=" .. tostring(x) .. ", largeur=" .. tostring(width) .. ", portée=" .. tostring(left))
assert(x + width / 2 <= left - reserve * width, "annotation collée à la portée : x=" .. tostring(x) .. ", largeur=" .. tostring(width) .. ", portée=" .. tostring(left))
return print("annotation_margin_spec: ok")
