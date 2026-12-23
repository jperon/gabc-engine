-- Décodeur WebP sans perte (VP8L) en Lua pur : ni FFI, ni zlib.
--
-- Couvre le fichier WebP sans perte simple et le conteneur VP8X qui porte un
-- VP8L (alpha compris). Le WebP avec perte (VP8) et l'AVIF (AV1) ne sont pas
-- décodables à un coût raisonnable ici : decode renvoie une erreur lisible
-- qui invite à convertir en PNG ou en WebP sans perte.
--
-- API :
--   decode(data) -> { width, height, pixels } ou nil, erreur
--     pixels est un tableau plat, indexé (y - 1) * width + x (1-based), chaque
--     valeur empaquetée RGBA : r * 2^24 + g * 2^16 + b * 2^8 + a.
--   mask(data, threshold) -> masque gabc_dropcap ({ width, height, rows })
--     via gabc_dropcap.mask_from_coverage : alpha si l'image en a, sinon
--     255 - luminance (seuil par défaut : 128).

M = {}

UINT32 = 4294967296

fail = (message) ->
  error "gabc_webp: " .. message, 0

u32 = (data, position) ->
  a, b, c, d = data\byte position, position + 3
  return nil unless d
  a + b * 256 + c * 65536 + d * 16777216

-- ---------------------------------------------------------------------------
-- Conteneur RIFF / détection des formats non pris en charge
-- ---------------------------------------------------------------------------

VP8X_ANIMATION = 2

-- Parcourt les chunks RIFF. Renvoie le payload VP8L, ou nil + erreur.
find_lossless = (data) ->
  position = 13
  lossless = nil
  lossy = false
  animated = false
  while position + 8 <= #data
    fourcc = data\sub position, position + 3
    size = u32 data, position + 4
    break unless size
    payload = data\sub position + 8, position + 7 + size
    if fourcc == "VP8L"
      lossless = payload
    elseif fourcc == "VP8 "
      lossy = true
    elseif fourcc == "VP8X"
      flags = payload\byte 1
      animated = true if flags and math.floor(flags / VP8X_ANIMATION) % 2 == 1
    position += 8 + size + size % 2
  if lossless
    return nil, "animation WebP non prise en charge ; convertissez l'image en PNG ou en WebP sans perte" if animated
    return lossless
  if lossy
    return nil, "WebP avec perte (VP8) non pris en charge ; convertissez l'image en PNG ou en WebP sans perte"
  nil, "données WebP invalides : aucun bloc VP8L"

is_avif = (data) ->
  return false unless #data >= 12 and data\sub(5, 8) == "ftyp"
  brand = data\sub 9, 12
  return true if brand == "avif" or brand == "avis"
  head = data\sub 9, math.min #data, 40
  head\find("avif", 1, true) != nil or head\find("avis", 1, true) != nil

-- ---------------------------------------------------------------------------
-- Lecteur de bits LSB-first
-- ---------------------------------------------------------------------------

class BitReader
  new: (@data) =>
    @position = 1
    @buffer = 0
    @count = 0

  refill: =>
    while @count <= 24 and @position <= #@data
      @buffer += @data\byte(@position) * 2^@count
      @position += 1
      @count += 8

  read: (bits) =>
    return 0 if bits == 0
    @refill! if @count < bits
    if @count < bits
      -- Fin des données : les bits manquants sont des zéros.
      value = @buffer
      @buffer = 0
      @count = 0
      return value
    value = @buffer % 2^bits
    @buffer = math.floor @buffer / 2^bits
    @count -= bits
    value

  peek: (bits) =>
    return 0 if bits == 0
    @refill! if @count < bits
    @buffer % 2^bits

  drop: (bits) =>
    return if bits == 0
    if @count < bits
      @buffer = 0
      @count = 0
    else
      @buffer = math.floor @buffer / 2^bits
      @count -= bits

-- ---------------------------------------------------------------------------
-- Codes de Huffman canoniques (lus LSB-first)
-- ---------------------------------------------------------------------------

reverse_bits = (value, bits) ->
  out = 0
  for _ = 1, bits
    out = out * 2 + value % 2
    value = math.floor value / 2
  out

build_huffman = (lengths, alphabet) ->
  counts = {}
  maxbits = 0
  total = 0
  only = nil
  for symbol = 1, alphabet
    length = lengths[symbol] or 0
    if length > 0
      counts[length] = (counts[length] or 0) + 1
      maxbits = length if length > maxbits
      total += 1
      only = symbol
  fail "code de Huffman vide" unless maxbits > 0

  -- libwebp consomme zéro bit quand l'arbre n'a qu'un symbole.
  if total == 1
    return { table: { (only - 1) * 16 }, bits: 0 }

  first = {}
  code = 0
  for length = 1, maxbits
    fail "code de Huffman invalide" if (counts[length] or 0) > 2^length
    first[length] = code
    code = (code + (counts[length] or 0)) * 2
  fail "code de Huffman incomplet" if code != 2^(maxbits + 1)

  size = 2^maxbits
  table = {}
  for length = 1, maxbits
    index = 0
    step = 2^length
    for symbol = 1, alphabet
      if (lengths[symbol] or 0) == length
        key = reverse_bits first[length] + index, length
        index += 1
        while key < size
          table[key + 1] = (symbol - 1) * 16 + length
          key += step
  { :table, bits: maxbits }

read_symbol = (reader, tree) ->
  entry = tree.table[reader\peek(tree.bits) + 1]
  fail "symbole de Huffman invalide" unless entry
  reader\drop entry % 16
  math.floor entry / 16

CODE_LENGTH_ORDER = { 17, 18, 0, 1, 2, 3, 4, 5, 16, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 }
CODE_LENGTH_EXTRA = { 2, 3, 7 }
CODE_LENGTH_OFFSET = { 3, 3, 11 }

read_huffman_code = (reader, alphabet) ->
  lengths = {}
  if reader\read(1) == 1
    -- Code simple : un ou deux symboles de longueur 1.
    num_symbols = reader\read(1) + 1
    first_length_code = reader\read(1)
    symbol = reader\read if first_length_code == 0 then 1 else 8
    lengths[symbol + 1] = 1 if symbol < alphabet
    if num_symbols == 2
      symbol = reader\read 8
      lengths[symbol + 1] = 1 if symbol < alphabet
  else
    code_lengths = {}
    num_codes = reader\read(4) + 4
    for index = 1, num_codes
      code_lengths[CODE_LENGTH_ORDER[index] + 1] = reader\read 3
    length_tree = build_huffman code_lengths, 19

    max_symbol = alphabet
    if reader\read(1) == 1
      length_bits = 2 + 2 * reader\read(3)
      max_symbol = 2 + reader\read(length_bits)
      fail "longueur de code Huffman hors limites" if max_symbol > alphabet
    else
      max_symbol = alphabet

    symbol = 1
    previous = 8
    while symbol <= alphabet
      break if max_symbol == 0
      max_symbol -= 1
      code_length = read_symbol reader, length_tree
      if code_length < 16
        lengths[symbol] = code_length
        symbol += 1
        previous = code_length if code_length != 0
      else
        slot = code_length - 15
        repetitions = reader\read(CODE_LENGTH_EXTRA[slot]) + CODE_LENGTH_OFFSET[slot]
        fail "répétition de code Huffman hors limites" if symbol + repetitions - 1 > alphabet
        length = if code_length == 16 then previous else 0
        for _ = 1, repetitions
          lengths[symbol] = length
          symbol += 1
  build_huffman lengths, alphabet

read_huffman_group = (reader, cache_bits) ->
  green_alphabet = 280 + (if cache_bits > 0 then 2^cache_bits else 0)
  {
    green: read_huffman_code reader, green_alphabet
    red: read_huffman_code reader, 256
    blue: read_huffman_code reader, 256
    alpha: read_huffman_code reader, 256
    dist: read_huffman_code reader, 40
  }

-- ---------------------------------------------------------------------------
-- Décodage entropique de l'image
-- ---------------------------------------------------------------------------

KCODE_TO_PLANE = {
  0x18, 0x07, 0x17, 0x19, 0x28, 0x06, 0x27, 0x29, 0x16, 0x1a,
  0x26, 0x2a, 0x38, 0x05, 0x37, 0x39, 0x15, 0x1b, 0x36, 0x3a,
  0x25, 0x2b, 0x48, 0x04, 0x47, 0x49, 0x14, 0x1c, 0x35, 0x3b,
  0x46, 0x4a, 0x24, 0x2c, 0x58, 0x45, 0x4b, 0x34, 0x3c, 0x03,
  0x57, 0x59, 0x13, 0x1d, 0x56, 0x5a, 0x23, 0x2d, 0x44, 0x4c,
  0x55, 0x5b, 0x33, 0x3d, 0x68, 0x02, 0x67, 0x69, 0x12, 0x1e,
  0x66, 0x6a, 0x22, 0x2e, 0x54, 0x5c, 0x43, 0x4d, 0x65, 0x6b,
  0x32, 0x3e, 0x78, 0x01, 0x77, 0x79, 0x53, 0x5d, 0x11, 0x1f,
  0x64, 0x6c, 0x42, 0x4e, 0x76, 0x7a, 0x21, 0x2f, 0x75, 0x7b,
  0x31, 0x3f, 0x63, 0x6d, 0x52, 0x5e, 0x00, 0x74, 0x7c, 0x41,
  0x4f, 0x10, 0x20, 0x62, 0x6e, 0x30, 0x73, 0x7d, 0x51, 0x5f,
  0x40, 0x72, 0x7e, 0x61, 0x6f, 0x50, 0x71, 0x7f, 0x60, 0x70
}

plane_code_to_distance = (width, plane_code) ->
  if plane_code > 120
    plane_code - 120
  else
    code = KCODE_TO_PLANE[plane_code]
    yoffset = math.floor code / 16
    xoffset = 8 - code % 16
    distance = yoffset * width + xoffset
    if distance >= 1 then distance else 1

-- Longueur ou distance depuis un code préfixe.
prefix_decode = (code, reader) ->
  if code < 4
    code + 1
  else
    extra_bits = math.floor (code - 2) / 2
    offset = (2 + code % 2) * 2^extra_bits
    offset + reader\read(extra_bits) + 1

HASH_MULTIPLIER = 0x1e35a7bd

-- Multiplication 32 bits exacte avec des doubles (le produit dépasse 2^53).
mul32 = (a, b) ->
  low = a % 65536
  high = math.floor a / 65536
  ((low * b) + ((high * b) % 65536) * 65536) % UINT32

cache_hash = (argb, bits) ->
  math.floor mul32(argb, HASH_MULTIPLIER) / 2^(32 - bits)

decode_image_data = (reader, width, height, huffman, cache_bits) ->
  groups = huffman.groups
  meta = huffman.meta
  total = width * height
  pixels = {}
  cache = if cache_bits > 0
    { bits: cache_bits, colors: {} }
  else
    nil
  position = 0
  while position < total
    group = groups[1]
    if meta
      x = position % width
      y = math.floor position / width
      tile_x = math.floor x / 2^meta.bits
      tile_y = math.floor y / 2^meta.bits
      group = groups[meta.image[tile_y * meta.xsize + tile_x + 1]]

    code = read_symbol reader, group.green
    if code < 256
      green = code
      red = read_symbol reader, group.red
      blue = read_symbol reader, group.blue
      alpha = read_symbol reader, group.alpha
      argb = alpha * 16777216 + red * 65536 + green * 256 + blue
      position += 1
      pixels[position] = argb
      if cache
        cache.colors[cache_hash(argb, cache.bits) + 1] = argb
    elseif code < 280
      length = prefix_decode code - 256, reader
      distance_symbol = read_symbol reader, group.dist
      distance = plane_code_to_distance width, prefix_decode(distance_symbol, reader)
      fail "référence arrière hors de l'image" if distance > position or position + length > total
      for _ = 1, length
        value = pixels[position - distance + 1]
        position += 1
        pixels[position] = value
        if cache
          cache.colors[cache_hash(value, cache.bits) + 1] = value
    else
      fail "code de cache de couleurs inattendu" unless cache
      key = code - 280
      value = cache.colors[key + 1] or 0
      position += 1
      pixels[position] = value
      -- libwebp insère tout pixel décodé avant le prochain accès au cache ;
      -- l'insérer ici donne le même état au moment de chaque recherche.
      cache.colors[cache_hash(value, cache.bits) + 1] = value
  pixels

-- ---------------------------------------------------------------------------
-- Transformations inverses
-- ---------------------------------------------------------------------------

ARGBA_BLACK = 0xff000000

channel = (value, shift) ->
  math.floor(value / 2^shift) % 256

add_pixels = (a, b) ->
  b0 = a % 256 + b % 256
  a1 = math.floor(a / 256) % 256
  b1 = math.floor(b / 256) % 256
  a2 = math.floor(a / 65536) % 256
  b2 = math.floor(b / 65536) % 256
  a3 = math.floor(a / 16777216) % 256
  b3 = math.floor(b / 16777216) % 256
  (b0 % 256) + ((a1 + b1) % 256) * 256 + ((a2 + b2) % 256) * 65536 +
    ((a3 + b3) % 256) * 16777216

average2 = (a, b) ->
  (math.floor((a % 256 + b % 256) / 2)) +
    math.floor((math.floor(a / 256) % 256 + math.floor(b / 256) % 256) / 2) * 256 +
    math.floor((math.floor(a / 65536) % 256 + math.floor(b / 65536) % 256) / 2) * 65536 +
    math.floor((math.floor(a / 16777216) % 256 + math.floor(b / 16777216) % 256) / 2) * 16777216

average3 = (a, b, c) ->
  average2 average2(a, c), b

average4 = (a, b, c, d) ->
  average2 average2(a, b), average2(c, d)

clip255 = (value) ->
  if value < 0
    0
  elseif value > 255
    255
  else
    value

sub3 = (a, b, c) ->
  math.abs(b - c) - math.abs(a - c)

select_predictor = (a, b, c) ->
  difference = sub3(channel(a, 24), channel(b, 24), channel(c, 24)) +
    sub3(channel(a, 16), channel(b, 16), channel(c, 16)) +
    sub3(channel(a, 8), channel(b, 8), channel(c, 8)) +
    sub3(channel(a, 0), channel(b, 0), channel(c, 0))
  if difference <= 0 then a else b

clamped_add_subtract_full = (a, b, c) ->
  clip255(channel(a, 24) + channel(b, 24) - channel(c, 24)) * 16777216 +
    clip255(channel(a, 16) + channel(b, 16) - channel(c, 16)) * 65536 +
    clip255(channel(a, 8) + channel(b, 8) - channel(c, 8)) * 256 +
    clip255(channel(a, 0) + channel(b, 0) - channel(c, 0))

truncate_half = (value) ->
  if value >= 0 then math.floor(value / 2) else math.ceil(value / 2)

clamped_add_subtract_half = (a, b, c) ->
  average = average2 a, b
  clip255(channel(average, 24) + truncate_half(channel(average, 24) - channel(c, 24))) * 16777216 +
    clip255(channel(average, 16) + truncate_half(channel(average, 16) - channel(c, 16))) * 65536 +
    clip255(channel(average, 8) + truncate_half(channel(average, 8) - channel(c, 8))) * 256 +
    clip255(channel(average, 0) + truncate_half(channel(average, 0) - channel(c, 0)))

predict = (mode, left, top, top_left, top_right) ->
  switch mode
    when 0 then ARGBA_BLACK
    when 1 then left
    when 2 then top
    when 3 then top_right
    when 4 then top_left
    when 5 then average3 left, top, top_right
    when 6 then average2 left, top_left
    when 7 then average2 left, top
    when 8 then average2 top_left, top
    when 9 then average2 top, top_right
    when 10 then average4 left, top_left, top, top_right
    when 11 then select_predictor top, left, top_left
    when 12 then clamped_add_subtract_full left, top, top_left
    when 13 then clamped_add_subtract_half left, top, top_left
    else ARGBA_BLACK

predictor_inverse = (pixels, width, height, transform) ->
  tile = 2^transform.bits
  tiles_per_row = math.ceil width / tile
  out = {}
  -- Première ligne : mode 0 pour le premier pixel, puis mode 1 (gauche).
  out[1] = add_pixels pixels[1], ARGBA_BLACK
  for x = 2, width
    out[x] = add_pixels pixels[x], out[x - 1]
  for y = 2, height
    base = (y - 1) * width
    above = base - width
    -- Premier pixel de la ligne : mode 2 (au-dessus).
    out[base + 1] = add_pixels pixels[base + 1], out[above + 1]
    mode_row = math.floor((y - 1) / tile) * tiles_per_row
    for x = 2, width
      mode_pixel = transform.data[mode_row + math.floor((x - 1) / tile) + 1]
      mode = channel mode_pixel, 8
      left = out[base + x - 1]
      top = out[above + x]
      top_left = out[above + x - 1]
      -- Au bord droit, libwebp lit le premier pixel de la ligne courante.
      top_right = if x < width then out[above + x + 1] else out[base + 1]
      out[base + x] = add_pixels pixels[base + x], predict(mode, left, top, top_left, top_right)
  out

signed_byte = (value) ->
  if value >= 128 then value - 256 else value

color_delta = (multiplier, color) ->
  math.floor signed_byte(multiplier) * signed_byte(color) / 32

color_inverse = (pixels, width, height, transform) ->
  tile = 2^transform.bits
  tiles_per_row = math.ceil width / tile
  out = {}
  for y = 1, height
    base = (y - 1) * width
    block_row = math.floor((y - 1) / tile) * tiles_per_row
    for x = 1, width
      code = transform.data[block_row + math.floor((x - 1) / tile) + 1]
      argb = pixels[base + x]
      green = channel argb, 8
      red = channel argb, 16
      blue = channel argb, 0
      new_red = (red + color_delta(code % 256, green)) % 256
      new_blue = (blue + color_delta(math.floor(code / 256) % 256, green) +
        color_delta(math.floor(code / 65536) % 256, new_red)) % 256
      out[base + x] = argb - red * 65536 - blue + new_red * 65536 + new_blue
  out

subtract_green_inverse = (pixels) ->
  out = {}
  for index = 1, #pixels
    argb = pixels[index]
    green = channel argb, 8
    red = (channel(argb, 16) + green) % 256
    blue = (channel(argb, 0) + green) % 256
    out[index] = argb - channel(argb, 16) * 65536 - channel(argb, 0) + red * 65536 + blue
  out

expand_color_map = (palette, num_colors, bits) ->
  final = 2^(math.floor(8 / 2^bits))
  out = {}
  previous = { 0, 0, 0, 0 }
  for index = 1, num_colors
    argb = palette[index]
    blue = (channel(argb, 0) + previous[1]) % 256
    green = (channel(argb, 8) + previous[2]) % 256
    red = (channel(argb, 16) + previous[3]) % 256
    alpha = (channel(argb, 24) + previous[4]) % 256
    previous = { blue, green, red, alpha }
    out[index] = alpha * 16777216 + red * 65536 + green * 256 + blue
  for index = num_colors + 1, final
    out[index] = 0
  out

color_index_inverse = (pixels, width, height, transform) ->
  full_width = transform.xsize
  packed_width = math.ceil full_width / 2^transform.bits
  bits = transform.bits
  pixels_per_packed = 2^bits
  index_range = 2^(math.floor(8 / 2^bits))
  color_map = transform.data
  out = {}
  for y = 1, height
    source = (y - 1) * packed_width
    target = (y - 1) * full_width
    for x = 1, full_width
      packed = pixels[source + math.floor((x - 1) / pixels_per_packed) + 1]
      green = math.floor(packed / 256) % 256
      shift = ((x - 1) % pixels_per_packed) * (math.floor(8 / 2^bits))
      index = math.floor(green / 2^shift) % index_range
      out[target + x] = color_map[index + 1] or 0
  out

apply_inverse_transforms = (pixels, width, height, transforms) ->
  for index = #transforms, 1, -1
    transform = transforms[index]
    switch transform.type
      when 0 then pixels = predictor_inverse pixels, width, height, transform
      when 1 then pixels = color_inverse pixels, width, height, transform
      when 2 then pixels = subtract_green_inverse pixels
      when 3 then pixels = color_index_inverse pixels, width, height, transform
    width = transform.xsize
  pixels

-- ---------------------------------------------------------------------------
-- Flux VP8L
-- ---------------------------------------------------------------------------

-- Déclarations avant les corps : read_huffman_codes et decode_image_stream
-- s'appellent mutuellement (image de méta-codes incluse).
decode_image_stream = nil
read_huffman_codes = nil

decode_image_stream = (reader, xsize, ysize, is_level0) ->
  transforms = {} if is_level0
  width = xsize
  if is_level0
    seen = {}
    while reader\read(1) == 1
      type = reader\read 2
      fail "transformation VP8L dupliquée" if seen[type]
      seen[type] = true
      transform = { :type, xsize: width, ysize: ysize }
      switch type
        when 0, 1
          transform.bits = 2 + reader\read(3)
          tile_width = math.ceil width / 2^transform.bits
          tile_height = math.ceil ysize / 2^transform.bits
          transform.data = decode_image_stream reader, tile_width, tile_height, false
        when 3
          num_colors = reader\read(8) + 1
          bits = if num_colors > 16 then 0 elseif num_colors > 4 then 1 elseif num_colors > 2 then 2 else 3
          transform.bits = bits
          width = math.ceil width / 2^bits
          palette = decode_image_stream reader, num_colors, 1, false
          transform.data = expand_color_map palette, num_colors, bits
      transforms[#transforms + 1] = transform

  cache_bits = 0
  if reader\read(1) == 1
    cache_bits = reader\read 4
    fail "taille de cache de couleurs invalide" if cache_bits < 1 or cache_bits > 11

  huffman = read_huffman_codes reader, width, ysize, cache_bits, is_level0
  pixels = decode_image_data reader, width, ysize, huffman, cache_bits
  if is_level0
    pixels = apply_inverse_transforms pixels, width, ysize, transforms
  pixels

read_huffman_codes = (reader, width, height, cache_bits, allow_meta) ->
  meta = nil
  groups = {}
  if allow_meta and reader\read(1) == 1
    precision = 2 + reader\read(3)
    image_width = math.ceil width / 2^precision
    image_height = math.ceil height / 2^precision
    image = decode_image_stream reader, image_width, image_height, false
    mapping = {}
    group_count = 0
    max_group = 0
    for index = 1, #image
      group = math.floor(image[index] / 256) % 65536
      image[index] = group
      max_group = group if group > max_group
      if mapping[group] == nil
        mapping[group] = group_count
        group_count += 1
    groups = {}
    for group = 0, max_group
      tree = read_huffman_group reader, cache_bits
      mapped = mapping[group]
      groups[mapped + 1] = tree if mapped != nil
    if group_count == 1
      meta = nil
    else
      for index = 1, #image
        image[index] = mapping[image[index]] + 1
      meta = { image: image, bits: precision, xsize: image_width }
  else
    groups = { read_huffman_group reader, cache_bits }
  { :groups, :meta }

decode_vp8l = (chunk) ->
  reader = BitReader chunk
  fail "signature VP8L invalide" if reader\read(8) != 0x2f
  width = reader\read(14) + 1
  height = reader\read(14) + 1
  reader\read 1 -- alpha_is_used : indication seulement
  fail "version VP8L non prise en charge" if reader\read(3) != 0
  pixels = decode_image_stream reader, width, height, true
  -- ARGB interne (comme libwebp) -> RGBA exposé : r*2^24 + g*2^16 + b*2^8 + a.
  for index = 1, #pixels
    argb = pixels[index]
    pixels[index] = (math.floor(argb / 65536) % 256) * 16777216 +
      (math.floor(argb / 256) % 256) * 65536 +
      (argb % 256) * 256 +
      math.floor(argb / 16777216)
  { :width, :height, :pixels }

-- ---------------------------------------------------------------------------
-- API
-- ---------------------------------------------------------------------------

M.decode = (data) ->
  return nil, "gabc_webp: données vides" if type(data) != "string" or #data == 0
  return nil, "gabc_webp: AVIF non pris en charge ; convertissez l'image en PNG ou en WebP sans perte" if is_avif data
  lossless, err = find_lossless data
  return nil, "gabc_webp: " .. err unless lossless
  ok, result = pcall decode_vp8l, lossless
  if ok
    result
  else
    nil, tostring result

luminance = (red, green, blue) ->
  math.floor (red * 299 + green * 587 + blue * 114) / 1000 + 0.5

-- Masque d'encre prêt pour gabc_dropcap.band_rightmosts : alpha si l'image a
-- de la transparence, sinon 255 - luminance (le blanc n'est pas de l'encre).
M.mask = (data, threshold) ->
  image, err = M.decode data
  return nil, err unless image
  { :width, :height, :pixels } = image
  has_alpha = false
  for index = 1, #pixels
    if pixels[index] % 256 != 255
      has_alpha = true
      break
  rows = {}
  for y = 1, height
    row = {}
    base = (y - 1) * width
    for x = 1, width
      pixel = pixels[base + x]
      if has_alpha
        row[x] = pixel % 256
      else
        row[x] = 255 - luminance channel(pixel, 24), channel(pixel, 16), channel(pixel, 8)
    rows[y] = row
  require("gabc_dropcap").mask_from_coverage rows, width, height, threshold

M
