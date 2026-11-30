-- Port of gabcEscapes.ts (40a2f01): Gregorio's $ escapes.

js = require "exsurge.js"
R = require "exsurge.regex"

-- gabcEscapes.ts:8
escapeMark = "\u{FDD1}"
-- gabcEscapes.ts:9
literalEscapeMark = "\u{FDD2}"
-- gabcEscapes.ts:11
escapedCharSource = [[(?:[\uD800-\uDBFF][\uDC00-\uDFFF]|[\s\S])]]
-- gabcEscapes.ts:13
escapedSource = "[#{escapeMark}#{literalEscapeMark}]#{escapedCharSource}"
-- gabcEscapes.ts:14
escapedRegex = R.compile escapedSource, "g"

-- gabcEscapes.ts:17
escapeChar = (char) ->
  units = js.to_u16 char
  if #units == 1 and units[1] < 0x80
    escapeMark .. js.from_u16 { 0xE000 + units[1] }
  else
    literalEscapeMark .. char

-- gabcEscapes.ts:23
unescapeChar = (escaped) ->
  units = js.to_u16 escaped
  if units[1] == 0xFDD1
    js.from_u16 { units[2] - 0xE000 }
  else
    rest = {}
    for i = 2, #units
      rest[#rest + 1] = units[i]
    js.from_u16 rest

-- gabcEscapes.ts:27
unescapeText = (text) -> R.replace escapedRegex, text, (m) -> unescapeChar m.text

-- gabcEscapes.ts:30
restoreEscapes = (text) -> R.replace escapedRegex, text, (m) -> "$" .. unescapeChar m.text

return {
  :escapeMark, :literalEscapeMark, :escapedCharSource, :escapedSource, :escapedRegex
  :escapeChar, :unescapeChar, :unescapeText, :restoreEscapes
}
