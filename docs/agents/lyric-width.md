Paroles : condensation horizontale et interlettrage

# Largeur des paroles

## Options

Deux réglages de rendu, transmis par `render_opts` de `gabc_engine.render`
(`lyricWidthScale`, `lyricLetterSpacing`) et `opts` de `exsurge.render_svg` :

- `lyricWidthScale` (défaut `1`, borné à `0,95`–`1,05`) : condensation ou
  expansion **horizontale** des glyphes des paroles. Hauteur, corps et ligne
  de base ne changent pas.
- `lyricLetterSpacing` (défaut `0`, borné à `±0,02`) : interlettrage, en
  fraction du corps des paroles (taille de `textStyles.lyric.size`, réduite
  par `resize`). `0,01` ajoute 1 % du corps après chaque caractère.

Les valeurs hors bornes sont ramenées aux bornes par
`ChantContext\setLyricWidthScale` / `setLyricLetterSpacing` (une échelle
négative inverserait le texte). `setLyricWidthScale` accepte un second
argument facultatif `{ min, max }` qui élargit la plage admise (la recherche
`targetlines` s'en sert, voir `docs/agents/targetlines.md`) ; sans lui, la
plage historique 0,95–1,05 reste appliquée. À poser avant la mise en page : la
largeur du tiret de syllabe (`hyphenWidth`) est mesurée avec les mêmes
réglages.

## Portée

Seuls les éléments de texte `TextTypes.lyric` sont touchés : syllabes
chantées, préfixes de césure intra-syllabe (`HyphenPrefix`), tirets de
syllabe et numéros de verset. Les notes, les rubriques et annotations
au-dessus de la portée (`TextTypes.annotation`, `al`, titres, lettrine) ne
sont jamais modifiées. Un `<c>` dans la ligne de paroles suit la ligne, comme
le reste du texte lyrique.

## Mesure

`TextElement\measureSpanText` (`exsurge/drawing.moon`) est la mesure unique
d'un fragment de span :

- largeur d'avance et bord gauche multipliés par `lyricWidthScale` ;
- `lyricLetterSpacing × corps × resize` ajouté une fois par caractère
  (points de code), après la condensation.

`measureSubstring` l'appelle pour chaque span ; tout ce qui en dérive
(`bounds.width`, `origin.x`, largeur de voyelle, `hyphenWidth`, largeur de
ligne, justification, coupures) est donc à l'échelle. Le centrage sur la
voyelle reste exact : `origin.x` est la position médiane de la voyelle
mesurée avec le même facteur et `bounds.x = origine du neume - origin.x`.

## Rendu SVG

- `lyricWidthScale` : chaque tspan lyrique reçoit `textLength` = sa largeur
  mesurée et `lengthAdjust="spacingAndGlyphs"`, ce qui condense les glyphes
  sans toucher à leur hauteur ni à leur ligne de base. Un `textLength` déjà
  posé (tiret de syllabe) garde la priorité.
- `lyricLetterSpacing` : attribut `letter-spacing` sur l'élément `<text>`
  (une valeur absolue, en unités utilisateur).

Aux valeurs par défaut, aucun attribut n'est émis : le SVG est identique
octet pour octet (`svg_spec` 117/117, sans référence régénérée).

## Vérification

`sh test/run.sh lyric_width_spec.lua` : largeur mesurée × facteur, hauteur et
ligne de base inchangées, interlettrage par caractère, voyelle toujours
centrée sur le neume, notes et lignes de portée aux mêmes `y`, défauts
identiques au rendu sans options, bornes appliquées, chant sans parole
inchangé.
