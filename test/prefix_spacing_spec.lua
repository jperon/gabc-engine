require("gabc_env").set(require("gabc_pure"))
local E = require("exsurge.init")
local layout
layout = function(source, width)
  local ctxt = E.ChantContext.new()
  ctxt:setFont("Fake", 14.4, { }, {
    Regular = E.fakeFont
  })
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local findPrefix
findPrefix = function(score, needle)
  local _list_0 = score.lines
  for _index_0 = 1, #_list_0 do
    local line = _list_0[_index_0]
    local prevLyric = nil
    local structural = nil
    for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
      local _continue_0 = false
      repeat
        local n = score.notations[i + 1]
        if not (n) then
          _continue_0 = true
          break
        end
        if n.isClef or n.isDivider then
          structural = n
        end
        if n.lyrics then
          local _list_1 = n.lyrics
          for _index_1 = 1, #_list_1 do
            local lyric = _list_1[_index_1]
            if lyric.originalText then
              if lyric.text:find(needle, 1, true) then
                return {
                  lyric = lyric,
                  prevLyric = prevLyric,
                  structural = structural
                }
              end
              prevLyric = lyric
            end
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
local check
check = function(label, source, width)
  if width == nil then
    width = 1200
  end
  local ctxt, score = layout(source, width)
  local found = findPrefix(score, "V. Ut")
  assert(found and found.lyric, tostring(label) .. " : ℣ introuvable")
  local lyric = found.lyric
  if found.prevLyric then
    local floor = found.prevLyric:getRight() + ctxt.minLyricWordSpacing
    assert(lyric:getLeft() + 0.01 >= floor, string.format("%s : ℣ (%.3f) recouvre le texte précédent (fin %.3f + %.3f)", label, lyric:getLeft(), found.prevLyric:getRight(), ctxt.minLyricWordSpacing))
  end
  if found.structural then
    local margin = ctxt.intraNeumeSpacing / 2
    local floor = found.structural.bounds:right() + margin
    assert(lyric:getLeft() + 0.01 >= floor, string.format("%s : ℣ (%.3f) recouvre %s (fin %.3f + marge %.3f)", label, lyric:getLeft(), found.structural.className, found.structural.bounds:right(), margin))
  end
  return found
end
local fuitHomo = "(c4) ve(fhg___//jv.jjjhhff//hvGFgf)nit.(f.) (z0::c3) <sp>V/</sp>. Ut(d) te(d)sti(fe)mó(eh)ni(h)um.(h) (::)"
local found = check("Fuit homo", fuitHomo)
assert(found.prevLyric and found.structural, "Fuit homo : clé ou parole précédente introuvable pour la mesure")
assert(found.structural.isClef, "Fuit homo : le préfixe devrait suivre une clé")
found = check("barre + changement de clé", "(c4) ve(fhg)nit.(f.) (z0::c3) <sp>V/</sp>. Ut(d) te(d) (::)")
assert(found.structural and found.structural.isClef, "barre + clé : clé introuvable")
found = check("barre seule", "(c4) ve(fhg)nit.(f.) (::) <sp>V/</sp>. Ut(d) te(d) (::)")
assert(found.structural and found.structural.isDivider, "barre seule : barre introuvable")
return print("prefix_spacing_spec: ok")
