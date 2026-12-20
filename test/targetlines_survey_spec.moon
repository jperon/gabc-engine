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
