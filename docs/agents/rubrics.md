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
  (`Extra T. P.`, `T. P.`, `In fine`, `Resp.`, `Ant.`, `Ps.`, `iij.`, `ij.`,
  `Or.`, `℣.`, `℟.`, `vel`), testée sur le texte **balises retirées**, uniquement
  en tête de parole (les signes de chœur `*`, `†`, `+` et les espaces sont
  sautés), et le caractère suivant doit être une fin de mot (« velut » et
  « Psalmo » ne sont pas des rubriques). Le mot entier est aussi vérifié à
  l'échelle de la syllabe : une rubrique ne commence pas au milieu d'un mot
  (`MiddleSyllable`, `EndingSyllable`) et un préfixe qui occupe toute une
  syllabe de début de mot (`vel(ef)ut(e)`) est rejeté, car le mot continue.
  Une abréviation non reconnue reste noire plutôt que de colorer du texte
  chanté.
- **Orthographe 1962** : `orthography = "1962"` réécrit `ij.` en `ii.` (et
  `iij.` en `iii.`). La comparaison se fait donc sur le numéral romain
  **normalisé** (`normalizeAbbreviation`, `j` → `i` quand la tête est
  exactement `^[ij]+\.$`) : `ii.` et `ij.` tombent sur la même entrée de la
  liste, de même que `iii.` et `iij.`. Sans cela, `ii.` sortait en italique
  noir, sans `fill`, alors que `Ps.` et `T. P.` sortaient rouges.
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
inchangé, `<c>Ps.</c>` non recoloré, `<i>ii.</i>` et `<i>ij.</i>` rouges
(orthographe 1962 et GregoBase), `vel` de `vel(ef)ut(e)` noir tandis que
`vel(ef) ut(e)`, `T. P.` et `Or.` restent rouges, et la liste fermée testée
directement.
