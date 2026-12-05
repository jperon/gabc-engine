-- Port of Exsurge.Nabc.ts (40a2f01): Gregorio's NABC, the St. Gall and Laon
-- neumes drawn above and below the staff.
--
-- The glyphs of the three NABC fonts are in exsurge/nabc/<font>.lua, generated
-- from Gregorio's fonts by tools/ref/gen-nabc.mjs.  They are under the SIL Open
-- Font License 1.1 (see LICENSE-OFL.txt), not exsurge's MIT license.

js = require "exsurge.js"

-- Nabc.ts:108: the base neumes that the parser accepts
neumes = {
  vi: true, pu: true, ta: true, gr: true, cl: true, un: true, pv: true, pe: true
  po: true, to: true, ci: true, sc: true, pf: true, sf: true, tr: true, st: true
  ds: true, ts: true, tg: true, bv: true, tv: true, pr: true, pi: true, vs: true
  or: true, sa: true, pq: true, qi: true, ql: true, pt: true, oc: true, ni: true
}

-- Nabc.ts:115: the shorthands of the significative letters
letterShorthands = {}
for name in *{
  "c", "t", "s", "l", "x", "+", "a", "al", "am", "b", "cm", "co", "cw", "d", "e", "eq"
  "ew", "f", "fid", "fr", "g", "h", "hp", "hn", "i", "im", "iv", "k", "lb", "lc", "len"
  "lm", "lp", "lt", "m", "md", "moll", "n", "nl", "nt", "p", "par", "pfec", "pm", "q"
  "sb", "sc", "simil", "simul", "sj", "sjc", "sjcm", "sm", "st", "sta", "su", "tb", "th"
  "tm", "tw", "v", "ve", "vol", "eq-", "equ", "simp", "simpl", "sp"
}
  letterShorthands[name] = true

-- Nabc.ts:122: the Tironian notes' shorthands
tironianShorthands = {}
for name in *{ "i", "do", "dr", "dx", "ps", "qm", "sb", "se", "sj", "sl", "sn", "sp", "sr", "st", "us" }
  tironianShorthands[name] = true

-- Nabc.ts:125
modifierOrder = "MSG-><~"
pitches = "abcdefghijklmnp"
punctumShapes = "tuvwxyqnz"

-- Nabc.ts:131
isDigit = (char) -> char >= "1" and char <= "9"

-- Nabc.ts:137
parseGlyphDescriptor = (nabc, i) ->
  neume = js.slice16 nabc, i, i + 2
  if i + 2 > js.length16(nabc) or not neumes[neume]
    return nil
  i += 2
  found = ""
  while i < js.length16(nabc) and js.includes16(modifierOrder, js.charat16(nabc, i))
    found ..= js.charat16 nabc, i
    i += 1
  modifiers = {}
  for modifier in *js.chars modifierOrder
    modifiers[#modifiers + 1] = modifier if js.includes16 found, modifier
  variant = ""
  if i < js.length16(nabc) and isDigit(js.charat16(nabc, i))
    variant = js.charat16 nabc, i
    i += 1
  height = 5
  if i + 1 < js.length16(nabc) and js.charat16(nabc, i) == "h"
    height = js.indexof16 pitches, js.charat16(nabc, i + 1)
    return nil if height < 0
    i += 2
  { glyph: { :neume, modifiers: table.concat(modifiers), :variant, :height }, end: i }

-- Nabc.ts:161
parseNeume = (nabc, i) ->
  index = i
  glyphs = {}
  prepunctis = ""
  subpunctis = ""
  letters = {}
  while true
    parsed = parseGlyphDescriptor nabc, (if #glyphs > 0 then i + 1 else i)
    unless parsed
      return { message: (if #glyphs > 0 then "no neume after !" else "not a neume") }
    glyphs[#glyphs + 1] = parsed.glyph
    i = parsed.end
    break unless i < js.length16(nabc) and js.charat16(nabc, i) == "!"
  while i + 1 < js.length16(nabc)
    prefix = js.slice16 nabc, i, i + 2
    if prefix == "ls" or prefix == "lt"
      j = i + 2
      while j < js.length16(nabc) and not isDigit(js.charat16(nabc, j))
        j += 1
      shorthand = js.slice16 nabc, i + 2, j
      known = if prefix == "ls" then letterShorthands[shorthand] else tironianShorthands[shorthand]
      if j >= js.length16(nabc) or not known
        return { message: "not a significative letter or Tironian note" }
      letters[#letters + 1] = { name: js.slice16(nabc, i, j), position: tonumber js.charat16(nabc, j) }
      i = j + 1
    elseif prefix == "su" or prefix == "pp"
      j = i + 2
      if j < js.length16(nabc) and js.includes16(punctumShapes, js.charat16(nabc, j))
        j += 1
      if j >= js.length16(nabc) or not isDigit(js.charat16(nabc, j))
        return { message: "no number of puncta" }
      puncta = js.slice16 nabc, i, j + 1
      if prefix == "su"
        subpunctis ..= puncta
      else
        prepunctis ..= puncta
      i = j + 1
    else
      break
  neume = {
    type: "neume"
    :glyphs
    base: ""
    :prepunctis
    :subpunctis
    :letters
    :index
    length: i - index
  }
  { :neume, end: i }

-- Nabc.ts:201
baseName = (glyphs) ->
  name = ""
  for glyph in *glyphs
    name ..= "!" if name != ""
    name ..= glyph.neume .. glyph.modifiers .. glyph.variant
    height = glyph.height - glyphs[1].height
    continue if glyph == glyphs[1] or height == 0
    height += 5
    return nil if height < 0 or height > 14
    name ..= js.charat16 pitches, height
  name

-- Nabc.ts:216
parseSpaces = (nabc, i, items) ->
  while i < js.length16(nabc) and (js.charat16(nabc, i) == "/" or js.charat16(nabc, i) == "`")
    length = if js.charat16(nabc, i + 1) == js.charat16(nabc, i) then 2 else 1
    items[#items + 1] = {
      type: "space"
      size: (if length == 2 then "larger" else "interelement")
      direction: (if js.charat16(nabc, i) == "/" then 1 else -1)
      index: i
      :length
    }
    i += length
  i

-- Nabc.ts:236
parseNabc = (nabc) ->
  items = {}
  i = parseSpaces nabc, 0, items
  while i < js.length16(nabc)
    parsed = parseNeume nabc, i
    unless parsed.neume
      items[#items + 1] = { type: "error", message: parsed.message, index: i, length: js.length16(nabc) - i }
      break
    neume = parsed.neume
    base = baseName neume.glyphs
    if base == nil
      items[#items + 1] = { type: "error", message: "the neumes are too far apart", index: i, length: neume.length }
    else
      neume.base = base
      items[#items + 1] = neume
    i = parseSpaces nabc, parsed.end, items
  items

-- Nabc.ts:261
nabcAliases = {
  ["ci~"]: "cl>"
  ["pe~"]: "ta>"
  ["vs~"]: "ta>"
  ["pf~"]: "po>"
  ["sc~"]: "pe>2"
  ["sa~"]: "pe>2"
  suu1: "ta-"
  ppu1: "ta-"
  pfG: "sfM"
  ["cl~"]: "vi>"
  ["pr~"]: "vs>"
  visu2: "ci"
  ["vi-su2"]: "ci-"
  visu3: "ci1"
  visu1sux1: "ci>"
  clSsut1: "ciG"
  clSsu2: "ciG1"
  visu1suw1: "ciM"
  ["vi-su1suw1"]: "ciM-"
  visu1sut1: "ciS"
  visut2: "ciS1"
  visu2lsc3: "cilsc3"
  vipp2: "sc"
  ["vi-ppt2"]: "sc-"
  vipp3: "sc1"
  ["vi>pp2"]: "sc>"
  peppt1: "scG"
  vippt2: "scS"
  ["ta>ppt1"]: "sc~"
  clpp2: "sf"
  ["cl-ppt2"]: "sf-"
  ["cl>pp2"]: "sf>"
  toppt1: "sfG"
  clMpp2: "sfM1"
  clppt2: "sfS"
  clpp2lsc2: "sflsc2"
  ciSppt1: "vippt1su1sut1"
  cippt1: "vippt1su2"
  cippt1lsc3: "vippt1su2lsc3"
  cippu1: "vippu1su2"
  cippu1lsc3: "vippu1su2lsc3"
  clppt1: "toG"
  ["pf!cl~"]: "cl!po>"
  ["pf!cl~ppt1"]: "cl!po>ppt1"
}

-- Nabc.ts:308
glyphNameCharacters = { B: ">", N: "-", E: "!", T: "~" }

-- Nabc.ts:314
nabcNameOfGlyph = (glyphName) ->
  glyphName\gsub "[BNET]", (char) -> glyphNameCharacters[char]

-- Nabc.ts:317
nabcNameCharacters = { [">"]: "B", ["-"]: "N", ["!"]: "E", ["~"]: "T" }

-- Nabc.ts:320
glyphNameOfNabc = (nabcName) ->
  nabcName\gsub "[>!~%-]", (char) -> nabcNameCharacters[char]

-- Nabc.ts:330
nabcGlyphName = (font, name) ->
  for _ = 1, 4
    return name if font.glyphs[name] != nil
    break if font.name == "grelaon" or not nabcAliases[name]
    name = nabcAliases[name]
  nil

-- (neumeOps is defined below; declare it so layoutNabc sees the local)
neumeOps = nil

-- Nabc.ts:396
layoutNabc = (items, font, options) ->
  layout = { glyphs: {}, errors: {}, width: 0, left: 0, height: 0, depth: 0, raised: 0, lowered: 0 }
  ops = {}
  for item in *items
    if item.type == "space"
      ops[#ops + 1] = { kern: item.direction * (if item.size == "larger" then options.largerSpace else options.interElementSpace) }
    elseif item.type == "error"
      ops[#ops + 1] = { error: true }
    else
      for op in *neumeOps item, font, (options.alignment or "full"), layout
        ops[#ops + 1] = op
  place = (ops, x, raise) ->
    for op in *ops
      if op.kern != nil
        x += op.kern
      elseif op.error
        layout.errors[#layout.errors + 1] = x
        x += options.errorWidth or 0
      elseif op.box
        x = place op.box, x, raise + op.raise
      else
        width, height, depth = font.glyphs[op.glyph][1], font.glyphs[op.glyph][2], font.glyphs[op.glyph][3]
        y = raise + op.raise
        layout.glyphs[#layout.glyphs + 1] = { name: op.glyph, :x, :y }
        layout.left = math.min layout.left, x
        layout.height = math.max layout.height, y + height
        layout.depth = math.max layout.depth, depth - y
        x += width
    x
  layout.width = place ops, 0, 0
  layout

-- Nabc.ts:431
neumeOps = (neume, font, alignment, layout) ->
  glyph = (name) -> font.glyphs[nabcGlyphName(font, name)]
  found = (name) -> if nabcGlyphName(font, name) then name else nil
  error = { { error: true } }
  for letter in *neume.letters
    return error unless nabcGlyphName(font, letter.name)
  inside = ""
  for letter in *neume.letters
    inside ..= letter.name .. letter.position if letter.position == 5
  letters = {}
  for letter in *neume.letters
    letters[#letters + 1] = if letter.position == 5 then "" else letter.name .. letter.position
  base = neume.base
  pp = neume.prepunctis
  su = neume.subpunctis

  tryGlyph = (parts, ls) ->
    name = nil
    if parts == 2 and pp != "" and su != ""
      name = found base .. pp .. su .. inside .. ls
      if name
        pp = ""
        su = ""
        return name
    if parts == 1 and su != ""
      name = found base .. su .. inside .. ls
      if name
        su = ""
        return name
    if parts == 1 and pp != ""
      name = found base .. pp .. inside .. ls
      if name
        pp = ""
        return name
    if parts == 0 and su != "" and ls != "" and found(base .. su .. inside)
      return nil
    if parts == 0
      return found base .. inside .. ls
    nil

  ppsuParts = (if pp != "" then 1 else 0) + (if su != "" then 1 else 0)
  count = #letters
  position = (letter) -> js.slice16 letter, -1
  name = nil
  parts = ppsuParts + math.min(count, 3)
  while parts >= 0
    if count == 3 and parts >= 3 and parts <= 3 + ppsuParts
      a, b, c = letters[1], letters[2], letters[3]
      name = tryGlyph parts - 3, a .. b .. c
      if not name and a != "" and b != "" and c != "" and position(a) != position(b) and
          position(a) != position(c) and position(b) != position(c)
        for order in *{ { b, a, c }, { a, c, b }, { b, c, a }, { c, a, b }, { c, b, a } }
          name = tryGlyph parts - 3, table.concat(order) unless name
      if name
        letters = { "", "", "" }
        break
    if count == 2 and parts >= 2 and parts <= 2 + ppsuParts
      a, b = letters[1], letters[2]
      name = tryGlyph parts - 2, a .. b
      if not name and a != "" and b != "" and position(a) != position(b)
        name = tryGlyph parts - 2, b .. a
      if name
        letters = { "", "" }
        break
    if count == 1 and parts >= 1 and parts <= 1 + ppsuParts
      name = tryGlyph parts - 1, letters[1]
      if name
        letters = { "" }
        break
    name = tryGlyph parts, ""
    break if name
    parts -= 1
  return error unless name and not (pp != "" and not found(pp)) and not (su != "" and not found(su))

  width, height, depth = glyph(name)[1], glyph(name)[2], glyph(name)[3]
  ops = { { glyph: nabcGlyphName(font, name), raise: 0 } }
  for puncta in *{ pp, su }
    continue if puncta == ""
    metrics = glyph puncta
    op = { glyph: nabcGlyphName(font, puncta), raise: 0 }
    if puncta == pp
      table.insert ops, 1, op
    else
      ops[#ops + 1] = op
    width += metrics[1]
    height = math.max height, metrics[2]
    depth = math.max depth, metrics[3]
  box = { :width, :height, :depth }
  raise = 0
  if neume.glyphs[1].height != 5
    clivis = glyph "cl"
    raise = ((neume.glyphs[1].height - 5) * (if clivis then clivis[2] else 0)) / 4
    ops = { { box: ops, :raise } }
    layout.raised = math.max layout.raised, raise
    layout.lowered = math.max layout.lowered, -raise

  widths = {}
  placed = {}
  for i = 0, 12
    widths[i] = 0
    placed[i] = 0
  for letter in *letters
    continue if letter == ""
    at = tonumber position(letter)
    widths[at] += glyph(js.slice16(letter, 0, -1))[1]
  widths[10] = math.max widths[1], widths[4], widths[7]
  widths[11] = math.max widths[2], widths[8]
  widths[12] = math.max widths[3], widths[6], widths[9]
  before = {}
  after = {}
  for letter in *letters
    continue if letter == ""
    at = tonumber position(letter)
    letterWidth, letterHeight, letterDepth = glyph(js.slice16(letter, 0, -1))[1], glyph(js.slice16(letter, 0, -1))[2], glyph(js.slice16(letter, 0, -1))[3]
    op = { glyph: nabcGlyphName(font, js.slice16(letter, 0, -1)), :raise }
    if at == 2 or at == 8
      op.raise += if at == 2 then box.height + letterDepth else -box.depth - letterHeight
      kern = -math.max(box.width, widths[11]) / 2 - widths[at] / 2 + placed[at]
      placed[at] += letterWidth
      kernAfter = -kern - letterWidth
      if placed[11] == 0 and box.width < widths[11]
        placed[11] = 1
        table.insert ops, 1, { kern: (widths[11] - box.width) / 2 }
        kern += (widths[11] - box.width) / 2
      ops[#ops + 1] = { :kern }
      ops[#ops + 1] = op
      ops[#ops + 1] = { kern: kernAfter }
      continue
    op.raise += if at <= 3
      box.height - (letterHeight - letterDepth) / 2
    elseif at <= 6
      (box.height - box.depth) / 2 - (letterHeight + letterDepth) / 2
    else
      -box.depth - (letterHeight + letterDepth) / 2
    if at % 3 == 0
      kern = placed[at] - widths[12]
      placed[at] += letterWidth
      kernAfter = widths[12] - placed[at]
      if placed[12] == 0
        placed[12] = 1
        kern = 0
      after[#after + 1] = { :kern }
      after[#after + 1] = op
      after[#after + 1] = { kern: kernAfter }
    else
      kern = placed[at] - widths[at]
      placed[at] += letterWidth
      kernAfter = widths[at] - placed[at]
      if placed[10] == 0
        placed[10] = 1
        kern = widths[10] - widths[at]
      before[#before + 1] = { :kern }
      before[#before + 1] = op
      before[#before + 1] = { kern: kernAfter }
  combined = {}
  for op in *before
    combined[#combined + 1] = op
  for op in *ops
    combined[#combined + 1] = op
  for op in *after
    combined[#combined + 1] = op
  ops = combined
  if alignment == "neume" and widths[10] > 0
    table.insert ops, 1, { kern: -widths[10] }
  ops

-- Nombre d'éléments que la police ne sait pas dessiner, sans produire de SVG :
-- les erreurs de parseNabc et les neumes dont neumeOps renvoie { {error:true} }.
countNabcErrors = (nabc, font) ->
  count = 0
  for item in *parseNabc nabc
    if item.type == "error"
      count += 1
    elseif item.type == "neume"
      layout = { raised: 0, lowered: 0 }
      for op in *neumeOps(item, font, "full", layout)
        count += 1 if op.error
  count

return {
  :parseNabc, :layoutNabc, :countNabcErrors, :glyphNameOfNabc, :nabcNameOfGlyph
  :nabcGlyphName, :nabcAliases
  neumes: neumes
}
