-- Rubriques : texte non chanté mêlé aux paroles (« Ps. », « T. P. », « ij. »,
-- « Non repetitur. »…). Le GABC les balise en italique ; rubric_italics
-- (défaut true) les colore comme <c> à la gravure, sans réécrire le GABC ni
-- changer l'italique. La détection est générique (exsurge/rubrics.moon) :
-- ponctuation finale de rubrique, texte entre parenthèses, ou texte sans
-- note. Voir docs/agents/rubrics.md.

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
(c4) a(f) <i>gloria</i>(g) b(g) (::)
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

-- 5. Détection générique : la forme de la rubrique, pas une liste.
assert rubrics.isRubricText("Ps.", false), "Ps. doit être détecté"
assert rubrics.isRubricText("T. P.", false), "T. P. doit être détecté"
assert rubrics.isRubricText("In fine :", false), "In fine doit être détecté"
assert rubrics.isRubricText("Extra T. P.", false), "Extra T. P. doit être détecté"
assert rubrics.isRubricText("ij.", false), "ij. doit être détecté"
assert rubrics.isRubricText("ii.", false), "ii. (orthographe 1962) doit être détecté"
assert rubrics.isRubricText("iij.", false), "iij. doit être détecté"
assert rubrics.isRubricText("Repetitur :", false), "Repetitur : doit être détecté"
assert rubrics.isRubricText("Omnes :", false), "Omnes : doit être détecté"
assert rubrics.isRubricText("(Non repetitur.)", false), "une rubrique entre parenthèses est détectée"
assert rubrics.isRubricText("Hic genuflectitur.", false), "annotation <alt> détectée"
assert rubrics.isRubricText("Metrum,", false), "abréviation suivie d'une virgule détectée"
assert not rubrics.isRubricText("velut", false), "un mot chanté n'est pas une rubrique"
assert not rubrics.isRubricText("Psalmo", false), "Ps. n'est pas un préfixe de mot"
assert not rubrics.isRubricText("gloria", false), "un mot chanté n'est pas une rubrique"
assert not rubrics.isRubricText("pro", false), "un fragment chanté n'est pas une rubrique"
assert not rubrics.isRubricText("", false), "pas de rubrique dans un texte vide"
-- Sans note, le texte n'est pas chanté : rubrique quelle que soit sa forme.
assert rubrics.isRubricText("vel", true), "vel isolé sans note est une rubrique"
assert rubrics.isRubricText("In", true), "mot de rubrique longue sans note"

-- 6. Accolades de centrage : elles disparaissent à la gravure, la forme reste.
for source in *{
  "name: Accolade;\n%%\n(c4) <i>{ij.}</i> Con(g)fi(h) (::)\n"
  "name: Accolade 2;\n%%\n(c4) <i>ij{.}</i> Con(g)fi(h) (::)\n"
  "name: Accolade 3;\n%%\n(c4) <i>i{j.}</i> Con(g)fi(h) (::)\n"
}
  item = find tspans(init.render_svg(source, 400, {})), "ij."
  assert item, "ij. avec accolades doit être gravé"
  assert hasFill(item), "ij. avec accolades doit être rouge: #{item.attrs}"

-- 7. « vel » attaché à une barre (aucune note) : rubrique.
VEL = [[name: Vel;
%%
(c3) Amen.(e.) <i>vel</i>(::)
]]
velItem = find tspans(init.render_svg(VEL, 400, {})), "vel"
assert velItem, "vel doit être gravé"
assert hasFill(velItem), "vel de fin de pièce doit être rouge: #{velItem.attrs}"

-- 8. Orthographe 1962 : « ij. » y devient « ii. » ; les deux sortent rouges.
for spelling in *{ "ij.", "ii.", "iij.", "iii." }
  source = "name: Rubriques 1962;\n%%\n(c4) <i>#{spelling}</i> Con(g)fi(hj)te(h) (::)\n"
  item = find tspans(init.render_svg source, 400, {}), spelling
  assert item, "#{spelling} doit être gravé"
  assert hasFill(item), "#{spelling} doit être rouge: #{item.attrs}"
  assert (item.attrs\match "font%-style:%s*italic"), "l'italique de #{spelling} est conservé"

-- 9. Rubrique longue : chaque mot sans note est une rubrique.
LONG = [[name: Rubrique longue;
%%
(c3) <i>In</i>() <i>fine</i>() : et(h) cre(h)di(h)dé(h)runt(h) (::)
]]
longSpans = tspans init.render_svg LONG, 400, {}
for word in *{ "In", "fine" }
  item = find longSpans, word
  assert item, "#{word} doit être gravé"
  assert hasFill(item), "#{word} de rubrique longue doit être rouge: #{item.attrs}"

-- 10. Fragment d'un mot chanté : « vir<i>tú</i>tis » reste noir.
FRAGMENT = [[name: Fragment;
%%
(c3) vir(h)<i>tú</i>(f)<i>tis</i>(gh) (::)
]]
fragmentSpans = tspans init.render_svg FRAGMENT, 400, {}
for word in *{ "tú", "tis" }
  item = find fragmentSpans, word
  assert item, "#{word} doit être gravé"
  assert not hasFill(item), "un fragment de mot chanté reste noir: #{item.attrs}"

-- 11. L'espace entre une rubrique et le signe suivant est préservé : un
-- tspan réduit à des espaces serait replié au rendu SVG sans xml:space.
GAP = [[name: Espace;
%%
(c4) <i>Omnes :</i> <sp>R/</sp>. V{e}(hvGF)ní(h)te,(gv.ff/ded.) (::)
]]
gapSvg = init.render_svg GAP, 400, {}
assert gapSvg\find('xml:space="preserve"', 1, true),
  "l'espace entre la rubrique et le signe doit être préservé"

-- 12. Ponctuation de la parole suivante : elle suit la couleur de la rubrique.
CONT = [[name: Continuation;
%%
(c3) <i>In</i>() <i>fine</i>() : et(h) cre(h)di(h)dé(h)runt(h) (::)
]]
contSpans = tspans init.render_svg CONT, 400, {}
colon = nil
for item in *contSpans
  colon = item if item.text\match "^: *$"
assert colon, "le « : » doit être gravé"
assert hasFill(colon), "le « : » après une rubrique doit être rouge: #{colon.attrs}"
for item in *contSpans
  if item.text\match "et"
    assert not hasFill(item), "le texte chanté « et » reste noir: #{item.attrs}"

-- 13. Rubrique entre parenthèses : placée à la fin du mélisme qu'elle suit.
rubricX = (source) ->
  for tag in init.render_svg(source, 400, {})\gmatch "<text[^>]*>.-</text>"
    if tag\find "Non repetitur", 1, true
      return tonumber tag\match ' x="([%d%.%-]+)"'
  nil
BEFORE = [[name: Avant mélisme;
%%
(c4) a(g) <i><v>(</v>Non repetitur.<v>)</v></i> b(h) (::)
]]
AFTER = [[name: Après mélisme;
%%
(c4) a(g) <i><v>(</v>Non repetitur.<v>)</v></i>(hghg) b(h) (::)
]]
xBefore = rubricX BEFORE
xAfter = rubricX AFTER
assert xBefore and xAfter, "la rubrique doit être gravée dans les deux cas"
assert xAfter > xBefore + 1,
  "la rubrique parenthésée doit suivre le mélisme (#{xAfter} > #{xBefore})"

-- 14. Taille des annotations <alt> : réglable, jamais agrandie par défaut.
altBaseline = (scale) ->
  opts = if scale then { rubricAltScale: scale } else {}
  svg = init.render_svg "name: Alt;\n%%\n(c4) <alt>Hic genuflectitur.</alt> Ve(g) (::)\n", 400, opts
  tag = svg\match '<text[^>]*class="aboveLinesText"[^>]*>'
  tonumber tag and tonumber tag\match ' y="([%-%d%.]+)"'
y1 = altBaseline 1
yHalf = altBaseline 0.5
assert y1 and yHalf, "l'annotation <alt> doit être gravée"
assert yHalf > y1, "une annotation plus petite descend vers la portée (#{yHalf} > #{y1})"

-- 15. Numéro de verset après le signe ℣./℟. : rouge comme le signe, dans la
-- police des paroles ; le texte chanté du même span reste noir.
VERSET = [[name: Numéro de verset;
%%
(c4) <sp>V/</sp>. 2. Qui(f) co(f)gi(e)ta(f)vé(f)runt(f.) (::)
]]
versetSpans = tspans init.render_svg VERSET, 400, {}
signe = nil
for item in *versetSpans
  signe = item if item.text == "V." or item.text == "℣."
assert signe, "le signe de verset doit être gravé"
assert hasFill(signe), "le signe de verset doit être rouge"
numero = find versetSpans, " 2."
assert numero, "le numéro de verset doit être gravé séparément: #{#versetSpans} tspans"
assert hasFill(numero), "le numéro de verset doit être rouge: #{numero.attrs}"
assert not (numero.attrs\match "Exsurge Characters"),
  "le numéro garde la police des paroles: #{numero.attrs}"
qui = find versetSpans, " Qui"
assert qui, "le texte chanté du même span est séparé"
assert not hasFill(qui), "le texte chanté reste noir: #{qui.attrs}"

-- Sans l'option, le numéro reste noir (comme les autres rubriques).
versetPlain = tspans init.render_svg VERSET, 400, { rubric_italics: false }
assert not hasFill(find(versetPlain, " 2.")),
  "rubric_italics: false doit laisser le numéro de verset noir"

-- Répons et numéro romain (« ℟. ij. ») : même règle, j de « ij. » compris.
RESPONS = [[name: Répons;
%%
(c4) <sp>R/</sp>. ij. Con(g)fi(h)te(h)bor(h) (::)
]]
responsSpans = tspans init.render_svg RESPONS, 400, {}
assert hasFill(find(responsSpans, " ij.")),
  "le numéro romain du répons doit être rouge"

-- Un numéro qui ne suit pas un signe de verset reste noir.
NOMBRE = [[name: Numéro isolé;
%%
(c4) a(f) 2. b(g) (::)
]]
for item in *tspans(init.render_svg(NOMBRE, 400, {}))
  if item.text\match "2%."
    assert not hasFill(item), "un numéro isolé reste noir: #{item.attrs}"

-- Règle pure : longueur du préfixe numéro de verset.
assert rubrics.verseNumberLength(" 2. Qui") == 3, "« 2. » : espace + chiffres + point"
assert rubrics.verseNumberLength("ij. Con") == 3, "« ij. » romain"
assert rubrics.verseNumberLength(" Qui") == nil, "pas de numéro"
assert rubrics.verseNumberLength(" 2 Qui") == nil, "le point est requis"

print "rubric_italics_spec: ok"
