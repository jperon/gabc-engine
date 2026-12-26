package.path = "./?.lua;./?/init.lua;" .. package.path
local harnais = require("harnais")
local Engine = harnais.engine()
local render
render = function(header, opts)
  if opts == nil then
    opts = { }
  end
  local svg, err = Engine.render("name: P;\n" .. tostring(header) .. "%%\n(f3) De(h)us(h) (::)\n", 400, opts)
  assert(svg, "rendu impossible: " .. tostring(err))
  return svg
end
local svg = render("annotation: Ps.;\n")
local _, n = svg:gsub(">Ps%.<", "")
assert(n == 1, "annotation sans lettrine dessinée " .. tostring(n) .. " fois au lieu d'une")
assert(not render(""):find('class="Titles"><text', 1, true), "titre dessiné sans annotation")
return print("titles_elements_spec: ok")
