# Références SVG du corpus (`test/reference`)

`test/reference/*.svg` (117 fichiers) : les 115 cas `test/corpus/*.gabc` plus
`offertoire-ad-te-domine` et sa variante `-nabc`. `test/svg_spec` grave chaque
source avec ses options (`test/corpus/options.lua`, extrait du corpus par
`tools/ref/extract-corpus.mjs` côté amont) et compare le SVG **octet par
octet**. `test/ortho1962_spec` relit `puer-natus-est-optimal.svg` pour vérifier
que le chemin oracle n'a pas changé.

## Provenance

- À l'origine : sortie de l'oracle exsurge JS (Node), épinglé à exsurge
  `40a2f01`.
- Quand un défaut du port ne peut pas s'exprimer dans l'oracle JS
  (dimensions propres au port, rubriques, texte seul, descente des paroles,
  annotation proportionnelle…), les références concernées sont réécrites
  depuis le port Lua : `GABC_BLESS_REFERENCE=1 sh test/run.sh svg_spec.lua`,
  puis vérification en relançant `svg_spec` sans la variable. Le message de
  commit doit justifier chaque écart à l'oracle.
- Dernière régénération : 23 décembre 2026, 1 fichier,
  `fixture-ad-te-domine-verse-1` (section « Passe du 23 décembre 2026 »).
  Passe précédente : 22 décembre 2026, 8 fichiers, le blanc neumatique vaut
  une note (section « Passe du 22 décembre 2026 »). Celle d'avant
  (5 fichiers, après `8206c23`) colorait le numéro de verset qui suit ℣./℟.
  comme le signe : seul le `<tspan>` du numéro gagne `class="rubric"` et
  `fill: #d00`, aucun dessin ne bouge.

## Épinglages d'oracle

`svg_spec` (comme `ortho1962_spec`) force quelques options pour que le corpus
reste comparable à l'oracle amont là où le port étend volontairement le
rendu : `unisonBreakBehavior = "breakable"`, `avoidFinalWidow = false`,
`greedyStretchLimit = false`, `asteriskProperties = {}`, et
`unbreakable{Syllable,Initial,Final}Notes = 0` hors découpage optimal. Ces
épinglages s'appliquent aussi à la bénédiction : une référence régénérée
reflète le port **avec** ces options, pas ses défauts nus. Ne les retirer que
si l'oracle JS ne les justifie plus.

## Passe du 23 décembre 2026 (1 fichier)

- `fixture-ad-te-domine-verse-1` : `* Etenim. <i>(ut infra)</i>` sans note.
  Seule l'origine interne du groupe change (`translate(112.2125)` + `x=-90`
  devient `translate(25.8125)` + `x=-3.6`) ; la position absolue du texte
  reste 22.2125, donc le rendu est identique.

## Passe du 22 décembre 2026 (8 fichiers)

Le blanc neumatique (` `) vaut une note entière, la largeur d'un punctum
(`NeumeSpace`, `exsurge/gabc.moon`), au lieu d'un « / » : chaque élément qui
suit un blanc se décale vers la droite, sans autre changement de dessin.

- `braces`, `christus-factus-est-optimal`, `episema-tuning`,
  `fusion-automatic`, `gregorio-spacing-codes`, `ledger-line-episemata`,
  `ledger-line-settings`, `neume-spacing` : ces 8 sources sont exactement
  celles du corpus qui contiennent un blanc dans une notation ; les 109 autres
  références sont identiques octet pour octet.

## Passe du 20 décembre 2026 (13 fichiers)

Chaque écart a été examiné en diff SVG et en PNG rendu par inkscape
(export en ligne de commande, donc sans session graphique) :

- 8 cas (`directives`, `dividers-on-syllables`, `glyph-multiplier-optimal`,
  `last-line-minimums-optimal`, `line-break-edge-cases-290-optimal`,
  `narrow-optimal`, `puer-natus-est-optimal`, `relayout-optimal`) : le
  `<tspan>` de `Ps.` / `ij.` perd `class="rubric"` et `fill: #d00`. Ces textes
  ne sont pas italiques dans le corpus, et la règle générique
  (`exsurge/rubrics.moon`) ne classe que des passages italiques. Le `<text>`
  parent porte déjà `style="fill: #d00"` : les PNG sont identiques au pixel,
  c'est une mise à jour de balisage, pas de rendu.
- `alt-text-markup`, `fixture-dextera-domini-verse-1` : `xml:space="preserve"`
  sur des tspans d'espaces (« Christ have mercy », espace entre `*` et
  `non`) ; sans lui l'espace est replié.
- `fixture-ad-te-domine-verse-1` : `(ut infra)` en italique devient rouge de
  rubrique (ponctuation finale avant la parenthèse).
- `extra-text-only-lines-optimal`, `text-only-syllables` : un texte sans note
  qui ne tenait pas sur sa ligne est ramené au fer à gauche du système au lieu
  de déborder à droite.

Aucun écart n'a été jugé régressif. Un point reste à connaître : les `Ps.` /
`ij.` non italiques ne sont plus colorés, car la règle ne voit que l'italique.
Si cette coloration est souhaitée, c'est la règle de détection du moteur
qu'il faut changer, pas la référence.
