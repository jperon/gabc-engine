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

-- the options of svg.mjs, applied to the context before the GABC is parsed
applyOptions = (ctxt, opts) ->
  return unless opts
  if opts.nabcFont
    ctxt.nabcFonts = { require "exsurge.nabc.#{opts.nabcFont}" }
  ctxt.nabcFonts = opts.nabcFonts if opts.nabcFonts
  ctxt.nabcAlignment = opts.nabcAlignment if opts.nabcAlignment != nil
  ctxt.nabcVisibility = opts.nabcVisibility if opts.nabcVisibility != nil
  ctxt.lineBreaking = opts.lineBreaking if opts.lineBreaking != nil
  ctxt.dropCapLines = opts.dropCapLines if opts.dropCapLines != nil
  ctxt.translationCentering = opts.translationCentering if opts.translationCentering != nil
  ctxt.eolCustos = opts.eolCustos if opts.eolCustos != nil
  ctxt.minSyllablesLastLine = opts.minSyllablesLastLine if opts.minSyllablesLastLine != nil
  ctxt.minNotesLastLine = opts.minNotesLastLine if opts.minNotesLastLine != nil
  ctxt\setStaffHeight opts.staffHeight[1], opts.staffHeight[2] if opts.staffHeight
  if opts.hyphenThird
    ctxt\updateHyphenWidth!
    ctxt.minLyricWordSpacing = ctxt.hyphenWidth / 3

-- gabc.render_svg(source, width, opts) -> SVG string, as svg.mjs makes it.
-- opts.font replaces the fake font (the same object contract).
render_svg = (source, width, opts) ->
  ctxt = Drawing.ChantContext.new!
  font = (opts and opts.font) or fakeFont
  ctxt\setFont "Fake", 16, {}, { Regular: font }
  applyOptions ctxt, opts
  mappings = Gabc.createMappingsFromSource ctxt, source
  score = Chant.ChantScore.new ctxt, mappings, js.truthy(opts and opts.useDropCap)
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  if opts and opts.relayoutWidths
    for relayoutWidth in *opts.relayoutWidths
      score\performLayout ctxt
      score\layoutChantLines ctxt, relayoutWidth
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
