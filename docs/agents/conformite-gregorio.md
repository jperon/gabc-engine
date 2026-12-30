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
- **liquescences** : laissé de côté (non comparable en l'état : l'énum
  `liquescentia` de Gregorio (L_DEMINUTUS, L_AUCTUS_*, L_FUSED…) et le
  bitfield `LiquescentType` du moteur ne se correspondent pas un à un, ce qui
  produirait des faux positifs massifs ; mora et formes couvrent les cas
  musicaux usuels).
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

## Résultats (30 déc. 2026, Gregorio 6.1.0)

| Jeu | Fichiers | OK | Écarts | Refus Gregorio | Plantage moteur |
|---|---:|---:|---:|---:|---:|
| `test/conformite/` | 10 | 10 | 0 | 0 | 0 |
| gregorio-test (hors `should-fail`) | 351 | 336 | 3 | 12 | 0 |
| graduale (`build/<sortie>/gabc`) | 1251 | 1248 | 0 | 3 | 0 |

gregorio-test est sous GPL : aucun de ses fichiers n'est copié ici. Les
fichiers de `test/corpus/` sont pour la plupart des fragments sans en-tête,
que Gregorio refuse : ce jeu ne sert pas à la comparaison.

## Défauts du moteur trouvés et corrigés

- Champ d'en-tête sur plusieurs lignes, terminé par `;;` : plantage dans
  `exsurge/js.lua` (`test/conformite/entete.gabc`).
- `%` dans une commande entre crochets (`g[nv:%x]h`) : pris pour un début de
  commentaire, la fin du groupe de notes était perdue
  (`test/conformite/pourcent.gabc`).

## Écarts restants dans gregorio-test

- `clef_change.gabc` : morceau sans clef initiale ; Gregorio en ajoute une
  implicite, le moteur n'en émet pas. Notes identiques.
- `clefs.gabc` : le dump de Gregorio compte moins de clefs, par exemple une
  seule pour `(c3) g(g) (z0::f1) g(g)` ; cause non établie. Notes identiques.
- `repercussion.gabc` : `gsgs<s<` donne deux notes chez Gregorio et trois ici ;
  la suite du fichier est décalée d'autant. Aucune pièce du graduel concernée
  (0 écart).

## Limites du comparateur

- Comparaison **positionnelle** note à note : une première divergence décale la
  suite (d'où les rafales d'écarts après un vrai désaccord).
- Texte : le dump Gregorio injecte des caractères de protrusion/échappements
  TeX ; le moteur rend `<sp>V/</sp>` comme `V.` etc. → beaucoup de faux écarts
  textuels, sans impact musical.
- Clefs par défaut d'entête non émises par le moteur : ignorées.
- Orientation d'inclinatum normalisée (limite assumée).
- Ne modifie jamais le moteur ; ne compare pas les images.
