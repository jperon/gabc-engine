# Lettrines WebP (`gabc_webp`)

`gabc_webp.moon` décode le WebP **sans perte** (VP8L) en Lua pur, pour les
lettrines image. Aucune dépendance : ni FFI, ni zlib, ni bibliothèque WebP.

## Périmètre

Pris en charge :

- WebP sans perte simple (`RIFF/WEBP` + `VP8L`) ;
- WebP étendu (`VP8X`) dont l'image est un `VP8L`, alpha compris ;
- toutes les transformations VP8L : prédicteur, couleur, soustraction du
  vert, indexation de couleurs ; cache de couleurs ; méta-codes de Huffman.

Refusé, avec un message lisible qui conseille une conversion en PNG ou en
WebP sans perte :

- WebP avec perte (`VP8 `), avec ou sans `ALPH` ;
- AVIF (`ftyp` de marque `avif`/`avis`) : AV1 n'est pas décodable en Lua pur à
  un coût raisonnable. Ses dimensions se lisent dans `ispe`, mais l'habillage
  adaptatif a besoin du masque des pixels, pas seulement de la taille ;
- animation WebP.

Les métadonnées (`EXIF`, `XMP`, `ICCP`) sont ignorées.

## API

```lua
local webp = require "gabc_webp"

local image, err = webp.decode(data)   -- { width, height, pixels }
local mask, err = webp.mask(data, 128)  -- { width, height, rows }
```

- `data` est le fichier WebP complet (chaîne d'octets).
- `pixels` est plat, indexé `(y - 1) * width + x` (1-based), chaque valeur
  empaquetée RGBA : `r * 2^24 + g * 2^16 + b * 2^8 + a`.
- `mask` construit la couverture (alpha si l'image a de la transparence,
  sinon `255 - luminance`) et la passe à
  `gabc_dropcap.mask_from_coverage(rows, width, height, threshold)` ; le
  seuil vaut 128 par défaut. C'est exactement ce qu'attend
  `gabc_env.load_image` pour `rows`.
- En cas d'échec, les deux fonctions renvoient `nil, message`.

Un hôte qui a besoin du `href` SVG construit lui-même le data URI à partir
des octets d'origine (WebP) ou d'un PNG ré-encodé (voir ci-dessous).

## Implémentation

- Lecteur de bits LSB-first avec tampon de 30 bits, arithmétique en doubles
  (LuaJIT, aucune opération bit à bit).
- Codes de Huffman canoniques : table de décodage complète de `2^longueur_max`
  entrées ; l'arbre à un seul symbole consomme zéro bit, comme libwebp.
- Distance LZ77 remappée par la table `kCodeToPlane` de libwebp (120 entrées).
- Multiplication 32 bits exacte (le produit des hash de cache dépasse 2^53)
  par découpage en demi-mots de 16 bits.
- Transformations inverses appliquées dans l'ordre inverse de lecture, avec
  la même gestion des bords que libwebp (première ligne en mode gauche,
  premier pixel de ligne en mode haut, coin droit replié sur le début de la
  ligne courante).

## Dimensions et mesure

`test/fixtures/P.webp` est un `VP8X` contenant un `VP8L` (avec `EXIF`).
`webpinfo` et les deux en-têtes donnent **864 x 1152**, pas 896 x 1152 :
`VP8X` stocke `largeur - 1 = 0x35f` et `hauteur - 1 = 0x47f`.

Décodage de P.webp (1,1 Mo, 995 328 pixels) sous LuaJIT 2.1, avec
`nice -n 10` et `ulimit -v 4000000` : environ **0,5 s** (0,34 s sans charge,
0,52–0,56 s sous contrainte). Le module fait environ 660 lignes de
MoonScript, dans le budget de 700.

## `href` : WebP ou PNG dans le SVG

Test avec un carré rouge 8x8 en `data:image/webp;base64,...` :

- **rsvg-convert** (librsvg des nixpkgs) : rend correctement le WebP
  (`srgb(220,30,40)` au pixel attendu). Le data URI WebP convient donc au
  chemin `gabc.renderer = "rsvg"`.
- **MuPDF 1.27.2** : ignore l'image WebP dans le SVG
  (`warning: svg: ignoring external image 'data:image/webp;base64,...'`) et
  laisse le blanc ; le même SVG avec `data:image/png;base64,...` est rendu
  correctement. Les chemins qui passent par MuPDF (mise en page, rendu
  `gabc.renderer = "sile"`, KOReader) ont donc besoin d'un `href` PNG.

### Faut-il produire un PNG minimal ?

Oui, c'est raisonnable côté code : un PNG RGB(A) 8 bits sans compression
demande environ 50 à 70 lignes :

- signature, `IHDR` (13 octets), `IDAT`, `IEND`, CRC32 ;
- zlib : en-tête `0x78 0x01`, puis des blocs deflate *stored* de 65 535
  octets au plus (5 octets d'en-tête par bloc), et un Adler32 final ;
- un octet de filtre 0 par ligne, puis les pixels RGBA bruts.

Aucune dépendance : zlib n'est pas nécessaire, les blocs *stored* sont un
simple recopiage. Le coût est la taille : pour P.webp, 1152 lignes de
`1 + 4 * 864` octets, soit environ 4 Mo bruts, donc environ 5,3 Mo en base64,
contre 1,5 Mo pour le WebP d'origine. C'est acceptable en dernier recours
(lettrine décorative, un seul SVG), mais il vaut mieux garder le WebP quand
le rendu est rsvg-convert, et ne ré-encoder en PNG que pour MuPDF. Une
variante palette ou alpha 1 bit réduirait fortement le PNG si l'on veut
optimiser plus tard.

## Tests

```sh
GABC_LUA=luajit sh test/run.sh gabc_webp_spec.lua
```

Ciblé, quelques secondes (le décodage de P.webp domine). Les fixtures :

| fichier | taille | rôle |
| --- | --- | --- |
| `P.webp` | 1,1 Mo | exemple réel, `VP8X` + `VP8L` + `EXIF`, alpha |
| `tiny_lossless.webp` | 104 o | prédicteur, couleur, cache, alpha |
| `flat_lossless.webp` | 70 o | indexation de couleurs |
| `opaque_lossless.webp` | 38 o | opaque, masque par luminance |
| `tiny_lossy.webp` | 136 o | erreur WebP avec perte |
| `tiny.avif` | 314 o | erreur AVIF |

Les références de pixels ont été produites au développement avec
`dwebp -pam` (libwebp) et `avifenc` (libavif) ; les tests n'en dépendent pas
à l'exécution. P.webp est gardé dans `test/fixtures` malgré sa taille parce
qu'il est l'exemple réel qui motive le support.
