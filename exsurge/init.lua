local js = require("exsurge.js")
local Gabc = require("exsurge.gabc")
local Drawing = require("exsurge.drawing")
local Chant = require("exsurge.chant")
local Text = require("exsurge.text")
local Core = require("exsurge.core")
local Markings = require("exsurge.markings")
local Signs = require("exsurge.signs")
local Neumes = require("exsurge.neumes")
local Titles = require("exsurge.titles")
local LedgerLines = require("exsurge.ledgerlines")
local fakeFont = {
  unitsPerEm = 1000,
  layout = function(text)
    return {
      advanceWidth = 500 * js.length16(text),
      bbox = {
        minX = 0,
        maxY = 700,
        height = 900
      }
    }
  end
}
local applyOptions
applyOptions = function(ctxt, opts)
  if not (opts) then
    return 
  end
  if opts.nabcFont then
    ctxt.nabcFonts = {
      require("exsurge.nabc." .. tostring(opts.nabcFont))
    }
  end
  if opts.nabcFonts then
    ctxt.nabcFonts = opts.nabcFonts
  end
  if opts.nabcAlignment ~= nil then
    ctxt.nabcAlignment = opts.nabcAlignment
  end
  if opts.nabcVisibility ~= nil then
    ctxt.nabcVisibility = opts.nabcVisibility
  end
  if opts.lineBreaking ~= nil then
    ctxt.lineBreaking = opts.lineBreaking
  end
  if opts.dropCapLines ~= nil then
    ctxt.dropCapLines = opts.dropCapLines
  end
  if opts.translationCentering ~= nil then
    ctxt.translationCentering = opts.translationCentering
  end
  if opts.eolCustos ~= nil then
    ctxt.eolCustos = opts.eolCustos
  end
  if opts.minSyllablesLastLine ~= nil then
    ctxt.minSyllablesLastLine = opts.minSyllablesLastLine
  end
  if opts.minNotesLastLine ~= nil then
    ctxt.minNotesLastLine = opts.minNotesLastLine
  end
  if opts.staffHeight then
    ctxt:setStaffHeight(opts.staffHeight[1], opts.staffHeight[2])
  end
  if opts.hyphenThird then
    ctxt:updateHyphenWidth()
    ctxt.minLyricWordSpacing = ctxt.hyphenWidth / 3
  end
end
local render_svg
render_svg = function(source, width, opts)
  local ctxt = Drawing.ChantContext.new()
  local font = (opts and opts.font) or fakeFont
  ctxt:setFont("Fake", 16, { }, {
    Regular = font
  })
  applyOptions(ctxt, opts)
  local mappings = Gabc.createMappingsFromSource(ctxt, source)
  local score = Chant.ChantScore.new(ctxt, mappings, js.truthy(opts and opts.useDropCap))
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  if opts and opts.relayoutWidths then
    local _list_0 = opts.relayoutWidths
    for _index_0 = 1, #_list_0 do
      local relayoutWidth = _list_0[_index_0]
      score:performLayout(ctxt)
      score:layoutChantLines(ctxt, relayoutWidth)
    end
  end
  return score:createSvg(ctxt)
end
return {
  render_svg = render_svg,
  ChantContext = Drawing.ChantContext,
  ChantScore = Chant.ChantScore,
  GabcHeader = Gabc.GabcHeader,
  createMappingsFromSource = Gabc.createMappingsFromSource,
  applyHeader = Gabc.applyHeader,
  QuickSvg = Drawing.QuickSvg,
  fakeFont = fakeFont,
  Drawing = Drawing,
  Chant = Chant,
  Text = Text,
  Core = Core,
  Markings = Markings,
  Signs = Signs,
  Neumes = Neumes,
  Titles = Titles,
  LedgerLines = LedgerLines,
  js = js
}
