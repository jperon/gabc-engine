package.path = "./?.lua;./?/init.lua;" .. package.path
local harnais = require("harnais")
local Engine = harnais.engine()
local source = table.concat({
  "name: AnnotColor;",
  "mode: 8;",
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
local staff_strokes
staff_strokes = function(svg)
  local out = { }
  for stroke in svg:gmatch('stroke="([^"]*)"[^>]-class="staffLine"') do
    out[#out + 1] = stroke
  end
  return out
end
local annotation_style
annotation_style = function(svg)
  local element = svg:match('class="annotation".-</text>')
  assert(element, "annotation absente du SVG")
  local style = element:match('<tspan[^>]-style="([^"]*)"')
  assert(style, "tspan de l'annotation absent")
  return style
end
local default = render({ })
assert(#staff_strokes(default) > 0, "aucune ligne de portée")
local _list_0 = staff_strokes(default)
for _index_0 = 1, #_list_0 do
  local stroke = _list_0[_index_0]
  assert(stroke == "#000", "défaut : ligne de portée à " .. tostring(stroke))
end
assert(not (annotation_style(default):match("fill")), "défaut : annotation colorée")
local annotated = render({
  annotation_color = "#c00000"
})
local _list_1 = staff_strokes(annotated)
for _index_0 = 1, #_list_1 do
  local stroke = _list_1[_index_0]
  assert(stroke == "#000", "annotation_color : ligne de portée à " .. tostring(stroke))
end
assert((annotation_style(annotated):match("fill: #c00000")), "annotation_color : annotation non colorée")
local staffed = render({
  staff_line_color = "#c00000"
})
local _list_2 = staff_strokes(staffed)
for _index_0 = 1, #_list_2 do
  local stroke = _list_2[_index_0]
  assert(stroke == "#c00000", "staff_line_color : ligne à " .. tostring(stroke))
end
assert((annotation_style(staffed):match("fill: #c00000")), "staff_line_color : annotation non colorée")
local croix = table.concat({
  "name: Croix;",
  "%%",
  "(c4) vo(f)cá(g)tur(h) +() Chri(h)stus.(g) (,)+ Al(f)le(g)lú(h)ia.(g) (::)"
}, "\n")
local svg = Engine.render(croix .. "\n", 400, {
  staff_line_color = "#c00000"
})
local n = 0
for style, texte in svg:gmatch('<tspan[^>]-style="([^"]*)"[^>]*>([^<]*)</tspan>') do
  if texte:find("†", 1, true) then
    n = n + 1
    assert(style:match("fill: #c00000"), "croix non colorée : " .. tostring(style))
  end
end
assert(n == 2, "2 croix attendues, " .. tostring(n) .. " trouvées")
assert(not svg:find(">+<", 1, true), "« + » brut dans le texte")
return print("annotation_color_spec: ok")
