-- gabc_tones.moon — psalmodie générique : texte + ton -> GABC.
--
-- Aucune règle d'Office ici : rang, jour, heure et choix de la formule
-- restent des paramètres de l'appelant. Ce module ne connaît que le texte
-- (accents, †, *) et le ton (mélodie, différence, cadences).
--
-- Sources des mélodies (chaque entrée est citée dans `source`) :
--   Liber Usualis 1961, « The Eight Tones of the Psalms », pp. 112–117 ;
--     « The Solemn Tones » des cantiques évangéliques, pp. 213–218 ;
--     « Tones for the Prayers », p. 124 ;
--   GregoBase, « Toni Communes » 18352–18366 (Ant. Romanum II, 2009,
--     pp. 738–740 ; mêmes mélodies que le LU) ;
--   Source & Summit / jgabc, « Psalm Tone Tool », psalmtone.js (table
--     g_tones, lignes 100–276), https://github.com/bbloomf/jgabc,
--     licence Unlicense (domaine public).
--
-- Le GABC des versets est construit à partir des syllables et des accents
-- portés par gabc_latin.moon (port de jgabc). L'intonation est chantée au
-- premier verset seulement (LU p. 112), répétée à chaque verset des
-- cantiques (LU p. 113) ; les autres versets commencent sur la tenue.

latin = require "gabc_latin"

gabc_tones = {}

-- Découpe une formule jgabc en jetons : une note (ou un groupe de notes)
-- par syllabe, avec `'` pour l'accent et `.` pour le punctum morum.
parse_notes = (str) ->
    tokens = {}
    for chunk in (str or "")\gmatch "%S+"
        accent = false
        if chunk\sub(1, 1) == "'"
            accent = true
            chunk = chunk\sub 2
        dots = 0
        while chunk\sub(-1) == "."
            dots += 1
            chunk = chunk\sub 1, -2
        tokens[#tokens + 1] =
            notes: chunk
            accent: accent
            dots: dots
            open: (chunk\match "r$") ~= nil
    tokens

gabc_tones.parse_notes = parse_notes

-- Chaque ton : id GregoBase, page LU, citation complète, clé, tenue,
-- intonation, flexe, médiation (jgabc g_tones), médiation solennelle des
-- cantiques, et toutes les terminaisons/différences usuelles.
-- Les cadences sont {accents, préparatoires} telles que le LU les décrit
-- et que jgabc les marque dans la formule.
TONES =
    ["1"]:
        id: 18352
        mode: 1
        page: "LU p. 113 (Tonus I)"
        source: "jgabc psalmtone.js g_tones['1.'] (l. 101–115) ; GregoBase 18352 ; LU p. 113"
        clef: "c4"
        tenor: "h"
        flex: "gr"
        intonation: "f gh"
        mediant: "f gh hr 'ixi hr 'g hr h."
        solemn: "f gh hr hg ixgi h hr 'hg gh.."
        med_cad: { accents: 2, prep: 0, after: 0 }
        term_cad: { accents: 1, prep: 2, after: 0 }
        final: "D"
        terminations:
            -- Noms du LU (D, D-, D2) et alt GregoBase de 18352 : D = d3,
            -- D- = d2 ; D2 (cadence dactylique) n'a pas de d correspondant.
            D: notes: "hr g f 'gh gr gvFED.", source: "jgabc 1.D ; GregoBase 18352 alt d3 (même mélodie) ; LU p. 113"
            "D-": notes: "hr g f 'g gr gvFED.", source: "jgabc 1.D- ; GregoBase 18352 alt d2 ; LU p. 113"
            D2: notes: "hr g f gr 'gf d.", source: "jgabc 1.D2 ; aucun d dans 18352 (cadence dactylique du LU) ; LU p. 113"
            f: notes: "hr g f 'gh gr gf..", source: "jgabc 1.f ; GregoBase 18352 alt f ; LU p. 113"
            g: notes: "hr g f 'gh gr g.", source: "jgabc 1.g ; GregoBase 18352 alt g ; LU p. 113"
            g2: notes: "hr g f 'g gr ghg.", source: "jgabc 1.g2 ; GregoBase 18352 alt g2 ; LU p. 113"
            g3: notes: "hr g f 'h gr g.", source: "jgabc 1.g3 ; GregoBase 18352 alt g3"
            a: notes: "hr g f 'g hr h.", source: "jgabc 1.a ; GregoBase 18352 alt a"
            a2: notes: "hr g f 'g gr gh..", source: "jgabc 1.a2 ; GregoBase 18352 alt a2"
            a3: notes: "hr g f 'gh gr gh..", source: "jgabc 1.a3 ; GregoBase 18352 alt a3"
    ["2"]:
        id: 18353
        mode: 2
        page: "LU p. 114 (Tonus II)"
        source: "jgabc psalmtone.js g_tones['2.'] (l. 116–120) ; GregoBase 18353 ; LU p. 114"
        clef: "f3"
        tenor: "h"
        flex: "fr"
        intonation: "e f"
        mediant: "e f hr 'i hr h."
        solemn: "e fe eh hr hg hi i 'hi hr h."
        med_cad: { accents: 1, prep: 0, after: 0 }
        term_cad: { accents: 1, prep: 1, after: 0 }
        final: "d"
        -- Autre position du 2e ton (Tonus II*, AR II 2009 p. 739) : ténor,
        -- intonation et médiante propres.
        alt: "2*"
        terminations:
            d: notes: "hr g 'e fr f.", source: "jgabc 2.termination ; GregoBase 18353 alt d ; LU p. 114"
            "--monasticus": notes: "hr g er 'ef f.", source: "jgabc g_tones['2. monasticus'] (l. 121–125)"
    -- Tonus II* (GregoBase 18354/18355, Antiphonale Romanum II 2009 p. 739) :
    -- autre position du 2e ton. Le GABC donne l'intonation i hi, le ténor i,
    -- la flexe hr et la médiante h i 'j ir i (Sic(i) in(hi)cí(i)pi(i)tur,
    -- fléc(i)ti(hr)tur, me(h)di(i)a(j ir)tur;(i)).
    ["2*"]:
        id: 18354
        mode: 2
        page: "Antiphonale Romanum II, 2009, p. 739 (Tonus II*)"
        source: "GregoBase 18354/18355 Tonus II* ; LU p. 114 (ton II, comparaison)"
        clef: "f3"
        tenor: "i"
        flex: "hr"
        intonation: "i hi"
        mediant: "i hi hr h i i h i 'j ir i."
        med_cad: { accents: 1, prep: 2, after: 0 }
        term_cad: { accents: 1, prep: 3, after: 0 }
        final: "a"
        terminations:
            a: notes: "ir h i j 'h fr f.", source: "GregoBase 18355 Tonus II*, alt a [d] (AR II 2009, p. 739) ; annotation 2*a"
            c: notes: "i i i 'ihr h.", source: "GregoBase 18354 Tonus II*, alt c [f] (AR II 2009, p. 739) ; annotation 2*c"
            -- d [g] du II* : renommé d* car le d ordinaire (h g e f) existe déjà.
            "d*": notes: "ir h i j 'h ir i.", source: "GregoBase 18354/18355 Tonus II*, alt d [g] (AR II 2009, p. 739)"
    ["3"]:
        id: 18356
        mode: 3
        page: "LU p. 114 (Tonus III)"
        source: "jgabc psalmtone.js g_tones['3.'] (l. 126–135) ; LU p. 114 ; GregoBase 18356 (comparaison)"
        clef: "c4"
        tenor: "j"
        flex: "hr"
        intonation: "g hj"
        mediant: "g hj jr 'k jr jr 'ih j."
        solemn: "g hj jr 'jk jr jr 'ih hj.."
        med_cad: { accents: 2, prep: 0, after: 1 }
        term_cad: { accents: 1, prep: 1, after: 0 }
        final: "a"
        -- Variante monastique à dominante si (Matines de Noël).
        alt: "3m"
        terminations:
            a: notes: "jr h 'j jr ih..", source: "jgabc 3.a ; GregoBase 18356 alt a ; LU p. 114"
            b: notes: "jr h 'j jr i.", source: "jgabc 3.b ; GregoBase 18356 alt b ; LU p. 114"
            -- jgabc porte « ji » là où les EUOUAE des antiennes donnent
            -- do la si la sol la : la note si après le do initial est en trop.
            a2: notes: "jr h i 'h gr gh..", source: "jgabc 3.a2 corrigé (EUOUAE 3a2 : do la si la sol la) ; GregoBase 18356 alt a2"
            g: notes: "jr h i 'h gr g.", source: "jgabc 3.g corrigé (EUOUAE 3g : do la si la sol) ; GregoBase 18356 alt g"
            g2: notes: "jr h j i 'h gr g.", source: "jgabc 3.g2 ; GregoBase 18356 alt g2"
    -- Tonus III monastique : même cadence, récitation un degré plus bas (si).
    -- L'Office romain ne l'emploie qu'aux Matines de Noël (Antiphonale de
    -- Noël) ; partout ailleurs le ton 3 ordinaire ci-dessus (dominante do)
    -- s'emploie. L'appelant choisit « 3m » pour cette variante.
    ["3m"]:
        id: 18356
        mode: 3
        page: "LU p. 114 (Tonus III, forme monastique à dominante si)"
        source: "jgabc psalmtone.js g_tones['3. antiquo'] (l. 136–146) ; dominante si du ton monastique, LU / Antiphonale de Noël (Matines de Noël)"
        clef: "c4"
        tenor: "i"
        flex: "hr"
        intonation: "g hi"
        mediant: "g hi ir 'k jr jr 'ih j."
        solemn: "g hi ir 'jk jr jr 'ih hj.."
        med_cad: { accents: 2, prep: 0, after: 1 }
        term_cad: { accents: 1, prep: 1, after: 0 }
        final: "a"
        terminations:
            a: notes: "ir 'j hr hr 'j jr ih..", source: "jgabc 3. antiquo a ; EUOUAE 3a des antiennes (si si do la do si la)"
            b: notes: "ir 'j hr hr 'j jr i.", source: "jgabc 3. antiquo b ; EUOUAE 3b"
            a2: notes: "ir 'j hr hi 'h gr gh..", source: "jgabc 3. antiquo a2"
            a3: notes: "ir 'ji hr hi 'h gr gh..", source: "jgabc 3. antiquo a3"
            g: notes: "ir 'j hr hi 'h gr g.", source: "jgabc 3. antiquo g"
            g2: notes: "ir 'ji hr hi 'h gr g.", source: "jgabc 3. antiquo g2"
    ["4"]:
        id: 18357
        mode: 4
        page: "LU p. 115 (Tonus IV)"
        source: "jgabc psalmtone.js g_tones['4.'] (l. 147–153) ; GregoBase 18357 ; LU p. 115"
        clef: "c4"
        tenor: "h"
        flex: "gr"
        intonation: "h gh"
        mediant: "h gh hr g h 'i hr h."
        solemn: "h gh hr hg gi i 'hi hr h."
        med_cad: { accents: 1, prep: 2, after: 0 }
        term_cad: { accents: 1, prep: 3, after: 1 }
        final: "E"
        -- Autre position du même ton (LU p. 115, « Another position of the
        -- same tone ») : ténor, flexe, intonation et médiante distincts.
        alt: "4alt"
        terminations:
            E: notes: "hr g h ih gr 'gf e.", source: "jgabc 4.E ; GregoBase 18357 alt e ; LU p. 115"
            g: notes: "hr 'h gr g.", source: "jgabc 4.g ; GregoBase 18357 alt g ; LU p. 115"
    ["4alt"]:
        id: 18357
        mode: 4
        page: "LU p. 115 (Tonus IV, « Another position of the same tone »)"
        source: "jgabc psalmtone.js g_tones['4. alt'] (l. 160–168) ; LU p. 115"
        clef: "c3"
        tenor: "i"
        flex: "hr"
        intonation: "i hi"
        mediant: "i hi ir h i 'j ir i."
        solemn: "i hi ir ih hj j 'ij ir i."
        med_cad: { accents: 1, prep: 2, after: 0 }
        term_cad: { accents: 1, prep: 3, after: 0 }
        final: "A"
        terminations:
            A: notes: "ir h i j 'h fr f.", source: "jgabc g_tones['4. alt'].terminations['A'] (psalmtone.js l. 163–166) ; LU p. 115, « Another position of the same tone »"
            "A*": notes: "ir h i j 'h fr fg..", source: "jgabc g_tones['4. alt'].terminations['A*'] (psalmtone.js l. 163–166) ; LU p. 115"
            c: notes: "ir 'i hr h.", source: "jgabc g_tones['4. alt'].terminations['c'] (psalmtone.js l. 163–166) ; LU p. 115"
            d: notes: "ir h i j 'h ir i.", source: "jgabc g_tones['4. alt'].terminations['d'] (psalmtone.js l. 163–166) ; LU p. 115"
    ["5"]:
        id: 18359
        mode: 5
        page: "LU p. 115 (Tonus V)"
        source: "jgabc psalmtone.js g_tones['5.'] (l. 179–183) ; GregoBase 18359 (IIV*V) ; LU p. 115"
        clef: "c3"
        tenor: "h"
        flex: "fr"
        intonation: "d f"
        mediant: "d f hr 'i hr h."
        solemn: "d f hr i 'i hr h."
        med_cad: { accents: 1, prep: 0, after: 0 }
        term_cad: { accents: 2, prep: 0, after: 0 }
        final: "a"
        terminations:
            a: notes: "hr 'i gr 'h fr f.", source: "jgabc 5.termination ; GregoBase 18359 alt a ; LU p. 115 (terminaison à 2 accents)"
    ["6"]:
        id: 18360
        mode: 6
        page: "LU p. 116 (Tonus VI)"
        source: "jgabc psalmtone.js g_tones['6.'] (l. 184–188) ; GregoBase 18360 ; LU p. 116"
        clef: "c4"
        tenor: "h"
        flex: "gr"
        intonation: "f gh"
        -- Médiante à 1 accent (AR II 2009 / Vaticana VI, GregoBase 18360) ;
        -- le LU imprime aussi la variante à 2 accents, conservée dans
        -- mediant_alt.
        mediant: "f gh hr g 'h fr f."
        mediant_alt: "f gh hr 'ixi hr 'g hr h."
        solemn: "f gh hr hg ixgi h hr 'hg gh.."
        med_cad: { accents: 1, prep: 1, after: 0 }
        term_cad: { accents: 1, prep: 2, after: 0 }
        final: "f"
        terminations:
            f: notes: "hr f gh 'g fr f.", source: "jgabc 6.termination ; GregoBase 18360 alt f ; LU p. 116"
    ["7"]:
        id: 18361
        mode: 7
        page: "LU p. 116 (Tonus VII)"
        source: "jgabc psalmtone.js g_tones['7.'] (l. 193–204) ; GregoBase 18361 ; LU p. 116"
        clef: "c3"
        tenor: "i"
        flex: "hr"
        intonation: "hg hi"
        mediant: "hg hi ir 'k jr j 'i jr j."
        mediant_short: "hg hi ir i."
        solemn: "ehg hi ir 'ik jr jr 'ji ij.."
        med_cad: { accents: 2, prep: 0, after: 0 }
        term_cad: { accents: 2, prep: 0, after: 0 }
        final: "a"
        terminations:
            a: notes: "ir 'j ir 'h hr gf..", source: "jgabc 7.a ; GregoBase 18361 alt a ; LU p. 116"
            b: notes: "ir 'j ir 'h hr g.", source: "jgabc 7.b ; LU p. 116"
            c: notes: "ir 'j ir 'h hr gh..", source: "jgabc 7.c ; GregoBase 18361 alt c ; LU p. 116"
            c2: notes: "ir 'j ir 'h hr ih..", source: "jgabc 7.c2 ; GregoBase 18361 alt c2 ; LU p. 116"
            d: notes: "ir 'j ir 'h hr gi..", source: "jgabc 7.d ; LU p. 116"
    ["8"]:
        id: 18362
        mode: 8
        page: "LU p. 117 (Tonus VIII)"
        source: "jgabc psalmtone.js g_tones['8.'] (l. 205–212) ; GregoBase 18362 ; LU p. 117"
        clef: "c4"
        tenor: "j"
        flex: "hr"
        intonation: "g h"
        mediant: "g h jr 'k jr j."
        solemn: "g hg gj jr ji jk k 'jk jr j."
        med_cad: { accents: 1, prep: 0, after: 0 }
        term_cad: { accents: 1, prep: 2, after: 0 }
        final: "G"
        terminations:
            G: notes: "jr i j 'h gr g.", source: "jgabc 8.G ; GregoBase 18362 alt g ; LU p. 117"
            "G*": notes: "jr i j 'h gr gh..", source: "jgabc 8.G* (psalmtone.js l. 208) ; LU p. 117"
            g2: notes: "jr i j 'h gr ghg.", source: "GregoBase 18362 Tonus VIII, alt g2 (finale ghg) ; LU p. 117 ; annotation 8g2"
            c: notes: "jr h j 'k jr j.", source: "jgabc 8.c ; LU p. 117"
            e: notes: "jr i j 'h gr e.", source: "antienne 14194 « María dixit », finale e (GregoBase 14194) ; LU p. 117, terminaison à 1 accent et 2 préparatoires ; transposition de 8.G sur la différence e — cas absent de la table de démonstration"
    ["per"]:
        id: 18366
        mode: 4
        page: "LU p. 117 (The « Peregrinus » Tone)"
        source: "jgabc psalmtone.js g_tones['per.'] (l. 213–216) ; GregoBase 18366 ; LU p. 117"
        clef: "c4"
        tenor: "h"
        flex: "h gr"
        intonation: "ixhi hr"
        mediant: "ixhi hr g ixi h 'g fr f."
        mediant_alt: "ixhi hr ixi h 'g fr f."
        med_cad: { accents: 1, prep: 3, after: 0 }
        term_cad: { accents: 1, prep: 1, after: 0 }
        final: ""
        terminations:
            "": notes: "gr d 'f fr ed..", source: "jgabc per.termination ; GregoBase 18366 ; LU p. 117 (1 accent, 1 préparatoire)"
    ["in_dir"]:
        id: nil
        mode: nil
        page: "LU p. 118 (The Tone « in directum »)"
        source: "jgabc psalmtone.js g_tones['in dir. romanus'] (l. 227–230) ; MRoth1910 Vesperale Romanum, tonus_in_directum ; LU p. 118"
        clef: "c3"
        tenor: "h"
        flex: nil
        intonation: ""
        mediant: "hr g f 'h hr h."
        med_cad: { accents: 1, prep: 2, after: 0 }
        term_cad: { accents: 1, prep: 0, after: 0 }
        final: ""
        terminations:
            "": notes: "hr f.", source: "jgabc in dir. romanus (hr f.) ; MRoth1910 tonus_in_directum ; LU p. 118"
            "--monasticus": notes: "hr h.", source: "jgabc g_tones['in dir. monasticus'] (l. 231–234)"
            "--TP": notes: "hr e f 'g fr f.", source: "jgabc g_tones['in dir. T.P.'] (l. 235–237)"
            "--horas": notes: "hr f 'g gr g.", source: "jgabc g_tones['in dir. ad Horas 2 nov ad lib.'] (l. 238–241)"

-- Noms acceptés à l'appel. Les clés historiques du prototype restent valides.
ALIASES =
    "1D": "1"
    "2f": "2"
    "3a": "3"
    "4E": "4"
    "4A": "4alt"
    "4A*": "4alt"
    "4c": "4alt"
    "4d": "4alt"
    "5a": "5"
    "6f": "6"
    "7a": "7"
    "8G": "8"
    "8g2": "8"
    "8e": "8"
    "2a": "2*"
    "2c": "2*"
    "2d*": "2*"
    "P": "per"
    "peregrinus": "per"
    "per.": "per"
    "in_directum": "in_dir"
    "in dir. romanus": "in_dir"

-- Une clé exacte (`4alt`) passe avant la lecture « mode + différence ».
resolve = (name) ->
    key = tostring name or ""
    key = ALIASES[key] or key
    -- Un nom exact (`4alt`) l'emporte sur la lecture « mode + différence ».
    tone = TONES[key]
    unless tone
        -- Un nom `8g2`, `1D2`, `7c` est un mode suivi d'une différence.
        key = (key\match "^(%d)") or key if key\match "^%d+[A-Za-z0-9%*%-]+$"
        tone = TONES[key]
    unless tone
        return nil, "ton inconnu : #{tostring name}"
    tone

-- La médiation solennelle est celle des cantiques évangéliques : LU pp.
-- 213–218 (« Magnificat. The Solemn Tones », 1 à 8), avec l'intonation
-- ornée des cantiques Benedicatus/Magnificat/Nunc dimittis, LU p. 113.
for key in *{"1", "2", "3", "4", "5", "6", "7", "8"}
    TONES[key].solemn_source = "jgabc psalmtone.js g_tones['#{key}.'].solemn ; LU pp. 213–218 (Magnificat, The Solemn Tones) ; LU p. 113 (Benedictus et Magnificat)"

for alias, key in pairs ALIASES
    TONES[alias] = TONES[key] unless TONES[alias]

gabc_tones.TONES = TONES
gabc_tones.ALIASES = ALIASES
gabc_tones.resolve = resolve

-- ---------------------------------------------------------------------------
-- EUOUAE de l'antienne : la terminaison du psaume y est notée en clair
-- (E-u-o-u-a-e = voyelles de « sæculórum amen »). Le LU l'imprime à la fin de
-- l'antienne et le psaume reprend la même formule (LU pp. 112–117) ; GABC la
-- note après le premier `(::)`, avec ou sans la balise `<eu>`.
-- Aucune règle d'Office ici : on ne lit que des notes.
-- ---------------------------------------------------------------------------

EUOUAE = { "e", "u", "o", "u", "a", "e" }

-- Texte d'une syllabe : balises retirées, ponctuation ignorée, minuscules.
euouae_lyric = (s) ->
    s = (tostring(s or "")\gsub "<[^>]->", "")
    (s\gsub "[^%a]", "")\lower!

-- Notes d'un groupe GABC : annotations [..] retirées, seules les lettres
-- a-m comptent (hauteurs ; ornements r, v, ~, points, chiffres et barres
-- écartés ; une majuscule est la même hauteur sous une autre forme).
euouae_group = (grp) ->
    clean = (tostring(grp or "")\gsub "%b[]", "")
    letters = (clean\lower!\gsub "[^a-m]", "")
    letters

-- Tokens de l'EUOUAE : une chaîne de notes par syllabe E u o u a e. On lit
-- les groupes dans l'ordre du texte, indépendamment des balises (la dernière
-- note peut suivre `</eu>`, ex. `e.</eu>(f.)`). La DERNIÈRE occurrence
-- complète gagne : l'EUOUAE est en fin d'antienne.
euouae_tokens = (gabc) ->
    src = tostring gabc or ""
    seq, toks, found = {}, {}, nil
    pos = 1
    while true
        open = src\find "(", pos, true
        break unless open
        close = src\find ")", open + 1, true
        break unless close
        lyric = euouae_lyric src\sub pos, open - 1
        if lyric != ""
            seq[#seq + 1] = lyric
            toks[#toks + 1] = euouae_group src\sub open + 1, close - 1
            if #seq > 6
                table.remove seq, 1
                table.remove toks, 1
            if #seq == 6
                complete = true
                for i = 1, 6
                    if seq[i] != EUOUAE[i]
                        complete = false
                        break
                if complete
                    found = {}
                    for t in *toks
                        found[#found + 1] = t
        pos = close + 1
    found

gabc_tones.euouae_tokens = euouae_tokens

-- Clef du corps : première `(cN)`/`(fN)` du GABC (le bémol éventuel, `cb3`,
-- ne change pas la hauteur relative des lettres).
euouae_clef = (gabc) ->
    for clef in (tostring gabc or "")\gmatch "%(([cf]b?%d)%)"
        return clef
    nil

-- Degré diatonique absolu (Do = 0) d'une lettre dans une clef.
height_of = (letter, clef) ->
    kind, line = clef\match "^([cf])b?(%d)$"
    return nil unless kind
    p = (letter\byte!) - ("c"\byte!)
    (if kind == "f" then 3 else 0) + p - (2 * tonumber(line) - 1)

-- Notes de l'EUOUAE concaténées (chaque token n'a déjà que des lettres a-m).
flat_euouae = (tokens) ->
    table.concat tokens, ""

-- Répétitions immédiates réduites : une note tenue n'est pas un degré.
squeeze = (notes) ->
    out = {}
    for c in (tostring notes)\gmatch "[a-m]"
        out[#out + 1] = c if #out == 0 or out[#out] != c
    table.concat out

-- Intervalles (mod 7) d'une suite de notes dans une clef : deux notations
-- d'une même mélodie dans des clefs différentes donnent le même contour.
contour = (notes, clef) ->
    hs = {}
    for c in (tostring notes)\gmatch "[a-m]"
        hs[#hs + 1] = height_of c, clef
    out = {}
    for i = 2, #hs
        out[#out + 1] = (hs[i] - hs[i - 1]) % 7 if hs[i] != nil and hs[i - 1] != nil
    out

-- Différence du ton dont la terminaison coïncide avec la fin de l'EUOUAE
-- (contour, répétitions réduites), ou nil. Les variantes `--` internes ne
-- sont jamais renvoyées : ce ne sont pas des différences imprimées.
difference_of = (gabc, mode) ->
    tokens = euouae_tokens gabc
    return nil unless tokens
    eu = flat_euouae tokens
    return nil if #eu == 0
    clef = euouae_clef gabc
    return nil unless clef
    tone = resolve mode
    return nil unless tone
    ec = squeeze eu
    eiv = contour ec, clef
    -- Un ton peut avoir une autre position (4 et 4alt) : ses terminaisons
    -- concourent avec celles du ton, mais avec SA clef et SA finale.
    positions = { tone }
    positions[#positions + 1] = TONES[tone.alt] if tone.alt
    candidates = {}
    for t in *positions
        for k, term in pairs t.terminations
            continue if (k\sub 1, 2) == "--"
            candidates[#candidates + 1] = { key: k, notes: term.notes, clef: t.clef, final: t.final, order: #candidates }
    -- Ordre trié : à égalité, le résultat ne dépend pas de l'ordre de `pairs`.
    table.sort candidates, (a, b) ->
        return a.key < b.key if a.key != b.key
        a.order < b.order
    best, best_score, best_final = nil, -1, false
    for cand in *candidates
        tc = squeeze euouae_group cand.notes
        continue if #tc == 0
        tiv = contour tc, cand.clef
        n = math.min #tiv, #eiv
        same = 0
        while same < n and eiv[#eiv - same] == tiv[#tiv - same]
            same += 1
        continue unless same == #tiv
        -- Même hauteur finale (classe de hauteur : les octaves d'une
        -- terminaison ne changent pas la différence).
        final_equal = (height_of(tc\sub(#tc), cand.clef) % 7) == (height_of(ec\sub(#ec), clef) % 7)
        if (#tiv > best_score) or
            (#tiv == best_score and final_equal and not best_final) or
            (#tiv == best_score and final_equal == best_final and cand.key == cand.final)
            best, best_score, best_final = cand.key, #tiv, final_equal
    best

gabc_tones.difference_of = difference_of

-- Lettre GABC d'un degré dans une clef, ramenée dans a-m à l'octave près :
-- même calcul que `height_of`, à l'envers.
letter_of = (height, clef) ->
    kind, line = clef\match "^([cf])b?(%d)$"
    return nil unless kind
    p = height - (if kind == "f" then 3 else 0) + 2 * tonumber(line) - 1
    while p < -2
        p += 7
    while p > 10
        p -= 7
    string.char(("c"\byte!) + p)

-- Réduction d'une suite de notes en hauteurs consécutives distinctes, en
-- gardant qui porte chaque note : un jeton de la formule peut partager une
-- note avec son voisin (j j successifs), et une note de l'EUOUAE peut couvrir
-- plusieurs positions (h h tenus).
formula_runs = (formula) ->
    fnotes, owners = {}, {}
    for t, tok in ipairs formula
        for c in euouae_group(tok.notes)\gmatch "[a-m]"
            if #fnotes == 0 or fnotes[#fnotes] != c
                fnotes[#fnotes + 1] = c
                owners[#owners + 1] = { t }
            else
                table.insert owners[#owners], t
    fnotes, owners

-- Même réduction pour l'EUOUAE (une position par note).
euouae_runs = (eu) ->
    enotes, runs = {}, {}
    for i, c in ipairs eu
        if #enotes == 0 or enotes[#enotes] != c
            enotes[#enotes + 1] = c
            runs[#runs + 1] = { i }
        else
            table.insert runs[#runs], i
    enotes, runs

-- Jeton propriétaire d'une note réduite : le premier porteur, sauf un accent
-- (le jeton accentué l'emporte) ; à défaut, un jeton non ouvert.
owner_of = (formula, owners_k) ->
    owner = owners_k[1]
    for t in *owners_k
        owner = t if formula[t].accent
    unless formula[owner].accent
        for t in *owners_k
            owner = t unless formula[t].open
    owner

-- Dernier jeton accentué : la queue après lui est celle des syllabes
-- post-toniques (J6).
last_accent_of = (formula) ->
    last_accent = 0
    for t = 1, #formula
        last_accent = t if formula[t].accent
    last_accent

-- Une répétition immédiate qui traverse plusieurs syllabes de l'EUOUAE
-- (E-u-o-u-a-e distincts) est la récitation du ténor, pas un neume.
run_spans = (run, eu_token) ->
    for i = 2, #run
        return true if eu_token[run[i]] != eu_token[run[1]]
    false

-- Jeton ouvert après l'accent resté sans note : il partage `note`, pour la
-- syllabe post-tonique surnuméraire (J6).
share_open_after_accent = (st, assigned, k, owner, note) ->
    formula = st.formula
    last_accent = st.last_accent
    for t in *st.owners[k]
        if t > last_accent and t != owner and formula[t].open and not assigned[t]
            assigned[t] = { note }

-- Répétition traversant plusieurs syllabes : un jeton par groupe de l'EUOUAE,
-- dans l'ordre de la série ; les groupes en trop sont la récitation, portée
-- par le ténor. Un groupe de plusieurs notes (strophae « hh ») reste entier
-- sur un seul jeton.
assign_spans = (st, assigned, k, run, owner) ->
    segments = {}
    for i in *run
        ti = st.eu_token[i]
        if #segments == 0 or segments[#segments].ti != ti
            segments[#segments + 1] = { ti: ti, notes: { i } }
        else
            table.insert segments[#segments].notes, i
    targets, seen = {}, {}
    for t in *st.owners[k]
        unless seen[t]
            seen[t] = true
            targets[#targets + 1] = t unless t == #st.formula
    si = 1
    for t in *targets
        break if si > #segments
        assigned[t] or= {}
        for i in *segments[si].notes
            table.insert assigned[t], i
        si += 1
    -- Le dernier jeton de la formule garde la note finale du groupe : la
    -- consolidation du dernier neume l'y replace de toute façon.
    if seen[#st.formula]
        assigned[#st.formula] or= {}
        table.insert assigned[#st.formula], run[#run]
    share_open_after_accent st, assigned, k, owner, run[#run]

-- Positions retenues (indices dans eu), pas les lettres : la consolidation du
-- dernier neume doit pouvoir les déplacer.
assign_run = (st, assigned, k, run, owner) ->
    notes = {}
    for i in *run
        notes[#notes + 1] = i
    -- Un jeton ouvert ne prend qu'une note : ses répétitions viennent de sa
    -- propre répétition sur les syllabes surnuméraires.
    notes = { notes[#notes] } if st.formula[owner].open and #notes > 1
    assigned[owner] or= {}
    for i in *notes
        assigned[owner][#assigned[owner] + 1] = i
    -- Un jeton ouvert qui partage cette note la garde aussi : c'est lui qui
    -- remplit la syllabe post-tonique surnuméraire d'un proparoxyton (J6).
    -- L'EUOUAE ne distingue pas deux positions d'une même hauteur.
    share_open_after_accent st, assigned, k, owner, notes[#notes]

-- Répartition des notes réduites de l'EUOUAE sur les jetons de la formule.
assign_formula = (st, assigned) ->
    for k = 1, #st.fnotes
        owner = owner_of st.formula, st.owners[k]
        run = st.runs[st.offset + k]
        if run_spans(run, st.eu_token) and #run > 1
            assign_spans st, assigned, k, run, owner
        else
            assign_run st, assigned, k, run, owner
    assigned

-- Dernier neume de l'EUOUAE (syllabe « e » de « sæculórum amen ») : il
-- appartient ENTIER à la dernière syllabe du verset. Sans cela, quand sa
-- première note est de même hauteur que la fin de la syllabe précédente,
-- la réduction des répétitions la soude à celle-ci et le neume composé est
-- coupé entre la syllabe accentuée et la finale (Ps 109 v. 1 du 08-12 :
-- « me » recevait g g h, « is » g, au lieu de « me » g et « is » g h g).
consolidate_final = (st, tokens, eu, assigned) ->
    formula = st.formula
    last_token = #tokens
    last_first = #eu
    while last_first > 1 and st.eu_token[last_first - 1] == last_token
        last_first -= 1
    -- Rien à déplacer quand la première note du dernier neume n'a pas été
    -- soudée à la syllabe précédente : la répartition ordinaire la donne déjà
    -- entière à la finale.
    merged = false
    for run in *st.runs
        if run[1] < last_first and run[#run] >= last_first
            merged = true
            break
    final_owner = #formula
    final = {}
    for i = last_first, #eu
        final[#final + 1] = i
    if merged and #final > 0 and not formula[final_owner].open
        for t = 1, #formula
            if assigned[t]
                kept = {}
                for i in *assigned[t]
                    kept[#kept + 1] = i if i < last_first
                assigned[t] = #kept > 0 and kept or nil
        -- Remplacement, pas ajout : la part du neume final déjà donnée au
        -- dernier jeton (après retrait des positions antérieures) ne doit pas
        -- être comptée deux fois. Sinon la dernière syllabe d'un spondaïque
        -- porte ff au lieu de f (ton II d, « Dé-us » : De(e) us(f), LU p. 114).
        assigned[final_owner] = final
        -- Le jeton ouvert qui suit l'accent garde la première note du neume
        -- (J6) : sans lui, une syllabe post-tonique surnuméraire n'aurait
        -- aucune note creuse.
        for t = st.last_accent + 1, final_owner - 1
            if formula[t].open and not assigned[t]
                assigned[t] = { final[1] }

-- GABC de la terminaison répartie : chaque jeton garde ses marques d'accent,
-- de punctum morum et d'ouverture.
render_termination = (formula, assigned, eu) ->
    parts = {}
    for t = 1, #formula
        tok, notes = formula[t], assigned[t]
        continue unless notes
        if #notes == 0
            continue unless tok.accent
            return nil
        s = table.concat [eu[i] for i in *notes]
        s = "'" .. s if tok.accent
        s ..= string.rep ".", tok.dots
        s ..= "r" if tok.open
        parts[#parts + 1] = s
    return nil if #parts == 0
    table.concat parts, " "

-- Terminaison exacte de l'EUOUAE, transposée dans la clef du ton et calée sur
-- la formule imprimée de la différence : chaque jeton de la formule garde ses
-- marques d'accent et d'ouverture, mais reçoit les notes de l'EUOUAE. Un jeton
-- sans note restante (répétition déjà portée par un jeton voisin) est retiré,
-- sauf l'accent : la terminaison chantée est alors l'EUOUAE elle-même.
-- L'alignement se fait de la fin vers le début (l'EUOUAE est la formule
-- complète, la table peut en donner un contour plus court) ; un jeton ouvert
-- ne consomme qu'une note, ses répétitions venant de sa propre répétition.
-- Le dernier neume de l'EUOUAE reste entier sur la dernière syllabe du
-- verset, même quand sa première note répète la fin de la syllabe précédente.
euouae_termination = (gabc, mode) ->
    tokens = euouae_tokens gabc
    return nil unless tokens
    diff = difference_of gabc, mode
    return nil unless diff
    tone = resolve mode
    term = tone and tone.terminations[diff]
    return nil unless term
    clef = euouae_clef gabc
    return nil unless clef
    eu, eu_token = {}, {}
    for ti, tok in ipairs tokens
        for c in tok\gmatch "[a-m]"
            eu[#eu + 1] = letter_of height_of(c, clef), tone.clef
            eu_token[#eu_token + 1] = ti
    formula = parse_notes term.notes
    fnotes, owners = formula_runs formula
    enotes, runs = euouae_runs eu
    -- La formule est un suffixe de l'EUOUAE (difference_of a déjà comparé les
    -- contours) : le préfixe restant est la récitation du début.
    offset = #enotes - #fnotes
    return nil if offset < 0
    for k = 1, #fnotes
        return nil if enotes[offset + k] != fnotes[k]
    st =
        :formula
        :owners
        :runs
        :eu_token
        :offset
        :fnotes
        last_accent: last_accent_of formula
    assigned = {}
    assign_formula st, assigned
    consolidate_final st, tokens, eu, assigned
    render_termination formula, assigned, eu

gabc_tones.euouae_termination = euouae_termination

-- Formules fixes : GABC des pièces GregoBase citées avec leur page de LU.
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
Laus(h) ti(h)bi(h) Dó(h)mi(h)ne(h'_) Rex(h) ae(h)tér(h)nae(i) gló(h')ri(h)ae.(g.) (::)]]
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

-- Découpage du verset en syllabes latines (gabc_latin.moon). L'API
-- historique renvoie `flex_at` et `med_at` en nombre de syllabes.
parse_verse = (text) ->
    syls = latin.syllables text
    flex_at = nil
    med_at = nil
    for i, s in ipairs syls
        flex_at = i if s.mark == "†"
        med_at = i if s.mark == "*"
    syllables = {}
    for s in *syls
        syllables[#syllables + 1] =
            text: s.text .. (s.mark or "") .. s.tail
            accent: s.accent or s.implicit
    { :syllables, :flex_at, :med_at, :syls }

gabc_tones.parse_verse = parse_verse

-- Syllabe de cadence : rôle marqué par mark_roles, ou après l'accent
-- (post-accent). Les autres sont la corde de récitation.
in_cadence = (syls, i, a) ->
    a != nil and (i > a or syls[i].role == "prep" or syls[i].role == "accent")

-- Une note n'est creuse (`r`) que sur une syllabe de la cadence qui n'est
-- pas une préparation fixe de la formule : note flexible voisine de
-- l'accent (rôle accent) ou syllabe post-accent surnuméraire d'un
-- proparoxyton (dactyle). La récitation, les préparations de la formule et
-- la note finale restent pleines (convention des livres de Solesmes : la
-- syllabe ajoutée est la creuse). jgabc marque de même la note ouverte de
-- la syllabe voisine de l'accent (`[ocba]`, psalmtone.js l. 833/905).
note_of = (tok, i, a, syls, last_i) ->
    if tok.open and not tok.accent and i != last_i and
            in_cadence(syls, i, a) and syls[i].role != "prep"
        return tok.notes
    (tok.notes\gsub "r", "")

-- Ancre : dernier jeton accentué de la formule, dernière syllabe marquée
-- accent. jgabc cale le premier sur `lastAccentI` du second
-- (psalmtone.js l. 792).
accent_anchor = (syls, tokens, first_i, last_i) ->
    acc_tok = nil
    for t = #tokens, 1, -1
        if tokens[t].accent
            acc_tok = t
            break
    anchor = nil
    for i = last_i, first_i, -1
        if syls[i].role == "accent"
            anchor = i
            break
    acc_tok, anchor

-- Formule sans accent ou syllabes sans rôle : ancien alignement, les N
-- derniers jetons sur les N dernières syllabes.
place_tail = (syls, tokens, first_i, last_i) ->
    best_k = math.min #tokens, last_i - first_i + 1
    for j = 0, best_k - 1
        syls[last_i - j].notes = note_of tokens[#tokens - j], last_i - j, nil, syls, last_i

-- Après l'accent : du dernier jeton vers la fin ; syllabes post-toniques
-- surnuméraires (dactyle) remplies par le jeton ouvert le plus proche.
place_after_accent = (syls, tokens, acc_tok, anchor, last_i) ->
    t, i = #tokens, last_i
    while t > acc_tok and i > anchor
        tok = tokens[t]
        syls[i].notes = note_of tok, i, anchor, syls, last_i
        if tok.open and not tok.accent
            while (i - anchor - 1) > (t - acc_tok - 1) and (i - 1) > anchor
                i -= 1
                syls[i].notes = note_of tok, i, anchor, syls, last_i
        i -= 1
        t -= 1

-- Segment entre deux accents : répétition du jeton ouvert tant qu'il reste
-- plus de syllabes que de jetons du segment. Une seule syllabe creuse par
-- segment : le premier jeton ouvert rencontré en remontant depuis l'accent
-- suivant (le plus proche de lui) la porte. Les autres jetons ouverts du
-- segment et les répétitions sont pleins (convention des livres de Solesmes,
-- jgabc psalmtone.js l. 552–575 : `gabcClosed` pour les répétitions).
-- Renvoie la position courante et si la syllabe creuse est posée.
place_open_segment = (syls, tokens, tok, t, i, floor, open_used) ->
    seg_tok = t - 1
    while seg_tok >= 1 and not tokens[seg_tok].accent
        seg_tok -= 1
    closed = tok.notes\gsub "r", ""
    syls[i].notes = closed
    while (i - floor - 1) > (t - seg_tok - 1) and (i - 1) > floor
        i -= 1
        syls[i].notes = closed
    unless open_used
        syls[i].notes = tok.notes
        open_used = true
    i, open_used

-- Avant l'accent : chaque jeton rejoint le rôle que mark_roles a marqué
-- (accent -> syllabe accentuée, autre -> préparatoire), et un jeton ouvert
-- se répète sur les syllabes restantes tant qu'il en reste plus que de
-- jetons. Entre deux accents d'une cadence à deux accents (médiante du
-- ton 7, terminaison du ton 5), les jetons intermédiaires se répartissent
-- sur les syllabes intermédiaires, bornées par l'accent précédent : un
-- jeton ouvert y absorbe les syllabes surnuméraires comme après le
-- dernier accent, au lieu de déborder sur la syllabe de l'accent.
place_before_accent = (syls, tokens, acc_tok, anchor, first_i, last_i) ->
    t, i = acc_tok - 1, anchor - 1
    -- Segment courant (borné par l'accent à gauche) et note creuse déjà posée.
    open_floor, open_used = nil, false
    -- Jeton ouvert immédiatement avant l'accent : jgabc le fond dans l'accent
    -- quand la syllabe porte un accent réel (psalmtone.js l. 864,
    -- `openNoteBeforeAccent`). Seulement quand cet accent est le premier de
    -- la cadence : entre deux accents, le jeton ouvert est une post-tonique
    -- du premier et se répartit sur les syllabes intermédiaires.
    if t >= 1 and tokens[t].open and not tokens[t].accent and syls[anchor].accent
        has_prev_accent = false
        for x = 1, t - 1
            has_prev_accent = true if tokens[x].accent
        t -= 1 unless has_prev_accent
    while t >= 1 and i >= first_i
        tok = tokens[t]
        -- Borne basse du segment courant : l'accent le plus proche à gauche.
        floor = first_i - 1
        for x = i - 1, first_i, -1
            if syls[x].role == "accent"
                floor = x
                break
        if floor != open_floor
            open_floor = floor
            open_used = false
        consumed = true
        if tok.open and not tok.accent
            if floor >= first_i
                i, open_used = place_open_segment syls, tokens, tok, t, i, floor, open_used
            elseif syls[i].role == "prep" or (i == anchor - 1 and syls[i].role == "accent")
                -- Préparation fixe (ou voisine immédiate de l'accent pour la
                -- note creuse d'un proparoxyton) : le jeton ouvert s'y pose et
                -- se répète sur les préparations.
                syls[i].notes = note_of tok, i, anchor, syls, last_i
                while (i - first_i) > (t - 1) and (i - 1) >= first_i and syls[i - 1].role == "prep"
                    i -= 1
                    syls[i].notes = note_of tok, i, anchor, syls, last_i
            else
                -- Jeton ouvert sans place : il ne consomme pas de syllabe
                -- (jgabc le laisse en attente, psalmtone.js l. 857 `++si`).
                consumed = false
        elseif tok.accent
            while i >= first_i and syls[i].role != "accent"
                i -= 1
            syls[i].notes = note_of(tok, i, anchor, syls, last_i) if i >= first_i
        else
            j = i
            while j > floor and syls[j].role != "prep"
                j -= 1
            if j > floor and syls[j].role == "prep"
                -- Préparation fixe de la formule : le jeton s'y pose.
                syls[j].notes = note_of tok, j, anchor, syls, last_i
                i = j
            else
                -- Plus de préparation à sa portée : le jeton consomme la
                -- syllabe courante au lieu de traverser la cadence.
                syls[i].notes = note_of tok, i, anchor, syls, last_i
        i -= 1 if consumed
        t -= 1

-- Place les notes d'une cadence sur les syllabes d'une moitié de verset en
-- suivant les rôles calculés par `mark_roles` (unique calcul des positions) :
-- le jeton accentué tombe sur la dernière syllabe de rôle accent, les jetons
-- suivants s'alignent depuis la fin, et un jeton ouvert (`r`, non accentué)
-- se répète sur les syllabes surnuméraires. C'est la marche arrière de jgabc
-- applyPsalmTone (psalmtone.js l. 753–1080) : `lastOpen` n'est pas consommé
-- et remplit tant qu'il reste plus de syllabes que de jetons
-- (`while(si > ti && s)` l. 941, `while(!s.accent && count < 2)` l. 821).
apply_cadence = (syls, tokens, tone, first_i, last_i) ->
    for i = first_i, last_i
        syls[i].notes = tone.tenor
    return if #tokens == 0
    acc_tok, anchor = accent_anchor syls, tokens, first_i, last_i
    unless acc_tok and anchor
        place_tail syls, tokens, first_i, last_i
        return
    syls[anchor].notes = note_of tokens[acc_tok], anchor, anchor, syls, last_i
    place_after_accent syls, tokens, acc_tok, anchor, last_i
    place_before_accent syls, tokens, acc_tok, anchor, first_i, last_i

-- Pointage des syllabes d'un verset : accents (gras) et préparatoires
-- (italique) des deux cadences. C'est l'unique calcul des rôles, partagé par
-- `psalm_verse` (balises <b>/<i> du GABC, comme jgabc addBoldItalic,
-- psalmtone.js l. 1257–1352, bi_formats.gabc l. 50–52) et par `pointed_text`
-- (segments {text, role}). jgabc applique la passe par membre de verset.
mark_roles = (syls, tone, med_at) ->
    med = tone.med_cad
    term = tone.term_cad
    first = {}
    for i = 1, med_at
        first[#first + 1] = syls[i]
    second = {}
    for i = med_at + 1, #syls
        second[#second + 1] = syls[i]
    -- jgabc syllabifie chaque membre séparément : la passe d'accents
    -- implicites ne doit pas franchir la médiance. On défait celle du verset
    -- entier avant de la refaire sur chaque tranche.
    for s in *syls
        if s.implicit
            s.accent = false
            s.implicit = false
    latin.add_implicit_accents first
    latin.add_implicit_accents second
    latin.mark first, med.accents, med.prep, med.after
    latin.mark second, term.accents, term.prep, term.after
    syls

-- Balises de style d'une syllabe, aux mêmes rôles que pointed_text :
-- accent = gras, préparation = italique. jgabc addBoldItalic entoure le texte
-- de la syllabe (`formatPsalmSyllable` + bi_formats.gabc, psalmtone.js
-- l. 50–52, 1309–1331) ; la ponctuation et le signe `*` restent dehors.
style_of = (s) ->
    return "<b>", "</b>" if s.role == "accent"
    return "<i>", "</i>" if s.role == "prep"
    "", ""

-- Ton et différence d'un verset (ou nil et l'erreur). Une différence d'une
-- autre position du même ton (4A…) se chante avec le ténor et la médiante de
-- cette position, pas ceux du ton ordinaire.
verse_tone = (tone_name, opts) ->
    tone, err = resolve tone_name
    return nil, err unless tone
    requested = (tostring tone_name)\match "^%d+([A-Za-z0-9%*%-]+)$"
    diff = opts.difference or (requested and tone.terminations[requested] and requested) or tone.final
    if tone.alt and not tone.terminations[diff] and TONES[tone.alt].terminations[diff]
        tone = TONES[tone.alt]
    tone, diff

-- Intonation du premier verset et cadence de médiation.
intone_mediant = (tone, opts, syls, med_at, intone) ->
    -- Formule de médiation : solennelle des cantiques si demandée, sinon la
    -- médiante ordinaire (ou sa variante mediant_alt, qui l'emporte).
    solemn = opts.solemn and tone.solemn and not (opts.mediant_alt and tone.mediant_alt)
    med_source = if solemn then tone.solemn else tone.mediant
    med_source = tone.mediant_alt if opts.mediant_alt and tone.mediant_alt
    med_notes = parse_notes med_source
    -- Intonation chantée : tone.intonation, ou le début orné de la formule
    -- solennelle pour les cantiques (LU p. 113). Les huit formules
    -- solennelles de jgabc n'ont aucun jeton ouvert dans leur intonation : le
    -- premier jeton ouvert est la note de récitation qui ouvre la médiante,
    -- et la coupe est là. Décompte identique à `intonation` de jgabc
    -- getGabcTones pour les huit tons (2 3 2 2 2 2 2 3).
    intro = #(parse_notes tone.intonation)
    int_source = tone.intonation
    if solemn
        int_source = med_source
        for i, tk in ipairs med_notes
            if tk.open
                intro = i - 1
                break
    med_cad = {}
    for i = intro + 1, #med_notes
        med_cad[#med_cad + 1] = med_notes[i]
    if intone
        for i, tk in ipairs parse_notes(int_source)
            break if i > intro or i > med_at
            -- L'intonation est obligatoire : jamais de note creuse.
            syls[i].notes = (tk.notes\gsub "r", "")
    cad_start = if intone then intro + 1 else 1
    cad_start = 1 if cad_start > med_at
    apply_cadence syls, med_cad, tone, cad_start, med_at

-- Notes de la terminaison (ou nil et l'erreur). Les différences peuvent
-- porter un suffixe numérique (g2, D2, a3). EUOUAE fournie (GABC de
-- l'antienne) : la terminaison chantée est celle de l'EUOUAE, transposée dans
-- la clef du ton (règle : LU pp. 112–117, la terminaison du psaume reprend la
-- formule notée à la fin de l'antienne).
termination_notes = (tone, diff, tone_name, opts) ->
    term = tone.terminations[diff]
    unless term
        return nil, "différence inconnue pour le ton #{tostring tone_name} : #{tostring diff}"
    term_notes = term.notes
    if opts.euouae
        exact = euouae_termination opts.euouae, tone_name
        term_notes = exact if exact
    term_notes

-- Ponctuation d'une syllabe : elle reste avec sa syllabe. En GABC, le texte
-- qui suit un groupe de notes est celui de la syllabe SUIVANTE :
-- `is(g). (::)` fait de « . » une syllabe collée à la barre, d'où un « is- »
-- parasite (et `ne(h), quis` met la virgule sur « quis »). On écrit donc la
-- ponctuation avant les notes, les espaces restant après.
split_tail = (tail) ->
    cleaned = tail or ""
    (cleaned\gsub("%s+", "")), (cleaned\gsub("[^%s]", ""))

-- Dernière syllabe gravée : ponctuation finale `. ! ?` gardée, `, ; :`
-- remplacée par `.`, point ajouté s'il manque, et jamais de tiret de liaison.
-- Le texte DO peut arriver nettoyé de sa ponctuation par l'appelant
-- (psalmodia.cleanVerse). Renvoie la ponctuation retenue pour cette syllabe.
final_punctuation = (syls) ->
    last = syls[#syls]
    tail = (last.tail or "")\gsub "%-+%s*$", ""
    trimmed = tail\gsub "%s+$", ""
    final = trimmed\match "([%p]+)$"
    if final
        c = final\sub -1
        if c == "," or c == ";" or c == ":"
            trimmed = trimmed\sub(1, #trimmed - 1) .. "."
        elseif c != "." and c != "!" and c != "?"
            trimmed ..= "."
    else
        trimmed ..= "."
    last.tail = " "
    trimmed

-- Hiatus entre deux syllabes d'un même mot (« tu-um », « mi-éntes »,
-- « requi-escámus ») : le Liber écrit le trait d'union, qui donne aussi son
-- espace à la syllabe suivante. En GABC, un tiret final force le connecteur
-- (makeLyric, exsurge/gabc.moon) ; il doit suivre la balise de style, sinon
-- la fin du texte est « </b> » et non « - ».
hiatus_connector = (s, nxt) ->
    return "" unless nxt and s.word and s.word == nxt.word and
        (nxt.index or 0) == (s.index or 0) + 1
    -- gabc_text porte le j consonantique : « cu-ius » n'est pas un hiatus,
    -- « tu-um » oui.
    cur_chars = latin.chars_of(s.gabc_text or s.text or "")
    nxt_chars = latin.chars_of(nxt.gabc_text or nxt.text or "")
    if #cur_chars > 0 and #nxt_chars > 0 and
            latin.is_vowel(cur_chars[#cur_chars]) and latin.is_vowel(nxt_chars[1])
        return "-"
    ""

-- GABC du verset : une syllabe par groupe, avec ses balises de style, sa
-- ponctuation et son connecteur d'hiatus.
verse_gabc = (syls, tone, med_at, trimmed) ->
    out = { "(#{tone.clef})" }
    for i, s in ipairs syls
        open, close = style_of s
        punc, space = split_tail s.tail
        punc = trimmed if i == #syls
        connector = hiatus_connector s, syls[i + 1]
        out[#out + 1] = "#{open}#{s.text or ""}#{close}#{s.mark or ""}#{punc}#{connector}(#{s.notes or tone.tenor})#{space}"
        out[#out + 1] = "(,)" if s.mark == "†"
        out[#out + 1] = "(;)" if s.mark == "*"
    out[#out + 1] = if med_at < #syls then "(::)" else "(;)"
    table.concat out

-- GABC d'un verset. `opts.intone` (défaut true) chante l'intonation au
-- premier verset (LU p. 112) ; `opts.difference` choisit la terminaison ;
-- `opts.solemn` emploie la médiation ornée des cantiques (LU p. 113).
psalm_verse = (text, tone_name, opts) ->
    opts = {} unless opts
    tone, diff = verse_tone tone_name, opts
    return nil, diff unless tone
    intone = opts.intone
    intone = true if intone == nil
    parsed = parse_verse text
    syls = parsed.syls
    return nil, "verset vide" unless #syls > 0
    med_at = parsed.med_at or #syls
    med_at = #syls if med_at == 0

    -- Rôles d'abord : mark_roles est l'unique calcul des positions d'accent
    -- et de préparation, et apply_cadence s'y conforme. Mêmes rôles que le
    -- texte pointé : la syllabe accentuée de chaque cadence est en gras, les
    -- préparatoires en italique, dans la parole gravée comme dans le texte
    -- non noté.
    mark_roles syls, tone, med_at

    intone_mediant tone, opts, syls, med_at, intone

    term_notes, err = termination_notes tone, diff, tone_name, opts
    return nil, err unless term_notes
    if med_at < #syls
        apply_cadence syls, parse_notes(term_notes), tone, med_at + 1, #syls

    trimmed = final_punctuation syls
    verse_gabc syls, tone, med_at, trimmed

gabc_tones.psalm_verse = psalm_verse

-- Texte pointé des versets qui ne sont pas gravés : un segment par syllabe,
-- {text, role}, role = "accent" (gras), "prep" (italique) ou nil.
-- Les accents et préparatoires sont ceux des cadences du ton, portés de
-- jgabc addBoldItalic (psalmtone.js, l. 1257–1352).
pointed_text = (text, tone_name, opts) ->
    tone, err = resolve tone_name
    return nil, err unless tone
    opts = {} unless opts
    syls = latin.syllables text
    parsed = parse_verse text
    med_at = parsed.med_at or #syls
    med_at = #syls if med_at == 0
    mark_roles syls, tone, med_at
    latin.segments syls

gabc_tones.pointed_text = pointed_text

-- Fin de l'Incipit lue dans le texte DO du jour : « alleluia » (temps
-- ordinaire, Avent) ou « laus » (Septuagésime–Carême). Le texte peut être la
-- seule ligne de la fin (« v. Allelúja. ») ou l'Incipit entier.
incipit_ending = (text) ->
    s = (tostring text or "")\lower!
    return "laus" if (s\match "laus%s+tibi") or (s\match "rex%s+eterne%s+glorie")
    -- « Allelúja » : le ú n'est pas un u, on s'arrête à « allel ».
    return "alleluia" if s\match "allel"
    nil

-- Variante d'une formule d'Incipit : retire la rubrique de temps et la fin
-- qui ne convient pas au jour. nil si le GABC ne porte pas les deux fins
-- (l'appelant laisse alors la pièce en texte plutôt que de deviner).
incipit_variant = (gabc, ending) ->
    return nil unless gabc and (ending == "alleluia" or ending == "laus")
    s = tostring gabc
    -- Rubriques : « A Septuagesima… » (ton festif) et « Or : » (ton simple),
    -- cette dernière avec le groupe de notes vide qui la suit.
    s = s\gsub "<alt>.-</alt>", ""
    s = s\gsub "<i>Or :</i>%s*%(%)", ""
    s = s\gsub "<i>Or :</i>", ""
    a_start = s\find "Al%("
    l_start = s\find "Laus%("
    return nil unless a_start and l_start and a_start < l_start
    if ending == "alleluia"
        s = s\sub 1, l_start - 1
    else
        s = s\sub(1, a_start - 1) .. s\sub l_start
    (s\gsub "%s+$", "")

gabc_tones.incipit_ending = incipit_ending
gabc_tones.incipit_variant = incipit_variant

-- Formule fixe : GABC complet de la pièce GregoBase (seul `name:` est omis).
-- `opts.ending` (« alleluia » ou « laus ») découpe l'Incipit du jour ; si la
-- variante n'est pas découpable, nil et la pièce reste en texte.
fixed = (key, opts) ->
    entry = FIXED[key]
    return nil, "formule inconnue : #{tostring key}" unless entry
    gabc = entry.gabc
    if opts and opts.ending
        gabc = incipit_variant gabc, opts.ending
        return nil, "variante d'Incipit indisponible : #{tostring opts.ending}" unless gabc
    gabc, entry.id, entry.page

gabc_tones.fixed = fixed

-- Code d'indication H###/W### du champ d'en-tête `commentary:` (ex. #16902 :
-- `commentary:{\itshape\mdseries  Cantor;\/} {\bfseries H450};` -> "H450").
-- La recherche s'arrête au `%%` : un H dans les paroles n'est pas un renvoi.
-- Aucune résolution ici : le code est renvoyé tel quel à l'appelant, qui
-- interroge `invitatorium_indication` puis décide du ton.
indication_of = (gabc) ->
  source = tostring(gabc or "")
  header = (source\match "^(.-)%%") or source
  for line in header\gmatch "[^\n]+"
    commentary = line\match "^%s*[Cc]ommentary%s*:%s*(.-)%s*$"
    continue unless commentary
    code = commentary\match "%f[%w][HhWw]%s*%d+"
    continue unless code
    return (code\gsub "%s", "")\upper!

gabc_tones.indication_of = indication_of

-- Versicules (℣./℟.) : trois tons à un membre, clef c3/c4, et le ton
-- solennel des grandes fêtes à deux membres (LU 1961 p. 366, 413, 466, 844,
-- 862, 886, 959, 966, 979, 1437, 1607, 1721, 1731).
-- Sources : Liber Usualis 1961 p. 118 (n° 1 festif, n° 2 simple ; exemples
-- notés pp. 374, 381, 389) et pp. 630, 658, 1785, 1804 (ton funèbre,
-- triduum et office des défunts) ; mélisme du ton festif : chants
-- 900091–900096 de la base (`g_hvGFEfgf.`), épisèmes verticaux du LU.
VERSICLES =
    festivus:
        clef: "c3"
        tenor: "h"
        final: "g_'hvGF'Efgf."
    simplex:
        clef: "c3"
        tenor: "h"
        final: "f."
    funebris:
        clef: "c4"
        tenor: "h"
        final: "g."
    solemnis:
        clef: "c3"
        tenor: "h"
        final: "hiH'G/hih./ghG'FE'/fggf."

-- Position du dernier accent d'un versicule : avant-dernière syllabe si
-- elle est accentuée, sinon antépénultième si elle l'est, sinon
-- avant-dernière (LU p. 118, monosyllabe ou mot hébreu en fin de verset).
last_accent_index = (syls) ->
    n = #syls
    return nil if n < 2
    penult = n - 1
    return penult if syls[penult].accent
    return n - 2 if n >= 3 and syls[n - 2].accent
    penult

-- Espaces de tête et de queue retirés (un membre de versicule solennel).
trim = (s) ->
    t = tostring(s or "")
    t = t\gsub "^%s+", ""
    t = t\gsub "%s+$", ""
    t

-- Mot « allelúja » ou « allelúia », ponctuation finale admise.
alleluia_word = (word) ->
    base = tostring(word or "")\gsub "[%p]+$", ""
    base = base\lower!
    base == "allelúja" or base == "allelúia"

-- Césure du versicule solennel : barre ` | ` si elle est présente, sinon
-- juste avant le dernier mot allelúja/allelúia. nil si césure absente.
solemnis_split = (text) ->
    s = tostring text or ""
    bar = s\find " | ", 1, true
    if bar
        left = s\sub 1, bar - 1
        right = s\sub bar + 3
        left = left\gsub "|", ""
        right = right\gsub "|", ""
        return trim(left), trim(right)
    trimmed = trim s
    word = trimmed\match "([^%s]+)$"
    return nil unless word
    return nil unless alleluia_word word
    start = #trimmed - #word + 1
    left = trimmed\sub 1, start - 1
    trim(left), word

-- Syllabes d'un membre solennel (au moins deux), sans marques ni styles.
solemnis_member = (text) ->
    parsed = parse_verse text
    syls = parsed.syls
    return nil, "membre vide" unless #syls > 0
    return nil, "membre de moins de deux syllabes" unless #syls >= 2
    for s in *syls
        s.role = nil
        s.mark = nil
    latin.add_implicit_accents syls
    syls

-- Rendu GABC des syllabes d'un membre solennel (sans clé ni terminaison).
solemnis_syllables_gabc = (syls, trimmed) ->
    out = {}
    for i, s in ipairs syls
        open, close = style_of s
        punc, space = split_tail s.tail
        punc = trimmed if trimmed and i == #syls
        connector = hiatus_connector s, syls[i + 1]
        out[#out + 1] = "#{open}#{s.text or ""}#{close}#{s.mark or ""}#{punc}#{connector}(#{s.notes})#{space}"
    table.concat out

-- GABC du versicule solennel (`solemnis`) : deux membres, barre ` (,) `.
versicle_solemnis = (text, tone) ->
    left_text, right_text = solemnis_split text
    unless left_text
        return nil, "césure absente"
    if left_text == "" or right_text == ""
        return nil, "membre vide"
    left_syls, err = solemnis_member left_text
    return nil, err unless left_syls
    right_syls, err = solemnis_member right_text
    return nil, err unless right_syls

    n1 = #left_syls
    for i = 1, n1
        left_syls[i].notes = "h"
    acc1 = last_accent_index left_syls
    left_syls[acc1].notes = "hi" if acc1
    left_syls[n1].notes = "h_'"

    n2 = #right_syls
    acc2 = last_accent_index right_syls
    right_syls[acc2].notes = "f_h"
    for i = acc2 + 1, n2 - 1
        right_syls[i].notes = "h"
    right_syls[n2].notes = tone.final

    before = acc2 - 1
    if right_text\match("%s") == nil and alleluia_word right_text
        for i = 1, before - 1
            right_syls[i].notes = "h"
        right_syls[before].notes = "fe" if before >= 1
    elseif before == 1
        right_syls[1].notes = "fe"
    elseif before >= 2
        for i = 1, before - 2
            right_syls[i].notes = "h"
        right_syls[before - 1].notes = "f'"
        right_syls[before].notes = "e"

    trimmed = final_punctuation right_syls
    left_gabc = solemnis_syllables_gabc left_syls, nil
    left_gabc = left_gabc\gsub "%s+$", ""
    right_gabc = solemnis_syllables_gabc right_syls, trimmed
    "(#{tone.clef})#{left_gabc} (,) #{right_gabc}(::)"

-- GABC d'un versicule, ou nil et l'erreur. Une seule ligne, aucune balise
-- de style ; `solemnis` comporte la barre interne ` (,) `.
versicle = (text, kind) ->
    tone = VERSICLES[kind]
    return nil, "type de versicule inconnu : #{tostring kind}" unless tone
    if kind == "solemnis"
        return versicle_solemnis text, tone
    parsed = parse_verse text
    syls = parsed.syls
    return nil, "versicule vide" unless #syls > 0
    for s in *syls
        s.role = nil
        s.mark = nil
    latin.add_implicit_accents syls
    if kind == "festivus"
        for i = 1, #syls - 1
            syls[i].notes = "h"
        syls[#syls].notes = tone.final
    elseif kind == "simplex"
        acc = last_accent_index syls
        unless acc
            syls[1].notes = tone.final
        else
            for i = 1, acc
                syls[i].notes = "h"
            for i = acc + 1, #syls - 1
                syls[i].notes = "f"
            syls[#syls].notes = "f."
    elseif kind == "funebris"
        acc = last_accent_index syls
        unless acc
            syls[1].notes = tone.final
        else
            for i = 1, acc - 1
                syls[i].notes = "h"
            syls[acc - 2].notes = "i'" if acc - 2 >= 1
            if acc == #syls - 1
                syls[acc].notes = "g."
                syls[#syls].notes = "g."
            else
                syls[acc].notes = "g'"
                syls[acc + 1].notes = "g"
                syls[#syls].notes = "g."
    trimmed = final_punctuation syls
    verse_gabc syls, tone, 0, trimmed

gabc_tones.versicle = versicle

return gabc_tones
