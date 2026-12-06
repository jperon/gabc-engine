local Engine = require("gabc_engine")
local Exsurge = require("exsurge")
local f = assert(io.open("test/elision.gabc", "rb"))
local source = f:read("*a")
f:close()
local raw = Exsurge.render_svg(source, 400, {
  useDropCap = true,
  dropCapLines = 1
})
local styled = Engine.inline_text_styles(raw, "serif")
local drop_caps = select(2, styled:gsub('class="dropCap"', ""))
assert(drop_caps == 1, "attendu une lettrine, obtenu " .. tostring(drop_caps))
local drop_size = tonumber(styled:match('<text[^>]*class="dropCap"[^>]*font%-size="([%d%.]+)"'))
assert(drop_size and drop_size > 40, "taille de lettrine inattendue: " .. tostring(drop_size))
local lyric_size = tonumber(styled:match('<text[^>]*class="lyric"[^>]*font%-size="([%d%.]+)"'))
assert(lyric_size and lyric_size > 10, "taille du lyrique absente: " .. tostring(lyric_size))
local elisions = { }
for attrs, text in styled:gmatch('<tspan([^>]*)>([^<]*)</tspan>') do
  if attrs:match("font%-style:%s*italic") then
    elisions[#elisions + 1] = attrs
  end
end
assert(#elisions == 1, "attendu une élision, obtenu " .. tostring(#elisions))
local elision = elisions[1]
assert((elision:match("font%-style:%s*italic")), "élision non italique")
assert((not elision:match("%%")), "pourcentage de taille laissé à MuPDF")
local elision_size = tonumber(elision:match("font%-size:%s*([%d%.]+)px"))
assert(elision_size, "taille d'élision non absolue: " .. tostring(elision))
assert(math.abs(elision_size - lyric_size * 0.9) < 0.01, "élision " .. tostring(elision_size) .. " au lieu de 90 % du lyrique " .. tostring(lyric_size))
assert(elision_size < drop_size / 2, "élision à la taille de la lettrine")
local positions
positions = function(svg)
  return table.concat((function()
    local _accum_0 = { }
    local _len_0 = 1
    for v in svg:gmatch('%s[xy]="([^"]*)"') do
      _accum_0[_len_0] = v
      _len_0 = _len_0 + 1
    end
    return _accum_0
  end)(), ",")
end
assert(positions(styled) == positions(raw), "positions x/y modifiées")
assert(select(2, styled:gsub("<text", "")) == select(2, raw:gsub("<text", "")), "nombre de textes modifié")
assert(select(2, styled:gsub("<tspan", "")) == select(2, raw:gsub("<tspan", "")), "nombre de spans modifié")
return print("elision_spec: ok")
