local Engine = require("gabc_engine")
require("gabc_env").set(require("gabc_pure"))
local source = [[name: T;
%%
(c3) A(g) <i>Ps.</i> Can(ehg)tá(hi)te(i) Dó(i)mi(i)no(i) cán(ik)ti(j)cum(j) no(ji)vum :(ij..) (::)
]]
local lyrics
lyrics = function(svg)
  local out = { }
  for body in svg:gmatch('<text[^>]-class="lyric"[^>]->(.-)</text>') do
    local content = table.concat((function()
      local _accum_0 = { }
      local _len_0 = 1
      for span in body:gmatch("<tspan[^>]->(.-)</tspan>") do
        _accum_0[_len_0] = span
        _len_0 = _len_0 + 1
      end
      return _accum_0
    end)())
    out[#out + 1] = {
      content = content,
      connector = body:match("<tspan[^>]->%-</tspan>") ~= nil
    }
  end
  return out
end
local has_connector
has_connector = function(svg, syllable)
  local _list_0 = lyrics(svg)
  for _index_0 = 1, #_list_0 do
    local lyric = _list_0[_index_0]
    if lyric.content:find(syllable, 1, true) then
      if lyric.connector then
        return true
      end
    end
  end
  return false
end
local render
render = function()
  local svg, lines, err = Engine.render(source, 1000)
  assert(svg, "rendu impossible : " .. tostring(err))
  return svg
end
Engine.set_base_sizes(40.889, 61.333)
local big = render()
local _list_0 = {
  "Can",
  "cán"
}
for _index_0 = 1, #_list_0 do
  local syllable = _list_0[_index_0]
  assert(has_connector(big, syllable), "tiret absent après « " .. tostring(syllable) .. " » à grande taille")
end
local _list_1 = {
  "tá",
  "Dó",
  "mi",
  "ti"
}
for _index_0 = 1, #_list_1 do
  local syllable = _list_1[_index_0]
  assert(not has_connector(big, syllable), "tiret dessiné sans place après « " .. tostring(syllable) .. " » à grande taille")
end
Engine.set_base_sizes(nil, nil)
local normal = render()
assert(has_connector(normal, "no"), "tiret absent après « no » à taille normale")
assert(not has_connector(normal, "Dó"), "tiret dessiné sans place après « Dó » à taille normale")
local check_ps_space
check_ps_space = function(svg, label)
  local text_x, size, can_x = svg:match('<text[^>]- x="([%d%.%-]+)"[^>]-font%-size="([%d%.]+)"[^>]-><tspan[^>]->Ps%.</tspan><tspan[^>]- x="([%d%.%-]+)"[^>]->Can</tspan>')
  assert(text_x, tostring(label) .. " : « Ps. Can » introuvable")
  assert(tonumber(can_x) >= tonumber(text_x) + 2 * tonumber(size) - 1e-6, tostring(label) .. " : « Can » sans espace de mot après « Ps. »")
  return assert(not (svg:match('<tspan[^>]-> Can</tspan>')), tostring(label) .. " : espace de mot en tête de tspan")
end
check_ps_space(big, "grande taille")
check_ps_space(normal, "taille normale")
return print("lyrics_spec: ok")
