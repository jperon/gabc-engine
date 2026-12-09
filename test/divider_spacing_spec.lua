-- Espace minimal avant une barre de division : au moins l'espace d'une
-- grande coupure neumatique (« // »), même sous compression de justification
-- et quand la barre finale est alignée à droite de la ligne.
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

local function layout(source, width)
    local ctxt = Drawing.ChantContext.new()
    -- Extension locale : l'espace minimal « // » avant les barres n'est pas
    -- le comportement amont, ce spec l'active explicitement.
    ctxt.minimumDividerSpace = true
    ctxt:setFont("Fake", 16, {}, { Regular = E.fakeFont })
    local mappings = Gabc.createMappingsFromSource(ctxt, source)
    local score = Chant.ChantScore.new(ctxt, mappings, false)
    score:performLayout(ctxt)
    score:layoutChantLines(ctxt, width)
    return ctxt, score
end

-- Écart minimal entre le bord droit de la notation précédente et une barre,
-- sur une même ligne de chant. Renvoie aussi le minimum exigé ("//").
local function minimumGap(source, width)
    local ctxt, score = layout(source, width)
    local target = ctxt.intraNeumeSpacing * ctxt.neumeSpaceMultipliers["//"]
    local lineOf = {}
    for li, line in ipairs(score.lines or {}) do
        for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
            lineOf[k] = li
        end
    end
    local worst = math.huge
    local count = 0
    local prev
    for i, n in ipairs(score.notations) do
        local prevLine = lineOf[i - 2] and score.lines[lineOf[i - 2]]
        local musical = prev and (prev.isNeume or prev.isAccidental or prev.isClef or
            prev.isDivider or prev.className == "Custos")
        if prevLine and prev == prevLine.custos then musical = false end
        if n.isDivider and musical and lineOf[i - 1] and lineOf[i - 1] == lineOf[i - 2] then
            worst = math.min(worst, n.bounds.x - prev.bounds:right())
            count = count + 1
        end
        prev = n
    end
    return worst, target, count
end

local function checkGabc(label, source, width)
    local gap, target, count = minimumGap(source, width)
    check(count > 0 and gap + 0.0001 >= target,
        string.format("%s : écart %.3f >= %.3f (%d barres)", label, gap, target, count))
end

-- Écart avant la double barre finale (dernier DoubleBar du score) et cible
-- d'un interligne de portée : Gregorio donne bar@finalfinalis = 0.29169 cm
-- pour interstafflinedistance = 0.28718 cm au facteur 17, soit ~1,016
-- interligne (gregoriotex-gsp-default.tex, gregoriotex-spaces.tex).
local function finalBarGap(source, width)
    local ctxt, score = layout(source, width)
    local prev, gap
    for _, n in ipairs(score.notations) do
        if n.isDivider and n.className == "DoubleBar" then
            gap = prev and (n.bounds.x - prev.bounds:right()) or nil
        end
        prev = n
    end
    return gap, ctxt.staffInterval * 2
end

local function checkFinal(label, source, width)
    local gap, target = finalBarGap(source, width)
    check(gap and gap + 0.0001 >= target,
        string.format("%s : écart final %.3f >= %.3f", label, gap or -1, target))
end

-- La double barre finale reçoit l'espace de la divisio finalis : un
-- interligne de portée, quel que soit l'espace explicite qui la précède.
checkFinal("double barre finale collée", "(c3) Dó(h)mi(fr)ni.(f)(::)", 80)
checkFinal("double barre finale après espace", "(c3) Dó(h)mi(fr)ni.(f) (::)", 80)
checkFinal("double barre finale après « / »", "(c3) Dó(h)mi(fr)ni.(f)/(::)", 80)
-- Une barre simple garde l'espace minimal « // » : la règle finale ne
-- s'applique qu'à la double barre.
do
    local ctxt, score = layout("(c3) Dó(h)mi(fr)ni.(f)(:)", 80)
    local prev, gap
    for _, n in ipairs(score.notations) do
        if n.isDivider then gap = prev and (n.bounds.x - prev.bounds:right()) or nil end
        prev = n
    end
    check(gap and gap + 0.0001 < ctxt.staffInterval * 2,
        string.format("barre simple inchangée : écart %.3f < %.3f", gap or -1, ctxt.staffInterval * 2))
end

-- Toutes les barres d'un même GABC, à une largeur qui force la justification.
checkGabc("barres variées, largeur 120",
    "(c4) a(f) (,) b(g) (;) c(h) (:) d(i) (::)", 120)
checkGabc("double barre finale, largeur 80", "(c3) Dó(h)mi(fr)ni.(f) (::)", 80)
-- Verset généré par gabc_tones.psalm_verse : la double barre finale alignée
-- à droite ne doit pas se coller à la dernière note.
local verse = assert(tones.psalm_verse(
    "Dixit Dóminus Dómino meo * Sede a dextris meis", "1D"))
checkGabc("verset généré ton 1D, largeur 200", verse, 200)

print("divider_spacing_spec: " .. tostring(pass) .. "/" .. tostring(total))
return assert(pass == total, tostring(total - pass) .. " cas d'espacement insuffisant")
