local E = require("exsurge.init")
local D = require("exsurge.drawing")
local SOURCE = "name: T;\n%%\n(c4) Ky(f)ri(g)e(h) (:) le(j)i(j)son(k) (:) Chri(l)ste(m) (:) e(n)le(o)i(p)son.(q) (::)\n"
local NEUMES = "name: W;\n%%\n(c4) Ky(fg)ri(hg)e(gh) (:) le(ff) ho(ghg) (::)\n"
local layout
layout = function(source, width, opts)
  if opts == nil then
    opts = { }
  end
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = E.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  ctxt.greedyStretchLimit = false
  for key, value in pairs(opts) do
    ctxt[key] = value
  end
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local lyrics
lyrics = function(score, line)
  local out = { }
  for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
    local _continue_0 = false
    repeat
      local notation = score.notations[i + 1]
      if not (notation and notation.lyrics and notation.lyrics[1] and notation.lyrics[1].originalText) then
        _continue_0 = true
        break
      end
      out[#out + 1] = notation.lyrics[1]
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  return out
end
local gaps
gaps = function(score, line)
  local ls = lyrics(score, line)
  local out = {
    0
  }
  for i = 2, #ls do
    out[#out + 1] = ls[i]:getLeft() - ls[i - 1]:getRight()
  end
  return out
end
local breaks
breaks = function(score)
  local out = { }
  local _list_0 = score.lines
  for _index_0 = 1, #_list_0 do
    local line = _list_0[_index_0]
    local index = line.notationsStartIndex + line.numNotationsOnLine
    local notation = score.notations[index]
    out[#out + 1] = (notation and notation.className or "-") .. "@" .. index
  end
  return table.concat(out, ",")
end
local neumeWidths
neumeWidths = function(score)
  local out = { }
  local _list_0 = score.notations
  for _index_0 = 1, #_list_0 do
    local notation = _list_0[_index_0]
    if notation.isNeume then
      out[#out + 1] = notation.bounds.width
    end
  end
  return out
end
local ctxt, off = layout(SOURCE, 240)
local cap = ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals
assert(math.abs(cap - 6) < 1e-9, "plafond attendu 6 pt (12 × 0,5), obtenu " .. tostring(cap))
assert(#off.lines == 3)
assert(breaks(off) == "FullBar@4,FullBar@8,DoubleBar@14", "coupures de référence : " .. tostring(breaks(off)))
local expected = {
  {
    0,
    14.4,
    21.6
  },
  {
    0,
    21.6,
    14.4
  }
}
local _list_0 = {
  1,
  2
}
for _index_0 = 1, #_list_0 do
  local lineIndex = _list_0[_index_0]
  local line = off.lines[lineIndex]
  assert((line.numIntraWordPoints or 0) == 0, "point intra-mot avec l'option désactivée")
  assert(math.abs(line:getWhitespaceOnRight(ctxt) + 39.235008607265) < 1e-5, "blanc résiduel déplacé (ligne " .. tostring(lineIndex) .. ")")
  local actual = gaps(off, line)
  assert(#actual == #expected[lineIndex])
  for i = 2, #actual do
    assert(math.abs(actual[i] - expected[lineIndex][i]) < 1e-6, "écart " .. tostring(i) .. " de la ligne " .. tostring(lineIndex) .. " : " .. tostring(actual[i]) .. " au lieu de " .. tostring(expected[lineIndex][i]))
  end
end
local _, on = layout(SOURCE, 240, {
  justifyBetweenSyllables = true
})
assert(#on.lines == #off.lines, "systèmes : " .. tostring(#off.lines) .. " sans option, " .. tostring(#on.lines) .. " avec")
assert(breaks(on) == breaks(off), "coupures modifiées : " .. tostring(breaks(on)) .. " au lieu de " .. tostring(breaks(off)))
local _list_1 = {
  1,
  2
}
for _index_0 = 1, #_list_1 do
  local lineIndex = _list_1[_index_0]
  local offLine, onLine = off.lines[lineIndex], on.lines[lineIndex]
  assert(onLine.numIntraWordPoints == 2, "points intra-mot : " .. tostring(onLine.numIntraWordPoints) .. " (ligne " .. tostring(lineIndex) .. ")")
  assert(#onLine.toJustify == 3, "points : " .. tostring(#onLine.toJustify) .. " (ligne " .. tostring(lineIndex) .. ")")
  local offGaps, onGaps = gaps(off, offLine), gaps(on, onLine)
  assert(#offGaps == #onGaps)
  local firstDelta = nil
  for i = 2, #offGaps do
    local delta = onGaps[i] - offGaps[i]
    assert(delta > cap + 1e-9, "écart " .. tostring(i) .. " de la ligne " .. tostring(lineIndex) .. " non étiré au-delà de l'ancien plafond : " .. tostring(delta))
    assert(delta < 20, "écart " .. tostring(i) .. " de la ligne " .. tostring(lineIndex) .. " concentré : " .. tostring(delta))
    if firstDelta == nil then
      firstDelta = delta
    end
    assert(math.abs(delta - firstDelta) < 1e-6, "écart " .. tostring(i) .. " de la ligne " .. tostring(lineIndex) .. " non égalisé : " .. tostring(delta) .. " au lieu de " .. tostring(firstDelta))
  end
  assert(onLine:getWhitespaceOnRight(ctxt) <= offLine:getWhitespaceOnRight(ctxt) + 1e-9, "le blanc résiduel a augmenté (ligne " .. tostring(lineIndex) .. ")")
end
local line = off.lines[1]
local points = line.toJustify
assert(#points == 1, "référence : un seul point attendu, " .. tostring(#points))
local riPoint = off.notations[2]
local ePoint = off.notations[3]
local barPoint = off.notations[4]
local increments = line:distributeJustifySpace(ctxt, {
  riPoint,
  ePoint,
  barPoint
}, 39.146)
for i = 1, 3 do
  assert(math.abs(increments[i] - 39.146 / 3) < 1e-9, "point " .. tostring(i) .. " : " .. tostring(increments[i]) .. " pt au lieu de 39.146 / 3")
end
local stricter = D.ChantContext.new()
stricter:setFont("Fake", 16, { }, {
  Regular = E.fakeFont
})
stricter:setGlyphScaling(12 / stricter.glyphPunctumWidth)
stricter.hyphenThreshold = 3
assert(math.abs(line:justifyMinimum(stricter, riPoint) - 7.2) < 1e-6, "minimum de « ri » : " .. tostring(line:justifyMinimum(stricter, riPoint)) .. " pt")
assert(line:justifyMinimum(stricter, ePoint) == 0, "minimum de « e » non nul")
increments = line:distributeJustifySpace(stricter, {
  riPoint,
  ePoint,
  barPoint
}, 39.146)
for i = 1, 3 do
  assert(math.abs(increments[i] - 39.146 / 3) < 1e-9, "point " .. tostring(i) .. " : " .. tostring(increments[i]) .. " pt au lieu de 39.146 / 3")
end
increments = line:distributeJustifySpace(stricter, {
  riPoint,
  ePoint,
  barPoint
}, 14.4)
assert(math.abs(increments[1] - 7.2) < 1e-9, "minimum de « ri » non respecté : " .. tostring(increments[1]))
for i = 2, 3 do
  assert(math.abs(increments[i] - 3.6) < 1e-9, "point " .. tostring(i) .. " : " .. tostring(increments[i]) .. " pt au lieu de 3,6")
end
increments = line:distributeJustifySpace(stricter, {
  riPoint,
  ePoint,
  barPoint
}, 6)
assert(increments[1] == 0, "point écarté non nul : " .. tostring(increments[1]) .. " pt")
for i = 2, 3 do
  assert(math.abs(increments[i] - 3) < 1e-9, "point " .. tostring(i) .. " : " .. tostring(increments[i]) .. " pt au lieu de 3")
end
increments = line:distributeJustifySpace(ctxt, {
  false,
  riPoint,
  barPoint
}, 10)
assert(increments[1] == 0, "sentinelle créditée : " .. tostring(increments[1]) .. " pt")
for i = 2, 3 do
  assert(math.abs(increments[i] - 5) < 1e-9, "point " .. tostring(i) .. " : " .. tostring(increments[i]) .. " pt au lieu de 5")
end
assert(next(line:distributeJustifySpace(ctxt, { }, 9)) == nil, "aucun point : aucun incrément")
local neumesOff
_, neumesOff = layout(NEUMES, 240)
local neumesOn
_, neumesOn = layout(NEUMES, 240, {
  justifyBetweenSyllables = true
})
local offWidths, onWidths = neumeWidths(neumesOff), neumeWidths(neumesOn)
assert(#offWidths == #onWidths, "nombre de neumes : " .. tostring(#offWidths) .. " → " .. tostring(#onWidths))
local reference = {
  12,
  24,
  12,
  30,
  36
}
assert(#offWidths == #reference, "neumes mesurés : " .. tostring(#offWidths))
for i = 1, #offWidths do
  assert(math.abs(offWidths[i] - reference[i]) < 1e-9, "largeur du neume " .. tostring(i) .. " : " .. tostring(offWidths[i]) .. " au lieu de " .. tostring(reference[i]))
  assert(math.abs(onWidths[i] - offWidths[i]) < 1e-12, "l'option change la largeur du neume " .. tostring(i) .. " : " .. tostring(offWidths[i]) .. " → " .. tostring(onWidths[i]))
end
local svg
svg = function(opts)
  local copy = { }
  for key, value in pairs((opts or { })) do
    copy[key] = value
  end
  if copy.greedyStretchLimit == nil then
    copy.greedyStretchLimit = false
  end
  return select(1, E.render_svg(SOURCE, 240, copy))
end
assert(svg() == svg({
  justifyBetweenSyllables = false
}))
assert(svg() ~= svg({
  justifyBetweenSyllables = true
}))
assert(svg({
  justify_within_words = true
} == svg({
  justifyBetweenSyllables = true
})))
local sources = {
  SOURCE,
  "name: T;\n%%\n(c4) al(f)le(g)lu(h)ia(i) (:) Ky(j)ri(k)e(l) (::)\n",
  "name: T;\n%%\n(c4) In(f) me(g)di(h)o(i) Ec(k)cle(j)si(h)ae(g) (,) A(f)lle(g)lu(h)ia,(i) al(j)le(k)lu(l)ia.(m) (::)\n"
}
for _index_0 = 1, #sources do
  local source = sources[_index_0]
  local _list_2 = {
    120,
    160,
    200,
    240,
    300
  }
  for _index_1 = 1, #_list_2 do
    local width = _list_2[_index_1]
    local _list_3 = {
      "greedy",
      "optimal"
    }
    for _index_2 = 1, #_list_3 do
      local lineBreaking = _list_3[_index_2]
      local without
      _, without = layout(source, width, {
        lineBreaking = lineBreaking
      })
      local enabled
      _, enabled = layout(source, width, {
        lineBreaking = lineBreaking,
        justifyBetweenSyllables = true
      })
      assert(#enabled.lines == #without.lines, "systèmes modifiés (largeur " .. tostring(width) .. ", " .. tostring(lineBreaking) .. ") : " .. tostring(#without.lines) .. " → " .. tostring(#enabled.lines))
      assert(breaks(enabled) == breaks(without), "coupures modifiées (largeur " .. tostring(width) .. ", " .. tostring(lineBreaking) .. ")")
      for i = 1, #without.notations do
        local a, b = without.notations[i], enabled.notations[i]
        if a.isNeume and b.isNeume then
          assert(math.abs(a.bounds.width - b.bounds.width) < 1e-12, "neume " .. tostring(i) .. " élargi (largeur " .. tostring(width) .. ", " .. tostring(lineBreaking) .. ")")
        end
      end
    end
  end
end
local wideCtxt, wide = layout(SOURCE, 100000)
assert(not wide.lines[1].justify, "la référence large ne doit pas être justifiée")
local natural = { }
for i, notation in ipairs(wide.notations) do
  local lyric = notation.lyrics and notation.lyrics[1]
  if lyric and lyric.originalText then
    natural[i] = {
      left = lyric:getLeft(),
      right = lyric:getRight()
    }
  end
end
local _list_2 = {
  400,
  600
}
for _index_0 = 1, #_list_2 do
  local width = _list_2[_index_0]
  local shortCtxt, short = layout(SOURCE, width, {
    justifyBetweenSyllables = true
  })
  local shortCap = shortCtxt.staffInterval * shortCtxt.maxExtraSpaceInStaffIntervals
  for lineIndex, line in ipairs(short.lines) do
    local _continue_0 = false
    repeat
      if not (line.justify) then
        _continue_0 = true
        break
      end
      local indexes = { }
      for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
        local n = short.notations[i + 1]
        local lyric = n and n.lyrics and n.lyrics[1]
        if lyric and lyric.originalText then
          indexes[#indexes + 1] = i + 1
        end
      end
      local total = 0
      local stretched = 0
      local maxDelta = 0
      for k = 2, #indexes do
        local _continue_1 = false
        repeat
          local before, after = short.notations[indexes[k - 1]], short.notations[indexes[k]]
          if not (natural[indexes[k - 1]] and natural[indexes[k]]) then
            _continue_1 = true
            break
          end
          local delta = (after.lyrics[1]:getLeft() - before.lyrics[1]:getRight()) - (natural[indexes[k]].left - natural[indexes[k - 1]].right)
          total = total + delta
          maxDelta = math.max(maxDelta, delta)
          if delta > 1e-9 then
            stretched = stretched + 1
          end
          _continue_1 = true
        until true
        if not _continue_1 then
          break
        end
      end
      assert(stretched > 1, "aucun écart étiré (largeur " .. tostring(width) .. ", ligne " .. tostring(lineIndex) .. ")")
      assert(maxDelta > shortCap + 1e-9, "plafond encore appliqué (largeur " .. tostring(width) .. ", ligne " .. tostring(lineIndex) .. ") : " .. tostring(maxDelta) .. " pt")
      assert(maxDelta <= total / 2 + 1e-9, "écart concentré (largeur " .. tostring(width) .. ", ligne " .. tostring(lineIndex) .. ") : " .. tostring(maxDelta) .. " / " .. tostring(total) .. " pt")
      assert(line:getWhitespaceOnRight(shortCtxt) <= 0.5, "ligne non remplie (largeur " .. tostring(width) .. ", ligne " .. tostring(lineIndex) .. ") : " .. tostring(line:getWhitespaceOnRight(shortCtxt)) .. " pt")
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
end
return print("justify_between_syllables_spec : OK")
