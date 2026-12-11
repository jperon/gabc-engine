-- EUOUAE : lecture de la terminaison notée dans l'antienne, choix de la
-- différence du ton, et placement des notes de cadence sur les rôles du
-- pointage. Échantillons réels de gregobase-office.sqlite (GABC cité par son
-- id GregoBase). Sources : GABC `<eu>` (euouae) ; LU pp. 112-117 ; jgabc
-- psalmtone.js g_tones (terminaisons) et applyPsalmTone (placement).
local tones = require "gabc_tones"

local pass, total = 0, 0
local function check(ok, label)
    total = total + 1
    if ok then
        pass = pass + 1
    else
        io.write("FAIL " .. tostring(label) .. "\n")
    end
end

local function tokens(gabc)
    local t = tones.euouae_tokens(gabc)
    return t and table.concat(t, " ") or nil
end

-- 14199, antienne du Ps. 13 du 07-12-2026 (Nocturnale Romanum 2002) :
-- l'EUOUAE est dans <eu>, la dernière note dans le groupe de la dernière
-- syllabe. 1896 : la note finale de « e. » suit `</eu>`. 8182 : pas de
-- balise <eu> du tout. 3303 : un `(::)` ferme le dernier groupe, dans <eu>.
local G14199 = [[(f3) DO(h)mi(g)nus(h) <sp>*</sp>( ) de(f) cœ(g)lo(f) pro(e)spé(g)xit(f) (,) su(f)per(e) fí(f)li(h)os(g) hó(e)mi(gh)num.(f) (::) <eu> E(h) U(h) O(h) U(g) A(ef) E.(f)  </eu> (::)]]
local G1896 = [[(c4) MI(g)se(g')ré(h)re(gf) *() mi(gh)hi(h') Dó(g)mi(fg)ne,(g.) (;) et(h) ex(j)áu(i_[uh:l]j)di(h) o(h)ra(hg)ti(f)ó(gh)nem(h) me(g.)am.(g.) (::) <eu>E(j) u(j) o(i) u(j) a(h) e.</eu>(g.) (::)]]
local G8182 = [[(c4)Qui(f) o(fe)pe(d)rá(f)tur(e) jus(f)tí(gh)ti(h)am,(g) <sp>*</sp>(;) re(g)qui(f)é(fe)scet(d) in(f) mon(f)te(f) sanc(fe~)to(f) tu(g)o,(d) Dó(g)mi(fe)ne.(e) (::) E(h) u(g) o(h) u(ih) a(gf) e.(e) (::)]]
local G3303 = [[(c4) LAu(h>)da(g) Je(g)rú(f)sa(g)lem(ixh_i) Dó(g)mi(ixi)num.(h.) (::) <eu>E(h) u(h) o(ixi) u(g) a(ixi) e.(h.::)</eu>]]
-- 7580 (Cantus varii romano-seraphici 1902, c3) et 8074 (Nocturnale
-- Romanum 2002, c4) : leur EUOUAE est la différence « A » de l'autre
-- position du 4e ton, « Another position of the same tone » (LU p. 115 ;
-- jgabc 4.alt.A, psalmtone.js l. 160-168), ton distinct `4alt`.
local G7580 = [[(c3)Ec(e)ce(f) vé(h)ni(hi)et(i) (::) Rex(hi) Dó(j)mi(i)nus(h) ter(i)ræ,(i) (:) et(i) i(f)pse(i) áu(g)fe(h)ret(f) ju(fe)gum(f) cap(e)ti(d)vi(e)tá(f)tis(h) no(f)stræ.(f) (::) E(i) u(h) o(i) u(j) a(h) e.(f) (::)]]
local G8074 = [[(c4)Re(e)trí(g)bu(f)et(e) mi(f)hi(dc) Dó(d)mi(f)nus(e) <sp>*</sp>(,) se(e)cun(g)dum(gh) jus(h)tí(gf)ti(g)am(gf~) me(e)am.(e) (::) E(h) u(g) o(h) u(i) a(g) e.(e) (::)]]

-- 1. Tokens : une chaîne de notes par syllabe E u o u a e, ornements retirés.
check(tokens(G14199) == "h h h g ef f", "14199 : EUOUAE h h h g ef f")
check(tokens(G1896) == "j j i j h g", "1896 : note finale après </eu>")
check(tokens(G8182) == "h g h ih gf e", "8182 : EUOUAE sans balise <eu>")
check(tokens(G3303) == "h h ii g ii h", "3303 : (::) dans le dernier groupe")
check(tones.euouae_tokens("(c4) al(d)le(fe)lú(k.) (::)") == nil, "sans EUOUAE : nil")

-- 2. Différence : la terminaison imprimée dont le contour coïncide avec la
-- fin de l'EUOUAE (répétitions réduites, clefs indépendantes).
check(tones.difference_of(G14199, "2") == "d", "14199 : différence d (ton II)")
check(tones.difference_of(G1896, "8") == "G", "1896 : différence G (ton VIII)")
check(tones.difference_of(G8182, "4") == "E", "8182 : différence E (ton IV)")
-- 7580 et 8074 : EUOUAE de la différence A de l'autre position du 4e ton
-- (`4alt`), avec sa source (LU p. 115 ; jgabc 4.alt.A).
check(tokens(G7580) == "i h i j h f", "7580 : EUOUAE i h i j h f")
check(tokens(G8074) == "h g h i g e", "8074 : EUOUAE h g h i g e")
check(tones.TONES["4alt"] ~= nil, "4alt est un ton distinct")
check(tones.TONES["4alt"].terminations.A ~= nil, "4A publiée dans TONES[4alt]")
check(tones.TONES["4alt"].terminations.A.source:find("LU p%. 115") ~= nil, "4A citée avec LU p. 115")
check(tones.resolve("4A") == tones.TONES["4alt"], "4A résout sur 4alt")
check(tones.difference_of(G7580, "4") == "A", "7580 : différence A (ton IV, autre position)")
check(tones.difference_of(G8074, "4") == "A", "8074 : différence A (ton IV, autre position)")
-- Formules et clefs mesurées sur la base : 2a et 8g2 suivent GregoBase
-- (18355 alt a [d] : i h i j h f ; 18362 alt g2 : finale ghg) ; (cb3)/(cb4)
-- sont des clefs à bémol (ids 2299, 2826).
check(tones.difference_of("(c3) E(i) u(h) o(i) u(j) a(h) e.(f) (::)", "2") == "a",
    "10752 : 2a (GregoBase 18355)")
check(tones.difference_of("(c4) E(j) u(j) o(i) u(j) a(h) e.(ghg) (::)", "8") == "g2",
    "11004 : 8g2 (GregoBase 18362)")
check(tones.difference_of("(cb3) E(h) u(h) o(i) u(g) a(h) e.(f) (::)", "5") == "a",
    "2299 : clef à bémol cb3")
check(tones.difference_of("(cb4) E(h) u(h) o(f) u(gh) a(g) e.(f) (::)", "6") == "f",
    "2826 : clef à bémol cb4")
check(tones.difference_of(G14199, "9Z") == nil, "ton inconnu : nil")
check(tones.difference_of("(c4) al(d)le(fe)lú(k.) (::)", "2") == nil, "sans EUOUAE : nil")

-- 3. Placement des notes : syllabe=notes d'un GABC gravé (balises et
-- ponctuation retirées), pour vérifier le rôle de chaque syllabe.
local function pairs_of(s)
    -- Le tiret de liaison (forcé par un hiatus) n'est pas une note : il est
    -- retiré comme les balises et la ponctuation.
    s = s:gsub("<[^>]*>", ""):gsub("[,;:.?!]", ""):gsub("%-", "")
    local out = {}
    for text, grp in s:gmatch("([%aáéíóúýǽæœ]+)%s*%(([^)]*)%)") do
        out[#out + 1] = text .. "=" .. grp:lower():gsub("[^a-m]", "")
    end
    return " " .. table.concat(out, " ") .. " "
end
local function has(gabc, pair)
    return pairs_of(gabc):find(" " .. pair .. " ", 1, true) ~= nil
end

-- Le décalage signalé : Ps 14, antienne du 07-12-2026 (#8182, ton 4E).
-- Le jeton accentué de la médiante doit tomber sur « tu » (accent) et « cu »
-- recevoir le g de préparation, pas « ná ».
local ps14 = assert(tones.psalm_verse(
    "Dómine, quis habitábit in tabernáculo tuo? * aut quis requiéscet in monte sancto tuo?",
    "4", { intone = true, difference = "E" }))
check(has(ps14, "cu=g"), "Ps 14 : cu reçoit le g de préparation")
check(has(ps14, "tu=i"), "Ps 14 : tu reçoit l'accent i de la médiante")
check(has(ps14, "lo=h"), "Ps 14 : lo reçoit la préparatoire h")
check(not has(ps14, "ná=g"), "Ps 14 : ná ne reçoit pas le g")
check(has(ps14, "tu=gf"), "Ps 14 : tu reçoit l'accent gf de la terminaison")
check(has(ps14, "o=e"), "Ps 14 : o reçoit la finale e")

-- Trois tons, fins spondaïque (un post-tonique) et dactylique (deux).
-- 4E spondaïque : les préparatoires te, sanc, to reçoivent g, h, ih.
local v4s = assert(tones.psalm_verse("exáudi me, * aut quis requiéscet in monte sancto tuo?", "4", { difference = "E" }))
check(has(v4s, "te=g") and has(v4s, "sanc=h") and has(v4s, "to=ih"),
    "4E spondaïque : préparatoires te=g sanc=h to=ih")
check(has(v4s, "tu=gf") and has(v4s, "o=e"), "4E spondaïque : accent tu=gf, finale o=e")
-- 4E dactylique : « Dóminus », accent sur Dó, deux post-toniques.
local v4d = assert(tones.psalm_verse("exáudi me, * Dóminus", "4", { difference = "E" }))
check(has(v4d, "Dó=g") and has(v4d, "mi=gf") and has(v4d, "nus=e"),
    "4E dactylique : Dó=g mi=gf nus=e")
-- 8G spondaïque et dactylique.
local v8s = assert(tones.psalm_verse("exáudi me, * sermónem", "8", { difference = "G" }))
check(has(v8s, "mó=h") and has(v8s, "nem=g"), "8G spondaïque : mó=h nem=g")
local v8d = assert(tones.psalm_verse("exáudi me, * Dóminus", "8", { difference = "G" }))
check(has(v8d, "Dó=h") and has(v8d, "mi=g") and has(v8d, "nus=g"),
    "8G dactylique : Dó=h mi=g nus=g")
-- 1, médiante spondaïque : accent mó=g, finale nem=h.
local v1s = assert(tones.psalm_verse("exáudi me, sermónem", "1"))
check(has(v1s, "mó=g") and has(v1s, "nem=h"), "1 médiante spondaïque : mó=g nem=h")
check(has(v1s, "ex=f") and has(v1s, "áu=gh"), "1 médiante : intonation ex=f áu=gh")

-- 4. Fin de verset : ponctuation finale (`. ! ?` gardée, `, ; :` remplacée
-- par `.`, point ajouté sinon) et jamais de tiret de liaison. La ponctuation
-- précède les notes de sa syllabe (GABC : le texte après un groupe de notes
-- est la syllabe suivante, d'où un « is- » parasite). Verset réel du Ps. 13
-- (office du 07-12-2026).
local VERSE = "Dixit insípiens in corde suo: * non est Deus"
local function ending(text)
    local g = assert(tones.psalm_verse(text, "2", { difference = "d" }))
    return g
end
check(ending(VERSE):find("us%.%(f%) %(::%)$") ~= nil, "sans ponctuation : point ajouté")
check(ending(VERSE):find("us%-") == nil, "sans ponctuation : aucun tiret de liaison")
check(ending(VERSE .. "."):find("us%.%(f%) %(::%)$") ~= nil, "point final conservé")
check(ending(VERSE .. "!"):find("us!%(f%) %(::%)$") ~= nil, "point d'exclamation conservé")
check(ending(VERSE .. "?"):find("us%?%(f%) %(::%)$") ~= nil, "interrogation conservée")
check(ending(VERSE .. ","):find("us%.%(f%) %(::%)$") ~= nil, "virgule finale remplacée par un point")
check(ending(VERSE .. ";"):find("us%.%(f%) %(::%)$") ~= nil, "point-virgule final remplacé par un point")
check(ending(VERSE .. ":"):find("us%.%(f%) %(::%)$") ~= nil, "deux-points final remplacé par un point")
check(ending(VERSE .. "-"):find("us%.%(f%) %(::%)$") ~= nil, "tiret final retiré")

-- 5. Verset entier sur 4 alt : `4alt` porte son propre ténor (i), sa médiante
-- et ses terminaisons (jgabc 4.alt, psalmtone.js l. 160-168) ; aucune note du
-- 4 ordinaire (ténor h, médiante h gh..., terminaison E) ne doit entrer.
local function note_groups(gabc)
    local out = {}
    gabc = gabc:gsub("^%([^)]*%)", "") -- clef
    for grp in gabc:gmatch("%(([^)]*)%)") do
        local letters = grp:lower():gsub("[^a-m]", "")
        if #letters > 0 then out[#out + 1] = letters end
    end
    return out
end
local ALT = tones.TONES["4alt"]
local allowed = {}
local function add_formula(formula)
    for tok in formula:gmatch("%S+") do
        local letters = tok:lower():gsub("[^a-m]", "")
        if #letters > 0 then allowed[letters] = true end
    end
end
for _, src in ipairs({ ALT.intonation, ALT.mediant, ALT.terminations.A.notes }) do
    add_formula(src)
end
allowed[ALT.tenor] = true
local TEXT = "Dómine, exáudi oratiónem meam, * et clamor meus ad te véniat."
local alt_verse = assert(tones.psalm_verse(TEXT, "4A", { intone = true, difference = "A" }))
local ord_verse = assert(tones.psalm_verse(TEXT, "4E", { intone = true, difference = "E" }))
check(alt_verse:find("(c3)", 1, true) == 1, "4alt : clé c3")
check(ord_verse:find("(c4)", 1, true) == 1, "4 ordinaire : clé c4")
local outside = {}
for _, grp in ipairs(note_groups(alt_verse)) do
    if not allowed[grp] then outside[#outside + 1] = grp end
end
check(#outside == 0,
    "4alt : toutes les notes du verset viennent de 4alt (" .. table.concat(outside, ",") .. ")")
check(alt_verse:find("%(j%)") ~= nil, "4alt : médiante de 4 alt (j accentué)")
local function count(g, grp)
    local n = 0
    for _, x in ipairs(note_groups(g)) do
        if x == grp then n = n + 1 end
    end
    return n
end
check(count(alt_verse, "i") > count(ord_verse, "i"), "4alt : tenue i (et non h)")
check(count(alt_verse, "h") < count(ord_verse, "h"), "4alt : moins de h que le 4 ordinaire")
check(tones.psalm_verse(TEXT, "4", { intone = true, difference = "A" }) == alt_verse,
    "4 + différence A : tout le verset sur 4alt")

-- 6. Tonus II* : autre position du 2e ton (GregoBase 18354/18355,
-- Antiphonale Romanum II 2009 p. 739) : ténor i, intonation i hi, médiante
-- propre ; 2a et 2c y résolvent.
local IIstar = tones.TONES["2*"]
check(tones.TONES["2"].alt == "2*", "ton 2 : autre position 2* déclarée")
check(IIstar.tenor ~= tones.TONES["2"].tenor, "2* : ténor i distinct du 2 ordinaire")
check(tones.resolve("2a") == IIstar and tones.resolve("2c") == IIstar, "2a/2c résolvent sur 2*")
local allowed2 = {}
local function add_formula2(formula)
    for tok in formula:gmatch("%S+") do
        local letters = tok:lower():gsub("[^a-m]", "")
        if #letters > 0 then allowed2[letters] = true end
    end
end
for _, src in ipairs({ IIstar.intonation, IIstar.mediant, IIstar.terminations.a.notes }) do
    add_formula2(src)
end
allowed2[IIstar.tenor] = true
local alt2 = assert(tones.psalm_verse(TEXT, "2a", { intone = true, difference = "a" }))
check(alt2:find("(f3)", 1, true) == 1, "2* : clé f3")
local outside2 = {}
for _, grp in ipairs(note_groups(alt2)) do
    if not allowed2[grp] then outside2[#outside2 + 1] = grp end
end
check(#outside2 == 0,
    "2* : toutes les notes du verset viennent de 2* (" .. table.concat(outside2, ",") .. ")")
local ord2 = assert(tones.psalm_verse(TEXT, "2", { intone = true, difference = "d" }))
check(count(alt2, "i") > count(ord2, "i"), "2* : tenue i (et non h)")

-- 7. Notes creuses : `r` seulement sur les notes conditionnées par le nombre
-- de syllabes (jgabc `lastOpen` répété, psalmtone.js l. 821/941) ;
-- intonation, ténor, flexe et notes obligatoires de la cadence sont pleines.
local function open_count(gabc)
    local n = 0
    for grp in gabc:gmatch("%(([^)]*)%)") do
        if grp:find("r") then n = n + 1 end
    end
    return n
end
local function open_groups(gabc)
    local out = {}
    gabc = gabc:gsub("<[^>]*>", "")
    for text, grp in gabc:gmatch("([%aáéíóúýǽæœ]+)%s*%(([^)]*)%)") do
        if grp:find("r") then out[#out + 1] = text .. "=" .. grp end
    end
    return table.concat(out, " ")
end
local function raw_has(gabc, pair)
    local s = gabc:gsub("<[^>]*>", ""):gsub("[,;:.?!]", ""):gsub("%-", "")
    local out = {}
    for text, grp in s:gmatch("([%aáéíóúýǽæœ]+)%s*%(([^)]*)%)") do
        out[#out + 1] = text .. "=" .. grp:lower()
    end
    return (" " .. table.concat(out, " ") .. " "):find(" " .. pair .. " ", 1, true) ~= nil
end
-- Spondaïque : aucune syllabe surnuméraire, aucune creuse.
local spond = assert(tones.psalm_verse("exáudi me, * sermónem", "8", { difference = "G" }))
check(open_count(spond) == 0, "spondaïque : aucune note creuse")
-- Proparoxyton en fin de médiante : Ps 112 v. 1, Dóminum -> Dó(k) mi(jr) num(j),
-- la post-tonique surnuméraire porte la note creuse.
local ps112 = assert(tones.psalm_verse(
    "Laudáte, púeri, Dóminum: * laudáte nomen Dómini.", "8G"))
check(raw_has(ps112, "mi=jr"), "Dóminum 8G médiante : mi(jr) creuse")
-- Proparoxyton en terminaison : Dómini -> Dó(h) mi(gr) ni(g).
check(raw_has(ps112, "mi=gr"), "Dómini 8G terminaison : mi(gr) creuse")
-- Même proparoxyton avec la terminaison dérivée de l'EUOUAE : Ps 133 v. 1
-- des Complies (2026-12-08), antienne 1896 « Miserére mihi » (8G, EUOUAE
-- j j i j h g). La formule 8.G est jr i j 'h gr g : l'EUOUAE ne distingue
-- pas les deux g finaux, et le jeton ouvert gr doit survivre à l'alignement
-- pour la syllabe post-tonique surnuméraire (J6).
check(tones.euouae_termination(G1896, "8") == "jr i j 'h gr g.",
    "1896 : terminaison exacte garde le jeton ouvert gr (" ..
    tostring(tones.euouae_termination(G1896, "8")) .. ")")
local compline = assert(tones.psalm_verse(
    "Ecce nunc benedícite Dóminum, * omnes servi Dómini.", "8",
    { intone = true, difference = "G", euouae = G1896 }))
check(raw_has(compline, "mi=gr") and raw_has(compline, "ni=g"),
    "Dómini 8G + EUOUAE : mi(gr) creuse, ni(g) finale")
-- Terminaison entière du verset réel, syllabe par syllabe : les deux
-- préparatoires ser/vi restent pleines, la post-tonique mi est la seule creuse.
check(compline:find("<i>ser</i>(i)<i>vi</i>(j) <b>Dó</b>(h)mi(gr)ni.(g)", 1, true) ~= nil,
    "Ps 133 v. 1 : terminaison exacte i j h gr g")
-- Ps 90 v. 1 « Qui hábitat… » du même office : même antienne et même
-- terminaison, sur « commorábitur » (com-mo-rá-bi-tur) ; la queue chantée
-- après la récitation est la même (i j h gr g), le gr ouvert allant à bi.
local ps90 = assert(tones.psalm_verse(
    "Qui hábitat in adiutório Altíssimi, * in protectióne Dei cæli commorábitur.",
    "8", { intone = true, difference = "G", euouae = G1896 }))
check(raw_has(ps90, "bi=gr") and raw_has(ps90, "tur=g"),
    "Ps 90 v. 1 8G + EUOUAE : bi(gr) creuse, tur(g) finale")
check(ps90:find("<i>com</i>(i)<i>mo</i>(j)<b>rá</b>(h)bi(gr)tur.(g)", 1, true) ~= nil,
    "Ps 90 v. 1 : terminaison exacte i j h gr g")
-- Le même verset sans EUOUAE (antienne d'une version qui n'en porte pas,
-- ex. 12592) garde la formule imprimée 8.G, qui donne aussi le gr ouvert.
local ps90_printed = assert(tones.psalm_verse(
    "Qui hábitat in adiutório Altíssimi, * in protectióne Dei cæli commorábitur.",
    "8", { intone = true, difference = "G" }))
check(raw_has(ps90_printed, "bi=gr") and raw_has(ps90_printed, "tur=g"),
    "Ps 90 v. 1 8G sans EUOUAE : bi(gr) creuse, tur(g) finale")
-- Le jeton conservé ne crée pas de note chantée quand la finale est
-- spondaïque : l'alignement part de la fin et ne l'utilise pas.
local spond_eu = assert(tones.psalm_verse("exáudi me, * sermónem", "8",
    { difference = "G", euouae = G1896 }))
check(open_count(spond_eu) == 0, "spondaïque + EUOUAE : aucune note creuse chantée")
-- párvulis 4E : pár(gr) vu(gf) lis(e) ; les préparations fixes restent pleines.
local parv = assert(tones.psalm_verse(
    "Lex Dómini immaculáta, convértens ánimas: * testimónium Dómini fidéle, sapiéntiam præstans párvulis.",
    "4E"))
check(raw_has(parv, "pár=gr") and raw_has(parv, "vu=gf") and raw_has(parv, "lis=e"),
    "párvulis 4E : pár(gr) creuse, accent et finale pleins")
-- Les répétitions sur les préparations fixes de la formule restent pleines :
-- une seule creuse (Dó, voisine de l'accent), pas sur fí/li/a.
local prep = assert(tones.psalm_verse("exáudi me, * fília Dóminus", "4g"))
check(open_count(prep) == 1 and open_groups(prep) == "Dó=hr",
    "préparation : creuse sur la voisine de l'accent seulement (" .. open_groups(prep) .. ")")
-- Ténor, intonation et flexe pleins : Ps 14 v. 1 en 4E et 8G n'a aucune creuse.
for _, key in ipairs({ "4E", "8G" }) do
    local g = assert(tones.psalm_verse(
        "Dómine, quis habitábit in tabernáculo tuo? * aut quis requiéscet in monte sancto tuo?", key))
    check(open_count(g) == 0, key .. " : aucune creuse sur ténor/intonation/flexe")
end

-- 8. Terminaison du psaume = terminaison de l'EUOUAE. Cas réel de l'office
-- du 07-12-2026 (Immaculée Conception, 1res Vêpres) : antienne
-- « Tota pulchra es María » puis Ps 109 v. 1 « Dixit Dóminus Dómino meo *
-- Sede a dextris meis ». L'antienne est GregoBase 2922 (mode 1, clef c4,
-- Liber Usualis 1961 p. 1320 ; même EUOUAE à l'id 9075). EUOUAE :
-- E(h) u(h) o(g) u(f) a(g) e.(ghg). Le psaume 1g doit finir par les mêmes
-- notes : g f g g h g (les h initiaux sont la récitation du ténor).
local G2922 = [[(c4) TO(f')ta(f) pul(h)chra(h) es(ixi') Ma(g)rí(g)a,(f_h) *(;) et(hf~) má(g)cu(f)la(d) o(f)ri(e')gi(f)ná(gh)lis(ghg___) (,) non(fe) est(fg) in(ef~) te.(d.) (::) <eu>E(h) u(h) o(g) u(f) a(g) e.</eu>(ghg.) (::)]]
check(tokens(G2922) == "h h g f g ghg", "2922 : EUOUAE h h g f g ghg")
check(G2922:find("(c4)", 1, true) ~= nil, "2922 : EUOUAE en clef c4")
check(tones.difference_of(G2922, "1") == "g", "2922 : différence g (ton I)")
local exact = tones.euouae_termination(G2922, "1")
-- Le dernier neume de l'EUOUAE, g h g sur « e », est porté entier par la
-- dernière syllabe ; le jeton ouvert gr garde sa première note pour la
-- syllabe post-tonique surnuméraire (J6), et n'est pas chanté quand la
-- finale est spondaïque.
check(exact == "hr g f 'g gr ghg.", "2922 : terminaison exacte de l'EUOUAE (" .. tostring(exact) .. ")")
-- La même EUOUAE notée deux degrés plus bas en clef c3 doit redonner la même
-- terminaison (même hauteur), gravée dans la clef du ton (c4).
local G2922c3 = [[(c3) Ant(i)phon(i)a. (::) <eu>E(f) u(f) o(e) u(d) a(e) e.</eu>(efe.) (::)]]
check(tones.euouae_termination(G2922c3, "1") == exact,
    "EUOUAE en c3 : même terminaison, dans la clef c4 du ton")
local ps109 = assert(tones.psalm_verse(
    "Dixit Dóminus Dómino meo * Sede a dextris meis", "1",
    { intone = true, difference = "g", euouae = G2922 }))
check(ps109:sub(1, 4) == "(c4)", "Ps 109 : même clef c4 que l'EUOUAE")
check(has(ps109, "dex=g") and has(ps109, "tris=f"), "Ps 109 : dex=g tris=f (préparatoires)")
check(has(ps109, "me=g"), "Ps 109 : me reçoit le g de la pénultième syllabe de l'EUOUAE")
check(has(ps109, "is=ghg"), "Ps 109 : is reçoit tout le dernier neume de l'EUOUAE")
-- La ponctuation reste dans sa syllabe et la barre finale est séparée : pas de
-- « is- » parasite entre la dernière syllabe et (::).
check(ps109:find("is%.%(ghg%) %(::%)$") ~= nil,
    "Ps 109 : is. dans la syllabe, (::) séparé")
-- Note par note : la fin du verset est la fin de l'EUOUAE.
local function notes_after(gabc, first_text)
    local out = {}
    local seen = false
    for text, grp in pairs_of(gabc):gmatch("(%a+)=(%l+)") do
        if text == first_text then seen = true end
        if seen then out[#out + 1] = grp end
    end
    return table.concat(out)
end
local eu_flat = table.concat(tones.euouae_tokens(G2922))
check(notes_after(ps109, "dex") == eu_flat:sub(-6),
    "Ps 109 : fin de terminaison = fin de l'EUOUAE (" .. notes_after(ps109, "dex") .. ")")

-- 9. Ton 3 : la forme romaine par défaut est en clef c4 (dominante do) ;
-- l'EUOUAE des antiennes 3a/3a2/3g est appariée et sa terminaison exacte est
-- reproduite. Exemples de gregobase-office.sqlite, tous en c4 : 10679
-- (Ostende nobis Domine, 3a), 14432 (Quando natus es, 3a2), 15483 (Te semper
-- idem, 3g).
local G3A = "(c4) Ant(i)phon(i)a. (::) E(i) u(i) o(j) u(h) a(j) e.(ih) (::)"
local G3A2 = "(c4) Ant(i)phon(i)a. (::) E(i) u(i) o(j) u(hi) a(h) e.(goh) (::)"
local G3G = "(c4) Ant(i)phon(i)a. (::) E(i) u(i) o(j) u(hi) a(h) e.(g) (::)"
local function formula_notes(s)
    return ((s or ""):gsub("[^a-m]", ""))
end
check(tones.difference_of(G3A, "3") == "a", "3a : différence a (10679)")
check(tones.difference_of(G3A2, "3") == "a2", "3a2 : différence a2 (14432)")
check(tones.difference_of(G3G, "3") == "g", "3g : différence g (15483)")
check(formula_notes(tones.euouae_termination(G3A, "3")) == "jhjjih",
    "3a : terminaison exacte do la do do si la (jeton ouvert conservé pour J6)")
check(formula_notes(tones.euouae_termination(G3A2, "3")) == "jhihggh",
    "3a2 : terminaison exacte do la si la sol sol la (jeton ouvert conservé)")
check(formula_notes(tones.euouae_termination(G3G, "3")) == "jhihgg",
    "3g : terminaison exacte do la si la sol sol (jeton ouvert conservé)")

-- 10. Dernier neume de l'EUOUAE (ton II d, LU p. 114) : accent, note creuse
-- ajoutée seulement pour un mot dactylique, puis finale f, une seule note
-- pleine. La part du neume final déjà donnée au dernier jeton n'est pas
-- comptée deux fois : « Dé-us » donne De(e) us(f), pas us(ff).
check(tones.euouae_termination(G14199, "2") == "hr g 'e fr f.",
    "14199 : terminaison exacte du 2d, f finale une seule fois (" ..
    tostring(tones.euouae_termination(G14199, "2")) .. ")")
local PS13 = "Dixit insípiens in corde suo: * non est Deus"
local ps13_spond = assert(tones.psalm_verse(PS13, "2", { difference = "d", euouae = G14199 }))
check(has(ps13_spond, "us=f") and not has(ps13_spond, "us=ff"),
    "2d spondaïque : us(f), jamais us(ff) (Dé-us, LU p. 114)")
local ps13_dact = assert(tones.psalm_verse(
    "Dixit insípiens in corde suo: * non est Dóminus", "2", { difference = "d", euouae = G14199 }))
check(raw_has(ps13_dact, "mi=fr") and raw_has(ps13_dact, "nus=f"),
    "2d dactylique : mi(fr) creuse, nus(f) finale (LU p. 114)")

-- 11. Magnificat 7a du 2027-01-24 (antienne 11729, `g g h g f ed`) :
-- `[ll:1]` est une annotation de ligne supplémentaire (exsurge gabc.moon,
-- processInstructionForNote : commande « ll » -> note.lowLedgerLine), pas
-- deux notes. L'EUOUAE lue finit donc par e d (2 notes), pas e l l d ; le
-- dernier neume entier tient sur la dernière syllabe du verset.
local G11729 = "(c2) Ant(i)phon(i)a. (::) <eu>E(g) u(g) o(h) u(g) a(f) e.</eu>(e[ll:1]d..) (::)"
check(tokens(G11729) == "g g h g f ed", "11729 : [ll:1] n'est pas une note (EUOUAE e d)")
check(tones.difference_of(G11729, "7") == "a", "11729 : différence a (ton VII)")
check(tones.euouae_termination(G11729, "7") == "ir 'j ir 'h hr gf..",
    "11729 : terminaison exacte du 7a (dernier neume ed = gf) (" ..
    tostring(tones.euouae_termination(G11729, "7")) .. ")")

-- 12. Magnificat 4c, antienne 2752 (gregobase-office.sqlite) : l'EUOUAE
-- E(i) u(i) o(i) u(i) a(i) e.(h) répète le ténor i sur cinq syllabes
-- distinctes ; la formule imprimée du 4c (TONES["4alt"], LU p. 115) est
-- ir 'i hr h. La série des cinq i est de la récitation : une note par jeton
-- propriétaire, jamais un neume iiiii sur l'accent.
local G2752 = [[(c3) SI(h_i)on(i.) *(,) re(h_i)no(j_h)vá(i')be(i)ris,(i.) (;) et(f') vi(i)dé(g')bis(h) ju(f')stum(f) tu(f_e)um,(f_e) (,) qui(d') ven(e)tú(f')rus(gx) est(h') in(h) te.(f.) (::) <eu>E(i) u(i) o(i) u(i) a(i) e.</eu>(h.) (::)]]
check(tokens(G2752) == "i i i i i h", "2752 : EUOUAE i i i i i h")
check(tones.difference_of(G2752, "4") == "c", "2752 : différence c (ton IV, autre position)")
check(tones.euouae_termination(G2752, "4c") == "ir 'i hr h.",
    "2752 : terminaison exacte = formule imprimée du 4c (" ..
    tostring(tones.euouae_termination(G2752, "4c")) .. ")")
local function with_and_without_euouae(verse)
    local plain = assert(tones.psalm_verse(verse, "4c", { intone = true }))
    local exact = assert(tones.psalm_verse(verse, "4c", { intone = true, euouae = G2752 }))
    return plain, exact
end
do
    local plain, exact = with_and_without_euouae("Magníficat * ánima mea Dóminum.")
    check(exact == plain, "4c/2752 Dóminum : l'EUOUAE ne change pas le verset")
    check(raw_has(exact, "Dó=i") and raw_has(exact, "mi=hr") and raw_has(exact, "num=h"),
        "4c/2752 Dóminum : Dó(i) mi(hr) num(h)")
end
do
    local plain, exact = with_and_without_euouae("Dóminus * ómnes.")
    check(exact == plain, "4c/2752 ómnes : l'EUOUAE ne change pas le verset")
    check(raw_has(exact, "óm=i") and raw_has(exact, "nes=h"), "4c/2752 ómnes : ó(i) nes(h)")
end
do
    local plain, exact = with_and_without_euouae("Et exsultávit spíritus * in Deo salutári meo.")
    check(exact == plain, "4c/2752 meo : l'EUOUAE ne change pas le verset")
    check(raw_has(exact, "me=i") and raw_has(exact, "o=h"), "4c/2752 meo : me(i) o(h)")
end
-- Les répétitions d'un même groupe de l'EUOUAE (strophae) restent un neume :
-- E(ii) u(i) o(i) u(i) a(i) e.(h) garde les deux i du premier groupe ensemble.
local G2752stroph = "(c3) Ant(i)phon(i)a. (::) <eu>E(ii) u(i) o(i) u(i) a(i) e.</eu>(h) (::)"
check(formula_notes(tones.euouae_termination(G2752stroph, "4c")):sub(1, 2) == "ii",
    "4c : strophae d'un groupe non coupées (" ..
    tostring(tones.euouae_termination(G2752stroph, "4c")) .. ")")

print(string.format("euouae_spec: %d/%d OK", pass, total))
return assert(pass == total, tostring(total - pass) .. " échecs")
