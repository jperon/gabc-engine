-- Drawing: context defaults, visualizers, braces and lyrics.  Expected strings
-- and values were produced by Exsurge.Drawing.ts under Node with the fake font.
D = require "exsurge.drawing"
js = require "exsurge.js"

font =
  unitsPerEm: 1000
  layout: (text) ->
    { advanceWidth: 500 * js.length16(text), bbox: { minX: 0, maxY: 700, height: 900 } }

ctxt = D.ChantContext.new!
ctxt\setFont "Fake", 16, {}, { Regular: font }
ctxt\updateHyphenWidth!

assert ctxt.staffInterval == 6.25
assert ctxt.hyphenWidth == 7.2
assert ctxt.minLyricWordSpacing == 7.2
-- Options d'affichage des paroles : désactivées par défaut (l'oracle reste
-- le rendu d'exsurge amont).
assert ctxt.alwaysDrawConnector == false
assert ctxt.explicitSpanSpaces == false
assert ctxt\createStyleCss! == "svg.Exsurge .supertitle{fill:#000;font-family:Fake;font-size:18.666666666666668px;font-kerning:normal}svg.Exsurge .title{fill:#000;font-family:Fake;font-size:24px;font-kerning:normal}svg.Exsurge .subtitle{fill:#000;font-family:Fake;font-size:16px;font-kerning:normal}svg.Exsurge .textLeftRight{fill:#000;font-family:Fake;font-size:14.4px;font-kerning:normal}svg.Exsurge .annotation{fill:#000;font-family:Fake;font-size:18.3125px;font-kerning:normal}svg.Exsurge .dropCap{fill:#000;font-family:Fake;font-size:64px;font-kerning:normal}svg.Exsurge .aboveLinesText{fill:#000;font-family:Fake;font-size:16px;font-kerning:normal}svg.Exsurge .choralSign{fill:#000;font-family:Fake;font-size:9.375px;font-kerning:normal}svg.Exsurge .lyric{fill:#000;font-family:Fake;font-size:14.4px;font-kerning:normal}svg.Exsurge .translation{fill:#000;font-family:Fake;font-size:12px;font-kerning:normal}"

gv = D.GlyphVisualizer.new ctxt, D.GlyphCode.PunctumQuadratum
gv\setStaffPosition ctxt, 2
assert gv\createSvgFragment(ctxt) == '<use xlink:href="#PunctumQuadratum" class="" x="3.125" y="-12.5" ></use>'
assert ctxt.defs.PunctumQuadratum == '<g id="PunctumQuadratum" class="glyph" transform="scale(0.0625)" ><path d="M0-60.906c33.333 0 50 9.635 50 28.906v94.53C39.062 51.595 22.396 46.126 0 46.126s-39.063 5.47-50 16.406V-32c0-19.27 16.667-28.906 50-28.906z" ></path></g>'

rb = D.RoundBraceVisualizer.new ctxt, 10, 60, 20, true
assert rb\createSvgFragment(ctxt) == '<path d="M 10.00 20.00 C 18.33 10.63 51.67 10.63 60.00 20.00" stroke="#000" stroke-width="0.8px" fill="none" class="brace" ></path>'
cb = D.CurlyBraceVisualizer.new ctxt, 10, 60, 20, true, true
assert cb\createSvgFragment(ctxt) == '<g class="accentedBrace" ><path d="M 10.00 20.00 Q 10.00 18.13 22.50 18.75 T 35.00 16.88 M 60.00 20.00 Q 60.00 18.13 47.50 18.75 T 35.00 16.88" stroke="#000" stroke-width="0.8px" fill="none" class="brace" ></path><use xlink:href="#AcuteAccent" class="" x="35.0501875" y="15.3125" ></use></g>'

linea = D.LineaVisualizer.new ctxt, { staffPosition: 4, bounds: { x: 0, y: 0, width: 0, height: 0 }, origin: { x: 0, y: 0 } }, true
assert linea\createSvgFragment(ctxt) == '<g ><rect x="0" y="-29.821796875" width="0.8" height="9.64359375" fill="#000" class="neumeLine" ></rect><rect x="15.8" y="-29.821796875" width="0.8" height="9.64359375" fill="#000" class="neumeLine" ></rect><rect x="0.8" y="-27.893078125" width="15.000000000000002" height="5.78615625" fill="#000" class="neumeLine" ></rect></g>'

nl = D.NeumeLineVisualizer.new ctxt, { staffPosition: 2 }, { staffPosition: 5 }, false
assert nl\createSvgFragment(ctxt) == '<rect x="0" y="-31.25" width="0.8" height="18.75" fill="#000" class="neumeLine" ></rect>'

dv = D.DividerLineVisualizer.new ctxt, -1, 7, { selected: false, sourceIndex: 173, elementIndex: 32 }
assert dv\createSvgFragment(ctxt) == '<rect x="0" y="-43.75" width="0.8" height="50" fill="#000" class="dividerLine" source-index="173" element-index="32" source="[object Object]" ></rect>'

-- markup, wrapping, protrusion and drop cap (values from the same Node run)
lyr = D.Lyric.new ctxt, "<v>\\textit{x}</v>y", D.LyricType.SingleSyllable
assert lyr.text == "xy" and #lyr.spans == 2
assert lyr.spans[1].text == "x" and lyr.spans[1].index == 11
assert lyr.spans[2].text == "y" and lyr.spans[2].index == 17
assert lyr\createSvgFragment(ctxt) == '<text x="-10.8" y="0" class="lyric" text-anchor="start" style="" ><tspan source-index="11" style="" >x</tspan><tspan source-index="17" style="" >y</tspan></text>'

wrapped = D.Lyric.new ctxt, "Dominus vobiscum et cum spiritu tuo", D.LyricType.SingleSyllable
wrapped\setMaxWidth ctxt, 120
assert wrapped.numLines == 3 and wrapped.bounds.width == 115.2
assert #wrapped.spans == 3
assert wrapped.spans[1].text == "Dominus vobiscum"
assert wrapped.spans[2].text == "et cum spiritu" and wrapped.spans[2].newLine == true
assert wrapped.spans[3].text == "tuo" and wrapped.spans[3].newLine == true

dcLyric = D.Lyric.new ctxt, "Dominus", D.LyricType.SingleSyllable, nil, nil, 7
dc = dcLyric\generateDropCap ctxt
assert dc.spans[1].text == "D" and dc.sourceIndex == 7
assert dcLyric.text == "ominus" and dcLyric.sourceIndex == 8

-- escapeAttributeValue, via QuickSvg.createFragment : chaque caractère
-- échappé, mélange, accents UTF-8 inchangés, chaîne vide.
esc = (value) -> D.QuickSvg.createFragment "x", { { "a", value } }
assert esc("") == '<x a="" ></x>'
assert esc("&") == '<x a="&amp;" ></x>'
assert esc("<") == '<x a="&lt;" ></x>'
assert esc('"') == '<x a="&quot;" ></x>'
assert esc('a&b<c"d') == '<x a="a&amp;b&lt;c&quot;d" ></x>'
assert esc("café <&>") == '<x a="café &lt;&amp;>" ></x>'
assert esc("data:application/pdf;base64,AAAA+/") == '<x a="data:application/pdf;base64,AAAA+/" ></x>'

print "drawing_spec: ok"
