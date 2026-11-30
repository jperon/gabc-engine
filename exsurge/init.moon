-- Public entry point of the port, matching tools/ref/svg.mjs: the fake font is
-- the contract documented in README.md and docs/agents/port.md.

js = require "exsurge.js"
Gabc = require "exsurge.gabc"
Drawing = require "exsurge.drawing"
Chant = require "exsurge.chant"
Text = require "exsurge.text"
Core = require "exsurge.core"
Markings = require "exsurge.markings"
Signs = require "exsurge.signs"
Neumes = require "exsurge.neumes"
Titles = require "exsurge.titles"
LedgerLines = require "exsurge.ledgerlines"

-- The fake font: advanceWidth = 500 * UTF-16 length, bbox {0, 700, 900}.
fakeFont =
  unitsPerEm: 1000
  layout: (text) ->
    { advanceWidth: 500 * js.length16(text), bbox: { minX: 0, maxY: 700, height: 900 } }

-- gabc.render_svg(source, width, opts) -> SVG string, as svg.mjs makes it.
-- opts.font replaces the fake font (the same object contract).
render_svg = (source, width, opts) ->
  ctxt = Drawing.ChantContext.new!
  font = (opts and opts.font) or fakeFont
  ctxt\setFont "Fake", 16, {}, { Regular: font }
  mappings = Gabc.createMappingsFromSource ctxt, source
  score = Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  score\createSvg ctxt

return {
  :render_svg
  ChantContext: Drawing.ChantContext
  ChantScore: Chant.ChantScore
  GabcHeader: Gabc.GabcHeader
  createMappingsFromSource: Gabc.createMappingsFromSource
  applyHeader: Gabc.applyHeader
  QuickSvg: Drawing.QuickSvg
  :fakeFont
  :Drawing, :Chant, :Text, :Core, :Markings, :Signs, :Neumes, :Titles, :LedgerLines
  :js
}
