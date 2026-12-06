-- Prototype J2 : psalmodie et formules fixes.
-- Comparaison de la sortie aux tableaux imprimés :
--   LU p. 113 (Tonus I)   = GregoBase 18352
--   LU p. 115 (Tonus IV)  = GregoBase 18357
--   LU p. 117 (Tonus VIII)= GregoBase 18362
-- et aux formules fixes GregoBase 7417/8235/9173/2426/9841/9847/4624/20918.
local tones = require "gabc_tones"
local engine = require "gabc_engine"

local pass, total = 0, 0
local function check(ok, label)
    total = total + 1
    if ok then
        pass = pass + 1
    else
        io.write("FAIL " .. tostring(label) .. "\n")
    end
end

local VERSES = {
    {
        key = "1D",
        ant = 7476,
        verse = "/:1:2:/ Sed in lege Dómini volúntas eius, * et in lege eius meditábitur die ac nocte.",
        page = "LU p. 113",
    },
    {
        key = "4E",
        ant = 14188,
        verse = "/:8:5:/ Quid est homo quod memor es eius? * aut fílius hóminis, quóniam vísitas eum?",
        page = "LU p. 115",
    },
    {
        key = "8G",
        ant = 1896,
        verse = "/:4:5:/ Irascímini, et nolíte peccáre: † quæ dícitis in córdibus vestris, * in cubílibus vestris compungímini.",
        page = "LU p. 117",
    },
}

-- 1. Découpage du texte DO : les signes † et * sont consommés, les accents
--    sont ceux du texte (jamais devinés).
local p8 = tones.parse_verse(VERSES[3].verse)
check(#p8.syllables == 13, "8G : 13 syllabes (référence /:4:5:/ retirée)")
check(p8.flex_at == 4, "8G : flexe après « peccáre: »")
check(p8.med_at == 9, "8G : médiante après « vestris, »")
check(p8.syllables[8].accent == true, "8G : « córdibus » porte un accent DO")
local p1 = tones.parse_verse(VERSES[1].verse)
check(p1.flex_at == nil and p1.med_at == 6, "1D : pas de flexe, médiante après 6 syllabes")

-- 2. Mélodie : intonation au 1er verset seulement (LU p. 112), flexe
--    (LU p. 113), cadence de médiante et terminaison à la différence
--    (LU pp. 113–117) — hauteurs lues dans GregoBase 18352/18357/18362.
for _, v in ipairs(VERSES) do
    local tone = tones.TONES[v.key]
    local first = assert(tones.psalm_verse(v.verse, v.key))
    local following = assert(tones.psalm_verse(v.verse, v.key, { intone = false }))
    check(first:find("^%(c4%) %S+%(" .. tone.intonation[1] .. "%)") ~= nil,
        v.key .. " : intonation sur le 1er verset (" .. v.page .. ")")
    check(following:find("^%(c4%) %S+%(" .. tone.tenor .. "%)") ~= nil,
        v.key .. " : verset suivant commence sur la tenue (LU p. 112)")
    if v.key == "8G" then
        check(first:find("(" .. tone.flex .. ") (,)", 1, true) ~= nil,
            v.key .. " : flexe notée au signe † (LU p. 113)")
    end
    check(first:find("(;)", 1, true) ~= nil, v.key .. " : médiante notée")
    check(first:find(tone.final .. ") (::)", 1, true) ~= nil,
        v.key .. " : terminaison sur la différence " .. v.key)
end
local bad = tones.psalm_verse(VERSES[1].verse, "9Z")
check(bad == nil, "ton inconnu refusé sans erreur")

-- 3. Tous les GABC produits sont gravés sans erreur par le moteur.
local sources = {}
for _, v in ipairs(VERSES) do
    sources[#sources + 1] = { name = v.key .. " intoné", gabc = assert(tones.psalm_verse(v.verse, v.key)) }
    sources[#sources + 1] = { name = v.key .. " suivant", gabc = assert(tones.psalm_verse(v.verse, v.key, { intone = false })) }
end
for _, key in ipairs({ "deus_festal", "deus_simple", "domine_labia", "adjutorium_nostrum",
        "benedicamus_advent", "benedicamus_minor", "gloria_patri_8", "versus_minor" }) do
    local gabc, id = assert(tones.fixed(key))
    sources[#sources + 1] = { name = key .. " (GregoBase " .. id .. ")", gabc = gabc }
end
for _, s in ipairs(sources) do
    local ok, svg, _, err = pcall(engine.render, s.gabc, 400, {})
    check(ok and svg and #svg > 0 and not err,
        "rendu gabc_engine : " .. s.name .. (ok and "" or (" : " .. tostring(svg))))
end

print(string.format("tones_spec: %d/%d OK", pass, total))
return assert(pass == total, tostring(total - pass) .. " échecs")
