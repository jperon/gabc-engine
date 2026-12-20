# Nombre de lignes cible (targetlines)

Option best-effort pour viser un nombre de systèmes (lignes de chant) en
condensant ou en étirant **seulement les paroles** : les notes, les neumes et
la portée ne bougent pas.

## API

Dans `render_opts` de `gabc_engine.render` :

- `targetlines` : un entier positif, ou une liste ordonnée d'entiers du plus
  préféré au moins préféré (`{ 3, 4 }`). Les doublons et les valeurs invalides
  sont ignorés ; une liste vide désactive l'option.
- `targetlines_min_scale` / `targetlines_max_scale` : bornes de l'échelle des
  paroles, défaut `0,94` / `1,03` (une borne inversée est remise dans l'ordre).
- `targetlines_max_passes` : nombre maximal de mises en page, défaut `12`
  (borné à 1–64). Une passe est un rendu complet à une échelle donnée.

Après le rendu, `gabc_engine` expose :

- `line_count` : nombre de systèmes obtenu ;
- `lyric_width_scale` : échelle des paroles effectivement retenue (celle de
  `targetlines`, ou `lyricWidthScale` sans l'option) ;
- `targetlines_achieved` : vrai si un des nombres demandés a été atteint ;
- `targetlines_passes` : nombre de mises en page effectuées (0 sans option).

Ces champs se lisent sur le module retourné par `require "gabc_engine"` après
`render` ou `open`. L'option ne change pas l'arité de retour de `render`
(`svg, lines, err`) : les hôtes lisent les champs du module.

## Algorithme

Déterministe et borné, sans aléa :

1. Rendu de référence à l'échelle de base (`lyricWidthScale`, défaut 1,
   ramenée dans les bornes). Si son nombre de systèmes figure dans
   `targetlines`, c'est fini.
2. Pour chaque cible, dans l'ordre de préférence : si la cible est plus petite
   que la référence, on évalue d'abord la borne basse ; si elle est plus
   grande, la borne haute. Une cible n'est cherchée que si cette borne
   l'encadre (nombre de systèmes inférieur ou égal pour une cible basse,
   supérieur ou égal pour une cible haute).
3. Recherche dichotomique sur l'échelle entre la borne et l'échelle de base,
   en gardant l'invariant « côté borné, nombre ≤ cible ; côté base, nombre ≥
   cible » (inversé pour une cible haute). Chaque évaluation exacte est
   mémorisée ; entre deux évaluations exactes de même rang, l'échelle la plus
   proche de l'échelle de base gagne (moins de déformation).
4. La première cible atteinte dans l'ordre de préférence l'emporte ; les
   passes restantes servent à affiner son échelle, puis à essayer la cible
   suivante si la précédente est inatteignable. Sans cible atteinte, le rendu
   de référence est renvoyé tel quel.

Le nombre de systèmes n'est pas strictement monotone en l'échelle (les
heuristiques de coupure et la veuve finale peuvent créer un plateau ou un
accident) : la dichotomie est best-effort, mais elle reste déterministe et
chaque résultat renvoyé a réellement été évalué.

## Sonde (survey)

Au lieu de viser un compte, la sonde décrit toute la série des comptes
atteignables dans les bornes, en un appel, pour qu'un optimiseur hôte choisisse
ensuite sans recomposer à l'aveugle.

Dans `render_opts` :

- `targetlines_survey = true` : active la sonde (elle ignore `targetlines`) ;
- `survey_max_passes` : nombre maximal de mises en page, défaut `24`
  (borné à 1–64) ;
- `targetlines_min_scale` / `targetlines_max_scale` : mêmes bornes que
  `targetlines`.

`engine.line_counts(source, width, opts)` est la forme en un appel : elle
active la sonde et renvoie la série et le nombre de passes (ou `nil` et
l'erreur). Après l'appel, `engine.targetlines_series` contient la série et
`engine.targetlines_passes` le coût ; le SVG renvoyé par `render` est le rendu
normal à l'échelle de base.

Forme de la série : un tableau trié par `lines` d'entrées
`{ lines = 9, scale = 1, width = 180, height = 1056 }` (`width`/`height` : taille
du SVG entier à cette échelle, en unités SVG).

Algorithme, déterministe et borné :

1. Rendu de l'échelle de base, puis ancre à l'échelle 1 exacte si elle est dans
   les bornes (c'est la référence « la plus proche de 1 »), puis bornes basse et
   haute.
2. Chaque intervalle évalué dont les deux extrémités diffèrent d'au moins un
   système est coupé en deux par dichotomie, jusqu'à la tolérance `0,001` ou
   l'épuisement de `survey_max_passes`. Une file FIFO alterne les frontières,
   donc le budget est réparti entre elles.
3. Pour chaque compte observé, l'entrée garde l'échelle évaluée la plus proche
   de 1 (à distance égale, la plus petite) et la taille du SVG correspondant.

Le compte n'est pas strictement monotone en l'échelle (plateaux, accidents de
coupure) : la sonde est best-effort, mais chaque entrée renvoyée a réellement
été évaluée. Le coût est d'un rendu par passe : pour `k` frontières de compte
sur une plage d'échelle `r`, environ `3 + k × log2(r / 0,001)` rendus. Mesuré
sur `ad-te-levavi-optimal.gabc` à 180 unités (11, 12, 13 atteignables) :
16 passes, 1,9 s sous LuaJIT avec la police factice ; les bornes par défaut
suffisent. Augmenter `survey_max_passes` affine les échelles des comptes
extrêmes sans changer la série déjà trouvée.

## Portée et cache

Seuls les textes lyriques sont touchés (`lyricWidthScale`, voir
`docs/agents/lyric-width.md`) ; les glyphes de notes, les neumes et les lignes
de portée sont mesurés et dessinés comme sans l'option. Sans `targetlines`, le
rendu est identique octet pour octet (`svg_spec` 117/117).

L'échelle retenue n'est pas une propriété du GABC seul : l'hôte qui met le
résultat en cache **doit inclure `targetlines`, `targetlines_min_scale`,
`targetlines_max_scale`, `targetlines_max_passes`, `targetlines_survey` et
`survey_max_passes` dans sa clé** (à côté de `lyricWidthScale`), sinon un
rendu visé resservirait un SVG d'un autre nombre de lignes. `line_count` et
`lyric_width_scale` sont exposés pour journaliser ou vérifier ce que le cache a
réellement produit.

## Dilatation mesurée

La recherche va dans les deux sens : `targetlines = n + 1` dilate les paroles
quand la borne haute dépasse 1. Sur `test/corpus/puer-natus-est-optimal.gabc`
à 300 unités (9 systèmes sans option), `targetlines = 10` avec les bornes
0,94–1,1 demande 12 passes et retient l'échelle 1,0582 ; à borne haute 1, la
cible n'est pas atteinte et le rendu normal est conservé. La condensation
(`n − 1`) est vérifiée de même à 500 unités. `test/targetlines_spec.moon`
couvre les deux sens, la préférence pour l'échelle atteignant la cible la plus
proche de 1 et le déterminisme.

## Cas réel (Dicite pusillanimes, communion)

Source GR/LU (`218-15.gabc`, build lutrin de graduale-base), rendue à
300 unités de large avec la police factice du dépôt :

- sans option : 5 systèmes, le dernier ne porte que « nos. » ;
- `targetlines = 4` : 4 systèmes, échelle retenue `0,9562` (12 passes) ;
  « nos. » rejoint la ligne précédente.

À 380 unités, le dernier système porte « bit nos. » avec ses neumes : même à
l'échelle `0,80` il ne fusionne pas, car la coupure est imposée par les notes,
pas par la largeur des paroles. La condensation du texte seule ne peut pas le
corriger : c'est une limite assumée de l'option.

## Vérification

`sh test/run.sh targetlines_spec.lua` : normalisation de l'option et bornes par
défaut, cible n−1 atteinte, échelle dans les bornes, rendu identique au rendu
normal à l'échelle retenue, déterminisme, liste ordonnée, borne trop haute,
cible impossible, cible égale au défaut, plafond de passes, bornes du setter
et option vide/invalide.

`sh test/run.sh targetlines_survey_spec.lua` : série triée et échelles les plus
proches de 1 sur un compte simulé, taille du SVG, ancre 1, déterminisme,
budget, compte constant, propagation d'échec, puis un cas réel du corpus
(N−1, N, N+1 atteignables) cohérent avec `targetlines` appelé sur chaque
cible. `sh test/run.sh svg_spec.lua` vérifie l'absence de
changement sans l'option (117/117), `lyric_width_spec` les mécanismes de
condensation.
