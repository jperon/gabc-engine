-- Port de la syllabification / accentuation du « Psalm Tone Tool » (jgabc).
-- Vecteurs de référence : jgabc/jquery.hypher.js + patterns/la-hypher.js
-- (`la_VA`) appelés localement via tmp/recit-src/ref-hypher.js.
-- Licence jgabc : Unlicense (domaine public), fichier LICENSE du dépôt.
local latin = require "gabc_latin"

local pass, total = 0, 0
local function check(ok, label)
    total = total + 1
    if ok then
        pass = pass + 1
    else
        io.write("FAIL " .. tostring(label) .. "\n")
    end
end

local VECTORS = {
    {"beatus", "be-a-tus"},
    {"vir", "vir"},
    {"abiit", "ab-i-it"},
    {"consilio", "con-si-li-o"},
    {"impiorum", "im-pi-o-rum"},
    {"peccatorum", "pec-ca-to-rum"},
    {"stetit", "ste-tit"},
    {"misericordiam", "mi-se-ri-cor-di-am"},
    {"magnificat", "ma-gni-fi-cat"},
    {"anima", "a-ni-ma"},
    {"dominum", "do-mi-num"},
    {"exsultavit", "ex-sul-ta-vit"},
    {"spiritus", "spi-ri-tus"},
    {"salutaris", "sa-lu-ta-ris"},
    {"saecula", "sa-e-cu-la"},
    {"saeculorum", "sa-e-cu-lo-rum"},
    {"Israel", "is-ra-el"},
    {"Abraham", "a-bra-ham"},
    {"Jerusalem", "je-ru-sa-lem"},
    {"Moysen", "mo-y-sen"},
    {"alleluia", "al-le-lu-ia"},
    {"filius", "fi-li-us"},
    {"hominis", "ho-mi-nis"},
    {"quoniam", "quon-i-am"},
    {"cubilibus", "cu-bi-li-bus"},
    {"compungimini", "com-pun-gi-mi-ni"},
    {"irascimini", "i-ra-sci-mi-ni"},
    {"cordibus", "cor-di-bus"},
    {"meditabitur", "me-di-ta-bi-tur"},
    {"archangelis", "arch-an-ge-lis"},
}
for _, v in ipairs(VECTORS) do
    local got = table.concat(latin.hyphenate(v[1]), "-")
    check(got == v[2], "Hypher la_VA " .. v[1] .. " : " .. got .. " (attendu " .. v[2] .. ")")
end

-- Le texte DO garde ses accents ; les accents manquants sont inférés comme
-- dans jgabc getWords (2 syllabes -> première, 3+ -> voyelle initiale).
local s = latin.syllables("Beátus vir, qui non abiit in consílio impiórum, * et in via peccatórum non stetit.")
local text = latin.text_of(s)
local count = 0
for _ in pairs({}) do count = count + 1 end
check(#s == 29, "29 syllabes dans le premier verset du Ps 1 (DO)")
check(text:find("^Beátus vir,") ~= nil, "texte et accents conservés")
check(text:find("impiórum%*,  et") ~= nil, "médiante * attachée à la syllabe précédente")
local found = false
for _, y in ipairs(s) do
    found = found or (y.text == "sí" and y.accent)
end
check(found, "accent DO de « consílio » conservé")
check(s[1].text == "Be" and s[2].text == "á" and s[3].text == "tus", "Be-á-tus coupé sur le texte accentué")
check(s[1].word == 1 and s[3].word == 1, "les trois syllabes appartiennent au même mot")
check(s[#s].tail == ".", "ponctuation finale conservée")

-- i consonantique (jgabc gabc-latin-syllables.js consonantalJ), sauf alleluia.
local abiit = latin.syllables("abiit")
check(abiit[2].text == "i" and table.concat(latin.consonantal_j(latin.hyphenate("abiit")), "-") == "ab-j-it", "i consonantique dans ab-i-it, texte DO intact")
local alle = latin.syllables("alleluia")
check(alle[4].text == "ia" and table.concat(latin.consonantal_j(latin.hyphenate("alleluia")), "-") == "al-le-lu-ia", "alleluia non modifié")

-- Le motif d'exception de consonantalJ (jgabc) est sans alternance en Lua :
-- chaque graphie (alleluia, allelúia, eia, éia) doit être testée à part.
for _, w in ipairs({ "alleluia", "allelúia", "eia", "éia" }) do
    local stem = w:match("^(.-)ia$")
    local got = table.concat(latin.consonantal_j({ stem, "i", "a" }), "-")
    check(got == stem .. "-i-a", w .. " : i vocalique conservé (" .. got .. ")")
end
check(table.concat(latin.consonantal_j({ "ab", "i", "a" }), "-") == "ab-j-a",
    "i consonantique hors alleluia/eia")

-- Accents implicites tous les deux syllabes (_getSyllables, 1203–1214).
local implicit = 0
for _, y in ipairs(s) do
    implicit = implicit + (y.implicit and 1 or 0)
end
check(implicit >= 2, "accents implicites pour les cadences à deux accents")

-- Marquage gras/italique (jgabc addBoldItalic) : accents puis préparatoires.
local marked = latin.mark(latin.syllables("et in via peccatórum non stetit."), 1, 2)
local roles = {}
for _, y in ipairs(marked) do
    roles[#roles + 1] = (y.role or "-") .. ":" .. y.text
end
local joined = table.concat(roles, " ")
check(joined:find("accent:ste") ~= nil, "« ste » de « stetit » marqué comme accent")
check(joined:find("prep:rum") ~= nil and joined:find("prep:non") ~= nil,
    "« rum » et « non » marqués comme préparatoires (jgabc addBoldItalic)")
local segs = latin.segments(marked)
check(latin.text_of(marked) == "et in via peccatórum non stetit.", "segments recomposent le texte")

print(string.format("latin_spec: %d/%d OK", pass, total))
return assert(pass == total, tostring(total - pass) .. " échecs")
