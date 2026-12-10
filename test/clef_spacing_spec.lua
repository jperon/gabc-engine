-- Espace après la clé : c'est un minimum de gravure, jamais un blanc de
-- justification. Une ligne trop pleine (lettrine, grand texte) ne doit pas
-- rapprocher la première note de la clé au point de la chevaucher.
--
-- Gregorio ne rétrécit l'espace après la clé de début de ligne que de
-- 0.01367 cm sur 0.23 cm (spaceafterlineclef,
-- gregoriotex-gsp-default.tex:137-140) ; exsurge y met déjà moins que cela
-- (intraNeumeSpacing * interSyllabicMultiplier = 1.25 intervalle de portée).
-- Le condenser davantage est donc toujours une faute.
require("gabc_env").set(require "gabc_pure")
local E = require "exsurge.init"
local Drawing, Chant = E.Drawing, E.Chant
local Gabc = require "exsurge.gabc"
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

-- Score mis en page avec la police factice du contrat (déterministe) et la
-- lettrine active, comme le visualiseur.
local function layout(source, width, staff, text)
    local ctxt = Drawing.ChantContext.new()
    ctxt:setFont("Fake", text, {}, { Regular = E.fakeFont })
    ctxt:setGlyphScaling(staff / ctxt.glyphPunctumWidth)
    local mappings = Gabc.createMappingsFromSource(ctxt, source)
    local score = Chant.ChantScore.new(ctxt, mappings, true)
    score:performLayout(ctxt)
    score:layoutChantLines(ctxt, width)
    return ctxt, score
end

-- Écart entre le bord droit de la clé de début de ligne et le début de la
-- première notation, pour chaque ligne.
local function clefGaps(source, width, staff, text)
    local ctxt, score = layout(source, width, staff, text)
    local gaps = {}
    for _, line in ipairs(score.lines) do
        local clef = line.startingClef
        local first = score.notations[line.notationsStartIndex + 1]
        if clef and first and not first.isClef then
            gaps[#gaps + 1] = first.bounds.x - clef.bounds:right()
        end
    end
    return gaps, ctxt
end

local function checkClef(label, source, width, staff, text)
    local gaps, ctxt = clefGaps(source, width, staff, text)
    -- Plancher d'exsurge : la part non condensable d'un espace
    -- (condensingTolerance en moins). La clé ne descend jamais plus près.
    local floor = ctxt.intraNeumeSpacing * ctxt.interSyllabicMultiplier *
        (1 - ctxt.condensingTolerance)
    local worst = math.huge
    for _, gap in ipairs(gaps) do
        worst = math.min(worst, gap)
    end
    check(#gaps > 0 and worst + 0.01 >= floor,
        string.format("%s : écart clé→1re note %.3f >= %.3f (%d lignes)",
            label, worst, floor, #gaps))
end

-- Incipit de Matines, « Deus in adjutórium » (ton festif, LU p. 250), la
-- pièce même que grave le bréviaire ; l'Alléluia remplace la fin Laus tibi.
local deus = assert(tones.fixed("deus_festal", { ending = "alleluia" }))
-- Largeur gravée de la capture de référence (écran 1072 px, marges) et
-- tailles du rendu fautif : portée 14.65, texte 44 (mêmes proportions que
-- 12/18). La ligne devient trop pleine et la justification écrasait la clé.
checkClef("Deus in adjutorium, 1072 px", deus, 1036, 14.65, 44)
checkClef("Deus in adjutorium, texte plus grand", deus, 1036, 14.65, 56)
-- Même pièce à la largeur de la Kobo 1264 px : rien ne doit changer non plus.
checkClef("Deus in adjutorium, 1264 px", deus, 1210, 14.65, 44)

print("clef_spacing_spec: " .. tostring(pass) .. "/" .. tostring(total))
return assert(pass == total, tostring(total - pass) .. " cas d'espace après clé insuffisant")
