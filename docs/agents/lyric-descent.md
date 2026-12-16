# Descente de la ligne de paroles

Calcul : `exsurge/chantline.moon`, `ChantLine.performLayout` (bloc
« Ligne de base minimale »).

La ligne de base des paroles est commune au système, mais la descente se
calcule texte par texte :

- chaque texte de paroles (syllabe, numéro de verset, traduction, préfixe
  de césure) définit son intervalle horizontal ;
- seules les encres de notation qui le surplombent (chevauchement
  horizontal strict) comptent : notes et marques du neume, NABC, custos,
  accolades, liaisons, clé de départ ;
- la ligne de base requise par un texte est `bas de l'encre + marge -
  décalage de rangée` ; la ligne de base retenue est le maximum sur les
  textes, jamais au-dessus de la position normale (bas de la portée +
  marge), et jamais en dessous de l'ancienne valeur à un arrondi près ;
- la marge est `spacelinestext` (`minSpaceBelowStaff`) × interligne, la
  même que sous la portée.

Conséquences : une note grave de mélisme sans syllabe au-dessus d'elle,
un custos bas ou un signe bas ailleurs dans le système ne descendent plus
toute la ligne ; une ascendante haute (par exemple `℣.`) n'est appariée
qu'aux notes qu'elle surplombe réellement.

Les lignes supplémentaires de la portée ne sont pas comptées : elles sont
à la hauteur de la note qui les justifie, jamais sous son encre.

Références SVG : la descente par texte est une extension du port par
rapport à l'oracle exsurge ; les références du corpus ont été régénérées
(`GABC_BLESS_REFERENCE=1`). Seuls changent les systèmes dont une parole
était descendue pour une encre qu'elle ne surplombe pas : la ligne remonte,
ainsi que la hauteur du système.

Spec : `test/lyric_descent_spec.moon`.
