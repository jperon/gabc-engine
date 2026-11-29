-- texLengths, gabcEscapes, addAccent, makeLigature and greextraGlyphs:
-- expected values come from running the TS modules under Node.

tl = require "exsurge.texlengths"
esc = require "exsurge.gabcescapes"
addacc = require "exsurge.addaccent"
addAccent = addacc.addAccent
makelig = require "exsurge.makeligature"
makeLigature = makelig.makeLigature
gre = require "exsurge.greextraglyphs"

assert tl.texLengthToStaffIntervals("1pt") == 0.244765639589169
assert tl.texLengthToStaffIntervals("2.54cm") == 17.689212773109244
assert tl.texLengthToStaffIntervals("1,5mm") == 1.0446385495930655
assert tl.texLengthToStaffIntervals("-3sp") == -0.000011204481792717087
assert tl.texLengthToStaffIntervals("10 true pt") == 2.44765639589169
assert tl.texLengthToStaffIntervals("2em") == 4.89531279178338
assert tl.texLengthToStaffIntervals("1ex") == 1.0538482518767507
assert tl.texLengthToStaffIntervals("4dd") == 1.0476053995207995
assert tl.texLengthToStaffIntervals("12cc") == 37.71379438274877
assert tl.texLengthToStaffIntervals("0.3in") == 5.306763831932773
assert tl.texLengthToStaffIntervals("1bp") == 0.24568351073762837
assert tl.texLengthToStaffIntervals(" 3 pc ") == 8.811563025210084
assert tl.texLengthToStaffIntervals("3pt plus 1pt") == 0.734296918767507
assert tl.texLengthToStaffIntervals(".5cm") == 3.4821284986435517
assert tl.texLengthToStaffIntervals(",5cm") == 3.4821284986435517
assert tl.texLengthToStaffIntervals("7") == nil
assert tl.texLengthToStaffIntervals("1.2.3pt") == nil
assert tl.texLengthToStaffIntervals("1zz") == nil
assert string.format("%x", esc.escapeMark\byte(1)) == "ef"
assert esc.escapeChar("(") == esc.escapeMark .. string.char(0xEE, 0x80, 0xA8)
assert esc.escapeChar("é") == esc.literalEscapeMark .. "é"
assert esc.unescapeText(esc.escapeChar("$")) == "$"
assert esc.restoreEscapes(esc.escapeChar("(")) == "$("
assert esc.restoreEscapes(esc.escapeChar("é")) == "$é"
assert addAccent("e") == "é"
assert addAccent("Œ") == "Œ́"
assert addAccent("q") == "q"
assert makeLigature("ae") == "æ"
assert makeLigature("Oe") == "Œ"
assert makeLigature("xy") == "xy"
n = 0
for _ in pairs gre
  n += 1
assert n == 80
assert gre.MedicaeaFlat == string.char(0xEE, 0x80, 0x80)
assert gre.MedicaeaFlat == "\u{E000}"
assert gre["Bar.alt"] == "\u{E02A}"

print "small_spec: ok"
