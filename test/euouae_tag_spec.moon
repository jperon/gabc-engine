-- Balise <eu> (EUOUAE) dans le GABC : le texte entre les balises est rendu
-- normalement, la balise ne sert qu'au style et à la coupure.
--
-- Source Gregorio : gabc-score-determination.y:1019-1025 attache EUOUAE_BEGINNING
-- / EUOUAE_END à la syllabe courante (gabc-score-determination.l:350-355 ne
-- reconnaît <eu> que dans le texte de la syllabe) ; gregoriotex-write.c:4052
-- écrit \GreBeginEUOUAE, 3656 \GreEndEUOUAE, et gregoriotex-main.tex:1742/1766
-- fait impliquer une zone sans coupure à l'EUOUAE (par défaut). Une balise vide
-- ne marque donc aucune syllabe.
--
-- Régression : la zone insécable trop large pour la ligne faisait boucler le
-- repli de la barre de division dans chantline.moon (garde-fou : une seule
-- tentative par barre). Les largeurs 50-60 reproduisaient la boucle.
--
-- Cas : v-min3 « (c4) a(g) » puis « <eu> </eu> » ; v-min1 « (c4) a(g) b(f) »
-- puis « <eu> (::) E(h) u(h) </eu> » ; pièce réelle GregoBase 14236
-- « Propter inimicos meos », mode 6, Nocturnale Romanum 2002 p. 74, dont
-- l'EUOUAE est E U O U A E.

Exsurge = require "exsurge"

-- Rendu de la ligne étroite où la boucle se produisait, chronométré.
render = (source, width = 60) ->
  started = os.clock!
  svg = assert Exsurge.render_svg source, width
  elapsed = os.clock! - started
  assert elapsed < 2, "rendu trop lent : #{elapsed} s"
  svg

-- Texte des paroles gravées (tspan du lyrique), concaténé.
lyrics = (svg) ->
  out = {}
  for text in svg\gmatch '<tspan[^>]*>([^<]*)</tspan>'
    out[#out + 1] = text
  table.concat out, ""

-- v-min3 : balise vide, aucun effet ni erreur.
svg3 = render "(c4) a(g)\n<eu> </eu>\n"
assert (lyrics(svg3)\find "a", 1, true), "v-min3 : la syllabe a manque"

-- Balise vide devant une syllabe : aucune marque de zone insécable n'est
-- posée sur la notation suivante (avant correctif, c recevait début et fin).
Drawing = require "exsurge.drawing"
Gabc = require "exsurge.gabc"
ctxt = Drawing.ChantContext.new!
ctxt\setFont "Fake", 18, {}, { Regular: Exsurge.fakeFont }
for mapping in *Gabc.createMappingsFromSource ctxt, "(c4) a(g)\n<eu> </eu> c(h)\n"
  for notation in *(mapping.notations or {})
    assert not notation.euouae, "balise vide : une notation est encore marquée euouae"

-- v-min1 : la barre (::) est dans la zone ; sans garde-fou le rendu bouclait.
svg1 = render "(c4) a(g) b(f)\n<eu> (::) E(h) u(h) </eu>\n"
lyric1 = lyrics svg1
assert (lyric1\find "E", 1, true), "v-min1 : E manque"
assert (lyric1\find "u", 1, true), "v-min1 : u manque"

-- EUOUAE complète de la pièce réelle : les six syllabes sont gravées.
svgf = render "(c4) a(g) b(f)\n<eu> (::) E(h) U(h) O(f) U(gh) A(g) E.(f) </eu>\n"
lyricf = lyrics svgf
count = (s, letter) ->
  n = 0
  n += 1 for _ in s\gmatch letter
  n
assert count(lyricf, "E") >= 2 and count(lyricf, "U") >= 2 and
    count(lyricf, "O") >= 1 and count(lyricf, "A") >= 1,
  "EUOUAE incomplète : #{lyricf}"

print "euouae_tag_spec: OK"
