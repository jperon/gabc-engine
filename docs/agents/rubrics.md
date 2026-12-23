Rubriques (`Ps.`, `ij.`, `Non repetitur.`, annotations `<alt>`)

# Rubriques du moteur

## Comportement

Dans le corpus GregoBase, des indications non chantées sont mêlées aux
paroles : abréviations (`Ps.`, `T. P.`, `ij.`, `Ant.`, `In fine`…), phrases de
rubrique (`Non repetitur.`, `Omnes :`, `Repetitur :`…), annotations `<alt>`
(`Hic genuflectitur.`, `Flexa.`, `Metrum.`…) et longs paragraphes des Toni
communes. Le transcripteur les balise en italique (`<i>`) ou en annotation
(`<alt>`), mais l'italique sert aussi à des fragments chantés
(`vir<i>tú</i>tis`, `o<i>ra</i> pro nobis`). Une parole n'est `Directive`
(rouge sous `autoColor`, `drawing.moon`) que si elle est attachée à un
`TextOnly` ou si son texte **entier** matche `^(?:[*†]+|i+j|\d+)\.?$`
(`gabc.moon`) : la plupart des rubriques restaient donc noires.

## Sémantique : règle générique, sans liste

`exsurge/rubrics.moon` classe les passages **italiques** d'une parole, mot
entier, sans liste d'abréviations :

- un passage est une rubrique s'il a la forme d'une rubrique entière : son
  texte nu (balises et accolades de centrage retirées) finit par la
  ponctuation d'une rubrique (`.`, `:`, `;`, `,`), éventuellement suivie de
  fermetures et d'espaces (« (Non repetitur.) » finit par `.` avant la
  parenthèse) ;
- ou s'il ne porte aucune note : texte attaché à une barre ou à un groupe vide
  (`<i>In</i>()`, `<i>vel</i>(::)`, `<i>Ant.</i>(Z-)`), qui n'est pas chanté
  quelle que soit sa forme.
- Un fragment accroché à un mot chanté n'est jamais une rubrique : le
  caractère qui précède le passage ne doit pas être une lettre, ni celui qui
  suit quand le passage ne finit pas par une ponctuation de rubrique.
- L'orthographe ne compte pas : `orthography = "1962"` réécrit `ij.` en `ii.`
  (et `iij.` en `iii.`) avant la gravure, et les deux formes finissent par
  `.`, donc sont détectées par la même règle.
- Le numéro de verset qui suit immédiatement un signe de verset (`℣. 2.`,
  `℟. ij.`) est une rubrique comme lui : espaces éventuels, chiffres arabes ou
  romains (le `j` de `ij.` compris), point final (`verseNumberLength`,
  `rubrics.moon`). Le GR imprime « ℣. 2. » entièrement en rouge.

`<alt>` est une annotation au-dessus de la portée, jamais chantée :
`AboveLinesText` la colore en rouge de rubrique quand son texte a la forme
d'une rubrique (`isRubricText`).

## Coloration

Coloration à la gravure, sur l'AST, **sans réécriture du GABC** :
`Lyric\applyRubricColor` (`drawing.moon`) pose `fill = rubricColor` sur les
seuls spans du passage, et `class = "rubric"`. L'italique du transcripteur est
conservé, la couleur de rubrique reste celle de `setAccentColor`
(`staff_line_color`). Les paroles chantées de la même syllabe
(`<i>Ps.</i> Con`) restent noires. Pas de double coloration : un span qui
porte déjà un `fill` (`<c>`, `℣` des `specialCharProperties`) n'est pas
retouché.

Élision : l'italique d'une rubrique (`<i>ij.</i>`) ne se colle plus à la
syllabe chantée suivante (`italicMeansElision` de `makeLyric`, `gabc.moon`).

Détails de gravure :

- Numéro de verset : `applyVerseNumberColor` (`drawing.moon`) reconnaît le
  signe en tête de span (littéral `℣`/`℟`/`Ɽ`, ou `V.`/`R.` du parseur avec
  la police `Exsurge Characters`), puis sépare le préfixe numéro du span
  suivant (` 2.` de ` 2. Qui`) pour le colorer en rubrique. Le numéro garde la
  police des paroles ; le texte chanté du même span reste noir. Rien n'est
  fait sans signe devant, ni sur un span déjà rempli (`<c>`, signe).
- Un tspan réduit à des espaces reçoit `xml:space="preserve"` : sans lui, le
  rendu SVG replie l'espace et « Omnes : ℟. » se colle en « Omnes :℟. ».
- La ponctuation de tête d'une parole qui suit une rubrique
  (`<i>In</i>() <i>fine</i>() : et(h)`) est colorée avec elle : le `: ` de
  « : et » devient rubrique, « et » reste noir
  (`colorRubricContinuations`, `gabc.moon`).
- Une rubrique entre parenthèses (`(Non repetitur.)`) attachée à un mélisme
  est déplacée à la fin de ce mélisme : le GR l'imprime après le jubilus.
  Une rubrique non parenthésée (`ij.`) ne bouge pas : le GR la place avant le
  mélisme (`relocateParenRubrics`, `gabc.moon`).
- Un texte sans note qui n'a pas tenu sur sa ligne est gravé sur sa propre
  ligne de paroles, au fer à gauche du système (`chantline.moon`) : il ne
  déborde plus du bord droit.
- Centrage : `Lyric\sungLength` (`drawing.moon`) donne la fin du texte
  chanté, rubriques de fin retirées au sens de `ranges` (espaces de fin et de
  séparation compris) seulement s'il reste une lettre chantée avant elles.
  Le centrage automatique par voyelle cherche le dernier mot puis la voyelle
  dans ce texte seul : « nos. <i>ij.</i> » se centre sur le `o` de « nos ».
  Un centrage explicite `{…}` garde la priorité ; `lyricCentering` « syllable »
  et « firstletter » sont inchangés, et `rubric_italics` n'y change rien.
- Césure intra-syllabe : `Lyric\intraSyllableCandidates` ne propose aucune
  frontière au-delà de `sungLength` ni à l'intérieur d'une plage de rubrique,
  et la partie droite doit contenir une voyelle chantée, pas seulement celle
  de la rubrique.

## Option

`rubric_italics` (booléen, défaut `true`) dans les options de `render_svg`
(`exsurge/init.moon`) et dans celles de `gabc_engine.render`
(`render_opts.rubric_italics`, mappé sur `opts.rubric_italics`) : `false`
laisse les rubriques noires. Le nom est historique (l'intention initiale était
l'italique) ; l'option commande la coloration.

`rubric_alt_scale` (nombre, défaut nil) règle la taille des annotations
`<alt>` au-dessus de la portée, en multiple du corps des paroles
(`render_opts.rubric_alt_scale`, mappé sur `opts.rubricAltScale`) : mesuré
sur le GR 1961, leur hauteur de x vaut ~0,8 fois celle du texte chanté, d'où
la valeur des profils.

## Côté paquet SILE (`packages/gabc/init.moon`, hors de ce dépôt)

1. Déclarer `gabc.rubricitalics` (booléen, défaut `true`) et
   `gabc.rubricaltscale` (nombre) avec les autres.
2. Les transmettre en `rubric_italics` et `rubric_alt_scale` dans les
   `render_options`.
3. **Les ajouter à la clé sha1 du cache `tmp-gabc`**, sinon le cache
   resservirait l'ancien SVG (sans les rubriques rouges, à l'ancienne taille).

## Cas limites

- `<c>…</c>` explicite : priorité au rouge, pas de style ajouté.
- Ponctuation d'une rubrique dans une parole suivante : colorée depuis
  `colorRubricContinuations` ; une ponctuation plus loin dans la même parole
  que du texte chanté n'est pas touchée.
- `<eu>`, `<e>` : notations, jamais détectés.
- Incipit noir des renvois (« Intr. *Gaudete*, p. 23 ») : côté SILE, inchangé.
- Épreuve `nigra` : seule la couleur change, rien d'autre.
- `(Non repetitur.)` : déplacé après le mélisme auquel il est attaché (GR) ;
  `ij.` reste avant le sien.

## Vérification

`GABC_LUA=luajit sh test/run.sh rubric_italics_spec.lua` : rouge sur
`<i>Ps.</i>`, noir avec `rubric_italics: false`, `<i>gloria</i>(g)` chanté
inchangé, `<c>Ps.</c>` non recoloré, `<i>ii.</i>` et `<i>ij.</i>` rouges,
accolades `{ij.}`, `vel` de fin de pièce, rubrique longue (`In`/`fine` sans
note), `:` de continuation coloré, espace préservé (`xml:space`), rubrique
parenthésée après son mélisme, annotation `<alt>` plus petite, fragment
`vir<i>tú</i>tis` noir, numéro de verset rouge après `℣.`/`℟.` (noir sans
l'option, noir loin d'un signe, texte chanté suivant inchangé).

`sh test/run.sh rubric_center_spec.lua` : centrage et césure d'une rubrique
de fin (`nos. <i>ij.</i>`), longueur chantée, et témoins (rubrique seule,
rubrique avant le texte, italique chanté, deux mots romains, centrage
explicite, connecteur dans les spans).
