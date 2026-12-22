-- Deux pièces du Graduale gravées très serrées (échelle des paroles réduite) :
-- la compression de ligne puis le recentrage des barres pouvaient rapprocher
-- deux mots sous minLyricWordSpacing et une barre sous minimumDividerSpace.
--
-- 115 (Loquebar) à 959,34 unités SVG et échelle 0,85 : « tes,|lau » valait
-- -1,43 au lieu de 21,94.
-- 476 (Pro omnibus) à 800 unités et échelle 0,60 : la double barre du
-- système 2 était à 13,38 au lieu de 15,62, et « vant,|sed » à 6,64 au lieu
-- de 15,48.
--
-- Chaque système est vérifié : écart entre deux mots au moins
-- minLyricWordSpacing, écart avant une barre au moins minimumDividerSpace.

E = require "exsurge.init"
D = require "exsurge.drawing"
S = require "exsurge.signs"
LyricType = D.LyricType

read = (name) ->
  file = assert io.open "test/fixtures/compression/" .. name, "rb"
  text = file\read "*a"
  file\close!
  text

-- Mêmes réglages que le paquet SILE pour ces SVG : portée 24,6 unités,
-- paroles 51,6132 (corps demandé 57,348, dont 0,9 pour les paroles), barres
-- et bord droit protégés.
layout = (source, width, scale) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 57.348, {}, { Regular: E.fakeFont }
  ctxt\setGlyphScaling 24.6 / 2 / ctxt.glyphPunctumWidth
  ctxt.minimumDividerSpace = true
  ctxt.keepLyricsWithinStaffRight = true
  ctxt.lyricWidthScale = scale
  mappings = E.createMappingsFromSource ctxt, source
  score = E.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  ctxt, score

continuesWord = (p, c) ->
  p\allowsConnector! and
    (c.lyricType == LyricType.MiddleSyllable or c.lyricType == LyricType.EndingSyllable)

isWordLyric = (lyric) ->
  lyric.originalText and lyric.originalText != "" and
    (lyric.lyricType == LyricType.SingleSyllable or
     lyric.lyricType == LyricType.BeginningSyllable or
     lyric.lyricType == LyricType.MiddleSyllable or
     lyric.lyricType == LyricType.EndingSyllable)

checkMinimums = (label, source, width, scale) ->
  ctxt, score = layout source, width, scale
  reflows = 0
  for lineIndex, line in ipairs score.lines
    prev = nil
    prevLyrics = {}
    for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      notation = score.notations[idx + 1]
      continue unless notation
      if notation.isDivider and prev
        minimum = S.barSpace ctxt, notation
        gap = notation.bounds.x - prev.bounds\right!
        assert gap >= minimum - 1e-6,
          "#{label}, système #{lineIndex} : barre à #{gap} de ce qui précède, minimum #{minimum}"
      lyrics = {}
      for lyric in *notation.lyrics or {}
        lyrics[#lyrics + 1] = lyric if isWordLyric lyric
      if #lyrics > 0 and #prevLyrics > 0
        p, c = prevLyrics[#prevLyrics], lyrics[1]
        unless continuesWord p, c
          gap = c\getLeft! - p\getRight!
          assert gap >= ctxt.minLyricWordSpacing - 1e-6,
            "#{label}, système #{lineIndex} : « #{p.originalText}|#{c.originalText} » à #{gap}, minimum #{ctxt.minLyricWordSpacing}"
      if #lyrics > 0
        prevLyrics = lyrics
      prev = notation
    -- Un renvoi de mot (plannedEnd posé par layoutChantLines) doit ouvrir le
    -- système suivant sur un début de mot, jamais sur une syllabe médiane.
    nxt = score.lines[lineIndex + 1]
    if line.reflowed and nxt
      assert line.plannedEnd == nxt.notationsStartIndex,
        "#{label} : renvoi à #{line.plannedEnd} mais le système suivant commence à #{nxt.notationsStartIndex}"
      first = nil
      idx = nxt.notationsStartIndex
      while not first and idx < nxt.notationsStartIndex + nxt.numNotationsOnLine
        notation = score.notations[idx + 1]
        for lyric in *notation.lyrics or {}
          if isWordLyric lyric
            first = lyric
            break
        idx += 1
      assert first and (first.lyricType == LyricType.BeginningSyllable or
        first.lyricType == LyricType.SingleSyllable),
        "#{label}, système #{lineIndex + 1} : commence au milieu du mot « #{first and first.originalText or "?"} » après renvoi"
      reflows += 1
  reflows

reflows = checkMinimums "115, 959 unités, échelle 0,85", read("115.gabc"), 959.33858267716, 0.85
assert reflows > 0, "115 : aucun renvoi de mot, le cas ne couvre plus le défaut"
checkMinimums "476, 800 unités, échelle 0,60", read("476.gabc"), 800, 0.60

print "compression_minimums_spec: ok"
