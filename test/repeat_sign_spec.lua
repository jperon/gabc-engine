local harnais = require("harnais")
local R = require("exsurge.regex")
local sign = R.compile([==[^i+[ij]\.$]==], "")
local kyrie
kyrie = function(three, two)
  return ("(c4) KY(h)ri(hg)e(h'jvIH'Gh.) *(,) (hvGF'De.) (,) e(eg/hd./egF'E)lé(f')i(d)son.(d.) <i>" .. tostring(three) .. "</i>(::) ") .. ("Chri(h)ste(hv.ghGF.//gghf/ghED.) (,) e(egF'E)lé(f')i(d)son.(d.) <i>" .. tostring(three) .. "</i>(::) ") .. ("Ký(dh)ri(hg)e(hjIG'//ih/jjh.) (,) e(hihgvFE)lé(g')i(h)son.(h.) <i>" .. tostring(two) .. "</i>(::) ") .. "Ký(dh)ri(hg)e(hjIG'//ih/jjh.) *(,) (dhhg/hjIG'//ih/jjh.) **(,) e(hihgvFE)lé(g')i(h)son.(h.) (::)"
end
local alleluia
alleluia = function(two)
  return ("(c4) AL(g)le(gh)lú(hg)ia.(g.) *(,) <i>" .. tostring(two) .. "</i>(gh//efED.f!gwh/hggf.) (;) (hvGFgvFEf_g/hg.) (::) ") .. "<sp>V/</sp>. Do(g)mi(h)nus(hg) re(g)gná(gh)vit,(g.) (;) de(g)có(gh)rem(h) in(g)du(gh)it.(g.) (::)"
end
local check
check = function(name, source, optimal)
  local breaks = 0
  for width = 220, 620, 10 do
    local ctxt = harnais.context(24)
    ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
    ctxt.rubric_italics = true
    ctxt.lineBreaking = optimal and "optimal" or "greedy"
    local score = harnais.layout(ctxt, source, width)
    for k, line in ipairs(score.lines) do
      local _continue_0 = false
      repeat
        if k == 1 then
          _continue_0 = true
          break
        end
        breaks = breaks + 1
        local first = score.notations[line.notationsStartIndex + 1]
        local _list_0 = {
          first.lyrics or { },
          line.startingClef.lyrics or { }
        }
        for _index_0 = 1, #_list_0 do
          local lyrics = _list_0[_index_0]
          for _index_1 = 1, #lyrics do
            local lyric = lyrics[_index_1]
            assert(not R.test(sign, lyric.text), tostring(name) .. ", largeur " .. tostring(width) .. ", ligne " .. tostring(k) .. " : « " .. tostring(lyric.text) .. " » en début de ligne")
          end
        end
        _continue_0 = true
      until true
      if not _continue_0 then
        break
      end
    end
  end
  return assert(breaks > 0, tostring(name) .. " : aucune coupure éprouvée")
end
local _list_0 = {
  false,
  true
}
for _index_0 = 1, #_list_0 do
  local optimal = _list_0[_index_0]
  check("Kyrie ij", kyrie("iij.", "ij."), optimal)
  check("Kyrie ii", kyrie("iii.", "ii."), optimal)
  check("Alleluia ij", alleluia("ij."), optimal)
  check("Alleluia ii", alleluia("ii."), optimal)
end
local kyrieIV = kyrie("iii.", "ii."):gsub("%*%(,%) %(hvGF", "(,) (hvGF")
local _list_1 = {
  false,
  true
}
for _index_0 = 1, #_list_1 do
  local optimal = _list_1[_index_0]
  local seen = 0
  for width = 260, 620, 5 do
    local ctxt = harnais.context(24)
    ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
    ctxt.rubric_italics = true
    ctxt.keepLyricsWithinStaffRight = true
    ctxt.justifyBetweenSyllables = true
    ctxt.lineBreaking = optimal and "optimal" or "greedy"
    local score = harnais.layout(ctxt, kyrieIV, width)
    for k, line in ipairs(score.lines) do
      local previous = nil
      for i = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine do
        local _continue_0 = false
        repeat
          local lyric = score.notations[i].lyrics and score.notations[i].lyrics[1]
          if not (lyric) then
            _continue_0 = true
            break
          end
          if previous and R.test(sign, lyric.text) then
            seen = seen + 1
            local gap = lyric:getLeft() - previous:getRight()
            local where = "largeur " .. tostring(width) .. ", ligne " .. tostring(k)
            assert(gap >= ctxt.staffInterval / 4, tostring(where) .. " : « " .. tostring(lyric.text) .. " » à " .. tostring(gap) .. " de « " .. tostring(previous.text) .. " »")
            assert(lyric:getRight() <= line.staffRight + 0.01, tostring(where) .. " : « " .. tostring(lyric.text) .. " » hors de la portée")
          end
          previous = lyric
          _continue_0 = true
        until true
        if not _continue_0 then
          break
        end
      end
    end
  end
  assert(seen > 0, "aucun signe de répétition éprouvé")
end
local ctxt = harnais.context(24)
ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
local score = harnais.layout(ctxt, kyrie("Ps.", "Ps."), 420)
local copied = 0
local _list_2 = score.lines
for _index_0 = 1, #_list_2 do
  local line = _list_2[_index_0]
  if #(line.startingClef.lyrics or { }) > 0 then
    copied = copied + 1
  end
end
assert(copied > 0, "le texte « Ps. » d'une double barre n'est plus recopié")
return print("OK repeat_sign_spec")
