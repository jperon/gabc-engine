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
return print("versicle_spec: ok")
