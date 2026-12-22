-- Comparaison du texte pointé à jgabc (Psalm Tone Tool, commit ae42fa8).
-- Elle est exacte, sauf pour les trois vecteurs du ton 6 (`6-ps109`,
-- `6-ps4`, `6-ps25`) : jgabc y pointe la médiante à 2 accents, alors que le
-- moteur retient volontairement celle à 1 accent + 1 préparation (Vaticana
-- VI, GregoBase 18360 ; `gabc_tones.moon` med_cad, variante à 2 accents
-- conservée dans `mediant_alt`) ; leur `med` et leurs rôles sont ajustés en
-- conséquence.
--
-- Les 34 vecteurs de `fixtures/pointing_vectors.lua` ont été relevés en
-- exécutant `psalmtone.js` sous Node (vm + hypher + patterns/la-hypher.js),
-- sans navigateur : `addBoldItalic` est appelé sur chaque moitié du verset,
-- comme `propers.js:2785-2786`, avec les accents/préparatoires/syllabes
-- après dernier accent lus par `getGabcTones` (`psalmtone.js:1079-1172`).
-- Ils couvrent les huit tons 1–8 et le tonus peregrinus, au moins trois
-- versets réels par ton, dont les huit versets du Ps. 109, le Gloria Patri,
-- le Sicut erat et le Magnificat.
--
-- Causes des écarts précédents, vérifiées dans jgabc :
--   psalmtone.js:493-504 (accent par défaut : monosyllabes romains, filter
--     sur les trois dernières syllabes) et :505-514 (accent implicite),
--   psalmtone.js:1289-1348 (addBoldItalic : sylsAfterBold, repli lastAccentI-2,
--     italique sans test d'accent),
--   psalmtone.js:1079-1172 (prep=0 des médians 1/2/3/5/6/7/8, prep=3 du
--     peregrinus — le port avait des valeurs relevées à la main),
--   psalmtone.js:2785-2786 (`* ` séparateur unique entre les deux membres).
local tones = require "gabc_tones"
local engine = require "gabc_engine"
require("gabc_env").set(require "gabc_pure")
local vectors = dofile "test/fixtures/pointing_vectors.lua"

local pass, total = 0, 0
local function check(ok, label)
    total = total + 1
    if ok then
        pass = pass + 1
    else
        io.write("FAIL " .. tostring(label) .. "\n")
    end
end

local nseg = 0
for _, v in ipairs(vectors) do
    local got, err = tones.pointed_text(v.text, v.tone)
    check(got ~= nil, v.id .. " : pointed_text sans erreur" .. (err and (" (" .. err .. ")") or ""))
    if got then
        check(#got == #v.segments,
            v.id .. " : " .. #got .. " segments (attendu " .. #v.segments .. ")")
        nseg = nseg + #got
        for i, s in ipairs(v.segments) do
            local g = got[i]
            if g then
                check(g.text == s.text,
                    v.id .. " #" .. i .. " texte : " .. tostring(g.text) .. " ≠ " .. tostring(s.text))
                check(g.role == s.role,
                    v.id .. " #" .. i .. " rôle : " .. tostring(g.role) .. " ≠ " .. tostring(s.role))
            end
        end
    end
end

-- Le premier verset reste noté : intonation, médiance, terminaison et gravure.
local verse = "Dixit Dóminus Dómino meo * Sede a dextris meis:"
local gabc = assert(tones.psalm_verse(verse, "1D", { intone = true }))
local t = assert(tones.resolve "1D")
local intro = tones.parse_notes(t.intonation)
check(gabc:sub(1, #"(c4)") == "(c4)", "1er verset : clé c4")
check(gabc:find("(" .. intro[1].notes .. ")", 1, true) ~= nil,
    "1er verset : intonation " .. intro[1].notes)
check(gabc:find("%(;%)") ~= nil and gabc:find("%(::%)") ~= nil,
    "1er verset : médiance et terminaison notées")
local term = tones.parse_notes(t.terminations.D.notes)
check(gabc:find("(" .. term[#term].notes .. ")", 1, true) ~= nil
        and gabc:sub(-4) == "(::)",
    "1er verset : finale " .. term[#term].notes .. " avant (::)")
local ok, svg, _, rerr = pcall(engine.render, gabc, 400, {})
check(ok and svg and #svg > 0 and not rerr,
    "1er verset : gravure sans erreur" .. (ok and "" or (" : " .. tostring(svg))))

-- Aucun des versets de la comparaison ne doit faire échouer la gravure.
for _, v in ipairs(vectors) do
    local g = assert(tones.psalm_verse(v.text, v.tone))
    local rendered, out, _, err = pcall(engine.render, g, 400, {})
    check(rendered and out and #out > 0 and not err,
        v.id .. " : psalm_verse gravé sans erreur"
        .. (rendered and "" or (" : " .. tostring(out))))
end

print(string.format("pointing_spec: %d/%d OK (%d versets jgabc, %d segments)", pass, total, #vectors, nseg))
return assert(pass == total, tostring(total - pass) .. " échecs")
