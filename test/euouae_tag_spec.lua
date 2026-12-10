local Exsurge = require("exsurge")
local render
render = function(source, width)
  if width == nil then
    width = 60
  end
  local started = os.clock()
  local svg = assert(Exsurge.render_svg(source, width))
  local elapsed = os.clock() - started
  assert(elapsed < 2, "rendu trop lent : " .. tostring(elapsed) .. " s")
  return svg
end
local lyrics
lyrics = function(svg)
  local out = { }
  for text in svg:gmatch('<tspan[^>]*>([^<]*)</tspan>') do
    out[#out + 1] = text
  end
  return table.concat(out, "")
end
local svg3 = render("(c4) a(g)\n<eu> </eu>\n")
assert((lyrics(svg3):find("a", 1, true)), "v-min3 : la syllabe a manque")
local Drawing = require("exsurge.drawing")
local Gabc = require("exsurge.gabc")
local ctxt = Drawing.ChantContext.new()
ctxt:setFont("Fake", 18, { }, {
  Regular = Exsurge.fakeFont
})
local _list_0 = Gabc.createMappingsFromSource(ctxt, "(c4) a(g)\n<eu> </eu> c(h)\n")
for _index_0 = 1, #_list_0 do
  local mapping = _list_0[_index_0]
  local _list_1 = (mapping.notations or { })
  for _index_1 = 1, #_list_1 do
    local notation = _list_1[_index_1]
    assert(not notation.euouae, "balise vide : une notation est encore marquée euouae")
  end
end
local svg1 = render("(c4) a(g) b(f)\n<eu> (::) E(h) u(h) </eu>\n")
local lyric1 = lyrics(svg1)
assert((lyric1:find("E", 1, true)), "v-min1 : E manque")
assert((lyric1:find("u", 1, true)), "v-min1 : u manque")
local svgf = render("(c4) a(g) b(f)\n<eu> (::) E(h) U(h) O(f) U(gh) A(g) E.(f) </eu>\n")
local lyricf = lyrics(svgf)
local count
count = function(s, letter)
  local n = 0
  for _ in s:gmatch(letter) do
    n = n + 1
  end
  return n
end
assert(count(lyricf, "E") >= 2 and count(lyricf, "U") >= 2 and count(lyricf, "O") >= 1 and count(lyricf, "A") >= 1, "EUOUAE incomplète : " .. tostring(lyricf))
return print("euouae_tag_spec: OK")
