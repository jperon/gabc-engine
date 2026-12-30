-- Habillage d'une lettrine image : calcul pur du retrait de chaque ligne à
-- partir du masque de l'image. Aucun décodage ici (il appartient à l'hôte,
-- via gabc_env.load_image).
--
-- Masque : { width, height, rows }, rows[y] couvrant x = 1..width.
-- `rightmosts` (optionnel) donne le bord droit de chaque rangée (0 si vide).
-- Un pixel est « encre » si :
--   - rows[y][x] est vrai (ou un nombre > 0) pour une ligne tableau ;
--   - rows[y]\sub(x, x) n'est ni un espace ni un point pour une ligne chaîne
--     (pratique pour les tests : "..##").
-- Le bord droit d'une bande est l'abscisse du pixel d'encre le plus à droite
-- (index 1-based : le pixel x occupe [x-1, x]). Une bande sans encre vaut 0 :
-- la ligne reprend la pleine largeur.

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

-- Bord droit de l'encre (en pixels du masque) de chaque bande, pour `lines`
-- lignes de lettrine : la bande b couvre les lignes
-- [ (b-1) × bande − décalage − recouvrement, b × bande − décalage + recouvrement ],
-- la dernière étant prolongée jusqu'au bas de l'image. `bande` vaut
-- height / lines ; décalage et recouvrement sont en pixels (défaut 0). Les
-- systèmes ne sont pas forcément répartis régulièrement : le recouvrement
-- évite qu'une ligne dont l'étendue franchit une frontière touche l'encre de
-- la bande voisine. Une bande sans encre vaut 0.
M.band_rightmosts = (mask, lines, shift, overlap) ->
  error "gabc_dropcap: lines doit être positive" unless lines and lines > 0
  shift = shift or 0
  overlap = overlap or 0
  width = mask.width or (mask.rows[1] and #mask.rows[1]) or 0
  height = mask.height or #mask.rows
  return {} unless height > 0
  band = height / lines
  -- Bords droits par rangée précalculés par le décodeur, quand ils existent.
  row_rightmosts = mask.rightmosts
  rightmosts = {}
  for band_index = 1, lines
    lower = (band_index - 1) * band - shift - overlap
    upper = band_index * band - shift + overlap
    y0 = math.max 1, math.floor(lower) + 1
    y1 = math.min height, math.ceil upper
    y1 = height if band_index == lines
    rightmost = 0
    for y = y0, y1
      x = row_rightmosts and row_rightmosts[y] or row_rightmost mask.rows[y], width
      rightmost = math.max rightmost, x
    rightmosts[band_index] = rightmost
  rightmosts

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
