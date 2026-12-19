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
(c4) a(f) <i>gloria</i>(g) b(g) (::)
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
assert(rubrics.isRubricText("Ps.", false), "Ps. doit être détecté")
assert(rubrics.isRubricText("T. P.", false), "T. P. doit être détecté")
assert(rubrics.isRubricText("In fine :", false), "In fine doit être détecté")
assert(rubrics.isRubricText("Extra T. P.", false), "Extra T. P. doit être détecté")
assert(rubrics.isRubricText("ij.", false), "ij. doit être détecté")
assert(rubrics.isRubricText("ii.", false), "ii. (orthographe 1962) doit être détecté")
assert(rubrics.isRubricText("iij.", false), "iij. doit être détecté")
assert(rubrics.isRubricText("Repetitur :", false), "Repetitur : doit être détecté")
assert(rubrics.isRubricText("Omnes :", false), "Omnes : doit être détecté")
assert(rubrics.isRubricText("(Non repetitur.)", false), "une rubrique entre parenthèses est détectée")
assert(rubrics.isRubricText("Hic genuflectitur.", false), "annotation <alt> détectée")
assert(rubrics.isRubricText("Metrum,", false), "abréviation suivie d'une virgule détectée")
assert(not rubrics.isRubricText("velut", false), "un mot chanté n'est pas une rubrique")
assert(not rubrics.isRubricText("Psalmo", false), "Ps. n'est pas un préfixe de mot")
assert(not rubrics.isRubricText("gloria", false), "un mot chanté n'est pas une rubrique")
assert(not rubrics.isRubricText("pro", false), "un fragment chanté n'est pas une rubrique")
assert(not rubrics.isRubricText("", false), "pas de rubrique dans un texte vide")
assert(rubrics.isRubricText("vel", true), "vel isolé sans note est une rubrique")
assert(rubrics.isRubricText("In", true), "mot de rubrique longue sans note")
local _list_0 = {
  "name: Accolade;\n%%\n(c4) <i>{ij.}</i> Con(g)fi(h) (::)\n",
  "name: Accolade 2;\n%%\n(c4) <i>ij{.}</i> Con(g)fi(h) (::)\n",
  "name: Accolade 3;\n%%\n(c4) <i>i{j.}</i> Con(g)fi(h) (::)\n"
}
for _index_0 = 1, #_list_0 do
  local source = _list_0[_index_0]
  local item = find(tspans(init.render_svg(source, 400, { })), "ij.")
  assert(item, "ij. avec accolades doit être gravé")
  assert(hasFill(item), "ij. avec accolades doit être rouge: " .. tostring(item.attrs))
end
local VEL = [[name: Vel;
%%
(c3) Amen.(e.) <i>vel</i>(::)
]]
local velItem = find(tspans(init.render_svg(VEL, 400, { })), "vel")
assert(velItem, "vel doit être gravé")
assert(hasFill(velItem), "vel de fin de pièce doit être rouge: " .. tostring(velItem.attrs))
local _list_1 = {
  "ij.",
  "ii.",
  "iij.",
  "iii."
}
for _index_0 = 1, #_list_1 do
  local spelling = _list_1[_index_0]
  local source = "name: Rubriques 1962;\n%%\n(c4) <i>" .. tostring(spelling) .. "</i> Con(g)fi(hj)te(h) (::)\n"
  local item = find(tspans(init.render_svg(source, 400, { })), spelling)
  assert(item, tostring(spelling) .. " doit être gravé")
  assert(hasFill(item), tostring(spelling) .. " doit être rouge: " .. tostring(item.attrs))
  assert((item.attrs:match("font%-style:%s*italic")), "l'italique de " .. tostring(spelling) .. " est conservé")
end
local LONG = [[name: Rubrique longue;
%%
(c3) <i>In</i>() <i>fine</i>() : et(h) cre(h)di(h)dé(h)runt(h) (::)
]]
local longSpans = tspans(init.render_svg(LONG, 400, { }))
local _list_2 = {
  "In",
  "fine"
}
for _index_0 = 1, #_list_2 do
  local word = _list_2[_index_0]
  local item = find(longSpans, word)
  assert(item, tostring(word) .. " doit être gravé")
  assert(hasFill(item), tostring(word) .. " de rubrique longue doit être rouge: " .. tostring(item.attrs))
end
local FRAGMENT = [[name: Fragment;
%%
(c3) vir(h)<i>tú</i>(f)<i>tis</i>(gh) (::)
]]
local fragmentSpans = tspans(init.render_svg(FRAGMENT, 400, { }))
local _list_3 = {
  "tú",
  "tis"
}
for _index_0 = 1, #_list_3 do
  local word = _list_3[_index_0]
  local item = find(fragmentSpans, word)
  assert(item, tostring(word) .. " doit être gravé")
  assert(not hasFill(item), "un fragment de mot chanté reste noir: " .. tostring(item.attrs))
end
return print("rubric_italics_spec: ok")
