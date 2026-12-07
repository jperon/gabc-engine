-- EUOUAE : lecture de la terminaison notée dans l'antienne et choix de la
-- différence du ton. Échantillons réels de gregobase-office.sqlite (GABC cité
-- par son id GregoBase). Sources : GABC `<eu>` (euouae) ; LU pp. 112-117 ;
-- jgabc psalmtone.js g_tones (terminaisons).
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
check(tones.difference_of(G14199, "9Z") == nil, "ton inconnu : nil")
check(tones.difference_of("(c4) al(d)le(fe)lú(k.) (::)", "2") == nil, "sans EUOUAE : nil")

-- 3. Terminaison exacte : les notes de l'EUOUAE, transposées dans la clef du
-- ton et calées sur la terminaison de la différence.
local term, diff = tones.euouae_termination(G14199, "2")
check(term == "h h h g ef f" and diff == "d", "14199 : terminaison exacte = EUOUAE")
-- Même antienne notée en c4 (toutes les notes +5 positions, la clef c4 est une
-- quinte au-dessus de f3 dans ce système de positions) : la terminaison doit
-- revenir identique en f3.
local function shift(gabc, delta)
    local body = gabc:gsub("^%(f3%)", "")
    body = body:gsub("%(([^)]*)%)", function(grp)
        local clean = grp:gsub("%b[]", "")
        clean = clean:gsub("[a-m]", function(c) return string.char(c:byte() + delta) end)
        return "(" .. clean .. ")"
    end)
    return "(c4)" .. body
end
local shifted = shift(G14199, 5)
check(shifted:find("(c4)", 1, true) ~= nil, "variante transposée : clef c4")
local term2, diff2 = tones.euouae_termination(shifted, "2")
check(term2 == "h h h g ef f" and diff2 == "d", "clef c4 : même terminaison en f3")
check(tones.euouae_termination("(c4) al(d)le(fe)lú(k.) (::)", "2") == nil, "sans EUOUAE : nil")

-- 4. Fin de verset : ponctuation finale et jamais de tiret de liaison sur la
-- dernière syllabe. Verset réel du Ps. 13 (office du 07-12-2026).
local VERSE = "Dixit insípiens in corde suo: * non est Deus"
local v = assert(tones.psalm_verse(VERSE, "2", { intone = true, difference = "d" }))
check(v:find("us%(f%)%. %(::%)$") ~= nil, "fin sans ponctuation : point ajouté")
check(v:find("us%([^)]*%)%-") == nil, "fin sans ponctuation : aucun tiret de liaison")
check(v:find("us(f)", 1, true) ~= nil, "dernière syllabe gravée")
local v2 = assert(tones.psalm_verse(VERSE .. ".", "2", { difference = "d" }))
check(v2:find("us%(f%)%. %(::%)$") ~= nil, "point final conservé")
local v3 = assert(tones.psalm_verse(VERSE .. ":", "2", { difference = "d" }))
check(v3:find("us%(f%):%. %(::%)$") ~= nil, "deux-points gardé, point ajouté")
local v4 = assert(tones.psalm_verse(VERSE .. "?", "2", { difference = "d" }))
check(v4:find("us%(f%)%? %(::%)$") ~= nil, "interrogation gardée, pas de point")
local v5 = assert(tones.psalm_verse(VERSE .. "-", "2", { difference = "d" }))
check(v5:find("us%(f%)%. %(::%)$") ~= nil, "tiret final retiré")

-- 5. Terminaison exacte demandée : les notes de l'EUOUAE remplacent la table.
local exact = assert(tones.psalm_verse(VERSE, "2", { intone = true, difference = "d", termination = "h h h g ef f" }))
local exact_plain = exact:gsub("</?[bi]>", "")
check(exact_plain:find("non(h) est(g) De(ef)us(f).", 1, true) ~= nil,
    "terminaison exacte : non(h) est(g) De(ef)us(f)")
local table_term = assert(tones.psalm_verse(VERSE, "2", { intone = true, difference = "d" }))
check(table_term ~= exact, "terminaison exacte différente de la table")

print(string.format("euouae_spec: %d/%d OK", pass, total))
return assert(pass == total, tostring(total - pass) .. " échecs")
