-- Signe de répétition (« ij. », « iij. », et « ii. », « iii. » dans
-- l'orthographe de 1962) : il porte sur ce qui précède et ne commence donc
-- jamais une ligne, ni par une coupure avant lui, ni par la recopie du texte
-- de la double barre au système suivant (Kyrie IV, GR 1961, p. 15*).

harnais = require "harnais"
R = require "exsurge.regex"
sign = R.compile [==[^i+[ij]\.$]==], ""

kyrie = (three, two) ->
  "(c4) KY(h)ri(hg)e(h'jvIH'Gh.) *(,) (hvGF'De.) (,) e(eg/hd./egF'E)lé(f')i(d)son.(d.) <i>#{three}</i>(::) " ..
  "Chri(h)ste(hv.ghGF.//gghf/ghED.) (,) e(egF'E)lé(f')i(d)son.(d.) <i>#{three}</i>(::) " ..
  "Ký(dh)ri(hg)e(hjIG'//ih/jjh.) (,) e(hihgvFE)lé(g')i(h)son.(h.) <i>#{two}</i>(::) " ..
  "Ký(dh)ri(hg)e(hjIG'//ih/jjh.) *(,) (dhhg/hjIG'//ih/jjh.) **(,) e(hihgvFE)lé(g')i(h)son.(h.) (::)"
alleluia = (two) ->
  "(c4) AL(g)le(gh)lú(hg)ia.(g.) *(,) <i>#{two}</i>(gh//efED.f!gwh/hggf.) (;) (hvGFgvFEf_g/hg.) (::) " ..
  "<sp>V/</sp>. Do(g)mi(h)nus(hg) re(g)gná(gh)vit,(g.) (;) de(g)có(gh)rem(h) in(g)du(gh)it.(g.) (::)"

check = (name, source, optimal) ->
  breaks = 0
  for width = 220, 620, 10
    ctxt = harnais.context 24
    ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
    ctxt.rubric_italics = true
    ctxt.lineBreaking = optimal and "optimal" or "greedy"
    score = harnais.layout ctxt, source, width
    for k, line in ipairs score.lines
      continue if k == 1
      breaks += 1
      first = score.notations[line.notationsStartIndex + 1]
      for lyrics in *{ first.lyrics or {}, line.startingClef.lyrics or {} }
        for lyric in *lyrics
          assert not R.test(sign, lyric.text),
            "#{name}, largeur #{width}, ligne #{k} : « #{lyric.text} » en début de ligne"
  assert breaks > 0, "#{name} : aucune coupure éprouvée"

for optimal in *{ false, true }
  check "Kyrie ij", kyrie("iij.", "ij."), optimal
  check "Kyrie ii", kyrie("iii.", "ii."), optimal
  check "Alleluia ij", alleluia("ij."), optimal
  check "Alleluia ii", alleluia("ii."), optimal

-- Sous une barre finale, le signe garde au moins une demi-espace de mots avec
-- le chant qu'il répète et reste dans la portée, même sur une ligne pleine.
kyrieIV = kyrie("iii.", "ii.")\gsub "%*%(,%) %(hvGF", "(,) (hvGF"
for optimal in *{ false, true }
  seen = 0
  for width = 260, 620, 5
    ctxt = harnais.context 24
    ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
    ctxt.rubric_italics = true
    ctxt.keepLyricsWithinStaffRight = true
    ctxt.justifyBetweenSyllables = true
    ctxt.lineBreaking = optimal and "optimal" or "greedy"
    score = harnais.layout ctxt, kyrieIV, width
    for k, line in ipairs score.lines
      previous = nil
      for i = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine
        lyric = score.notations[i].lyrics and score.notations[i].lyrics[1]
        continue unless lyric
        if previous and R.test sign, lyric.text
          seen += 1
          gap = lyric\getLeft! - previous\getRight!
          where = "largeur #{width}, ligne #{k}"
          assert gap >= ctxt.staffInterval / 4, "#{where} : « #{lyric.text} » à #{gap} de « #{previous.text} »"
          assert lyric\getRight! <= line.staffRight + 0.01, "#{where} : « #{lyric.text} » hors de la portée"
        previous = lyric
  assert seen > 0, "aucun signe de répétition éprouvé"

-- Témoin : le texte d'une double barre qui introduit la suite reste recopié.
ctxt = harnais.context 24
ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
score = harnais.layout ctxt, kyrie("Ps.", "Ps."), 420
copied = 0
copied += 1 for line in *score.lines when #(line.startingClef.lyrics or {}) > 0
assert copied > 0, "le texte « Ps. » d'une double barre n'est plus recopié"

print "OK repeat_sign_spec"
