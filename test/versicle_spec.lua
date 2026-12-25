local tones = require("gabc_tones")
local invariants
invariants = function(gabc, clef, label)
  assert(type(gabc) == "string", tostring(label) .. " : GABC absent")
  assert((gabc:sub(1, #clef + 2) == "(" .. tostring(clef) .. ")"), tostring(label) .. " : clé " .. tostring(clef) .. " attendue")
  assert(((gabc:sub(-4)) == "(::)"), tostring(label) .. " : doit finir par (::)")
  assert(not (gabc:find("(,)", 1, true)), tostring(label) .. " : (,) interne interdit")
  assert(not (gabc:find("(;)", 1, true)), tostring(label) .. " : (;) interne interdit")
  assert(not (gabc:find("<b>", 1, true)), tostring(label) .. " : balise <b> interdite")
  return assert(not (gabc:find("<i>", 1, true)), tostring(label) .. " : balise <i> interdite")
end
local checked
checked = function(text, kind, expected, clef)
  local gabc, err = tones.versicle(text, kind)
  assert(gabc, tostring(kind) .. " « " .. tostring(text) .. " » : erreur " .. tostring(tostring(err)))
  invariants(gabc, clef, tostring(kind) .. " « " .. tostring(text) .. " »")
  assert(gabc == expected, tostring(kind) .. " « " .. tostring(text) .. " » : obtenu " .. tostring(gabc) .. ", attendu " .. tostring(expected))
  return gabc
end
local suffix
suffix = function(text, kind, tail, clef)
  local gabc, err = tones.versicle(text, kind)
  assert(gabc, tostring(kind) .. " « " .. tostring(text) .. " » : erreur " .. tostring(tostring(err)))
  invariants(gabc, clef, tostring(kind) .. " « " .. tostring(text) .. " »")
  assert((gabc:sub(-#tail)) == tail, tostring(kind) .. " « " .. tostring(text) .. " » : obtenu " .. tostring(gabc) .. ", suffixe attendu " .. tostring(tail))
  return gabc
end
local solemnis_invariants
solemnis_invariants = function(gabc, label)
  assert(type(gabc) == "string", tostring(label) .. " : GABC absent")
  assert((gabc:sub(1, 4) == "(c3)"), tostring(label) .. " : clé c3 attendue")
  assert(((gabc:sub(-4)) == "(::)"), tostring(label) .. " : doit finir par (::)")
  assert(not (gabc:find("|", 1, true)), tostring(label) .. " : barre | interdite")
  assert(not (gabc:find("(;)", 1, true)), tostring(label) .. " : (;) interne interdit")
  assert(not (gabc:find("<b>", 1, true)), tostring(label) .. " : balise <b> interdite")
  assert(not (gabc:find("<i>", 1, true)), tostring(label) .. " : balise <i> interdite")
  local first_bar = gabc:find("(,)", 1, true)
  assert(first_bar, tostring(label) .. " : barre (,) absente")
  return assert(not (gabc:find("(,)", first_bar + 3, true)), tostring(label) .. " : plusieurs barres (,)")
end
local solemnis_checked
solemnis_checked = function(text, expected)
  local gabc, err = tones.versicle(text, "solemnis")
  assert(gabc, "solemnis « " .. tostring(text) .. " » : erreur " .. tostring(tostring(err)))
  solemnis_invariants(gabc, "solemnis « " .. tostring(text) .. " »")
  assert(gabc == expected, "solemnis « " .. tostring(text) .. " » : obtenu " .. tostring(gabc) .. ", attendu " .. tostring(expected))
  return gabc
end
local fest = checked("Tamquam sponsus.", "festivus", "(c3)Tam(h)quam(h) spon(h)sus.(g_'hvGF'Efgf.) (::)", "c3")
assert((fest:find("g_'hvGF'Efgf.", 1, true)), "festivus : mélisme attendu")
suffix("Dómine super nos", "simplex", "su(h)per(f) nos.(f.) (::)", "c3")
suffix("sperávimus in te", "simplex", "in(h) te.(f.) (::)", "c3")
suffix("in Jerúsalem", "simplex", "rú(h)sa(f)lem.(f.) (::)", "c3")
suffix("prævéniet te", "simplex", "et(h) te.(f.) (::)", "c3")
checked("Jesus", "simplex", "(c3)Je(h)sus.(f.) (::)", "c3")
suffix("Allelúja", "simplex", "lú(h)ja.(f.) (::)", "c3")
suffix("allelúia.", "simplex", "lú-(h)ia.(f.) (::)", "c3")
checked("Génitrix.", "simplex", "(c3)Gé(h)ni(f)trix.(f.) (::)", "c3")
checked("A porta ínferi.", "funebris", "(c4)A(h) por(i')ta(h) ín(g')fe(g)ri.(g.) (::)", "c4")
checked("Avertántur retrórsum, et erubéscant.", "funebris", "(c4)A(h)ver(h)tán(h)tur(h) re(h)trór(h)sum,(h) et(h) e(i')ru(h)bés(g.)cant.(g.) (::)", "c4")
suffix("Audívi vocem de cælo dicéntem mihi.", "funebris", "di(h)cén(i')tem(h) mi(g.)hi.(g.) (::)", "c4")
checked("Amáre.", "funebris", "(c4)A(h)má(g.)re.(g.) (::)", "c4")
checked("Rex.", "festivus", "(c3)Rex.(g_'hvGF'Efgf.) (::)", "c3")
checked("Rex.", "simplex", "(c3)Rex.(f.) (::)", "c3")
checked("Rex.", "funebris", "(c4)Rex.(g.) (::)", "c4")
local gabc_comma = suffix("Dómine, super nos", "simplex", "su(h)per(f) nos.(f.) (::)", "c3")
assert((gabc_comma:find("ne,", 1, true)), "virgule conservée dans le texte")
local bad, err = tones.versicle("Tamquam sponsus.", "inconnu")
assert(bad == nil and type(err) == "string" and err:find("inconnu", 1, true), "type inconnu : " .. tostring(tostring(err)))
local empty, err2 = tones.versicle("", "simplex")
assert(empty == nil and type(err2) == "string" and err2:find("vide", 1, true), "texte vide : " .. tostring(tostring(err2)))
require("gabc_env").set(require("gabc_pure"))
local engine = require("gabc_engine")
for kind, text in pairs({
  festivus = "Tamquam sponsus.",
  simplex = "Dómine super nos",
  funebris = "A porta ínferi."
}) do
  local gabc = assert(tones.versicle(text, kind))
  local ok, svg, _, render_err = pcall(engine.render, gabc, 400, { })
  assert(ok and svg and #svg > 0 and not render_err, "rendu gabc_engine " .. tostring(kind) .. " : " .. tostring(tostring(svg)) .. " " .. tostring(tostring(render_err)))
end
solemnis_checked("Notum fecit Dóminus, allelúja.", "(c3)No(h)tum(h) fe(h)cit(h) Dó(hi)mi(h)nus,(h_') (,) al(h)le(fe)lú(f_h)ja.(hiH'G/hih./ghG'FE'/fggf.) (::)")
solemnis_checked("Salutáre suum, allelúja.", "(c3)Sa(h)lu(h)tá(h)re(h) su-(hi)um,(h_') (,) al(h)le(fe)lú(f_h)ja.(hiH'G/hih./ghG'FE'/fggf.) (::)")
solemnis_checked("Reges Tharsis et ínsulæ | múnera ófferent.", "(c3)Re(h)ges(h) Thar(h)sis(h) et(h) ín(hi)su(h)læ(h_') (,) mú(h)ne(f')ra(e) óf(f_h)fe(h)rent.(hiH'G/hih./ghG'FE'/fggf.) (::)")
solemnis_checked("Reges Arabum et Saba | dona addúcent.", "(c3)Re(h)ges(h) A(h)ra(h)bum(h) et(h) Sa(hi)ba(h_') (,) do(h)na(f') ad(e)dú(f_h)cent.(hiH'G/hih./ghG'FE'/fggf.) (::)")
solemnis_checked("Exaltáta est | sancta Dei Génetrix.", "(c3)Ex(h)al(h)tá(hi)ta(h) est(h_') (,) sanc(h)ta(h) De-(f')i(e) Gé(f_h)ne(h)trix.(hiH'G/hih./ghG'FE'/fggf.) (::)")
solemnis_checked("Super choros Angelórum | ad cæléstia regna.", "(c3)Su(h)per(h) cho(h)ros(h) An(h)ge(h)ló(hi)rum(h_') (,) ad(h) cæ(h)lés(h)ti-(f')a(e) re(f_h)gna.(hiH'G/hih./ghG'FE'/fggf.) (::)")
solemnis_checked("Exsultábunt Sancti | in glória.", "(c3)Ex(h)sul(h)tá(h)bunt(h) Sanc(hi)ti(h_') (,) in(fe) gló(f_h)ri-(h)a.(hiH'G/hih./ghG'FE'/fggf.) (::)")
solemnis_checked("De fóntibus | Salvatóris.", "(c3)De(h) fón(hi)ti(h)bus(h_') (,) Sal(f')va(e)tó(f_h)ris.(hiH'G/hih./ghG'FE'/fggf.) (::)")
solemnis_checked("Tóllite jugum meum super vos | et díscite a me.", "(c3)Tól(h)li(h)te(h) ju(h)gum(h) me-(h)um(h) su(hi)per(h) vos(h_') (,) et(h) dí(h)sci(f')te(e) a(f_h) me.(hiH'G/hih./ghG'FE'/fggf.) (::)")
solemnis_checked("Lætámini in Dómino, | et exsultáte justi.", "(c3)Læ(h)tá(h)mi(h)ni(h) in(h) Dó(hi)mi(h)no,(h_') (,) et(h) ex(h)sul(h)tá(f')te(e) jus(f_h)ti.(hiH'G/hih./ghG'FE'/fggf.) (::)")
solemnis_checked("Notum fecit Dóminus, allelúia.", "(c3)No(h)tum(h) fe(h)cit(h) Dó(hi)mi(h)nus,(h_') (,) al(h)le(fe)lú-(f_h)ia.(hiH'G/hih./ghG'FE'/fggf.) (::)")
solemnis_checked("Notum fecit Dóminus | allelúja.", "(c3)No(h)tum(h) fe(h)cit(h) Dó(hi)mi(h)nus(h_') (,) al(h)le(fe)lú(f_h)ja.(hiH'G/hih./ghG'FE'/fggf.) (::)")
local missing, missing_err = tones.versicle("Notum fecit Dóminus.", "solemnis")
assert(missing == nil and missing_err == "césure absente", "césure absente : " .. tostring(tostring(missing_err)))
local empty_member, member_err = tones.versicle(" | Notum fecit.", "solemnis")
assert(empty_member == nil and type(member_err) == "string" and member_err:find("vide", 1, true), "membre vide : " .. tostring(tostring(member_err)))
local short_member, short_err = tones.versicle("Rex | Dóminus.", "solemnis")
assert(short_member == nil and type(short_err) == "string" and short_err:find("deux syllabes", 1, true), "membre trop court : " .. tostring(tostring(short_err)))
for _, text in ipairs({
  "Notum fecit Dóminus, allelúja.",
  "Reges Tharsis et ínsulæ | múnera ófferent."
}) do
  local gabc = assert(tones.versicle(text, "solemnis"))
  local ok, svg, render_err
  ok, svg, _, render_err = pcall(engine.render, gabc, 400, { })
  assert(ok and svg and #svg > 0 and not render_err, "rendu gabc_engine solemnis « " .. tostring(text) .. " » : " .. tostring(tostring(svg)) .. " " .. tostring(tostring(render_err)))
end
return print("versicle_spec: ok")
