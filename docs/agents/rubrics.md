Rubriques implicites (`Ps.`, `T. P.`, `ij.`)

# Rubriques implicites du moteur

## Comportement

Dans le corpus GregoBase, 724 indications sont balisées `<i>` par le
transcripteur sans être du texte chanté : `Ps.` (242), `ij.` (236), `T. P.`
(137), `Extra T. P.` (1), `Ant.` (1), `In fine` (3), `vel` (13). Une parole
n'est `Directive` (rouge sous `autoColor`, `drawing.moon`) que si elle est
attachée à un `TextOnly` ou si son texte **entier** matche
`^(?:[*†]+|i+j|\d+)\.?$` (`gabc.moon`) : `<i>ij.</i>` reste donc noir, alors
que `ij.` nu est rouge.

## Sémantique

- Détection **fermée** (`exsurge/rubrics.moon`) : liste exhaustive
  (`Extra T. P.`, `T. P.`, `In fine`, `Resp.`, `Ant.`, `Ps.`, `ij.`, `Or.`,
  `℣.`, `℟.`, `vel`), testée sur le texte **balises retirées**, uniquement en
  tête de parole (les signes de chœur `*`, `†`, `+` et les espaces sont
  sautés), et le caractère suivant doit être une fin de mot (« velut » et
  « Psalmo » ne sont pas des rubriques). Une abréviation non reconnue reste
  noire plutôt que de colorer du texte chanté.
- Coloration à la gravure, sur l'AST, **sans réécriture du GABC** :
  `Lyric\applyRubricColor` (`drawing.moon`) pose `fill = rubricColor` sur les
  seuls tspans de l'abréviation. L'italique du transcripteur est conservé, la
  couleur de rubrique reste celle de `setAccentColor` (`staff_line_color`).
  Les paroles chantées de la même syllabe (`<i>Ps.</i> Con`) restent noires.
- Pas de double coloration : un span qui porte déjà un `fill` (`<c>`, `℣` des
  `specialCharProperties`) n'est pas retouché.
- Élision : `<i>ij.</i>` ne se colle plus à la syllabe suivante
  (`italicMeansElision` de `makeLyric`, `gabc.moon`) — l'italique y marque une
  rubrique, pas une élision.

## Option

`rubric_italics` (booléen, défaut `true`) dans les options de `render_svg`
(`exsurge/init.moon`) et dans celles de `gabc_engine.render`
(`render_opts.rubric_italics`, mappé sur `opts.rubric_italics`) : `false`
laisse les rubriques noires. Le nom est historique (l'intention initiale était
l'italique) ; l'option commande la coloration. Sans ce mapping, le défaut du
moteur restait `true` et l'option du paquet SILE (`gabc.rubricitalics`) était
sans effet bien que présente dans la clé de cache.

## Côté paquet SILE (`packages/gabc/init.moon`, hors de ce dépôt)

1. Déclarer `gabc.rubricitalics` (booléen, défaut `true`) avec les autres.
2. Le transmettre en `rubric_italics` dans les `render_options`.
3. **L'ajouter à la clé sha1 du cache `tmp-gabc`**, sinon le cache resservirait
   l'ancien SVG (sans les rubriques rouges).

## Cas limites

- `<c>…</c>` explicite : priorité au rouge, pas de style ajouté.
- `<i>Or :</i>` (tête suivie de `:`) : hors liste fermée, inchangé.
- `<eu>`, `<e>` : jamais détectés, ce sont des notations.
- Incipit noir des renvois (« Intr. *Gaudete*, p. 23 ») : côté SILE, inchangé.
- Épreuve `nigra` : seule la couleur change, rien d'autre.

## Vérification

`sh test/run.sh rubric_italics_spec.lua` : rouge sur `<i>Ps.</i>` (tspan
`fill: #d00`), noir avec `rubric_italics: false`, `<i>gloria</i>` chanté
inchangé, `<c>Ps.</c>` non recoloré, et la liste fermée testée directement.
