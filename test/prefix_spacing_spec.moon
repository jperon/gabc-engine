-- Préfixes de paroles (℣., ℟., numéro de verset) : dessinés avant la voyelle,
-- ils débordent à gauche de leur note. Après une clé ou une barre, l'espacement
-- doit leur réserver la place, sinon ils recouvrent le texte précédent ou
-- l'élément structurel (cas « Fuit homo » : ℣. Ut juste après (z0::c3)).
require("gabc_env").set require "gabc_pure"
E = require "exsurge.init"

layout = (source, width) ->
  ctxt = E.ChantContext.new!
  ctxt\setFont "Fake", 14.4, {}, { Regular: E.fakeFont }
  mappings = E.createMappingsFromSource ctxt, source
  score = E.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  ctxt, score

-- Première parole dont le texte contient `needle`, avec la parole précédente
-- et l'élément structurel (clé ou barre) rencontrés avant elle sur la ligne.
findPrefix = (score, needle) ->
  for line in *score.lines
    prevLyric = nil
    structural = nil
    for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
      n = score.notations[i + 1]
      continue unless n
      structural = n if n.isClef or n.isDivider
      if n.lyrics
        for lyric in *n.lyrics
          if lyric.originalText
            if lyric.text\find needle, 1, true
              return { :lyric, :prevLyric, :structural }
            prevLyric = lyric
  nil

check = (label, source, width = 1200) ->
  ctxt, score = layout source, width
  found = findPrefix score, "V. Ut"
  assert found and found.lyric, "#{label} : ℣ introuvable"
  lyric = found.lyric
  if found.prevLyric
    floor = found.prevLyric\getRight! + ctxt.minLyricWordSpacing
    assert lyric\getLeft! + 0.01 >= floor,
      string.format "%s : ℣ (%.3f) recouvre le texte précédent (fin %.3f + %.3f)",
        label, lyric\getLeft!, found.prevLyric\getRight!, ctxt.minLyricWordSpacing
  if found.structural
    margin = ctxt.intraNeumeSpacing / 2
    floor = found.structural.bounds\right! + margin
    assert lyric\getLeft! + 0.01 >= floor,
      string.format "%s : ℣ (%.3f) recouvre %s (fin %.3f + marge %.3f)",
        label, lyric\getLeft!, found.structural.className, found.structural.bounds\right!, margin
  found

-- Le cas signalé (GR, Graduel Fuit homo) : le préfixe ℣. de la syllabe Ut
-- suit un changement de clé (z0::c3) et ne doit recouvrir ni « nit. » ni la clé.
fuitHomo = "(c4) ve(fhg___//jv.jjjhhff//hvGFgf)nit.(f.) (z0::c3) <sp>V/</sp>. Ut(d) te(d)sti(fe)mó(eh)ni(h)um.(h) (::)"
found = check "Fuit homo", fuitHomo
assert found.prevLyric and found.structural,
  "Fuit homo : clé ou parole précédente introuvable pour la mesure"
assert found.structural.isClef, "Fuit homo : le préfixe devrait suivre une clé"

-- Barre + changement de clé : la barre et la clé précèdent le préfixe.
found = check "barre + changement de clé", "(c4) ve(fhg)nit.(f.) (z0::c3) <sp>V/</sp>. Ut(d) te(d) (::)"
assert found.structural and found.structural.isClef, "barre + clé : clé introuvable"

-- Barre seule (sans changement de clé) : le préfixe ne doit pas recouvrir la barre.
found = check "barre seule", "(c4) ve(fhg)nit.(f.) (::) <sp>V/</sp>. Ut(d) te(d) (::)"
assert found.structural and found.structural.isDivider, "barre seule : barre introuvable"

print "prefix_spacing_spec: ok"
