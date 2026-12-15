require("gabc_env").set(require("gabc_pure"))
local E = require("exsurge.init")
local layout
layout = function(source, width, dimensions)
  if width == nil then
    width = 1200
  end
  local ctxt = E.ChantContext.new()
  if dimensions then
    ctxt:setDimensions(dimensions)
  end
  ctxt:setFont("Fake", 14.4, { }, {
    Regular = E.fakeFont
  })
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local findSign
findSign = function(score, needle)
  local _list_0 = score.lines
  for _index_0 = 1, #_list_0 do
    local line = _list_0[_index_0]
    for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
      local _continue_0 = false
      repeat
        local n = score.notations[i + 1]
        if not (n and n:hasLyrics()) then
          _continue_0 = true
          break
        end
        for j, lyric in ipairs(n.lyrics) do
          if lyric.text and lyric.text:find(needle, 1, true) then
            local prev = nil
            local k = i - 1
            while k >= line.notationsStartIndex do
              local p = score.notations[k + 1]
              if p:hasLyrics() then
                prev = p.lyrics[j]
                break
              end
              k = k - 1
            end
            local structural = nil
            k = i - 1
            while k >= line.notationsStartIndex do
              local s = score.notations[k + 1]
              if s:hasLyrics() then
                break
              end
              if s.isDivider or s.isClef then
                structural = s
                break
              end
              k = k - 1
            end
            return {
              line = line,
              lyric = lyric,
              prev = prev,
              structural = structural
            }
          end
        end
        _continue_0 = true
      until true
      if not _continue_0 then
        break
      end
    end
  end
  return nil
end
local checkRetreat
checkRetreat = function(label, source, needle, dimensions)
  if needle == nil then
    needle = "V. Ut"
  end
  local ctxt, score = layout(source, 1200, dimensions)
  local found = findSign(score, needle)
  assert(found and found.lyric, tostring(label) .. " : signe introuvable")
  assert(found.prev, tostring(label) .. " : parole précédente introuvable")
  assert(found.structural, tostring(label) .. " : barre ou clé introuvable")
  local lyric = found.lyric
  local span = lyric.spans[1]
  assert(span and (span.text == "V." or span.text == "R." or span.text:sub(1, 2) == "℣." or span.text:sub(1, 2) == "℟."), tostring(label) .. " : premier span inattendu (" .. tostring(span and span.text) .. ")")
  local offset = span.xOffset or 0
  local retreat = -offset
  assert(retreat > 0.01, tostring(label) .. " : aucun recul (" .. tostring(retreat) .. ")")
  local width = lyric:measureSubstring(ctxt, 2, false, true)
  local rate = ctxt.dimensions.versesignretreat
  assert(retreat <= width * rate + 0.01, string.format("%s : recul %.3f > %.3f (largeur %.3f × %.2f)", label, retreat, width * rate, width, rate))
  local left = lyric.notation.bounds.x + lyric.bounds.x + offset
  local floor = found.prev:getRight() + ctxt.minLyricWordSpacing
  assert(left + 0.01 >= floor, string.format("%s : recul %.3f recouvre la parole précédente (%.3f < %.3f)", label, retreat, left, floor))
  assert(left + 0.01 >= found.line.staffLeft, string.format("%s : signe hors portée (%.3f < %.3f)", label, left, found.line.staffLeft))
  return {
    ctxt = ctxt,
    score = score,
    found = found,
    retreat = retreat,
    width = width,
    left = left
  }
end
local bar = checkRetreat("barre", "(c4) ve(fhg)nit.(f.) (::) <sp>V/</sp>. Ut(d) te(d) (::)")
assert(bar.found.structural.isDivider, "barre : élément structurel attendu = barre")
assert(bar.retreat <= bar.width * 0.75 + 0.01, "barre : défaut versesignretreat incorrect")
local clef = checkRetreat("barre + clé", "(c4) ve(fhg)nit.(f.) (z0::c3) <sp>V/</sp>. Ut(d) te(d) (::)")
assert(clef.found.structural.isClef, "barre + clé : clé attendue")
checkRetreat("répons", "(c4) ve(fhg)nit.(f.) (::) <sp>R/</sp>. Ut(d) te(d) (::)", "R. Ut")
local half = checkRetreat("demi-recul", "(c4) ve(fhg)nit.(f.) (::) <sp>V/</sp>. Ut(d) te(d) (::)", "V. Ut", {
  versesignretreat = 0.25
})
assert(half.retreat <= half.width * 0.25 + 0.01, "demi-recul : borne de la fraction")
local ctxt, score = layout("(c4) ve(fhg)nit.(f.) (::) <sp>V/</sp>. Ut(d) te(d) (::)", 1200, {
  versesignretreat = 0
})
local found = findSign(score, "V. Ut")
assert(found and found.lyric, "désactivé : signe introuvable")
assert((found.lyric.spans[1].xOffset or 0) == 0, "désactivé : recul inattendu")
ctxt, score = layout("(c4) <sp>V/</sp>. Ut(d) te(d) (::)", 1200)
found = findSign(score, "V. Ut")
assert(found and found.lyric, "début de ligne : signe introuvable")
assert(not found.prev, "début de ligne : parole précédente inattendue")
assert((found.lyric.spans[1].xOffset or 0) == 0, "début de ligne : recul inattendu")
ctxt, score = layout("(c4) ve(fhg)nit.(f.) <sp>V/</sp>. Ut(d) te(d) (::)", 1200)
found = findSign(score, "V. Ut")
assert(found and found.lyric, "sans structurel : signe introuvable")
assert(not found.structural, "sans structurel : structurel inattendu")
assert((found.lyric.spans[1].xOffset or 0) == 0, "sans structurel : recul inattendu")
return print("verse_sign_spec: ok")
