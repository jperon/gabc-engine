# AGENTS.md

Noyau des instructions pour ce dépôt (gabc-engine) : ce qui vaut pour toute
tâche. Le détail par sujet va dans `docs/agents/<sujet>.md`, lu à la demande.

## Langage

- Sources : `.moon` (MoonScript). Les `.lua` à côté sont compilés avec `moonc`
  et versionnés ; chaque module d'exécution a un sidecar `.lua.sha256` = sha256
  du `.moon` sans saut de ligne final. Garder les trois en phase.
- Après édition d'un `.moon` d'exécution : `tools/refresh-lua.sh` (il ignore
  `test/`, `tools/` et `tmp/`). Pour une spec : `moonc test/foo_spec.moon`.

## Tests

- Ciblés seulement, quelques secondes chacun : `sh test/run.sh <spec>.lua`,
  par exemple `sh test/run.sh tones_spec.lua`. Jamais la suite complète,
  l'arène ni un benchmark sans consigne explicite.
- `GABC_LUA` choisit l'interpréteur (LuaJIT nu) ; `test/run.sh` assigne
  `package.path`, il ne l'étend pas.

## Interdictions

- Ne jamais éditer un `.lua` compilé ni son `.lua.sha256` à la main : modifier
  le `.moon`, puis recompiler.
- Aucune dépendance KOReader dans ce dépôt : pas de `require` de modules
  KOReader. Passer par `gabc_env` et les adaptateurs purs (`gabc_pure`,
  `gabc_fake`).

## Documentation

- Un document par sujet dans `docs/agents/`, et une ligne d'index ici :
- Dimensions de mise en page (`opts.dimensions`, correspondance GregorioTeX) :
  `docs/agents/dimensions.md`.
- Lettrines WebP (`gabc_webp`, VP8L, `href` PNG/WebP, mesures) :
  `docs/agents/webp.md`.
- Coupures de ligne (glouton/optimal, `barBreakPreference`) :
  `docs/agents/linebreaking.md`.
- Rubriques (`Ps.`, `ij.`, annotations `<alt>`, option `rubric_italics`) :
  `docs/agents/rubrics.md`.
- Rubriques implicites (`Ps.`, `T. P.`, `ij.`…) : détection fermée, option
  `rubric_italics`, coloration à la gravure : `docs/agents/rubrics.md`.
- Signes de verset (`℣.`, `℟.`) : recul sous la barre, dimension
  `versesignretreat` : `docs/agents/verse-sign.md`.
- Paroles : condensation horizontale (`lyricWidthScale`) et interlettrage
  (`lyricLetterSpacing`) : `docs/agents/lyric-width.md`.
- Nombre de lignes cible (`targetlines`, bornes, cache) :
  `docs/agents/targetlines.md`.
- Descente de la ligne de paroles (par texte, marge) :
  `docs/agents/lyric-descent.md`.
- Annotation au-dessus de la lettrine (taille proportionnelle à la portée,
  `annotationScale`) : `docs/agents/annotation.md`.
- Lettrine image, échelle/décalages du dessin, annotation en groupe :
  `docs/agents/dropcap-image.md`.
- Références SVG du corpus (`test/reference`, oracle épinglé,
  `GABC_BLESS_REFERENCE`) : `docs/agents/references.md`.
- Conformité de lecture avec Gregorio (outil de comparaison, aspects, écarts) :
  `docs/agents/conformite-gregorio.md`.
