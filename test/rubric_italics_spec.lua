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
local GAP = [[name: Espace;
%%
(c4) <i>Omnes :</i> <sp>R/</sp>. V{e}(hvGF)ní(h)te,(gv.ff/ded.) (::)
]]
local gapSvg = init.render_svg(GAP, 400, { })
assert(gapSvg:find('xml:space="preserve"', 1, true), "l'espace entre la rubrique et le signe doit être préservé")
local CONT = [[name: Continuation;
%%
(c3) <i>In</i>() <i>fine</i>() : et(h) cre(h)di(h)dé(h)runt(h) (::)
]]
local contSpans = tspans(init.render_svg(CONT, 400, { }))
local colon = nil
for _index_0 = 1, #contSpans do
  local item = contSpans[_index_0]
  if item.text:match("^: *$") then
    colon = item
  end
end
assert(colon, "le « : » doit être gravé")
assert(hasFill(colon), "le « : » après une rubrique doit être rouge: " .. tostring(colon.attrs))
for _index_0 = 1, #contSpans do
  local item = contSpans[_index_0]
  if item.text:match("et") then
    assert(not hasFill(item), "le texte chanté « et » reste noir: " .. tostring(item.attrs))
  end
end
local rubricX
rubricX = function(source)
  for tag in init.render_svg(source, 400, { }):gmatch("<text[^>]*>.-</text>") do
    if tag:find("Non repetitur", 1, true) then
      return tonumber(tag:match(' x="([%d%.%-]+)"'))
    end
  end
  return nil
end
local BEFORE = [[name: Avant mélisme;
%%
(c4) a(g) <i><v>(</v>Non repetitur.<v>)</v></i> b(h) (::)
]]
local AFTER = [[name: Après mélisme;
%%
(c4) a(g) <i><v>(</v>Non repetitur.<v>)</v></i>(hghg) b(h) (::)
]]
local xBefore = rubricX(BEFORE)
local xAfter = rubricX(AFTER)
assert(xBefore and xAfter, "la rubrique doit être gravée dans les deux cas")
assert(xAfter > xBefore + 1, "la rubrique parenthésée doit suivre le mélisme (" .. tostring(xAfter) .. " > " .. tostring(xBefore) .. ")")
local altBaseline
altBaseline = function(scale)
  local opts
  if scale then
    opts = {
      rubricAltScale = scale
    }
  else
    opts = { }
  end
  svg = init.render_svg("name: Alt;\n%%\n(c4) <alt>Hic genuflectitur.</alt> Ve(g) (::)\n", 400, opts)
  local tag = svg:match('<text[^>]*class="aboveLinesText"[^>]*>')
  return tonumber(tag and tonumber(tag:match(' y="([%-%d%.]+)"')))
end
local y1 = altBaseline(1)
local yHalf = altBaseline(0.5)
assert(y1 and yHalf, "l'annotation <alt> doit être gravée")
assert(yHalf > y1, "une annotation plus petite descend vers la portée (" .. tostring(yHalf) .. " > " .. tostring(y1) .. ")")
local VERSET = [[name: Numéro de verset;
%%
(c4) <sp>V/</sp>. 2. Qui(f) co(f)gi(e)ta(f)vé(f)runt(f.) (::)
]]
local versetSpans = tspans(init.render_svg(VERSET, 400, { }))
local signe = nil
for _index_0 = 1, #versetSpans do
  local item = versetSpans[_index_0]
  if item.text == "V." or item.text == "℣." then
    signe = item
  end
end
assert(signe, "le signe de verset doit être gravé")
assert(hasFill(signe), "le signe de verset doit être rouge")
local numero = find(versetSpans, " 2.")
assert(numero, "le numéro de verset doit être gravé séparément: " .. tostring(#versetSpans) .. " tspans")
assert(hasFill(numero), "le numéro de verset doit être rouge: " .. tostring(numero.attrs))
assert(not (numero.attrs:match("Exsurge Characters")), "le numéro garde la police des paroles: " .. tostring(numero.attrs))
local qui = find(versetSpans, " Qui")
assert(qui, "le texte chanté du même span est séparé")
assert(not hasFill(qui), "le texte chanté reste noir: " .. tostring(qui.attrs))
local versetPlain = tspans(init.render_svg(VERSET, 400, {
  rubric_italics = false
}))
assert(not hasFill(find(versetPlain, " 2.")), "rubric_italics: false doit laisser le numéro de verset noir")
local RESPONS = [[name: Répons;
%%
(c4) <sp>R/</sp>. ij. Con(g)fi(h)te(h)bor(h) (::)
]]
local responsSpans = tspans(init.render_svg(RESPONS, 400, { }))
assert(hasFill(find(responsSpans, " ij.")), "le numéro romain du répons doit être rouge")
local NOMBRE = [[name: Numéro isolé;
%%
(c4) a(f) 2. b(g) (::)
]]
local _list_4 = tspans(init.render_svg(NOMBRE, 400, { }))
for _index_0 = 1, #_list_4 do
  local item = _list_4[_index_0]
  if item.text:match("2%.") then
    assert(not hasFill(item), "un numéro isolé reste noir: " .. tostring(item.attrs))
  end
end
assert(rubrics.verseNumberLength(" 2. Qui") == 3, "« 2. » : espace + chiffres + point")
assert(rubrics.verseNumberLength("ij. Con") == 3, "« ij. » romain")
assert(rubrics.verseNumberLength(" Qui") == nil, "pas de numéro")
assert(rubrics.verseNumberLength(" 2 Qui") == nil, "le point est requis")
return print("rubric_italics_spec: ok")
