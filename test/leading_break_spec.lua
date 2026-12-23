local ex = require("exsurge")
local Drawing = require("exsurge.drawing")
local Gabc = require("exsurge.gabc")
local Chant = require("exsurge.chant")
local SCREEN_W, SCREEN_H = 800, 1100
local scale = math.min(SCREEN_W, SCREEN_H) / 600
local MARGIN = math.ceil(15 * scale)
local KOBO_WIDTH = SCREEN_W - 2 * MARGIN
local KOBO_STAFF = math.ceil(12 * scale) / 2
local KOBO_TEXT = math.ceil(18 * scale)
local harnais = require("harnais")
local layout
layout = function(source, width, opts)
  if width == nil then
    width = KOBO_WIDTH
  end
  if opts == nil then
    opts = { }
  end
  local ctxt = harnais.context(KOBO_TEXT)
  ctxt:setGlyphScaling(KOBO_STAFF / ctxt.glyphPunctumWidth)
  for key, value in pairs(opts) do
    ctxt[key] = value
  end
  return harnais.layout(ctxt, source, width)
end
local SOURCE = [[name:Venite exsultemus (mode 6f festivus);
mode:6;
%%
(c4)( ) (Z-)
%
Gló(fh)ri(j)a(j) Pa(j)tri(h) et(i) Fí(i)li(h)o,(h) (,) 
et(h) Spi(h)rí(g)tu(h)i(f) Sanc(ggO1)to,(f) (;)
]]
local noted
noted = function(line, score)
  for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
    local n = score.notations[k + 1]
    if n and n.isNeume and n.notes and #n.notes > 0 then
      return true
    end
  end
  return false
end
local check
check = function(label, opts)
  local score = layout(SOURCE, KOBO_WIDTH, opts)
  print(tostring(label) .. " : " .. tostring(#score.lines) .. " système(s)")
  for i, line in ipairs(score.lines) do
    assert(noted(line, score), tostring(label) .. " : le système " .. tostring(i) .. " n'a aucune note (clé/saut de ligne seulement)")
    print("  système " .. tostring(i) .. " : " .. tostring(line.numNotationsOnLine) .. " notation(s)")
  end
end
check("glouton")
check("optimal", {
  lineBreaking = "optimal"
})
return print("leading_break_spec : OK")
