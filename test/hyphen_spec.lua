local E = require("exsurge.init")
local source = "name: T;\n%%\n(c4) al(f)le(g)lu(h)ia(i)\n"
local layout
layout = function(spacing, threshold, src)
  if src == nil then
    src = source
  end
  local ctxt = E.ChantContext.new()
  ctxt:setFont("Fake", 14.4, { }, {
    Regular = E.fakeFont
  })
  ctxt:setDimensions({
    intersyllablespacenotes = spacing
  })
  if threshold ~= nil then
    ctxt.hyphenThreshold = threshold
  end
  local mappings = E.createMappingsFromSource(ctxt, src)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, 0)
  return ctxt, score
end
local lyrics
lyrics = function(score)
  local out = { }
  local _list_0 = score.lines
  for _index_0 = 1, #_list_0 do
    local line = _list_0[_index_0]
    for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
      local n = score.notations[i + 1]
      if n and n.lyrics then
        local _list_1 = n.lyrics
        for _index_1 = 1, #_list_1 do
          local l = _list_1[_index_1]
          if l.originalText then
            out[#out + 1] = l
          end
        end
      end
    end
  end
  return out
end
local ctxt, score = layout(5)
local ls = lyrics(score)
assert(#ls == 4, "syllabes attendues : 4")
for i = 2, #ls - 1 do
  assert(ls[i - 1].needsConnector, "tiret manquant à l'écart large (syllabe " .. tostring(i - 1) .. ")")
end
assert(not ls[#ls].needsConnector, "tiret après la dernière syllabe")
ctxt, score = layout(0.2)
ls = lyrics(score)
for i = 2, #ls do
  assert(not ls[i - 1].needsConnector, "tiret dessiné sans place (syllabe " .. tostring(i - 1) .. ")")
  assert(ls[i]:getLeft() + 0.01 >= ls[i - 1]:getRight(), "paroles chevauchées (syllabe " .. tostring(i) .. ")")
  assert(math.abs(ls[i]:getLeft() - ls[i - 1]:getRight()) < 0.01, "paroles pas rapprochées (syllabe " .. tostring(i) .. ")")
end
ctxt, score = layout(5, 100)
local _list_0 = lyrics(score)
for _index_0 = 1, #_list_0 do
  local l = _list_0[_index_0]
  assert(not l.needsConnector, "seuil élevé : tiret quand même")
end
ctxt, score = layout(5, 1)
assert(lyrics(score)[1].needsConnector, "seuil par défaut : tiret perdu")
local forced = "name: T;\n%%\n(c4) al-(f)le(g)\n"
ctxt, score = layout(0.2, nil, forced)
ls = lyrics(score)
assert(ls[1].forceConnector and ls[1].needsConnector, "tiret explicite perdu")
local spaceWidth
spaceWidth = function(ctxt)
  return E.Drawing.Lyric.new(ctxt, " ", E.Drawing.LyricType.SingleSyllable).bounds.width
end
local lyricNamed
lyricNamed = function(score, name)
  local found = nil
  local _list_1 = lyrics(score)
  for _index_0 = 1, #_list_1 do
    local l = _list_1[_index_0]
    if l.originalText == name then
      found = l
    end
  end
  assert(found, "syllabe « " .. tostring(name) .. " » introuvable")
  return found
end
local wordSources = {
  "name: T;\n%%\n(c4) di(f)co(g)(h) gau(i)de(j)te(k)\n",
  "name: T;\n%%\n(c4) di(f)co(g)(,) gau(i)de(j)te(k)\n"
}
for _index_0 = 1, #wordSources do
  local src = wordSources[_index_0]
  ctxt, score = layout(0.2, nil, src)
  local co = lyricNamed(score, "co")
  local gau = lyricNamed(score, "gau")
  assert(not co.needsConnector, "tiret entre deux mots")
  local gap = gau:getLeft() - co:getRight()
  assert(gap + 0.01 >= spaceWidth(ctxt), "mots soudés : écart " .. tostring(gap))
  assert(gau:getLeft() + 0.01 >= co:getRight(), "paroles chevauchées")
end
return print("hyphen_spec: ok")
