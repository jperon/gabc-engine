-- Habillage d'une lettrine image : calcul pur du retrait de chaque ligne à
-- partir du masque de l'image. Aucun décodage ici (il appartient à l'hôte,
-- via gabc_env.load_image).
--
-- Masque : { width, height, rows }, rows[y] couvrant x = 1..width.
-- Un pixel est « encre » si :
--   - rows[y][x] est vrai (ou un nombre > 0) pour une ligne tableau ;
--   - rows[y]\sub(x, x) n'est ni un espace ni un point pour une ligne chaîne
--     (pratique pour les tests : "..##").
-- Le retrait d'une bande est l'abscisse du bord droit du pixel d'encre le plus
-- à droite (index 1-based : le pixel x occupe [x-1, x]) plus la marge. Une
-- bande sans encre vaut 0 : la ligne reprend la pleine largeur.

M = {}

is_ink = (value) ->
  switch type value
    when "number"
      value > 0
    when "string"
      value != "" and value != "." and value != " "
    else
      value and true or false

row_rightmost = (row, width) ->
  return 0 unless row
  if type(row) == "string"
    for x = math.min(width, #row), 1, -1
      char = row\sub x, x
      return x if char != " " and char != "."
  else
    for x = width, 1, -1
      return x if is_ink row[x]
  0

-- Retraits par bande de band_height pixels, avec margin pixels d'écart après
-- l'encre. band_height peut être fractionnaire (hauteur de l'image divisée par
-- le nombre de lignes de lettrine).
M.wrap_offsets = (mask, band_height, margin) ->
  error "gabc_dropcap: band_height doit être positive" unless band_height and band_height > 0
  margin = margin or 0
  width = mask.width or 0
  height = mask.height or #mask.rows
  bands = math.ceil height / band_height
  rightmost = {}
  for y = 1, height
    band = math.floor((y - 1) / band_height) + 1
    x = row_rightmost mask.rows[y], width
    rightmost[band] = math.max rightmost[band] or 0, x
  offsets = {}
  for band = 1, bands
    x = rightmost[band] or 0
    offsets[band] = if x > 0 then x + margin else 0
  offsets

-- Masque binaire depuis une couverture 0..255 (alpha, ou 255 - luminance
-- pour détecter le « non blanc ») : encre si valeur >= threshold.
M.mask_from_coverage = (rows, width, height, threshold) ->
  threshold = 128 unless threshold
  mask = { :width, :height, rows: {} }
  for y = 1, height
    row = {}
    source = rows[y]
    for x = 1, width
      value = source and source[x] or 0
      row[x] = value >= threshold
    mask.rows[y] = row
  mask

M
