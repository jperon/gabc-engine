package.path = "./?.lua;./?/init.lua;" .. package.path
local Engine = require("gabc_engine")
require("gabc_env").set(require("gabc_pure"))
local source = table.concat({
  "name: RubricEngine;",
  "%%",
  "(c4) <i>Ps.</i> Con(g)fi(hj)te(h) (::)"
}, "\n")
source = source .. "\n"
local render
render = function(opts)
  local svg, err = Engine.render(source, 400, opts)
  assert(svg, "rendu impossible: " .. tostring(err))
  return svg
end
local ps_style
ps_style = function(svg)
  for attrs, text in svg:gmatch('<tspan([^>]*)>([^<]*)</tspan>') do
    if text == "s." then
      local style = attrs:match('style="([^"]*)"')
      assert(style, "style absent du tspan « s. »")
      return style
    end
  end
  return error("Ps. absent du SVG")
end
local rubricColor = "#d00"
local default = render({ })
assert((ps_style(default):match("fill:%s*" .. rubricColor)), "défaut : Ps. doit être rouge")
local plain = render({
  rubric_italics = false
})
assert(not (ps_style(plain):match("fill")), "rubric_italics: false doit laisser Ps. noir")
local coloured = render({
  rubric_italics = true
})
assert((ps_style(coloured):match("fill:%s*" .. rubricColor)), "rubric_italics: true doit colorer Ps.")
return print("rubric_italics_engine_spec: ok")
