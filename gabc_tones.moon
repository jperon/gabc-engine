-- gabc_tones.moon — prototype pur (sans KOReader, sans breviarium).
--
-- Produit du GABC pour (a) un verset de psaume/cantique écrit en texte DO
-- (accents aigus, `†` flexe, `*` médiante) et (b) quelques formules fixes.
--
-- Aucune règle musicale n'est inventée ici : les hauteurs viennent des
-- quinze « Toni communes » de GregoBase (ids 18352–18366), dont les mélodies
-- sont celles des « Eight Tones of the Psalms » du Liber Usualis, pp. 112–117.
-- Les règles d'application sont celles du LU, citées au point d'usage :
--   p. 112  « The first verse of a psalm is always intoned by the Cantor with
--             the formula of intonation proper to each tone. The following
--             verses begin on the dominant. »
--   p. 113  intonation répétée au 1er verset de chaque psaume/division, mais
--           pas sous un seul Gloria Patri ; répétée à chaque verset des
--           cantiques Benedictus, Magnificat, Nunc dimittis.
--   p. 113  « The flex is made by lowering the voice a second or a third,
--             according to the tone, on the last syllable before the sign †
--             or even on the second last syllable, if this syllable be not
--             accented. » (S.C.R., 8 juil. et 12 déc. 1912).
--   pp. 113–117  médiantes et terminaisons « of 1 accent with 2 preparatory
--             syllables » / « of 2 accents » ; la finale de l'antienne donne
--             la différence (lettre de la note finale du GABC).
--
-- Limites du prototype (à ne pas confondre avec une règle) : une seule
-- terminaison par ton (1 accent, 2 préparatoires), pas de tonus in directum,
-- pas de choix solennel/férial automatique, pas d'alleluias de différence.

gabc_tones = {}

-- Hauteurs lues dans les GABC des tons (c4 = clef de ut sur la 4e ligne).
-- `hr`, `gr` etc. sont des notes « cavum » (r), telles qu'elles figurent
-- dans les tableaux GregoBase.
TONES =
    "1D":
        id: 18352
        page: "LU p. 113 (Tonus I) ; GregoBase 18352"
        clef: "c4"
        tenor: "h"
        intonation: { "f", "gh" }
        flex: "gr"
        mediant: { "h", "g", "hr", "h" }
        termination: { "g", "f hr", "hg", "d" }
        final: "d"
    "4E":
        id: 18357
        page: "LU p. 115 (Tonus IV) ; GregoBase 18357"
        clef: "c4"
        tenor: "h"
        intonation: { "h", "gh" }
        flex: "gr"
        mediant: { "g", "h", "i hr", "h" }
        termination: { "h", "ih gr", "gf", "e" }
        final: "e"
    "8G":
        id: 18362
        page: "LU p. 117 (Tonus VIII) ; GregoBase 18362"
        clef: "c4"
        tenor: "j"
        intonation: { "g", "h" }
        flex: "hr"
        mediant: { "j", "j", "k jr", "j" }
        termination: { "i", "j", "h gr", "g" }
        final: "g"

gabc_tones.TONES = TONES

-- Formules fixes : GABC des pières GregoBase citées avec leur page de LU.
-- Le GABC est recopié tel quel (corps après le double `%%`) ; l'en-tête
-- n'est pas modifié, seul le nom de la clé change.
FIXED =
    deus_festal:
        id: 7417
        page: "LU p. 250 (Deus in adjutorium, ton festif)"
        gabc: [[(c3) DE(h)us(h'_) (,) in(h) ad(h)ju(h)tó(hi)ri(h)um(h) me(h)um(h'_) in(h)tén(gh)de.(h.) (::)
<sp>R/</sp>. Dó(h)mi(h)ne(h'_) (,) ad(h) ad(h)ju(h)ván(h)dum(h) me(h'_) fe(h)stí(gh)na.(h.) (:)
Gló(h)ri(h)a(h) Pa(h)tri,(h) et(h) Fí(h)li(h)o,(h'_) (,) et(h) Spi(h)rí(h)tu(h)i(h) San(gh)cto.(h.) (:)
Sic(h)ut(h) e(h)rat(h) in(h) prin(h)cí(h)pi(h)o,(h) et(h) nunc,(h) et(h) sem(h)per,(h.) (,) et(h) in(h) saé(h)cu(h)la(h) sae(h)cu(h)ló(h)rum.(h) A(gh)men.(h.) (;)
Al(h)le(i)lú(hg~){ia}.(g.) (::) (Z-)
<alt>A Septuagesima usque ad Pascha, loco Alleluia, dicitur :</alt>
Laus(h) ti(h)bi(h) Dó(h)mi(h)ne(h'_) Rex(h) ae(h)tér(h)nae(i) gló(h')ri(g)ae.(g.) (::)]]
    deus_simple:
        id: 8235
        page: "LU p. 263 (Deus in adjutorium, ton simple)"
        gabc: [[(c3) DE(h)us(h'_) (,) in(h) ad(h)ju(h)tó(i)ri(h)um(h) me(h)um(h'_) in(h)tén(g)de.(h.) (::)
<sp>R/</sp>. Dó(h)mi(h)ne(h'_) (,) ad(h) ad(h)ju(h)ván(h)dum(h) me(h'_) fe(h)stí(g)na.(h.) (:) Gló(h)ri(h)a(h) Pa(h)tri,(h) et(h) Fí(h)li(h)o,(h'_) (,) et(h) Spi(h)rí(h)tu(h)i(h) San(g)cto.(h.) (:) Sic(h)ut(h) e(h)rat(h) in(h) prin(h)cí(h)pi(h)o,(h) et(h) nunc,(h) et(h) sem(h)per,(h.) (,) et(h) in(h) saé(h)cu(h)la(h) sae(h)cu(h)ló(h)rum.(h) A(g)men.(h.) (;) Al(h)le(i)lú(hg~){ia}.(g.) (::) <i>Or :</i>() Laus(h) ti(h)bi(h) Dó(h)mi(h)ne(h'_) Rex(h) ae(h)tér(h)nae(i) gló(h')ri(h)ae.(g.) (::)]]
    domine_labia:
        id: 9173
        page: "LU p. 368 (Domine labia mea aperies)"
        gabc: [[(c3) DO(h)mi(h)ne,(h'_) lá(h)bi(h)a(h) me(h)a(h) a(h)pé(g)ri(h)es.(h.) (::) <sp>R/</sp>. Et(h) os(h) me(h)um(h) an(h)nun(h)ti(h)á(h)bit(h) lau(h)dem(h) tu(g)am.(h.) (::)]]
    adjutorium_nostrum:
        id: 2426
        page: "LU p. 285 (Adjutorium nostrum)"
        gabc: [[(c4) AD(f)ju(g)tó(h')ri(g)um(f') no(g)strum(f'_) *(,) in(f) nó(e_[uh:l]f)mi(g)ne(fe) Dó(d)mi(d)ni.(d.) (::) <eu>E(h) u(h) o(g) u(f) a(g) e.</eu>(ghg.) (::)]]
    benedicamus_advent:
        id: 9841
        page: "LU p. 127 (Benedicamus Domino, dimanches d'Avent et de Carême)"
        gabc: [[(c4) BE(f)ne(f')di(g)cá(gv_[oh:h]FE)mus(d_c) Dó(ixf!gwhg/hih)mi(gf)no.(f.) (::) (Z-)
<sp>R/</sp>. De(fggvFE)o(d_c) grá(ixf!gwhg/hih)ti(gf)as.(f.) (::)]]
    benedicamus_minor:
        id: 9847
        page: "LU p. 240 (Benedicamus Domino, heures mineures ; Fidelium animae)"
        gabc: [[(c3) <sp>V/</sp>. Be(h')ne(h)di(h)cá(hi)mus(i') Dó(i)mi(i)no.(ivHG.) (::)
<sp>R/</sp>. De(i)o(i') grá(i)ti(i)as.(ivHG.) (::) (e+Z-)
<sp>V/</sp>. Fi(e)dé(e)li(e)um(e) á(e)ni(e)mae(e) per(e) mi(e)se(e)ri(e)cór(e)di(e)am(e) De(e)i(e) re(e)qui(e)é(e)scant(e) in(e) pa(e)ce.(e.) (::)
<sp>R/</sp>. A(e.)men.(e.) (::)]]
    gloria_patri_8:
        id: 4624
        page: "Graduel 1961 p. 137* = mêmes formules que LU pp. 113–117 (Gloria Patri VIII)"
        gabc: [[(c4) GLó(g)ri(hg)a(gj) Pa(j)tri,(j) et(j) Fí(j)li(j)o,(j.) (,) et(j) Spi(j)rí(ji)tu(jk)i(k) San(jk)cto.(j.) *(:) Sic(jh)ut(hj) e(j)rat(j) in(j) prin(j)cí(j)pi(j)o,(j.) (,) et(ji) nunc,(jk) et(k) sem(jk)per,(j.) (:) et(jh) in(hj) saé(j)cu(j)la(j) sae(j)cu(jji)ló(gh)rum.(ji) A(h)men.(g.) <i>vel</i>(::) <eu>E(j) u(jji) o(gh) u(ji) a(h) e.</eu>(ghd___/ffg.) (::)]]
    versus_minor:
        id: 20918
        page: "Antiphonale monasticum I, 2005, p. 532 (vers des heures mineures)"
        gabc: [[(c3) Ve(h)ni,(h) Dó(h)mi(h)ne,(h) et(h) no(h)li(h) tar(h)dá(h)(fr)re.(f) (::)]]

gabc_tones.FIXED = FIXED

-- Une syllabe porte son texte tel qu'il sera écrit dans le GABC et un
-- drapeau d'accent. Les accents sont ceux du texte DO (l'aigu y marque
-- l'accent tonique qui commande la médiation et la terminaison, LU pp.
-- 113–117) ; le prototype ne les devine jamais.
accented = (word) ->
    return true if word\find "[áéíóúýǽ]"
    return true if word\find "́", 1, true
    false

-- Découpe un verset DO : retire la référence `/:ps:vers:/` et les rubriques
-- `/:(…):/`, puis isole `†` (flexe) et `*` (médiante).
parse_verse = (text) ->
    t = tostring text or ""
    t = t\gsub("^/:[^%s]+%s*", "")
    t = t\gsub("/:%b():%s*", "")
    syllables = {}
    flex_at = nil
    med_at = nil
    for word in t\gmatch "%S+"
        if word == "†"
            flex_at = #syllables
        elseif word == "*"
            med_at = #syllables
        else
            syllables[#syllables + 1] = {
                text: word
                accent: accented word
            }
    { :syllables, :flex_at, :med_at }

gabc_tones.parse_verse = parse_verse

note_for = (syllable, notes) -> "#{syllable.text}(#{notes})"

-- Génère le GABC d'un verset. `opts.intone` (défaut true) commande
-- l'intonation du Cantor (LU p. 112) ; mettre false pour les versets
-- suivants, qui « begin on the dominant ».
psalm_verse = (text, tone_name, opts) ->
    tone = TONES[tone_name]
    unless tone
        return nil, "ton inconnu : #{tostring tone_name}"
    opts = {} unless opts
    intone = opts.intone
    intone = true if intone == nil
    parsed = parse_verse text
    syllables = parsed.syllables
    unless #syllables > 0
        return nil, "verset vide"

    med_at = parsed.med_at or #syllables
    first = {}
    for i = 1, med_at
        first[#first + 1] = syllables[i]
    second = {}
    for i = med_at + 1, #syllables
        second[#second + 1] = syllables[i]

    out = { "(#{tone.clef})" }
    -- Première moitié : intonation (1er verset seulement), flexe à `†`
    -- (LU p. 113), puis cadence de médiante sur les quatre dernières
    -- syllabes (1 accent, 2 préparatoires, LU pp. 113–117).
    med_start = med_at - 3
    for i = 1, #first
        s = first[i]
        notes = tone.tenor
        if intone and i <= #tone.intonation
            notes = tone.intonation[i]
        if parsed.flex_at and i == parsed.flex_at
            notes = tone.flex
        if i >= med_start and i <= med_at
            notes = tone.mediant[i - med_start + 1]
        out[#out + 1] = note_for s, notes
        out[#out + 1] = "(,)" if parsed.flex_at and i == parsed.flex_at
    out[#out + 1] = "(;)"

    -- Seconde moitié : tenue jusqu'à l'accent final, puis terminaison à la
    -- différence (dernière note du GABC de l'antienne, LU pp. 113–117).
    last_accent = 0
    for i, s in ipairs second
        last_accent = i if s.accent
    last_accent = #second if last_accent == 0
    term_start = last_accent - 2
    for i, s in ipairs second
        notes = tone.tenor
        if i >= term_start and i <= last_accent
            notes = tone.termination[i - term_start + 1]
            notes ..= " " .. tone.final if i == last_accent and i == #second
        elseif i > last_accent
            notes = tone.final
        out[#out + 1] = note_for s, notes
    out[#out + 1] = "(::)"
    table.concat out, " ", 1, #out

gabc_tones.psalm_verse = psalm_verse

-- Formule fixe : GABC complet de la pièce GregoBase (les en-têtes de ces
-- pièces ne changent pas, seul `name:` est omis).
fixed = (key) ->
    entry = FIXED[key]
    return nil, "formule inconnue : #{tostring key}" unless entry
    entry.gabc, entry.id, entry.page

gabc_tones.fixed = fixed

return gabc_tones
