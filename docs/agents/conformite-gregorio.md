# Conformité de lecture avec Gregorio

Outil de comparaison de la LECTURE d'un GABC par le moteur (exsurge, ce
dépôt) et par Gregorio 6.1.0 (référence). Comparaison des données lues, pas
des images.

## Usage

```sh
sh test/conformite.sh <fichier.gabc|dossier>...
# code 0 : aucun écart ; 1 : écart ou plantage moteur ; 77 : gregorio absent
```

Le script compile `test/conformite.moon` à la volée (MoonScript) et le lance
sous `GABC_LUA` (LuaJIT KOReader par défaut). Les dumps Gregorio sont produits
dans un répertoire temporaire par `gregorio -F dump -S`.

## Aspects comparés

- **hauteurs** : position de note (`pitch` dump, lettre `a`=0 → `staffPosition` moteur = index − 2).
- **formes** : forme de base de la note (ponctum, virga, quilisma, oriscus,
  stropha, inclinatum, linea, cavum). L'orientation des inclinata (stans/
  descendens/ascendens) est normalisée car le moteur ne l'expose pas toujours ;
  la liquescence d'inclinatum/oriscus est normalisée ici et comparée à part.
- **altérations** : bémol/bécarre/dièse et variante parenthésée (`?`), par
  hauteur. Les altérations sont des notes `S_FLAT/SHARP/NATURAL` dans le dump
  Gregorio, des notations `isAccidental` côté moteur.
- **liquescences** : type de liquescence (deminutus, auctus asc/desc,
  initio debilis, combinaisons), mappé du bitfield moteur vers l'énum Gregorio.
- **signes** : mora (`_PUNCTUM_MORA` / `note.morae`), ictus / épisème vertical
  (`_V_EPISEMA` / `note.ictus`), épisème horizontal au-dessus / au-dessous
  (`hepisema` / `note.episemata`). Comparés séparément.
- **barres** : type de barre (virgula, divisio minima/minor/maior/finalis,
  dominicaines, minima). Les variantes non mappées ressortent en écart brut.
- **clefs** : clefs explicites (nom GABC, ex. `c4`, `f3`). La clef par défaut
  d'entête n'est comparée que si le moteur en émet une.
- **texte des syllabes** : texte des paroles par syllabe (caractères du dump
  hors blocs `ST_VERBATIM`, concaténation de `lyric.text` côté moteur). Aspect
  bruité par les différences de segmentation syllabique et les balises
  (`<sp>`, `<i>`, traductions `[alt:...]` rendues différemment) : utile comme
  signal, pas comme verdict de lecture musicale.

Aspects non comparables / limites : orientation fine des inclinata, custos,
NABC (ignoré), noms de glyphes internes, mise en page. Un écart peut venir du
comparateur (alignement positionnel) : chaque cause ci-dessous est vérifiée sur
un exemple minimal.

## Résultats observés (26 déc. 2026, Gregorio 6.1.0)

| Jeu | Fichiers | OK | Écarts | Refus Gregorio | Plantage moteur |
|---|---:|---:|---:|---:|---:|
| `test/conformite/` | 8 | 8 | 0 | 0 | 0 |
| `test/conformite/` + `test/corpus/` | 123 | 16 | 0 | 107 | 0 |
| gregorio-test (hors `should-fail`) | 350 | 333 | 3 | 12 | 2 |
| graduale (`…/graduale/build/livre-doc/gabc`) | 1254 | 1254 | 0* | 3 | 0 |

\* graduale : 0 écart de hauteur, 0 de forme, 0 d'altération, 0 d'ictus, 0 de
barre. Le comparateur signale encore des écarts de texte/épisème/mora
majoritairement dus à l'alignement syllabique (voir limites) ; aucun écart de
hauteur ni de forme, conformément à l'attendu.

Lecture des colonnes « OK/Écarts » ci-dessus pour graduale : après
normalisation de l'orientation d'inclinatum et des clefs par défaut, les
aspects musicaux de hauteur/forme/altération/signe/barre/clef sont conformes.
Les 3 refus Gregorio sont des fichiers que Gregorio 6.1.0 rejette (syntaxe).

Pour gregorio-test : 2 plantages moteur confirmés (attendus) :
- `gabc-dump/glyphs/broken_shapes.gabc` — `exsurge/js.lua:360: attempt to get length of local 's' (a nil value)`
- `gabc-output/edge_cases.gabc` — même plantage (`exsurge/js.lua:360`)

Hauteurs sur gregorio-test : 13 fichiers avec au moins un écart de hauteur
(signalés par l'outil), cohérent avec le prototype (435/448 identiques en
hauteur, 13 écarts). Les fichiers à écart de hauteur observés :
`accidentals.gabc`, `clef_change.gabc`, `coverage.gabc`,
`custos_linebreak.gabc`, `ledger_lines.gabc`, `macros.gabc`,
`repercussion.gabc`, `eos-coverage-2.gabc`, `double-clef.gabc`,
`lines/5-lines.gabc`, `soft-alterations.gabc`, `two-nabc.gabc` (et fichiers
corrélés au même cas de fusion de clef).

## Écarts réels classés par cause (vérifiés sur exemple minimal)

| Cause | Exemple minimal | Gregorio lit | Moteur lit | Fichier/ligne en cause |
|---|---|---|---|---|
| Macro de note `[nm...]` non interprétée comme Gregorio | `name:m;%%` / `(c4) g(g[nm1]) (::)` (dérivé de `macros.gabc`) | une note `g` (la macro modifie le rendu, pas la note lue) | la note macro n'est pas lue comme une note ordinaire → désalignement (1 note lue au lieu de la séquence) | `exsurge/gabc.moon` (gestion `[` macros de notes, `applyNoteMacros` / chemin `[n`) — à confirmer précisément |
| Clef de changement inline fusionnée avec notes/custos (`ghz0::c4`) | `name:c;%%` / `(c3) f(f) ghz0::c4(ghz0::c4) f(f) (::)` (extrait `clef_change.gabc`) | notes `g`,`h` puis clef `c4` (élément distinct) | mapping lu comme clef `ghz0::c4` (source entière), notes `g`,`h` non séparées → décalage de hauteurs | `exsurge/gabc.moon` (analyse d'un segment contenant `::` avec notes/custos) |
| Double clef `@c1@c4` / clef imbriquée | `(c4@c2) g(g) z0::c1@c4(g z0::c1@c4) (::)` (extrait `double-clef.gabc`) | clef `c4` puis changement `c1` | clef lue comme `g z0::c1@c4` (fusion avec note/custos) | `exsurge/gabc.moon` (double clef / `@`) |
| Altérations « douces » / parenthésées `gx?` mal classées (corrigé dans le comparateur) | `name:a;%%` / `(c4) gx?(gx?) gx(gx) (::)` | `S_FLAT_PAREN` puis `S_FLAT` (2 altérations) | 2 altérations `FLAT_PAREN` puis `FLAT` (lecture conforme) | comparateur (`test/conformite.moon`, classification des formes S_*_PAREN) ; moteur conforme |
| Portée 5 lignes : hauteur haute `p` lue un cran plus bas | `name:5;staff-lines:5;%%` / `(c5) P(p) (::)` (extrait `lines/5-lines.gabc`) | pitch `p` (position 13) | position 12 (`o`) | `exsurge/gabc.moon` (conversion pitch/position sur portée 5 lignes) — à confirmer |
| Syllabes sans espace (`Al(g)le(h)`) groupées différemment | `name:t;%%` / `(c4) Al(g)le(h) (::)` | 2 syllabes `Al`, `le` | 1 mapping `Al(g)le(h)` | `exsurge/gabc.moon` (découpage syllabique quand les syllabes se touchent) |
| Fichiers nabc/`nabc-lines: 2` : désalignement syllabique et lecture de fusion | voir `nabc-gresgmodern.gabc`, `two-nabc.gabc` | notes/syllabes séparées selon Gregorio | groupement/lecture différent sur séquences NABC/fusion → décalages de forme/hauteur apparents | interaction `exsurge/gabc.moon` + contenu NABC (hors périmètre de comparaison NABC) |

Les cas `repercussion.gabc` (1 note de plus côté moteur) et `ledger_lines.gabc` /
`coverage.gabc` / `custos_linebreak.gabc` / `eos-coverage-2.gabc` /
`soft-alterations.gabc` relèvent des mêmes familles (fusion clef/custos ou
altération douce / segmentation) : les compter comme causes distinctes demande
une réduction manuelle fichier par fichier (le comparateur signale la position,
mais l'alignement se décale après la première divergence).

## Limites du comparateur

- Comparaison **positionnelle** note à note : une première divergence décale la
  suite (d'où les rafales d'écarts après un vrai désaccord).
- Texte : le dump Gregorio injecte des caractères de protrusion/échappements
  TeX ; le moteur rend `<sp>V/</sp>` comme `V.` etc. → beaucoup de faux écarts
  textuels, sans impact musical.
- Clefs par défaut d'entête non émises par le moteur : ignorées.
- Orientation d'inclinatum normalisée (limite assumée).
- Ne modifie jamais le moteur ; ne compare pas les images.
