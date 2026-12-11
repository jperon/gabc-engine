-- Une barre de division ne commence jamais un système. Gregorio pose un
-- \GreNoBreak (pénalité 10001) avant la barre et une pénalité favorable
-- (-200) seulement après : gregoriotex-syllable.tex:1385-1390 et 1477-1478,
-- gregoriotex-spaces.tex:34 (\GreNoBreak), gregoriotex-gsp-default.tex:31
-- (nobreakpenalty 10001) et 38 (endafterbarpenalty -200). Si la barre ne tient
-- pas, elle déborde sur la ligne courante plutôt que d'ouvrir une portée vide.
--
-- GABC réels de la base d'office (gregobase-office.sqlite, lecture seule) :
-- 14106 « Regem venturum Dominum (in Dominicis) », 14105 « Regem venturum
-- Dominum », 14104 Gloria du ton 6f festivus. Largeurs mesurées dans la
-- tâche : 900, 772 et 1036 px. Avec la police factice et l'échelle de la Kobo
-- (800x1100), le défaut de 14106/14105 se reproduit à 888 px, juste à côté de
-- 900 : les deux largeurs sont testées.
--
-- Largeur : écran 800x1100, l'échelle suit le plus petit côté (600 px =
-- 100 %), marge 15 dp, portée 12 dp, texte 18 dp ; exsurge reçoit la moitié de
-- l'intervalle de portée (docs/agents/port.md, « Tailles »).

ex = require("exsurge")
Drawing = require("exsurge.drawing")
Gabc = require("exsurge.gabc")
Chant = require("exsurge.chant")

SCREEN_W, SCREEN_H = 800, 1100
scale = math.min(SCREEN_W, SCREEN_H) / 600
STAFF = math.ceil(12 * scale) / 2
TEXT = math.ceil 18 * scale

layout = (source, width, dropCap) ->
  ctxt = Drawing.ChantContext.new!
  ctxt\setFont "Fake", TEXT, {}, { Regular: ex.fakeFont }
  ctxt\setGlyphScaling STAFF / ctxt.glyphPunctumWidth
  -- Options du moteur : espace minimal « // » avant les barres, lettrine.
  ctxt.minimumDividerSpace = true
  ctxt.dropCapLines = 1
  mappings = Gabc.createMappingsFromSource ctxt, source
  score = Chant.ChantScore.new ctxt, mappings, dropCap
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  score

-- Aucune barre n'ouvre un système ; toutes les barres du score restent gravées
-- sur exactement une ligne, et aucun élément ne dépasse le bord droit.
checkDividers = (label, source, width, dropCap = false) ->
  score = layout source, width, dropCap
  lineOf = {}
  for li, line in ipairs score.lines
    seenNote = false
    for k = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine
      n = score.notations[k]
      lineOf[k] = li
      seenNote = true if n.isNeume and n.notes and #n.notes > 0
      assert n.bounds\right! <= line.staffRight + 0.0001,
        "#{label} : #{n.className} dépasse de #{n.bounds\right! - line.staffRight}, système #{li} (largeur #{width})"
      if n.isDivider
        assert seenNote,
          "#{label} : #{n.className} sans note avant elle, système #{li} (largeur #{width})"
  for k, n in ipairs score.notations
    if n.isDivider
      assert lineOf[k], "#{label} : barre #{k} (#{n.className}) non gravée"

source14104 = "name:Venite exsultemus (mode 6f festivus);\noffice-part:Psalmus;\nmode:6;\nbook:Nocturnale Romanum, 2002, p. XLIV;\ncommentary:H446;\ninitial-style: 0;\n%%\n(c4)( ) (Z-)\n%\nGló(fh)ri(j)a(j) Pa(j)tri(h) et(i) Fí(i)li(h)o,(h) (,) \net(h) Spi(h)rí(g)tu(h)i(f) Sanc(ggO1)to,(f) (;)\nsi(fh)cut(j) e(j)rat(h) in(h) prin(h)cí(h)pi(h)o,(h) et(g) nunc,(h) et(f) sem(ggO1)per,(f) (;)\net(f) in(f) sǽ(fg)cu(g)la(f) sæ(fg)u(g)ló(f)rum.(fe) A(gh/)men.(ixhi/ggO1!f)\n (::/)"
source14105 = "name:Regem venturum Dominum;\noffice-part:Antiphona;\nmode:5;\n%%\n(c3) Re([alt:In Dominicis.]f)gem(d) ven(fh~)tú(h)rum(hg) Dó(FHihih)mi(ghGF)num,(f@gwhG@E/[-0.25]D/[-0.25]E/ffe) <sp>*</sp>(:) Ve(d)ní(-efef)te,(f!gw!h!g!h!ih) ad(ffo1Ve)o(ef)ré(fvEDCdede)mus.(ed) (::) \nVe(h)ní(h)te.(hihssfgf) (::)"
source14106 = "name:Regem venturum Dominum (in Dominicis);\noffice-part:Antiphona;\nmode:5;\nbook:Nocturnale Romanum, 2002, p. LIV;\n%%\n(c3) RE([alt:In Dominicis.]f)gem(d) ven(fh~)tú(h)rum(hg) Dó(FHihih)mi(ghGF)num,(f@gwhGEDEffe) <sp>*</sp>(:) Ve(d)ní(-efef)te,(f!gwhg/hih) ad(ffO1e)o(ef)ré(fvEDCdwede)mus.(ed) (::) \nVe(h)ní(h)te.(hihs!hsfgf) \n% Tonus unicus. Mode 5.g. p. XXXVIII.\n%<i>pag. XXXVIII.</i>\n(::)\n"

-- 14106 et 14105 : la double barre finale ne tient pas sur la ligne à 888 px
-- (défaut reproductible avant la correction), et tient à 900 px.
checkDividers "14106, 888 px", source14106, 888, true
checkDividers "14106, 900 px", source14106, 900, true
checkDividers "14105, 888 px", source14105, 888, true
checkDividers "14105, 772 px", source14105, 772, true
-- 14104 : Gloria du ton, « (::/) » final, largeur mesurée.
checkDividers "14104, 1036 px", source14104, 1036, false
-- Cas synthétique minimal : la barre finale tombait seule sur un système.
checkDividers "cas minimal, 120 px", "name: Test;\n%%\n(g) A (ghghghghghgh) Long (::)", 120
-- Largeurs très serrées : la barre finale est forcée sur la ligne alors que
-- l'espace minimal ne tient pas ; elle doit rester dans le système (reprise
-- de l'excédent aux écarts), jamais posée au-delà du bord droit.
for width = 100, 200
  checkDividers "cas minimal serré, largeur #{width}",
    "name: Test;\n%%\n(g) A (ghghghghghgh) Long (::)", width

print "divider_line_spec : ok"
