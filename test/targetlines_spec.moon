-- targetlines : nombre de systèmes idéal (ou liste ordonnée du préféré au
-- moins préféré), atteint en condensant les paroles seulement, dans des bornes
-- passées par l'appelant. Le moteur expose le nombre de lignes obtenu et
-- l'échelle retenue ; sans cible atteinte, le rendu normal est conservé.
package.path = "./?.lua;./?/init.lua;" .. package.path

Engine = require "gabc_engine"
require("gabc_env").set require "gabc_pure"
E = require "exsurge.init"

read = (path) ->
  f = assert io.open path, "rb"
  data = f\read "*a"
  f\close!
  data

source = read "test/corpus/puer-natus-est-optimal.gabc"
width = 500

render = (opts) ->
  svg, lines, err = Engine.render source, width, opts
  assert svg, "rendu impossible : #{err}"
  svg, lines

-- Normalisation de l'option et bornes par défaut.
assert table.concat(Engine.normalize_targetlines(3), ",") == "3"
assert table.concat(Engine.normalize_targetlines({ 4, 3, 4 }), ",") == "4,3"
assert Engine.normalize_targetlines({}) == nil
lo, hi = Engine.targetlines_bounds {}
assert lo == 0.94 and hi == 1.03, "bornes par défaut : #{lo}–#{hi}"

-- Recherche pure : rendu simulé par paliers, pour couvrir les deux sens et la
-- préférence sans payer une mise en page réelle par passe.
fake_render = (count_for) -> (scale) ->
  count = count_for scale
  lines = {}
  for i = 1, count
    lines[i] = {}
  "svg", lines

-- Condensation : 6 au-dessus de 0,97 ; 5 entre 0,95 et 0,97 ; 4 en dessous.
condense = (scale) ->
  if scale >= 0.97 then 6 elseif scale >= 0.95 then 5 else 4
_, lines, scale, achieved, used = Engine.search_targetlines (fake_render condense), { 5 }, 1.0, 0.94, 1.03, 12
assert achieved and #lines == 5, "recherche basse : cible non atteinte"
assert scale >= 0.95 and scale < 0.97, "recherche basse : échelle #{scale}"
assert used <= 12, "recherche basse : #{used} passes"

-- Expansion : 8 au-dessus de 1,01, 7 sinon.
expand = (scale) -> if scale > 1.01 then 8 else 7
_, lines, scale, achieved = Engine.search_targetlines (fake_render expand), { 8 }, 1.0, 0.94, 1.03, 12
assert achieved and #lines == 8, "recherche haute : cible non atteinte"
assert scale > 1.01 and scale <= 1.03, "recherche haute : échelle #{scale}"

-- Préférence : quand la cible est atteinte à plusieurs échelles, la plus
-- proche de l'échelle de base (1) l'emporte, donc le moins de déformation.
-- 6 au-dessus de 0,99 ; 5 entre 0,95 et 0,99 ; 4 en dessous.
prefer = (scale) -> if scale >= 0.99 then 6 elseif scale >= 0.95 then 5 else 4
_, lines, scale, achieved = Engine.search_targetlines (fake_render prefer), { 5 }, 1.0, 0.9, 1.1, 12
assert achieved and #lines == 5, "préférence : cible non atteinte"
assert scale > 0.98 and scale < 0.99,
  "préférence : échelle #{scale}, pas la plus proche de 1"

-- Liste : la première cible n'existe jamais, la seconde (le défaut) est prise.
_, lines, scale, achieved = Engine.search_targetlines (fake_render expand), { 9, 7 }, 1.0, 0.94, 1.03, 12
assert achieved and #lines == 7 and scale == 1.0, "liste : seconde cible non prise"

-- Graine : l'échelle de départ est évaluée d'abord et évite la dichotomie
-- quand elle atteint la cible (base + graine = 2 passes).
_, lines, scale, achieved, passes = Engine.search_targetlines (fake_render condense), { 5 }, 1.0, 0.94, 1.03, 12, 0.96
assert achieved and #lines == 5, "graine : cible non atteinte"
assert scale == 0.96, "graine non retenue : #{scale}"
assert passes == 2, "graine : #{passes} passes"

-- Graine mauvaise (hors bornes ou manquant la cible) : même résultat que sans.
plainSvg, plainLines, plainScale, plainAchieved, plainPasses = Engine.search_targetlines (fake_render condense), { 5 }, 1.0, 0.94, 1.03, 12
for seed in *{ 0.99, 2.0 }
   seededSvg, seededLines, seededScale, seededAchieved, seededPasses = Engine.search_targetlines (fake_render condense), { 5 }, 1.0, 0.94, 1.03, 12, seed
   assert seededSvg == plainSvg and #seededLines == #plainLines, "graine #{seed} : SVG changé"
   assert seededScale == plainScale and seededAchieved == plainAchieved and seededPasses == plainPasses,
      "graine #{seed} : résultat changé"

-- Aucune cible atteignable : rendu de base, échelle de base.
_, lines, scale, achieved = Engine.search_targetlines (fake_render expand), { 9 }, 1.0, 0.94, 1.03, 12
assert not achieved and #lines == 7 and scale == 1.0, "aucune cible : repli incorrect"

baseSvg, baseLines = render {}
baseCount = #baseLines
assert baseCount == 6, "fixture changée : #{baseCount} systèmes"
assert Engine.line_count == baseCount, "line_count non exposé"
assert Engine.lyric_width_scale == 1, "échelle par défaut non exposée"
assert not Engine.targetlines_achieved, "cible atteinte sans targetlines"
assert (render {}) == baseSvg, "le rendu sans option a changé"

-- Cible n-1 : atteinte par condensation légère des paroles.
targetSvg, targetLines = render { targetlines: baseCount - 1 }
assert #targetLines == baseCount - 1, "cible non atteinte"
assert Engine.targetlines_achieved, "cible atteinte non signalée"
assert Engine.line_count == baseCount - 1, "line_count faux"
scale = Engine.lyric_width_scale
assert scale < 1 and scale >= 0.94 and scale <= 1.03,
  "échelle hors bornes : #{scale}"
-- Le rendu ciblé est exactement le rendu normal à l'échelle retenue : la
-- seule différence avec le défaut est la largeur des paroles.
assert targetSvg == (render { lyricWidthScale: scale }),
  "le rendu ciblé n'est pas le rendu à l'échelle retenue"
-- Déterministe : deux appels identiques donnent le même SVG et la même échelle.
againSvg = render { targetlines: baseCount - 1 }
assert againSvg == targetSvg, "rendu non déterministe"
assert Engine.lyric_width_scale == scale, "échelle non déterministe"

-- Liste ordonnée : la première cible est inatteignable, la seconde est prise.
listSvg, listLines = render { targetlines: { baseCount - 2, baseCount - 1 } }
assert #listLines == baseCount - 1, "liste : mauvaise cible choisie"
assert Engine.targetlines_achieved, "liste : cible atteinte non signalée"

-- Cible n+1 : atteinte par dilatation (borne haute > 1). À 320 unités, le
-- rendu de référence a 8 systèmes et 1,1 en donne 9 (à 300, les planchers de
-- compression ajoutent un système et la dilatation ne suffit plus).
wideWidth = 320
_, wideBase = Engine.render source, wideWidth, {}
wideOpts = {
  targetlines: #wideBase + 1
  targetlines_min_scale: 0.94
  targetlines_max_scale: 1.1
}
wideSvg, wideLines = Engine.render source, wideWidth, wideOpts
assert #wideLines == #wideBase + 1, "dilatation : cible non atteinte"
assert Engine.targetlines_achieved, "dilatation : cible atteinte non signalée"
assert Engine.lyric_width_scale > 1,
  "dilatation : échelle #{Engine.lyric_width_scale} non dilatée"
wideScale = Engine.lyric_width_scale
wideAgain = Engine.render source, wideWidth, wideOpts
assert wideAgain == wideSvg and Engine.lyric_width_scale == wideScale,
  "dilatation : rendu non déterministe"

-- Une borne haute à 1 interdit la dilatation : le rendu normal est conservé.
_, noWide = Engine.render source, wideWidth, {
  targetlines: #wideBase + 1
  targetlines_max_scale: 1
}
assert #noWide == #wideBase, "borne haute 1 : dilatation malgré tout"
assert not Engine.targetlines_achieved, "borne haute 1 : cible signalée"

-- Borne basse trop haute : aucune cible, rendu normal exact.
fallbackSvg, fallbackLines = render {
  targetlines: baseCount - 1
  targetlines_min_scale: 0.99
}
assert #fallbackLines == baseCount, "borne ignorée : cible atteinte"
assert not Engine.targetlines_achieved, "borne ignorée : cible signalée"
assert Engine.lyric_width_scale == 1, "repli : échelle non normale"
assert fallbackSvg == baseSvg, "repli : SVG différent du rendu normal"

-- Cible hors d'atteinte : rendu normal.
unreachableSvg, unreachableLines = render { targetlines: 1 }
assert #unreachableLines == baseCount, "cible impossible atteinte"
assert not Engine.targetlines_achieved, "cible impossible signalée"
assert unreachableSvg == baseSvg, "cible impossible : SVG modifié"

-- Cible égale au rendu normal : échelle 1 et SVG identique.
sameSvg, sameLines = render { targetlines: baseCount }
assert #sameLines == baseCount, "cible égale : lignes changées"
assert Engine.targetlines_achieved, "cible égale non signalée"
assert Engine.lyric_width_scale == 1, "cible égale : échelle changée"
assert sameSvg == baseSvg, "cible égale : SVG changé"

-- Nombre de passes borné par l'option.
render { targetlines: baseCount - 1, targetlines_max_passes: 3 }
assert Engine.targetlines_passes <= 3, "trop de passes : #{Engine.targetlines_passes}"

-- Les bornes passées élargissent la plage du setter ; sans elles, la plage
-- par défaut 0,9–1,1 reste appliquée.
ctxt = E.ChantContext.new!
ctxt\setLyricWidthScale 0.93, { 0.93, 1.0 }
assert ctxt.lyricWidthScale == 0.93, "borne basse non appliquée"
ctxt\setLyricWidthScale 0.93
assert ctxt.lyricWidthScale == 0.93, "plage par défaut changée"

-- Option vide ou invalide : ignorée, rendu normal.
assert (render { targetlines: {} }) == baseSvg, "option vide non ignorée"
assert (render { targetlines: "x" }) == baseSvg, "option invalide non ignorée"

print "targetlines_spec: ok"
