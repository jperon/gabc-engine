local ex = require("exsurge")
local Drawing = require("exsurge.drawing")
local Gabc = require("exsurge.gabc")
local Chant = require("exsurge.chant")
local SCREEN_W, SCREEN_H = 800, 1100
local scale = math.min(SCREEN_W, SCREEN_H) / 600
local STAFF = math.ceil(12 * scale) / 2
local TEXT = math.ceil(18 * scale)
local layout
layout = function(source, width, dropCap)
  local ctxt = Drawing.ChantContext.new()
  ctxt:setFont("Fake", TEXT, { }, {
    Regular = ex.fakeFont
  })
  ctxt:setGlyphScaling(STAFF / ctxt.glyphPunctumWidth)
  ctxt.minimumDividerSpace = true
  ctxt.dropCapLines = 1
  local mappings = Gabc.createMappingsFromSource(ctxt, source)
  local score = Chant.ChantScore.new(ctxt, mappings, dropCap)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return score
end
local checkDividers
checkDividers = function(label, source, width, dropCap)
  if dropCap == nil then
    dropCap = false
  end
  local score = layout(source, width, dropCap)
  local lineOf = { }
  for li, line in ipairs(score.lines) do
    local seenNote = false
    for k = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine do
      local n = score.notations[k]
      lineOf[k] = li
      if n.isNeume and n.notes and #n.notes > 0 then
        seenNote = true
      end
      assert(n.bounds:right() <= line.staffRight + 0.0001, tostring(label) .. " : " .. tostring(n.className) .. " dépasse de " .. tostring(n.bounds:right() - line.staffRight) .. ", système " .. tostring(li) .. " (largeur " .. tostring(width) .. ")")
      if n.isDivider then
        assert(seenNote, tostring(label) .. " : " .. tostring(n.className) .. " sans note avant elle, système " .. tostring(li) .. " (largeur " .. tostring(width) .. ")")
      end
    end
  end
  for k, n in ipairs(score.notations) do
    if n.isDivider then
      assert(lineOf[k], tostring(label) .. " : barre " .. tostring(k) .. " (" .. tostring(n.className) .. ") non gravée")
    end
  end
end
local source14104 = "name:Venite exsultemus (mode 6f festivus);\noffice-part:Psalmus;\nmode:6;\nbook:Nocturnale Romanum, 2002, p. XLIV;\ncommentary:H446;\ninitial-style: 0;\n%%\n(c4)( ) (Z-)\n%\nGló(fh)ri(j)a(j) Pa(j)tri(h) et(i) Fí(i)li(h)o,(h) (,) \net(h) Spi(h)rí(g)tu(h)i(f) Sanc(ggO1)to,(f) (;)\nsi(fh)cut(j) e(j)rat(h) in(h) prin(h)cí(h)pi(h)o,(h) et(g) nunc,(h) et(f) sem(ggO1)per,(f) (;)\net(f) in(f) sǽ(fg)cu(g)la(f) sæ(fg)u(g)ló(f)rum.(fe) A(gh/)men.(ixhi/ggO1!f)\n (::/)"
local source14105 = "name:Regem venturum Dominum;\noffice-part:Antiphona;\nmode:5;\n%%\n(c3) Re([alt:In Dominicis.]f)gem(d) ven(fh~)tú(h)rum(hg) Dó(FHihih)mi(ghGF)num,(f@gwhG@E/[-0.25]D/[-0.25]E/ffe) <sp>*</sp>(:) Ve(d)ní(-efef)te,(f!gw!h!g!h!ih) ad(ffo1Ve)o(ef)ré(fvEDCdede)mus.(ed) (::) \nVe(h)ní(h)te.(hihssfgf) (::)"
local source14106 = "name:Regem venturum Dominum (in Dominicis);\noffice-part:Antiphona;\nmode:5;\nbook:Nocturnale Romanum, 2002, p. LIV;\n%%\n(c3) RE([alt:In Dominicis.]f)gem(d) ven(fh~)tú(h)rum(hg) Dó(FHihih)mi(ghGF)num,(f@gwhGEDEffe) <sp>*</sp>(:) Ve(d)ní(-efef)te,(f!gwhg/hih) ad(ffO1e)o(ef)ré(fvEDCdwede)mus.(ed) (::) \nVe(h)ní(h)te.(hihs!hsfgf) \n% Tonus unicus. Mode 5.g. p. XXXVIII.\n%<i>pag. XXXVIII.</i>\n(::)\n"
checkDividers("14106, 888 px", source14106, 888, true)
checkDividers("14106, 900 px", source14106, 900, true)
checkDividers("14105, 888 px", source14105, 888, true)
checkDividers("14105, 772 px", source14105, 772, true)
checkDividers("14104, 1036 px", source14104, 1036, false)
checkDividers("cas minimal, 120 px", "name: Test;\n%%\n(g) A (ghghghghghgh) Long (::)", 120)
for width = 100, 200 do
  checkDividers("cas minimal serré, largeur " .. tostring(width), "name: Test;\n%%\n(g) A (ghghghghghgh) Long (::)", width)
end
return print("divider_line_spec : ok")
