local init = require("exsurge.init")
local rubrics = require("exsurge.rubrics")
local tspans
tspans = function(svg)
  local out = { }
  for attrs, text in svg:gmatch("<tspan([^>]*)>([^<]*)</tspan>") do
    out[#out + 1] = {
      attrs = attrs,
      text = text
    }
  end
  return out
end
local find
find = function(list, text)
  for _index_0 = 1, #list do
    local item = list[_index_0]
    if item.text == text then
      return item
    end
  end
  return nil
end
local rubricColor = "#d00"
local hasFill
hasFill = function(item)
  return item ~= nil and item.attrs:match("fill:%s*" .. rubricColor) ~= nil
end
local SOURCE = [[name: Rubriques;
%%
(c4) <i>Ps.</i> Con(g)fi(hj)te(h) (::)
]]
local svg = init.render_svg(SOURCE, 400, { })
local spans = tspans(svg)
local ps = find(spans, "Ps.")
assert(ps, "Ps. doit être gravé")
assert(hasFill(ps), "Ps. doit être rouge: " .. tostring(ps.attrs))
assert((ps.attrs:match("font%-style:%s*italic")), "l'italique du transcripteur est conservé")
local con = find(spans, " Con")
assert(con, "la parole chantée de la même syllabe est gravée")
assert(not hasFill(con), "la parole chantée reste noire: " .. tostring(con.attrs))
for _index_0 = 1, #spans do
  local item = spans[_index_0]
  local n = select(2, item.attrs:gsub(rubricColor, ""))
  assert(n <= 1, "double coloration dans " .. tostring(item.attrs))
end
local plain = tspans(init.render_svg(SOURCE, 400, {
  rubric_italics = false
}))
local psPlain = find(plain, "Ps.")
assert(psPlain, "Ps. doit être gravé sans l'option")
assert(not hasFill(psPlain), "rubric_italics: false doit laisser Ps. noir: " .. tostring(psPlain.attrs))
assert((psPlain.attrs:match("font%-style:%s*italic")), "l'italique reste")
local SUNG = [[name: Témoin;
%%
(c4) a(f) <i>gloria</i>() b(g) (::)
]]
local sung = tspans(init.render_svg(SUNG, 400, { }))
local gloria = find(sung, "gloria")
assert(gloria, "gloria doit être gravé")
assert(not hasFill(gloria), "un texte chanté italique reste noir: " .. tostring(gloria.attrs))
assert((gloria.attrs:match("font%-style:%s*italic")), "l'italique du chant reste")
local EXPLICIT = [[name: Rubrique explicite;
%%
(c4) <c>Ps.</c> Con(g)fi(h) (::)
]]
local explicit = tspans(init.render_svg(EXPLICIT, 400, { }))
local psExplicit = find(explicit, "Ps.")
assert(psExplicit, "Ps. explicite doit être gravé")
assert(hasFill(psExplicit), "<c>Ps.</c> doit rester rouge")
local n = select(2, psExplicit.attrs:gsub(rubricColor, ""))
assert(n == 1, "un <c> explicite ne doit pas être recoloré: " .. tostring(psExplicit.attrs))
assert(not (find(explicit, "Ps.").attrs:match("font%-style:%s*italic")), "<c>Ps.</c> n'ajoute pas d'italique")
assert(rubrics.headRange("Ps. Con") ~= nil, "Ps. doit être détecté")
assert(rubrics.headRange("* ij.~{~}") ~= nil, "le signe de chœur précède ij.")
assert(rubrics.headRange(rubrics.stripTags("<i>ij.</i>")) ~= nil, "les balises sont retirées")
assert(rubrics.headRange("In fine : aurum") ~= nil, "In fine doit être détecté")
assert(rubrics.headRange("Extra T. P. d{í}ci") ~= nil, "Extra T. P. doit être détecté")
assert(rubrics.headRange("velut") == nil, "vel suivi d'une lettre n'est pas une rubrique")
assert(rubrics.headRange("Psalmo") == nil, "Ps. suivi d'une lettre n'est pas une rubrique")
assert(rubrics.headRange("gloria") == nil, "un mot chanté n'est pas une rubrique")
assert(rubrics.headRange("Or : ") == nil, "hors liste fermée, rien n'est détecté")
assert(rubrics.headRange("") == nil, "pas de rubrique dans un texte vide")
assert(rubrics.normalizeAbbreviation("ij.") == "ii.", "normalisation de ij.")
assert(rubrics.normalizeAbbreviation("iij.") == "iii.", "normalisation de iij.")
assert(rubrics.normalizeAbbreviation("Ps.") == "Ps.", "un non-numéral n'est pas normalisé")
local _list_0 = {
  "ij.",
  "ii.",
  "iij.",
  "iii."
}
for _index_0 = 1, #_list_0 do
  local spelling = _list_0[_index_0]
  assert(rubrics.headRange("* " .. tostring(spelling) .. "~{~}") ~= nil, tostring(spelling) .. " doit être détecté")
  assert(rubrics.headRange(rubrics.stripTags("<i>" .. tostring(spelling) .. "</i>")) ~= nil, tostring(spelling) .. " balisé doit être détecté")
end
assert(rubrics.headRange("iiij.") == nil, "iiij. n'est pas dans la liste fermée")
assert(rubrics.headRange("iis.") == nil, "iis. n'est pas un numéral romain de la liste")
local _list_1 = {
  "ii.",
  "ij."
}
for _index_0 = 1, #_list_1 do
  local spelling = _list_1[_index_0]
  local source = "name: Rubriques 1962;\n%%\n(c4) <i>" .. tostring(spelling) .. "</i> Con(g)fi(hj)te(h) (::)\n"
  local item = find(tspans(init.render_svg(source, 400, { })), spelling)
  assert(item, tostring(spelling) .. " doit être gravé")
  assert(hasFill(item), tostring(spelling) .. " doit être rouge: " .. tostring(item.attrs))
  assert((item.attrs:match("font%-style:%s*italic")), "l'italique de " .. tostring(spelling) .. " est conservé")
end
return print("rubric_italics_spec: ok")
