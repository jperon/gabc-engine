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
local render_svg
render_svg = function(source, width, opts)
  local ctxt = Drawing.ChantContext.new()
  local font = (opts and opts.font) or fakeFont
  ctxt:setFont("Fake", 16, { }, {
    Regular = font
  })
  local mappings = Gabc.createMappingsFromSource(ctxt, source)
  local score = Chant.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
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
