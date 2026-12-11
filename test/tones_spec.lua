-- J3 : tables complètes de tons, versets réels, cadences 1/2 accents.
-- Sources comparées : LU pp. 112–117 et 213–218, GregoBase 18352–18366,
-- jgabc psalmtone.js g_tones (l. 100–241, licence Unlicense).
-- Adaptateur pur : police factice aux quatre styles identiques, pour que les
-- balises <b>/<i> ne déplacent aucune note ici (le gras mesuré est vérifié
-- dans lyric_spacing_spec).
require("gabc_env").set(require "gabc_pure")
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

-- GABC sans les tirets de liaison forcés : un hiatus ajoute « - » avant le
-- groupe de notes, sans changer les notes elles-mêmes.
local function without_connectors(gabc)
    return (gabc:gsub("%-(%()", "%1"))
end

-- Suite de notes d'une formule GABC : lettres a-m seules (clefs, ornements,
-- marques d'accent et de point ôtés), en minuscules.
local function note_letters(formula)
    return ((formula or ""):lower():gsub("[^a-m]", ""))
end

-- Versets réels de psautier/cantiques, avec les accents du texte DO.
local VERSES = {
    {key = "1D", canon = "1", page = "LU p. 113", ant = 7476,
     verse = "/:1:2:/ Sed in lege Dómini volúntas eius, * et in lege eius meditábitur die ac nocte."},
    {key = "2", canon = "2", page = "LU p. 114", ant = 8168,
     verse = "/:14:1:/ Dómine, quis habitábit in tabernáculo tuo? * aut quis requiéscent in monte sancto tuo?"},
    {key = "3a", canon = "3", page = "LU p. 114", ant = 14185,
     verse = "/:8:5:/ Quid est homo quod memor es eius? * aut fílius hóminis, quóniam vísitas eum?"},
    {key = "4E", canon = "4", page = "LU p. 115", ant = 14188,
     verse = "/:13:1:/ Díxit ínsipiens in corde suo: * Non est Deus."},
    {key = "5a", canon = "5", page = "LU p. 115", ant = 8225,
     verse = "/:20:2:/ Dómine, in tua virtúte laetábitur rex, * et in tua salúte exsultábit veheménter."},
    {key = "6f", canon = "6", page = "LU p. 116", ant = 1896,
     verse = "/:109:1:/ Dixit Dóminus Dómino meo: * Sede a dextris meis."},
    {key = "7a", canon = "7", page = "LU p. 116", ant = 2504,
     verse = "/:25:8:/ Dómine, dilexi decórem domus tuae, * et locum habitatiónis glóriae tuae."},
    {key = "8G", canon = "8", page = "LU p. 117", ant = 1896,
     verse = "/:4:5:/ Irascímini, et nolíte peccáre: † quę dícitis in córdibus vestris, * in cubílibus vestris compungímini."},
    {key = "per", canon = "per", page = "LU p. 117", ant = 8225,
     verse = "/:113:1:/ In exitu Israël de AEgypto, * domus Iacob de populo barbáro."},
}

-- 1. Une table complète, chaque entrée citée.
local keys = {"1", "2", "3", "4", "5", "6", "7", "8", "per", "in_dir"}
local tone_count = 0
for _ in pairs(tones.TONES) do tone_count = tone_count + 1 end
check(tone_count >= 24, "tables : 10 tons canoniques + variantes et alias")
for _, key in ipairs(keys) do
    local t = assert(tones.TONES[key], key)
    check(t.id ~= nil or key == "in_dir", "ton " .. key .. " : id GregoBase ou tonus in directum")
    check(type(t.source) == "string" and t.source:find("jgabc") ~= nil,
        "ton " .. key .. " : source jgabc citée")
    check(type(t.page) == "string" and t.page:find("LU p.") ~= nil,
        "ton " .. key .. " : page LU citée (" .. t.page .. ")")
end
check(tones.TONES["8"].terminations.e ~= nil, "8e présent (antienne 14194)")
check(tones.TONES["8"].terminations.e.source:find("14194") ~= nil, "8e cité avec l'antienne 14194")
-- Ton 1 : étiquettes du LU (D, D-, D2) et alt GregoBase de 18352 (d3, d2,
-- aucun d), et g3. Les formules GregoBase incluent la syllabe de récitation
-- initiale : la terminaison de la table en est le suffixe.
local D3_SOURCE = "hhgfghggfed"
local D2_SOURCE = "hhgfgggfed"
check(D3_SOURCE:sub(-#note_letters(tones.TONES["1"].terminations.D.notes)) ==
        note_letters(tones.TONES["1"].terminations.D.notes),
    "ton 1 : D = 18352 d3")
check(D2_SOURCE:sub(-#note_letters(tones.TONES["1"].terminations["D-"].notes)) ==
        note_letters(tones.TONES["1"].terminations["D-"].notes),
    "ton 1 : D- = 18352 d2")
check(tones.TONES["1"].terminations.D.source:find("d3") ~= nil,
    "ton 1 : D cite d3")
check(tones.TONES["1"].terminations["D-"].source:find("d2") ~= nil,
    "ton 1 : D- cite d2")
check("hgfhgg" == note_letters(tones.TONES["1"].terminations.g3.notes),
    "ton 1 : g3 = 18352 g3 h g f h g g")
-- Ton 3 : forme romaine par défaut (dominante do, clef c4, intonation
-- sol-la-do, LU p. 114) et variante monastique nommée (dominante si).
check(tones.TONES["3"].clef == "c4" and tones.TONES["3"].tenor == "j",
    "ton 3 : clef c4, ténor do (LU p. 114)")
check(tones.TONES["3"].intonation == "g hj", "ton 3 : intonation sol-la-do")
check(tones.TONES["3m"] ~= nil and tones.TONES["3m"].tenor == "i",
    "3m : variante monastique à dominante si")
check(tones.TONES["3"].alt == "3m", "ton 3 : variante 3m déclarée")
check(tones.resolve("3m") == tones.TONES["3m"], "3m résout sur la variante monastique")
check(note_letters(tones.TONES["3"].mediant):sub(-6) == "kjjihj",
    "ton 3 : médiante du Vesperale k j j i h j")
check(note_letters(tones.TONES["3"].terminations.b.notes) == "jhjji",
    "ton 3 : terminaison b j h j j i (Vesperale)")
-- Ton 6 : médiante par défaut à 1 accent (GregoBase 18360, AR II/Vaticana),
-- variante à 2 accents conservée dans mediant_alt.
check(tones.TONES["6"].med_cad.accents == 1 and tones.TONES["6"].med_cad.prep == 1,
    "ton 6 : médiante par défaut à 1 accent + 1 préparation")
check(note_letters(tones.TONES["6"].mediant):sub(-5) == "hghff",
    "ton 6 : médiante 18360 h g h f f")
check(tones.TONES["6"].mediant_alt:find("'ixi", 1, true) ~= nil,
    "ton 6 : variante à 2 accents gardée dans mediant_alt")
check(tones.TONES["5"].term_cad.accents == 2 and tones.TONES["7"].term_cad.accents == 2,
    "cadences à deux accents (tons 5 et 7, LU pp. 115–116)")
check(note_letters(tones.TONES["7"].mediant):sub(-6) == "kjjijj",
    "ton 7 : médiante 18361 k j j i j j")
check(tones.TONES["1"].med_cad.accents == 2 and tones.TONES["4"].med_cad.prep == 2,
    "médiation à deux accents (ton 1) et à deux préparatoires (ton 4)")
check(note_letters(tones.TONES["2*"].mediant):sub(-9) == "hhiihijii",
    "ton 2* : médiante 18354 h h i i h i j i i")
for _, key in ipairs {"1", "2", "3", "4", "5", "6", "7", "8"} do
    check(tones.TONES[key].solemn ~= nil,
        "ton " .. key .. " : médiation solennelle des cantiques (LU pp. 213–218)")
end
check(tones.TONES.in_dir.terminations["--TP"].source:find("in dir%. T%.P%.") ~= nil,
    "tonus in directum, variante T.P. citée")
check(tones.TONES.in_dir.page:find("118") ~= nil, "in directum : page LU 118")
check(note_letters(tones.TONES.in_dir.terminations[""].notes) == "hf",
    "in directum : terminaison h f (jgabc)")

-- 2. Un verset réel par ton, comparé aux tableaux imprimés / à jgabc.
for _, v in ipairs(VERSES) do
    local t = assert(tones.TONES[v.canon])
    check(t.page:find(v.page, 1, true) ~= nil, v.key .. " : page LU " .. v.page)
    local parsed = assert(tones.parse_verse(v.verse))
    check(#parsed.syllables > 3, v.key .. " : verset syllabifié")
    check(parsed.med_at ~= nil and parsed.med_at < #parsed.syllables, v.key .. " : médiante repérée")
    if v.key == "8G" then
        check(parsed.flex_at ~= nil, "8G : flexe repérée au signe † (LU p. 113)")
    end

    local gabc = assert(tones.psalm_verse(v.verse, v.key))
    local following = assert(tones.psalm_verse(v.verse, v.key, {intone = false}))
    local intro = tones.parse_notes(t.intonation)
    check(gabc:find("^%(" .. t.clef .. "%)") ~= nil, v.key .. " : clé " .. t.clef)
    check(intro[1] and gabc:find("%(" .. intro[1].notes .. "%)") ~= nil,
        v.key .. " : intonation du 1er verset (LU p. 112)")
    check(following:find("%(" .. t.tenor .. "%)") ~= nil,
        v.key .. " : verset suivant sur la tenue " .. t.tenor)
    check(gabc:find("%(;%)") ~= nil and gabc:find("%(::%)") ~= nil,
        v.key .. " : médiante et terminaison notées")
    local term = t.terminations[tones.resolve(v.key).final]
    local tn = term and tones.parse_notes(term.notes)
    local last = tn and tn[#tn]
    check(last and gabc:find("(" .. last.notes .. ")", 1, true) ~= nil,
        v.key .. " : terminaison à la différence (" .. (term and tones.resolve(v.key).final or "?") .. ")")
    local segs = assert(tones.pointed_text(v.verse, v.key))
    local accents, preps = 0, 0
    for _, s in ipairs(segs) do
        accents = accents + (s.role == "accent" and 1 or 0)
        preps = preps + (s.role == "prep" and 1 or 0)
    end
    -- Le nombre d'accents est imposé par les cadences lues dans jgabc ;
    -- la position exacte de chaque gras/italique est vérifiée verset par
    -- verset dans pointing_spec.lua (vecteurs générés sous Node).
    check(accents == t.med_cad.accents + t.term_cad.accents,
        v.key .. " : " .. accents .. " accents conformes aux cadences jgabc (" .. preps .. " préparatoires)")
    local plain = {}
    for _, s in ipairs(segs) do plain[#plain + 1] = s.text end
    local joined = table.concat(plain):gsub("%s+", " "):gsub("^%s+", "")
    local expected = v.verse:gsub("^/:[^%s]+%s*", ""):gsub("%s+", " ")
    check(joined == expected, v.key .. " : les segments recomposent le verset")
    local ok, svg, _, err = pcall(engine.render, gabc, 400, {})
    check(ok and svg and #svg > 0 and not err,
        "rendu gabc_engine " .. v.key .. (ok and "" or (" : " .. tostring(svg))))
    local ok2, svg2, _, err2 = pcall(engine.render, following, 400, {})
    check(ok2 and svg2 and #svg2 > 0 and not err2,
        "rendu gabc_engine " .. v.key .. " (verset suivant)")
end

-- 3. Différences supplémentaires, cantiques solennels, tonus in directum.
local e = assert(tones.psalm_verse(VERSES[8].verse, "8e"))
check(e:find("(e)", 1, true) ~= nil, "8e : finale e sur l'antienne 14194")
local solemn = assert(tones.psalm_verse(
    "/:canticum:/ Magnificat ánima mea Dóminum, * et exsultávit spíritus meus in Deo salutári meo.",
    "8", {solemn = true}))
local ordinary = assert(tones.psalm_verse(
    "/:canticum:/ Magnificat ánima mea Dóminum, * et exsultávit spíritus meus in Deo salutári meo.", "8"))
check(solemn ~= ordinary and solemn:find("%(" .. tones.TONES["8"].solemn:match("^%S+") .. "%)") ~= nil,
    "Magnificat : médiation solennelle du ton 8 (LU p. 218)")

-- 3bis. Intonation ornée des cantiques (LU p. 113) : quand opts.solemn et
-- opts.intone, le début de tone.solemn remplace tone.intonation ; la médiante
-- ornée commence à la note de récitation (premier jeton ouvert). Pour les huit
-- tons, la coupe mesurée est 2 3 2 2 2 2 2 3 jetons (même décompte que
-- getGabcTones de jgabc).
local MAGNIFICAT = "/:canticum:/ Magnificat ánima mea Dóminum, * et exsultávit spíritus meus in Deo salutári meo."
local magn_solemn = assert(tones.psalm_verse(MAGNIFICAT, "8", {solemn = true}))
check(magn_solemn:find("(c4)Ma(g)gni(hg)fi(gj)cat(j)", 1, true) ~= nil,
    "Magnificat 8 solennel : intonation ornée g hg gj (LU p. 113)")
check(without_connectors(magn_solemn):find("á(j)ni(j)ma(ji) me(jk)a(k)", 1, true) ~= nil,
    "Magnificat 8 solennel : médiante ornée à partir de la récitation")
local magn_next = assert(tones.psalm_verse(
    "/:canticum:/ Et exsultávit spíritus meus * in Deo salutári meo.", "8", {solemn = true}))
check(magn_next:find("(c4)Et(g) ex(hg)sul(gj)tá(j)", 1, true) ~= nil,
    "Magnificat 8 solennel : intonation répétée au verset suivant (LU p. 113)")
local magn_plain = assert(tones.psalm_verse(MAGNIFICAT, "8", {solemn = true, intone = false}))
check(magn_plain:find("(c4)Ma(j)gni(j)fi(j)cat(j)", 1, true) ~= nil,
    "Magnificat 8 solennel sans intonation : départ sur la tenue j")

-- La coupe intonation/médiante de chaque formule solennelle est lue dans les
-- données : aucun jeton ouvert dans l'intonation, le premier jeton ouvert est
-- la note de récitation qui ouvre la médiante.
local SOLEMN_INTRO = {["1"] = 2, ["2"] = 3, ["3"] = 2, ["4"] = 2,
    ["5"] = 2, ["6"] = 2, ["7"] = 2, ["8"] = 3}
local function leading_notes(gabc, n)
    local out = {}
    local body = gabc:gsub("^%([^%)]*%)", "")
    for notes in body:gmatch("[^%(%)]+%(([^%)]+)%)") do
        out[#out + 1] = notes
        if #out == n then break end
    end
    return out
end
for key, n in pairs(SOLEMN_INTRO) do
    local formula = tones.parse_notes(tones.TONES[key].solemn)
    local split = formula[n + 1] ~= nil and formula[n + 1].open
    for i = 1, n do split = split and not formula[i].open end
    check(split, "ton " .. key .. " : intonation solennelle avant la note de récitation")
    local gabc = assert(tones.psalm_verse(
        "Dómine Dóminus noster * quam admirábile est nomen tuum.", key, {solemn = true}))
    local got = leading_notes(gabc, n)
    local same = #got == n
    for i = 1, n do same = same and got[i] == formula[i].notes:gsub("r", "") end
    check(same, "ton " .. key .. " : " .. n .. " jetons d'intonation ornée")
end
local direct = assert(tones.psalm_verse("Dómine, exáudi oratiónem meam. * Et clamor meus ad te véniat.", "in_dir"))
check(direct:find("%(c3%)") ~= nil, "tonus in directum : clé c3 (jgabc in dir. romanus)")
local okd, svgd = pcall(engine.render, direct, 400, {})
check(okd and svgd and #svgd > 0, "rendu gabc_engine du tonus in directum")
check(tones.psalm_verse(VERSES[1].verse, "9Z") == nil, "ton inconnu refusé sans erreur")

-- 4. Formules fixes inchangées (J2), toutes gravées.
check(tones.FIXED.deus_festal.gabc:find("gló(h')ri(h)ae.(g.)", 1, true) ~= nil,
    "deus_festal : glóri(h)ae, comme GregoBase 7417 (LU p. 250)")
check(tones.FIXED.deus_festal.gabc:find("ri(g)ae", 1, true) == nil,
    "deus_festal : plus de ri(g)ae")
for _, key in ipairs {"deus_festal", "deus_simple", "domine_labia", "adjutorium_nostrum",
        "benedicamus_advent", "benedicamus_minor", "gloria_patri_8", "versus_minor"} do
    local gabc, id = assert(tones.fixed(key))
    local ok, svg, _, err = pcall(engine.render, gabc, 400, {})
    check(ok and svg and #svg > 0 and not err,
        "rendu gabc_engine : " .. key .. " (GregoBase " .. id .. ")")
end

-- 5. Rôles du premier verset noté : jgabc addBoldItalic émet <b>/<i> dans le
-- GABC (psalmtone.js l. 50–52 et 1309–1331), et le texte pointé comme la
-- gravure passent par le même calcul (gabc_tones.mark_roles).
local styled_verse = "/:109:1:/ Dixit Dóminus Dómino meo: * Sede a dextris meis."
local styled = assert(tones.psalm_verse(styled_verse, "8G"))
-- Positions comparées au rendu jgabc applyPsalmTone (psalmtone.node.js) :
-- l'accent de la médiante est sur « me », les préparatoires de la terminaison
-- sur « dex » et « tris », l'accent de la terminaison sur « me ».
check(without_connectors(styled):find("<b>me</b>(k)o", 1, true) ~= nil,
    "8G : accent de la médiante en <b> (jgabc addBoldItalic)")
check(styled:find("<i>dex</i>(i)<i>tris</i>(j)", 1, true) ~= nil,
    "8G : préparatoires de la terminaison en <i>")
check(without_connectors(styled):find("<b>me</b>(h)is", 1, true) ~= nil,
    "8G : accent de la terminaison en <b>")

local function bare(text)
    return (text:gsub("†", ""):gsub("[%s%p]", ""))
end
for _, v in ipairs(VERSES) do
    local gabc = assert(tones.psalm_verse(v.verse, v.key))
    local segs = assert(tones.pointed_text(v.verse, v.key))
    local expected = {}
    for _, seg in ipairs(segs) do
        if seg.role then
            expected[#expected + 1] = seg.role .. ":" .. bare(seg.text)
        end
    end
    local got = {}
    for tag, text in gabc:gmatch("<([bi])>(.-)</[bi]>") do
        got[#got + 1] = (tag == "b" and "accent" or "prep") .. ":" .. text
    end
    local same = #expected == #got
    for i = 1, math.min(#expected, #got) do
        if expected[i] ~= got[i] then same = false end
    end
    check(same, v.key .. " : balises <b>/<i> aux mêmes syllabes que pointed_text")
end

local plain = styled:gsub("<b>", ""):gsub("</b>", ""):gsub("<i>", ""):gsub("</i>", "")
local function positions(svg)
    local out = {}
    for x in svg:gmatch('class="ChantNotationElement [^"]*" transform="translate%(([^,]+),0%)"') do
        out[#out + 1] = x
    end
    return out
end
local ok_p, plain_svg = pcall(engine.render, plain, 900, {})
local ok_s, styled_svg = pcall(engine.render, styled, 900, {})
check(ok_p and ok_s and plain_svg and styled_svg, "8G : gravure avec et sans balises")
if ok_p and ok_s then
    check(styled_svg:find("font%-weight:%s*bold") ~= nil,
        "8G : <b> du GABC devient font-weight: bold dans le SVG")
    check(styled_svg:find("font%-style:%s*italic") ~= nil,
        "8G : <i> du GABC devient font-style: italic dans le SVG")
    local before, after = positions(plain_svg), positions(styled_svg)
    local same = #before == #after and #before > 0
    for i = 1, math.min(#before, #after) do
        if before[i] ~= after[i] then same = false end
    end
    check(same, "8G : les balises ne déplacent aucune note")
end

-- 6. Cadences à deux accents : les jetons intermédiaires de la formule sont
-- chantés. Médiante du ton 7 (Ps 109 du 2027-01-18, 7c) : la formule
-- hg hi ir 'k jr j 'i jr j donne le 1er accent 'k sur « Dó » de Dómino, les
-- post-toniques jr puis j, le 2e accent 'i sur « me » et j sur « o ».
local ps109_7 = assert(tones.psalm_verse(
    "Dixit Dóminus Dómino meo: * Sede a dextris meis.", "7c"))
check(without_connectors(ps109_7):find("<b>Dó</b>(k)mi(jr)no(j) <b>me</b>(i)o*:(j)", 1, true) ~= nil,
    "7c Ps 109 : médiante à deux accents Dó(k) mi(jr) no(j) me(i) o(j)")
-- Terminaison 5a (Ps 45, antienne 11370 « Adjuvit eam », EUOUAE h h i g h f) :
-- la formule hr 'i gr 'h fr f place gr sur les deux syllabes post-toniques
-- du premier accent, creuse sur la voisine de l'accent (runt), pleine ensuite
-- (nos), au lieu de les laisser en récitation h.
local G11370_EU = "(c3) E(h) u(h) o(i) u(g) a(h) e.(f) (::)"
local ps45_5 = assert(tones.psalm_verse(
    "Adjútor in tribulatiónibus, * quæ invenérunt nos nimis.", "5a",
    { euouae = G11370_EU }))
check(ps45_5:find("<b>né</b>(i)runt(gr) nos(g) <b>ni</b>(h)mis.(f)", 1, true) ~= nil,
    "5a Ps 45 : terminaison né(i) runt(gr) nos(g) ni(h) mis(f)")

-- 7. Défauts vus sur la liseuse au Nunc dimittis de Complies (ton 3).
-- a) Médiante à deux accents : une seule note creuse par segment entre deux
-- accents, la plus proche de l'accent suivant. « um » est pleine, « Dó »
-- creuse (LU p. 114 ; jgabc applyPsalmTone).
local nunc = assert(tones.psalm_verse(
    "Nunc dimíttis servum tuum, Dómine * secúndum verbum tuum in pace", "3"))
check(nunc:find("um,(j)", 1, true) ~= nil and nunc:find("<b>Dó</b>(jr)", 1, true) ~= nil,
    "3 Nunc dimittis : um pleine (j), Dó creuse (jr)")
check(nunc:find("um,(jr)", 1, true) == nil, "3 Nunc dimittis : um n'est plus creuse")
-- b) Hiatus voyelle + voyelle : le tiret du Liber est écrit dans le GABC,
-- pour que le connecteur d'exsurge réserve son espace.
check(nunc:find("<b>tu</b>-(k)um", 1, true) ~= nil, "hiatus tu-um : tiret à la médiante")
check(nunc:find("tu-(j)um", 1, true) ~= nil, "hiatus tu-um : tiret à la terminaison")
local sap = assert(tones.psalm_verse("Sapiéntes viri * in pace", "3"))
check(sap:find("pi-(hj)", 1, true) ~= nil, "hiatus pi-én : tiret affiché")
local ok_h, svg_h = pcall(engine.render, nunc, 400, {})
local at_h = ok_h and svg_h and svg_h:find(">tu</tspan>", 1, true)
check(at_h ~= nil and svg_h:sub(at_h, at_h + 300):find(">-</tspan>", 1, true) ~= nil,
    "hiatus tu-um : connecteur rendu entre tu et um")

print(string.format("tones_spec: %d/%d OK", pass, total))
return assert(pass == total, tostring(total - pass) .. " échecs")
