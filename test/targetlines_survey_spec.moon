-- Sonde targetlines : série des nombres de systèmes atteignables dans les
-- bornes de largeur des paroles, avec pour chacun l'échelle la plus proche de
-- 1 qui l'atteint. La recherche pure est testée sur un rendu simulé ; un cas
-- réel du corpus vérifie la série N-1, N, N+1 et sa cohérence avec
-- targetlines appelé sur chaque cible.
package.path = "./?.lua;./?/init.lua;" .. package.path

Engine = require "gabc_engine"
require("gabc_env").set require "gabc_pure"

read = (path) ->
  f = assert io.open path, "rb"
  data = f\read "*a"
  f\close!
  data

-- Rendu simulé : `count_for(scale)` donne le nombre de systèmes, la liste des
-- échelles évaluées est consignée dans `log` quand il est fourni.
fake_render = (count_for, log) -> (scale) ->
  log[#log + 1] = scale if log
  count = count_for scale
  lines = {}
  for i = 1, count
    lines[i] = {}
  '<svg width="200" height="100"></svg>', lines

-- Rendu simulé étiqueté : `lines.tag` porte l'échelle, pour que le calcul des
-- bonnes coupures dépende de l'échelle sans toucher au SVG.
tagged_render = (count_for, log) -> (scale) ->
  svg, lines = fake_render(count_for, log) scale
  lines.tag = scale
  svg, lines

-- 8 sous 0,96 ; 9 entre 0,96 et 1,02 ; 10 au-dessus.
step = (scale) ->
  if scale < 0.96 then 8 elseif scale < 1.02 then 9 else 10

calls = {}
series, passes, base = Engine.survey_series (fake_render step, calls),
  1, 0.94, 1.04, 24
assert #series == 3, "série incomplète : #{#series}"
assert series[1].lines == 8 and series[2].lines == 9 and series[3].lines == 10,
  "comptes non triés"
-- Chaque compte garde l'échelle la plus proche de 1 : la borne haute du
-- plateau 8, l'ancre exacte pour 9, la borne basse du plateau 10.
assert series[1].scale > 0.959 and series[1].scale < 0.96,
  "échelle de 8 : #{series[1].scale}"
assert series[2].scale == 1, "échelle de 9 : #{series[2].scale}"
assert series[3].scale >= 1.02 and series[3].scale < 1.021,
  "échelle de 10 : #{series[3].scale}"
assert series[1].width == 200 and series[1].height == 100,
  "taille du SVG absente"
assert base.count == 9 and base.svg, "évaluation de base absente"
assert passes == #calls and passes <= 24, "passes #{passes} / appels #{#calls}"

-- Déterministe : mêmes évaluations, même série.
again, againPasses = Engine.survey_series (fake_render step), 1, 0.94, 1.04, 24
assert againPasses == passes, "passes non déterministes"
for i = 1, #series
  assert again[i].lines == series[i].lines and again[i].scale == series[i].scale,
    "série non déterministe au rang #{i}"

-- Budget borné : jamais plus de rendus que demandé.
_, limited = Engine.survey_series (fake_render step), 1, 0.94, 1.04, 5
assert limited <= 5, "budget dépassé : #{limited}"

-- Compte constant : un seul point, l'ancre 1 (base, lo, hi).
flat, flatPasses = Engine.survey_series (fake_render (-> 7)), 1, 0.94, 1.04, 24
assert #flat == 1 and flat[1].lines == 7 and flat[1].scale == 1,
  "compte constant mal sondé"
assert flatPasses == 3, "passes du compte constant : #{flatPasses}"

-- Échec de rendu : propagé, pas de série partielle silencieuse.
failed, _, failedBase, failure = Engine.survey_series (-> nil, nil, "échec"),
  1, 0.94, 1.04, 24
assert failed == nil and failedBase == nil and failure == "échec",
  "échec non propagé"

-- Variantes de barres : option à 0, la série reste exactement celle
-- d'aujourd'hui, sans champ ajouté, même quand une fonction de bonnes coupures
-- est fournie.
zero_breaks_calls = 0
zero_breaks = (svg, lines) ->
  zero_breaks_calls += 1
  { 1, 2 }
zero = Engine.survey_series (tagged_render step), 1, 0.94, 1.04, 24,
  zero_breaks, 0, 11
assert #zero == #series, "variantes à 0 : série changée (#{#zero})"
for i = 1, #series
  assert zero[i].lines == series[i].lines and zero[i].scale == series[i].scale,
    "variantes à 0 : entrée #{i} changée"
  assert zero[i].breaks == nil and zero[i].extra == nil,
    "variantes à 0 : champ ajouté à l'entrée #{i}"
assert zero_breaks_calls == 0, "variantes à 0 : bonnes coupures évaluées"

-- Compte constant, étiqueté : la grille d'échantillon couvre toutes les
-- échelles, les règles de coupure peuvent donc dépendre finement de l'échelle.
flat_render = tagged_render -> 7

-- À 1, l'entrée supplémentaire est celle qui a le plus de bonnes coupures en
-- tout, pas la plus proche de 1 : la borne basse en donne trois, la haute deux.
many_at_low = (svg, lines) ->
  return { 1, 2, 3 } if lines.tag < 0.97
  return { 1, 2 } if lines.tag >= 1.03
  {}
one, _ = Engine.survey_series flat_render, 1, 0.94, 1.04, 24, many_at_low, 1, 11
assert #one == 2, "variantes à 1 : #{#one} entrées"
assert one[1].lines == 7 and one[1].scale == 1 and one[1].breaks == 0 and
  one[1].extra == nil, "variantes à 1 : entrée de base changée"
assert one[2].lines == 7 and one[2].extra == true, "variantes à 1 : pas d'extra"
-- Trois coupures en tout, et à égalité l'échelle la plus proche de 1.
assert one[2].scale >= 0.96 and one[2].scale < 0.961,
  "variantes à 1 : échelle de l'extra #{one[2].scale}"
assert one[2].breaks == 3, "variantes à 1 : coupures de l'extra #{one[2].breaks}"

-- L'échantillon a son propre budget : le raffinement peut épuiser
-- surveymaxpasses sans couper la grille (sinon l'échelle 1,03 manquerait).
budget_breaks = (svg, lines) ->
  return { 1, 2 } if lines.tag >= 1.03
  return { 1 } if lines.tag < 0.97
  {}
limited_variants, _ = Engine.survey_series flat_render, 1, 0.94, 1.04, 5,
  budget_breaks, 1, 11
assert #limited_variants == 2 and limited_variants[2].scale >= 1.03,
  "variantes : l'échantillon est coupé par le budget du raffinement"

-- À 3, couverture gloutonne : à chaque tour, parmi celles qui apportent une
-- coupure neuve, celle qui en a le plus en tout (pas celle qui est la plus
-- proche de 1) ; puis arrêt quand rien de neuf, avant la limite.
greedy_breaks = (svg, lines) ->
  scale = lines.tag
  return { 1, 2, 3 } if scale >= 1.04
  return { 1, 4 } if scale < 0.95
  return { 4 } if scale < 0.96
  return { 1, 2 } if scale < 0.97
  {}
greedy_calls = {}
greedy, greedyPasses = Engine.survey_series (tagged_render (-> 7), greedy_calls),
  1, 0.94, 1.04, 24, greedy_breaks, 3, 11
assert #greedy == 3, "couverture gloutonne : #{#greedy} entrées"
assert greedy[1].scale == 1 and greedy[1].extra == nil, "couverture : base"
assert greedy[2].scale >= 1.04 and greedy[2].breaks == 3,
  "couverture : 1er choix #{greedy[2].scale}"
assert greedy[3].scale >= 0.94 and greedy[3].scale < 0.95 and greedy[3].breaks == 2,
  "couverture : 2e choix #{greedy[3].scale}"
assert greedyPasses == #greedy_calls, "couverture : passes #{greedyPasses} / appels #{#greedy_calls}"

-- À égalité de coupures et de distance à 1, la plus petite échelle gagne :
-- 0,5 et 1,5 sont à exactement 0,5 de 1.
tie_breaks = (svg, lines) ->
  return { 6 } if lines.tag == 0.5 or lines.tag == 1.5
  {}
tie = Engine.survey_series flat_render, 1, 0.5, 1.5, 24, tie_breaks, 1, 3
assert #tie == 2 and tie[2].scale == 0.5,
  "égalité non départagée par la plus petite échelle : #{tie[2] and tie[2].scale}"

-- Déterministe : deux appels donnent la même série, champ pour champ.
again_greedy = Engine.survey_series (tagged_render (-> 7)), 1, 0.94, 1.04, 24,
  greedy_breaks, 3, 11
assert #again_greedy == #greedy, "couverture non déterministe"
for i = 1, #greedy
  assert again_greedy[i].lines == greedy[i].lines and
    again_greedy[i].scale == greedy[i].scale and
    again_greedy[i].breaks == greedy[i].breaks and
    again_greedy[i].extra == greedy[i].extra,
    "couverture non déterministe au rang #{i}"

-- Cas réel : ad te levavi à 180 unités, 12 systèmes à l'échelle 1 ; 11 et 13
-- sont atteignables dans les bornes par défaut du corpus.
source = read "test/corpus/ad-te-levavi-optimal.gabc"
width = 180
started = os.clock()
series, passes = Engine.line_counts source, width, {
  targetlines_min_scale: 0.94
  targetlines_max_scale: 1.03
  survey_max_passes: 24
}
elapsed = os.clock! - started
assert Engine.targetlines_series == series, "série non exposée par line_counts"
byCount = {}
for entry in *series
  byCount[entry.lines] = entry
assert byCount[12], "N (12) absent"
assert byCount[11], "N-1 (11) absent"
assert byCount[13], "N+1 (13) absent"
assert byCount[12].scale == 1, "N n'est pas à l'échelle 1"
assert byCount[11].scale >= 0.94 and byCount[11].scale < 0.96,
  "échelle de N-1 : #{byCount[11].scale}"
assert byCount[13].scale > 1.02 and byCount[13].scale <= 1.03,
  "échelle de N+1 : #{byCount[13].scale}"
assert passes <= 24, "passes réelles : #{passes}"

-- Cohérence : targetlines atteint réellement chaque compte de la série.
for target in *{ 11, 12, 13 }
  Engine.render source, width, {
    targetlines: target
    targetlines_min_scale: 0.94
    targetlines_max_scale: 1.03
  }
  assert Engine.targetlines_achieved, "targetlines #{target} non atteint"
  assert Engine.line_count == target,
    "targetlines #{target} a donné #{Engine.line_count}"

print string.format("targetlines_survey_spec: ok (%d passes, %.2fs)", passes, elapsed)
