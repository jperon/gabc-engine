-- Rubriques implicites : « Ps. », « T. P. », « ij. »… sont balisées en
-- italique par le transcripteur mais ne font pas partie du texte chanté ;
-- rubric_italics (défaut true) les colore comme <c> à la gravure, sans
-- réécrire le GABC ni changer l'italique. Voir docs/agents/rubrics.md.

init = require "exsurge.init"
rubrics = require "exsurge.rubrics"

-- Tous les tspans (attributs, texte) d'un SVG, dans l'ordre.
tspans = (svg) ->
  out = {}
  for attrs, text in svg\gmatch "<tspan([^>]*)>([^<]*)</tspan>"
    out[#out + 1] = { :attrs, :text }
  out

find = (list, text) ->
  for item in *list
    return item if item.text == text
  nil

rubricColor = "#d00"
hasFill = (item) -> item != nil and item.attrs\match("fill:%s*" .. rubricColor) != nil

SOURCE = [[name: Rubriques;
%%
(c4) <i>Ps.</i> Con(g)fi(hj)te(h) (::)
]]
svg = init.render_svg SOURCE, 400, {}
spans = tspans svg
ps = find spans, "Ps."
assert ps, "Ps. doit être gravé"
assert hasFill(ps), "Ps. doit être rouge: #{ps.attrs}"
assert (ps.attrs\match "font%-style:%s*italic"), "l'italique du transcripteur est conservé"
con = find spans, " Con"
assert con, "la parole chantée de la même syllabe est gravée"
assert not hasFill(con), "la parole chantée reste noire: #{con.attrs}"

-- Le rouge ne vient que de la rubrique : un seul fill de rubrique par tspan.
for item in *spans
  n = select 2, item.attrs\gsub(rubricColor, "")
  assert n <= 1, "double coloration dans #{item.attrs}"

-- 2. rubric_italics = false : la rubrique reste noire, l'italique demeure.
plain = tspans init.render_svg SOURCE, 400, { rubric_italics: false }
psPlain = find plain, "Ps."
assert psPlain, "Ps. doit être gravé sans l'option"
assert not hasFill(psPlain), "rubric_italics: false doit laisser Ps. noir: #{psPlain.attrs}"
assert (psPlain.attrs\match "font%-style:%s*italic"), "l'italique reste"

-- 3. Un texte chanté en italique (<i>gloria</i>) n'est pas une rubrique.
SUNG = [[name: Témoin;
%%
(c4) a(f) <i>gloria</i>() b(g) (::)
]]
sung = tspans init.render_svg SUNG, 400, {}
gloria = find sung, "gloria"
assert gloria, "gloria doit être gravé"
assert not hasFill(gloria), "un texte chanté italique reste noir: #{gloria.attrs}"
assert (gloria.attrs\match "font%-style:%s*italic"), "l'italique du chant reste"

-- 4. <c> explicite : rouge déjà posé, pas de double coloration.
EXPLICIT = [[name: Rubrique explicite;
%%
(c4) <c>Ps.</c> Con(g)fi(h) (::)
]]
explicit = tspans init.render_svg EXPLICIT, 400, {}
psExplicit = find explicit, "Ps."
assert psExplicit, "Ps. explicite doit être gravé"
assert hasFill(psExplicit), "<c>Ps.</c> doit rester rouge"
n = select 2, psExplicit.attrs\gsub(rubricColor, "")
assert n == 1, "un <c> explicite ne doit pas être recoloré: #{psExplicit.attrs}"
assert not (find(explicit, "Ps.").attrs\match "font%-style:%s*italic"),
  "<c>Ps.</c> n'ajoute pas d'italique"

-- 5. Détection fermée : hors liste, rien n'est coloré ; « vel » suivi d'une
-- lettre n'est pas une rubrique.
assert rubrics.headRange("Ps. Con") != nil, "Ps. doit être détecté"
assert rubrics.headRange("* ij.~{~}") != nil, "le signe de chœur précède ij."
assert rubrics.headRange(rubrics.stripTags("<i>ij.</i>")) != nil, "les balises sont retirées"
assert rubrics.headRange("In fine : aurum") != nil, "In fine doit être détecté"
assert rubrics.headRange("Extra T. P. d{í}ci") != nil, "Extra T. P. doit être détecté"
assert rubrics.headRange("velut") == nil, "vel suivi d'une lettre n'est pas une rubrique"
assert rubrics.headRange("Psalmo") == nil, "Ps. suivi d'une lettre n'est pas une rubrique"
assert rubrics.headRange("gloria") == nil, "un mot chanté n'est pas une rubrique"
assert rubrics.headRange("Or : ") == nil, "hors liste fermée, rien n'est détecté"
assert rubrics.headRange("") == nil, "pas de rubrique dans un texte vide"

-- 6. Orthographe 1962 : « ij. » y devient « ii. » (et « iij. » → « iii. »).
-- La détection se fait sur le numéral normalisé (j → i), donc les deux
-- orthographes sont reconnues par la même entrée de la liste.
assert rubrics.normalizeAbbreviation("ij.") == "ii.", "normalisation de ij."
assert rubrics.normalizeAbbreviation("iij.") == "iii.", "normalisation de iij."
assert rubrics.normalizeAbbreviation("Ps.") == "Ps.", "un non-numéral n'est pas normalisé"
for spelling in *{ "ij.", "ii.", "iij.", "iii." }
  assert rubrics.headRange("* #{spelling}~{~}") != nil, "#{spelling} doit être détecté"
  assert rubrics.headRange(rubrics.stripTags("<i>#{spelling}</i>")) != nil,
    "#{spelling} balisé doit être détecté"
assert rubrics.headRange("iiij.") == nil, "iiij. n'est pas dans la liste fermée"
assert rubrics.headRange("iis.") == nil, "iis. n'est pas un numéral romain de la liste"
-- Gravure : « ii. » (orthographe 1962) sort rouge comme « ij. ».
for spelling in *{ "ii.", "ij." }
  source = "name: Rubriques 1962;\n%%\n(c4) <i>#{spelling}</i> Con(g)fi(hj)te(h) (::)\n"
  item = find tspans(init.render_svg source, 400, {}), spelling
  assert item, "#{spelling} doit être gravé"
  assert hasFill(item), "#{spelling} doit être rouge: #{item.attrs}"
  assert (item.attrs\match "font%-style:%s*italic"), "l'italique de #{spelling} est conservé"

print "rubric_italics_spec: ok"
