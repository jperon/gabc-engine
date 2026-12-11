-- Espaces autour des barres : ceux de GregorioTeX (bar@..., gsp-default.tex)
-- sont ajoutés des deux côtés, même sous compression de justification, et la
-- barre finale garde bar@finalfinalis quand elle est alignée à droite.
require("gabc_env").set(require "gabc_pure")
local E = require "exsurge.init"
local Drawing, Chant = E.Drawing, E.Chant
local Gabc = require "exsurge.gabc"
local Signs = require "exsurge.signs"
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
    -- Extension locale : l'espace de barre n'est pas compressible en dessous
    -- de sa valeur Gregorio, ce spec l'active explicitement.
    ctxt.minimumDividerSpace = true
    ctxt:setFont("Fake", 16, {}, { Regular = E.fakeFont })
    local mappings = Gabc.createMappingsFromSource(ctxt, source)
    local score = Chant.ChantScore.new(ctxt, mappings, false)
    score:performLayout(ctxt)
    score:layoutChantLines(ctxt, width)
    return ctxt, score
end

-- Écart minimal entre le bord droit de la notation précédente et une barre,
-- sur une même ligne de chant, rapporté à l'espace Gregorio de cette barre.
local function minimumGap(source, width)
    local ctxt, score = layout(source, width)
    local lineOf = {}
    for li, line in ipairs(score.lines or {}) do
        for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine do
            lineOf[k] = li
        end
    end
    local worst, worstExpected = nil, nil
    local count = 0
    local prev
    for i, n in ipairs(score.notations) do
        local prevLine = lineOf[i - 2] and score.lines[lineOf[i - 2]]
        local musical = prev and (prev.isNeume or prev.isAccidental or prev.isClef or
            prev.isDivider or prev.className == "Custos")
        if prevLine and prev == prevLine.custos then musical = false end
        -- La barre en fin de ligne est alignée au bord droit par
        -- centerDividers : son écart dépend du reste de la ligne, il est couvert
        -- par finalBarGap / checkFinal ci-dessous.
        local line = lineOf[i] and score.lines[lineOf[i]]
        local lineEnd = line and i == line.notationsStartIndex + line.numNotationsOnLine
        if n.isDivider and musical and not lineEnd and lineOf[i - 1] and lineOf[i - 1] == lineOf[i - 2] then
            local gap = n.bounds.x - prev.bounds:right()
            local expected = Signs.barSpace(ctxt, n)
            if not worst or gap - expected < worst - worstExpected then
                worst, worstExpected = gap, expected
            end
            count = count + 1
        end
        prev = n
    end
    return worst, worstExpected, count
end

local function checkGabc(label, source, width)
    local gap, expected, count = minimumGap(source, width)
    check(count > 0 and gap + 0.0001 >= expected,
        string.format("%s : écart %.3f >= %.3f (%d barres)", label, gap or -1, expected or -1, count))
end

-- Écart avant la double barre finale (dernier DoubleBar du score) et cible de
-- la divisio finalis finale : bar@finalfinalis = 0.29169 cm
-- (gregoriotex-gsp-default.tex, gregoriotex-spaces.tex).
local function finalBarGap(source, width)
    local ctxt, score = layout(source, width)
    local prev, gap
    for _, n in ipairs(score.notations) do
        if n.isDivider and n.className == "DoubleBar" then
            gap = prev and (n.bounds.x - prev.bounds:right()) or nil
        end
        prev = n
    end
    return gap, ctxt.staffInterval * ctxt.dimensions["bar@finalfinalis"]
end

local function checkFinal(label, source, width)
    local gap, expected = finalBarGap(source, width)
    check(gap and gap + 0.0001 >= expected,
        string.format("%s : écart final %.3f >= %.3f", label, gap or -1, expected))
end

-- La double barre finale reçoit l'espace de la divisio finalis de Gregorio,
-- quel que soit l'espace explicite qui la précède.
checkFinal("double barre finale collée", "(c3) Dó(h)mi(fr)ni.(f)(::)", 80)
checkFinal("double barre finale après espace", "(c3) Dó(h)mi(fr)ni.(f) (::)", 80)
checkFinal("double barre finale après « / »", "(c3) Dó(h)mi(fr)ni.(f)/(::)", 80)
-- Une barre simple reçoit bar@maior, pas l'espace de la finale.
do
    local ctxt, score = layout("(c3) Dó(h)mi(fr)ni.(f)(:)", 80)
    local prev, gap
    for _, n in ipairs(score.notations) do
        if n.isDivider then gap = prev and (n.bounds.x - prev.bounds:right()) or nil end
        prev = n
    end
    local expected = ctxt.staffInterval * ctxt.dimensions["bar@maior"]
    check(gap and gap + 0.0001 >= expected,
        string.format("barre simple : écart %.3f >= %.3f", gap or -1, expected))
end

-- Toutes les barres d'un même GABC, à une largeur qui force la justification.
checkGabc("barres variées, largeur 120",
    "(c4) a(f) (,) b(g) (;) c(h) (:) d(i) (::)", 120)
-- Verset généré par gabc_tones.psalm_verse : la double barre finale alignée
-- à droite ne doit pas se coller à la dernière note.
local verse = assert(tones.psalm_verse(
    "Dixit Dóminus Dómino meo * Sede a dextris meis", "1D"))
checkGabc("verset généré ton 1D, largeur 200", verse, 200)

print("divider_spacing_spec: " .. tostring(pass) .. "/" .. tostring(total))
return assert(pass == total, tostring(total - pass) .. " cas d'espacement insuffisant")
