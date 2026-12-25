-- Versicules (℣./℟.) : trois formules du Liber Usualis 1961, une ligne,
-- terminaison (::), sans balise de style ni barre interne.
-- Sources : LU p. 118 (n° 1 festif, n° 2 simple ; exemples notés pp. 374,
-- 381, 389), pp. 630, 658, 1785, 1804 (ton funèbre), mélisme festif des
-- chants 900091–900096.

tones = require "gabc_tones"

invariants = (gabc, clef, label) ->
  assert type(gabc) == "string", "#{label} : GABC absent"
  assert (gabc\sub(1, #clef + 2) == "(#{clef})"), "#{label} : clé #{clef} attendue"
  assert ((gabc\sub(-4)) == "(::)"), "#{label} : doit finir par (::)"
  assert not (gabc\find("(,)", 1, true)), "#{label} : (,) interne interdit"
  assert not (gabc\find("(;)", 1, true)), "#{label} : (;) interne interdit"
  assert not (gabc\find("<b>", 1, true)), "#{label} : balise <b> interdite"
  assert not (gabc\find("<i>", 1, true)), "#{label} : balise <i> interdite"

checked = (text, kind, expected, clef) ->
  gabc, err = tones.versicle text, kind
  assert gabc, "#{kind} « #{text} » : erreur #{tostring err}"
  invariants gabc, clef, "#{kind} « #{text} »"
  assert gabc == expected,
    "#{kind} « #{text} » : obtenu #{gabc}, attendu #{expected}"
  gabc

suffix = (text, kind, tail, clef) ->
  gabc, err = tones.versicle text, kind
  assert gabc, "#{kind} « #{text} » : erreur #{tostring err}"
  invariants gabc, clef, "#{kind} « #{text} »"
  assert (gabc\sub(-#tail)) == tail,
    "#{kind} « #{text} » : obtenu #{gabc}, suffixe attendu #{tail}"
  gabc

-- 1. Ton festif : ténor h partout sauf la dernière syllabe, mélisme
-- g_'hvGF'Efgf. (épisèmes verticaux du LU), quel que soit l'accent.
fest = checked "Tamquam sponsus.", "festivus",
  "(c3)Tam(h)quam(h) spon(h)sus.(g_'hvGF'Efgf.) (::)", "c3"
assert (fest\find("g_'hvGF'Efgf.", 1, true)), "festivus : mélisme attendu"

-- 2. Ton simple : dernier accent sur h, syllabes suivantes sur f, finale f.
suffix "Dómine super nos", "simplex", "su(h)per(f) nos.(f.) (::)", "c3"
suffix "sperávimus in te", "simplex", "in(h) te.(f.) (::)", "c3"
suffix "in Jerúsalem", "simplex", "rú(h)sa(f)lem.(f.) (::)", "c3"
suffix "prævéniet te", "simplex", "et(h) te.(f.) (::)", "c3"
checked "Jesus", "simplex", "(c3)Je(h)sus.(f.) (::)", "c3"
suffix "Allelúja", "simplex", "lú(h)ja.(f.) (::)", "c3"
-- Le découpage de parse_verse est conservé pour « allelúia » (pas de j) :
-- l'hiatus du i donne le connecteur existant, la finale reste f.
suffix "allelúia.", "simplex", "lú-(h)ia.(f.) (::)", "c3"
-- Proparoxyton : accent sur h, les deux syllabes suivantes sur f.
checked "Génitrix.", "simplex", "(c3)Gé(h)ni(f)trix.(f.) (::)", "c3"

-- 3. Ton funèbre : préparatoires i' puis h, accent g' / pénultième g /
-- finale g., ou paroxyton accent g. et finale g.
checked "A porta ínferi.", "funebris",
  "(c4)A(h) por(i')ta(h) ín(g')fe(g)ri.(g.) (::)", "c4"
checked "Avertántur retrórsum, et erubéscant.", "funebris",
  "(c4)A(h)ver(h)tán(h)tur(h) re(h)trór(h)sum,(h) et(h) e(i')ru(h)bés(g.)cant.(g.) (::)", "c4"
suffix "Audívi vocem de cælo dicéntem mihi.", "funebris",
  "di(h)cén(i')tem(h) mi(g.)hi.(g.) (::)", "c4"
-- Moins de deux syllabes avant l'accent : h juste avant l'accent seulement.
checked "Amáre.", "funebris", "(c4)A(h)má(g.)re.(g.) (::)", "c4"

-- 4. Verset d'une seule syllabe : la syllabe prend la note finale.
checked "Rex.", "festivus", "(c3)Rex.(g_'hvGF'Efgf.) (::)", "c3"
checked "Rex.", "simplex", "(c3)Rex.(f.) (::)", "c3"
checked "Rex.", "funebris", "(c4)Rex.(g.) (::)", "c4"

-- 5. Virgule dans le texte : elle reste ponctuation, sans barre (,) ajoutée.
gabc_comma = suffix "Dómine, super nos", "simplex",
  "su(h)per(f) nos.(f.) (::)", "c3"
assert (gabc_comma\find("ne,", 1, true)), "virgule conservée dans le texte"

-- 6. Erreurs : type inconnu ou texte vide renvoient nil et un message.
bad, err = tones.versicle "Tamquam sponsus.", "inconnu"
assert bad == nil and type(err) == "string" and err\find("inconnu", 1, true),
  "type inconnu : #{tostring err}"
empty, err2 = tones.versicle "", "simplex"
assert empty == nil and type(err2) == "string" and err2\find("vide", 1, true),
  "texte vide : #{tostring err2}"

-- 7. Le GABC produit est accepté par le moteur (mélisme g_'hvGF'Efgf. compris).
require("gabc_env").set require "gabc_pure"
engine = require "gabc_engine"
for kind, text in pairs {
    festivus: "Tamquam sponsus."
    simplex: "Dómine super nos"
    funebris: "A porta ínferi."
}
  gabc = assert tones.versicle text, kind
  ok, svg, _, render_err = pcall engine.render, gabc, 400, {}
  assert ok and svg and #svg > 0 and not render_err,
    "rendu gabc_engine #{kind} : #{tostring(svg)} #{tostring(render_err)}"

print "versicle_spec: ok"
