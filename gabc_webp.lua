local M = { }
local UINT32 = 4294967296
local fail
fail = function(message)
  return error("gabc_webp: " .. message, 0)
end
local u32
u32 = function(data, position)
  local a, b, c, d = data:byte(position, position + 3)
  if not (d) then
    return nil
  end
  return a + b * 256 + c * 65536 + d * 16777216
end
local VP8X_ANIMATION = 2
local find_lossless
find_lossless = function(data)
  local position = 13
  local lossless = nil
  local lossy = false
  local animated = false
  while position + 8 <= #data do
    local fourcc = data:sub(position, position + 3)
    local size = u32(data, position + 4)
    if not (size) then
      break
    end
    local payload = data:sub(position + 8, position + 7 + size)
    if fourcc == "VP8L" then
      lossless = payload
    elseif fourcc == "VP8 " then
      lossy = true
    elseif fourcc == "VP8X" then
      local flags = payload:byte(1)
      if flags and math.floor(flags / VP8X_ANIMATION) % 2 == 1 then
        animated = true
      end
    end
    position = position + (8 + size + size % 2)
  end
  if lossless then
    if animated then
      return nil, "animation WebP non prise en charge ; convertissez l'image en PNG ou en WebP sans perte"
    end
    return lossless
  end
  if lossy then
    return nil, "WebP avec perte (VP8) non pris en charge ; convertissez l'image en PNG ou en WebP sans perte"
  end
  return nil, "données WebP invalides : aucun bloc VP8L"
end
local is_avif
is_avif = function(data)
  if not (#data >= 12 and data:sub(5, 8) == "ftyp") then
    return false
  end
  local brand = data:sub(9, 12)
  if brand == "avif" or brand == "avis" then
    return true
  end
  local head = data:sub(9, math.min(#data, 40))
  return head:find("avif", 1, true) ~= nil or head:find("avis", 1, true) ~= nil
end
local BitReader
do
  local _class_0
  local _base_0 = {
    refill = function(self)
      while self.count <= 24 and self.position <= #self.data do
        self.buffer = self.buffer + (self.data:byte(self.position) * 2 ^ self.count)
        self.position = self.position + 1
        self.count = self.count + 8
      end
    end,
    read = function(self, bits)
      if bits == 0 then
        return 0
      end
      if self.count < bits then
        self:refill()
      end
      if self.count < bits then
        local value = self.buffer
        self.buffer = 0
        self.count = 0
        return value
      end
      local value = self.buffer % 2 ^ bits
      self.buffer = math.floor(self.buffer / 2 ^ bits)
      self.count = self.count - bits
      return value
    end,
    peek = function(self, bits)
      if bits == 0 then
        return 0
      end
      if self.count < bits then
        self:refill()
      end
      return self.buffer % 2 ^ bits
    end,
    drop = function(self, bits)
      if bits == 0 then
        return 
      end
      if self.count < bits then
        self.buffer = 0
        self.count = 0
      else
        self.buffer = math.floor(self.buffer / 2 ^ bits)
        self.count = self.count - bits
      end
    end
  }
  _base_0.__index = _base_0
  _class_0 = setmetatable({
    __init = function(self, data)
      self.data = data
      self.position = 1
      self.buffer = 0
      self.count = 0
    end,
    __base = _base_0,
    __name = "BitReader"
  }, {
    __index = _base_0,
    __call = function(cls, ...)
      local _self_0 = setmetatable({}, _base_0)
      cls.__init(_self_0, ...)
      return _self_0
    end
  })
  _base_0.__class = _class_0
  BitReader = _class_0
end
local reverse_bits
reverse_bits = function(value, bits)
  local out = 0
  for _ = 1, bits do
    out = out * 2 + value % 2
    value = math.floor(value / 2)
  end
  return out
end
local build_huffman
build_huffman = function(lengths, alphabet)
  local counts = { }
  local maxbits = 0
  local total = 0
  local only = nil
  for symbol = 1, alphabet do
    local length = lengths[symbol] or 0
    if length > 0 then
      counts[length] = (counts[length] or 0) + 1
      if length > maxbits then
        maxbits = length
      end
      total = total + 1
      only = symbol
    end
  end
  if not (maxbits > 0) then
    fail("code de Huffman vide")
  end
  if total == 1 then
    return {
      table = {
        (only - 1) * 16
      },
      bits = 0
    }
  end
  local first = { }
  local code = 0
  for length = 1, maxbits do
    if (counts[length] or 0) > 2 ^ length then
      fail("code de Huffman invalide")
    end
    first[length] = code
    code = (code + (counts[length] or 0)) * 2
  end
  if code ~= 2 ^ (maxbits + 1) then
    fail("code de Huffman incomplet")
  end
  local size = 2 ^ maxbits
  local table = { }
  for length = 1, maxbits do
    local index = 0
    local step = 2 ^ length
    for symbol = 1, alphabet do
      if (lengths[symbol] or 0) == length then
        local key = reverse_bits(first[length] + index, length)
        index = index + 1
        while key < size do
          table[key + 1] = (symbol - 1) * 16 + length
          key = key + step
        end
      end
    end
  end
  return {
    table = table,
    bits = maxbits
  }
end
local read_symbol
read_symbol = function(reader, tree)
  local entry = tree.table[reader:peek(tree.bits) + 1]
  if not (entry) then
    fail("symbole de Huffman invalide")
  end
  reader:drop(entry % 16)
  return math.floor(entry / 16)
end
local CODE_LENGTH_ORDER = {
  17,
  18,
  0,
  1,
  2,
  3,
  4,
  5,
  16,
  6,
  7,
  8,
  9,
  10,
  11,
  12,
  13,
  14,
  15
}
local CODE_LENGTH_EXTRA = {
  2,
  3,
  7
}
local CODE_LENGTH_OFFSET = {
  3,
  3,
  11
}
local read_huffman_code
read_huffman_code = function(reader, alphabet)
  local lengths = { }
  if reader:read(1) == 1 then
    local num_symbols = reader:read(1) + 1
    local first_length_code = reader:read(1)
    local symbol = reader:read((function()
      if first_length_code == 0 then
        return 1
      else
        return 8
      end
    end)())
    if symbol < alphabet then
      lengths[symbol + 1] = 1
    end
    if num_symbols == 2 then
      symbol = reader:read(8)
      if symbol < alphabet then
        lengths[symbol + 1] = 1
      end
    end
  else
    local code_lengths = { }
    local num_codes = reader:read(4) + 4
    for index = 1, num_codes do
      code_lengths[CODE_LENGTH_ORDER[index] + 1] = reader:read(3)
    end
    local length_tree = build_huffman(code_lengths, 19)
    local max_symbol = alphabet
    if reader:read(1) == 1 then
      local length_bits = 2 + 2 * reader:read(3)
      max_symbol = 2 + reader:read(length_bits)
      if max_symbol > alphabet then
        fail("longueur de code Huffman hors limites")
      end
    else
      max_symbol = alphabet
    end
    local symbol = 1
    local previous = 8
    while symbol <= alphabet do
      if max_symbol == 0 then
        break
      end
      max_symbol = max_symbol - 1
      local code_length = read_symbol(reader, length_tree)
      if code_length < 16 then
        lengths[symbol] = code_length
        symbol = symbol + 1
        if code_length ~= 0 then
          previous = code_length
        end
      else
        local slot = code_length - 15
        local repetitions = reader:read(CODE_LENGTH_EXTRA[slot]) + CODE_LENGTH_OFFSET[slot]
        if symbol + repetitions - 1 > alphabet then
          fail("répétition de code Huffman hors limites")
        end
        local length
        if code_length == 16 then
          length = previous
        else
          length = 0
        end
        for _ = 1, repetitions do
          lengths[symbol] = length
          symbol = symbol + 1
        end
      end
    end
  end
  return build_huffman(lengths, alphabet)
end
local read_huffman_group
read_huffman_group = function(reader, cache_bits)
  local green_alphabet = 280 + ((function()
    if cache_bits > 0 then
      return 2 ^ cache_bits
    else
      return 0
    end
  end)())
  return {
    green = read_huffman_code(reader, green_alphabet),
    red = read_huffman_code(reader, 256),
    blue = read_huffman_code(reader, 256),
    alpha = read_huffman_code(reader, 256),
    dist = read_huffman_code(reader, 40)
  }
end
local KCODE_TO_PLANE = {
  0x18,
  0x07,
  0x17,
  0x19,
  0x28,
  0x06,
  0x27,
  0x29,
  0x16,
  0x1a,
  0x26,
  0x2a,
  0x38,
  0x05,
  0x37,
  0x39,
  0x15,
  0x1b,
  0x36,
  0x3a,
  0x25,
  0x2b,
  0x48,
  0x04,
  0x47,
  0x49,
  0x14,
  0x1c,
  0x35,
  0x3b,
  0x46,
  0x4a,
  0x24,
  0x2c,
  0x58,
  0x45,
  0x4b,
  0x34,
  0x3c,
  0x03,
  0x57,
  0x59,
  0x13,
  0x1d,
  0x56,
  0x5a,
  0x23,
  0x2d,
  0x44,
  0x4c,
  0x55,
  0x5b,
  0x33,
  0x3d,
  0x68,
  0x02,
  0x67,
  0x69,
  0x12,
  0x1e,
  0x66,
  0x6a,
  0x22,
  0x2e,
  0x54,
  0x5c,
  0x43,
  0x4d,
  0x65,
  0x6b,
  0x32,
  0x3e,
  0x78,
  0x01,
  0x77,
  0x79,
  0x53,
  0x5d,
  0x11,
  0x1f,
  0x64,
  0x6c,
  0x42,
  0x4e,
  0x76,
  0x7a,
  0x21,
  0x2f,
  0x75,
  0x7b,
  0x31,
  0x3f,
  0x63,
  0x6d,
  0x52,
  0x5e,
  0x00,
  0x74,
  0x7c,
  0x41,
  0x4f,
  0x10,
  0x20,
  0x62,
  0x6e,
  0x30,
  0x73,
  0x7d,
  0x51,
  0x5f,
  0x40,
  0x72,
  0x7e,
  0x61,
  0x6f,
  0x50,
  0x71,
  0x7f,
  0x60,
  0x70
}
local plane_code_to_distance
plane_code_to_distance = function(width, plane_code)
  if plane_code > 120 then
    return plane_code - 120
  else
    local code = KCODE_TO_PLANE[plane_code]
    local yoffset = math.floor(code / 16)
    local xoffset = 8 - code % 16
    local distance = yoffset * width + xoffset
    if distance >= 1 then
      return distance
    else
      return 1
    end
  end
end
local prefix_decode
prefix_decode = function(code, reader)
  if code < 4 then
    return code + 1
  else
    local extra_bits = math.floor((code - 2) / 2)
    local offset = (2 + code % 2) * 2 ^ extra_bits
    return offset + reader:read(extra_bits) + 1
  end
end
local HASH_MULTIPLIER = 0x1e35a7bd
local mul32
mul32 = function(a, b)
  local low = a % 65536
  local high = math.floor(a / 65536)
  return ((low * b) + ((high * b) % 65536) * 65536) % UINT32
end
local cache_hash
cache_hash = function(argb, bits)
  return math.floor(mul32(argb, HASH_MULTIPLIER) / 2 ^ (32 - bits))
end
local decode_image_data
decode_image_data = function(reader, width, height, huffman, cache_bits)
  local groups = huffman.groups
  local meta = huffman.meta
  local total = width * height
  local pixels = { }
  local cache
  if cache_bits > 0 then
    cache = {
      bits = cache_bits,
      colors = { }
    }
  else
    cache = nil
  end
  local position = 0
  while position < total do
    local group = groups[1]
    if meta then
      local x = position % width
      local y = math.floor(position / width)
      local tile_x = math.floor(x / 2 ^ meta.bits)
      local tile_y = math.floor(y / 2 ^ meta.bits)
      group = groups[meta.image[tile_y * meta.xsize + tile_x + 1]]
    end
    local code = read_symbol(reader, group.green)
    if code < 256 then
      local green = code
      local red = read_symbol(reader, group.red)
      local blue = read_symbol(reader, group.blue)
      local alpha = read_symbol(reader, group.alpha)
      local argb = alpha * 16777216 + red * 65536 + green * 256 + blue
      position = position + 1
      pixels[position] = argb
      if cache then
        cache.colors[cache_hash(argb, cache.bits) + 1] = argb
      end
    elseif code < 280 then
      local length = prefix_decode(code - 256, reader)
      local distance_symbol = read_symbol(reader, group.dist)
      local distance = plane_code_to_distance(width, prefix_decode(distance_symbol, reader))
      if distance > position or position + length > total then
        fail("référence arrière hors de l'image")
      end
      for _ = 1, length do
        local value = pixels[position - distance + 1]
        position = position + 1
        pixels[position] = value
        if cache then
          cache.colors[cache_hash(value, cache.bits) + 1] = value
        end
      end
    else
      if not (cache) then
        fail("code de cache de couleurs inattendu")
      end
      local key = code - 280
      local value = cache.colors[key + 1] or 0
      position = position + 1
      pixels[position] = value
      cache.colors[cache_hash(value, cache.bits) + 1] = value
    end
  end
  return pixels
end
local ARGBA_BLACK = 0xff000000
local channel
channel = function(value, shift)
  return math.floor(value / 2 ^ shift) % 256
end
local add_pixels
add_pixels = function(a, b)
  local b0 = a % 256 + b % 256
  local a1 = math.floor(a / 256) % 256
  local b1 = math.floor(b / 256) % 256
  local a2 = math.floor(a / 65536) % 256
  local b2 = math.floor(b / 65536) % 256
  local a3 = math.floor(a / 16777216) % 256
  local b3 = math.floor(b / 16777216) % 256
  return (b0 % 256) + ((a1 + b1) % 256) * 256 + ((a2 + b2) % 256) * 65536 + ((a3 + b3) % 256) * 16777216
end
local average2
average2 = function(a, b)
  return (math.floor((a % 256 + b % 256) / 2)) + math.floor((math.floor(a / 256) % 256 + math.floor(b / 256) % 256) / 2) * 256 + math.floor((math.floor(a / 65536) % 256 + math.floor(b / 65536) % 256) / 2) * 65536 + math.floor((math.floor(a / 16777216) % 256 + math.floor(b / 16777216) % 256) / 2) * 16777216
end
local average3
average3 = function(a, b, c)
  return average2(average2(a, c), b)
end
local average4
average4 = function(a, b, c, d)
  return average2(average2(a, b), average2(c, d))
end
local clip255
clip255 = function(value)
  if value < 0 then
    return 0
  elseif value > 255 then
    return 255
  else
    return value
  end
end
local sub3
sub3 = function(a, b, c)
  return math.abs(b - c) - math.abs(a - c)
end
local select_predictor
select_predictor = function(a, b, c)
  local difference = sub3(channel(a, 24), channel(b, 24), channel(c, 24)) + sub3(channel(a, 16), channel(b, 16), channel(c, 16)) + sub3(channel(a, 8), channel(b, 8), channel(c, 8)) + sub3(channel(a, 0), channel(b, 0), channel(c, 0))
  if difference <= 0 then
    return a
  else
    return b
  end
end
local clamped_add_subtract_full
clamped_add_subtract_full = function(a, b, c)
  return clip255(channel(a, 24) + channel(b, 24) - channel(c, 24)) * 16777216 + clip255(channel(a, 16) + channel(b, 16) - channel(c, 16)) * 65536 + clip255(channel(a, 8) + channel(b, 8) - channel(c, 8)) * 256 + clip255(channel(a, 0) + channel(b, 0) - channel(c, 0))
end
local truncate_half
truncate_half = function(value)
  if value >= 0 then
    return math.floor(value / 2)
  else
    return math.ceil(value / 2)
  end
end
local clamped_add_subtract_half
clamped_add_subtract_half = function(a, b, c)
  local average = average2(a, b)
  return clip255(channel(average, 24) + truncate_half(channel(average, 24) - channel(c, 24))) * 16777216 + clip255(channel(average, 16) + truncate_half(channel(average, 16) - channel(c, 16))) * 65536 + clip255(channel(average, 8) + truncate_half(channel(average, 8) - channel(c, 8))) * 256 + clip255(channel(average, 0) + truncate_half(channel(average, 0) - channel(c, 0)))
end
local predict
predict = function(mode, left, top, top_left, top_right)
  local _exp_0 = mode
  if 0 == _exp_0 then
    return ARGBA_BLACK
  elseif 1 == _exp_0 then
    return left
  elseif 2 == _exp_0 then
    return top
  elseif 3 == _exp_0 then
    return top_right
  elseif 4 == _exp_0 then
    return top_left
  elseif 5 == _exp_0 then
    return average3(left, top, top_right)
  elseif 6 == _exp_0 then
    return average2(left, top_left)
  elseif 7 == _exp_0 then
    return average2(left, top)
  elseif 8 == _exp_0 then
    return average2(top_left, top)
  elseif 9 == _exp_0 then
    return average2(top, top_right)
  elseif 10 == _exp_0 then
    return average4(left, top_left, top, top_right)
  elseif 11 == _exp_0 then
    return select_predictor(top, left, top_left)
  elseif 12 == _exp_0 then
    return clamped_add_subtract_full(left, top, top_left)
  elseif 13 == _exp_0 then
    return clamped_add_subtract_half(left, top, top_left)
  else
    return ARGBA_BLACK
  end
end
local predictor_inverse
predictor_inverse = function(pixels, width, height, transform)
  local tile = 2 ^ transform.bits
  local tiles_per_row = math.ceil(width / tile)
  local out = { }
  out[1] = add_pixels(pixels[1], ARGBA_BLACK)
  for x = 2, width do
    out[x] = add_pixels(pixels[x], out[x - 1])
  end
  for y = 2, height do
    local base = (y - 1) * width
    local above = base - width
    out[base + 1] = add_pixels(pixels[base + 1], out[above + 1])
    local mode_row = math.floor((y - 1) / tile) * tiles_per_row
    for x = 2, width do
      local mode_pixel = transform.data[mode_row + math.floor((x - 1) / tile) + 1]
      local mode = channel(mode_pixel, 8)
      local left = out[base + x - 1]
      local top = out[above + x]
      local top_left = out[above + x - 1]
      local top_right
      if x < width then
        top_right = out[above + x + 1]
      else
        top_right = out[base + 1]
      end
      out[base + x] = add_pixels(pixels[base + x], predict(mode, left, top, top_left, top_right))
    end
  end
  return out
end
local signed_byte
signed_byte = function(value)
  if value >= 128 then
    return value - 256
  else
    return value
  end
end
local color_delta
color_delta = function(multiplier, color)
  return math.floor(signed_byte(multiplier) * signed_byte(color) / 32)
end
local color_inverse
color_inverse = function(pixels, width, height, transform)
  local tile = 2 ^ transform.bits
  local tiles_per_row = math.ceil(width / tile)
  local out = { }
  for y = 1, height do
    local base = (y - 1) * width
    local block_row = math.floor((y - 1) / tile) * tiles_per_row
    for x = 1, width do
      local code = transform.data[block_row + math.floor((x - 1) / tile) + 1]
      local argb = pixels[base + x]
      local green = channel(argb, 8)
      local red = channel(argb, 16)
      local blue = channel(argb, 0)
      local new_red = (red + color_delta(code % 256, green)) % 256
      local new_blue = (blue + color_delta(math.floor(code / 256) % 256, green) + color_delta(math.floor(code / 65536) % 256, new_red)) % 256
      out[base + x] = argb - red * 65536 - blue + new_red * 65536 + new_blue
    end
  end
  return out
end
local subtract_green_inverse
subtract_green_inverse = function(pixels)
  local out = { }
  for index = 1, #pixels do
    local argb = pixels[index]
    local green = channel(argb, 8)
    local red = (channel(argb, 16) + green) % 256
    local blue = (channel(argb, 0) + green) % 256
    out[index] = argb - channel(argb, 16) * 65536 - channel(argb, 0) + red * 65536 + blue
  end
  return out
end
local expand_color_map
expand_color_map = function(palette, num_colors, bits)
  local final = 2 ^ (math.floor(8 / 2 ^ bits))
  local out = { }
  local previous = {
    0,
    0,
    0,
    0
  }
  for index = 1, num_colors do
    local argb = palette[index]
    local blue = (channel(argb, 0) + previous[1]) % 256
    local green = (channel(argb, 8) + previous[2]) % 256
    local red = (channel(argb, 16) + previous[3]) % 256
    local alpha = (channel(argb, 24) + previous[4]) % 256
    previous = {
      blue,
      green,
      red,
      alpha
    }
    out[index] = alpha * 16777216 + red * 65536 + green * 256 + blue
  end
  for index = num_colors + 1, final do
    out[index] = 0
  end
  return out
end
local color_index_inverse
color_index_inverse = function(pixels, width, height, transform)
  local full_width = transform.xsize
  local packed_width = math.ceil(full_width / 2 ^ transform.bits)
  local bits = transform.bits
  local pixels_per_packed = 2 ^ bits
  local index_range = 2 ^ (math.floor(8 / 2 ^ bits))
  local color_map = transform.data
  local out = { }
  for y = 1, height do
    local source = (y - 1) * packed_width
    local target = (y - 1) * full_width
    for x = 1, full_width do
      local packed = pixels[source + math.floor((x - 1) / pixels_per_packed) + 1]
      local green = math.floor(packed / 256) % 256
      local shift = ((x - 1) % pixels_per_packed) * (math.floor(8 / 2 ^ bits))
      local index = math.floor(green / 2 ^ shift) % index_range
      out[target + x] = color_map[index + 1] or 0
    end
  end
  return out
end
local apply_inverse_transforms
apply_inverse_transforms = function(pixels, width, height, transforms)
  for index = #transforms, 1, -1 do
    local transform = transforms[index]
    local _exp_0 = transform.type
    if 0 == _exp_0 then
      pixels = predictor_inverse(pixels, width, height, transform)
    elseif 1 == _exp_0 then
      pixels = color_inverse(pixels, width, height, transform)
    elseif 2 == _exp_0 then
      pixels = subtract_green_inverse(pixels)
    elseif 3 == _exp_0 then
      pixels = color_index_inverse(pixels, width, height, transform)
    end
    width = transform.xsize
  end
  return pixels
end
local decode_image_stream = nil
local read_huffman_codes = nil
decode_image_stream = function(reader, xsize, ysize, is_level0)
  local transforms
  if is_level0 then
    transforms = { }
  end
  local width = xsize
  if is_level0 then
    local seen = { }
    while reader:read(1) == 1 do
      local type = reader:read(2)
      if seen[type] then
        fail("transformation VP8L dupliquée")
      end
      seen[type] = true
      local transform = {
        type = type,
        xsize = width,
        ysize = ysize
      }
      local _exp_0 = type
      if 0 == _exp_0 or 1 == _exp_0 then
        transform.bits = 2 + reader:read(3)
        local tile_width = math.ceil(width / 2 ^ transform.bits)
        local tile_height = math.ceil(ysize / 2 ^ transform.bits)
        transform.data = decode_image_stream(reader, tile_width, tile_height, false)
      elseif 3 == _exp_0 then
        local num_colors = reader:read(8) + 1
        local bits
        if num_colors > 16 then
          bits = 0
        elseif num_colors > 4 then
          bits = 1
        elseif num_colors > 2 then
          bits = 2
        else
          bits = 3
        end
        transform.bits = bits
        width = math.ceil(width / 2 ^ bits)
        local palette = decode_image_stream(reader, num_colors, 1, false)
        transform.data = expand_color_map(palette, num_colors, bits)
      end
      transforms[#transforms + 1] = transform
    end
  end
  local cache_bits = 0
  if reader:read(1) == 1 then
    cache_bits = reader:read(4)
    if cache_bits < 1 or cache_bits > 11 then
      fail("taille de cache de couleurs invalide")
    end
  end
  local huffman = read_huffman_codes(reader, width, ysize, cache_bits, is_level0)
  local pixels = decode_image_data(reader, width, ysize, huffman, cache_bits)
  if is_level0 then
    pixels = apply_inverse_transforms(pixels, width, ysize, transforms)
  end
  return pixels
end
read_huffman_codes = function(reader, width, height, cache_bits, allow_meta)
  local meta = nil
  local groups = { }
  if allow_meta and reader:read(1) == 1 then
    local precision = 2 + reader:read(3)
    local image_width = math.ceil(width / 2 ^ precision)
    local image_height = math.ceil(height / 2 ^ precision)
    local image = decode_image_stream(reader, image_width, image_height, false)
    local mapping = { }
    local group_count = 0
    local max_group = 0
    for index = 1, #image do
      local group = math.floor(image[index] / 256) % 65536
      image[index] = group
      if group > max_group then
        max_group = group
      end
      if mapping[group] == nil then
        mapping[group] = group_count
        group_count = group_count + 1
      end
    end
    groups = { }
    for group = 0, max_group do
      local tree = read_huffman_group(reader, cache_bits)
      local mapped = mapping[group]
      if mapped ~= nil then
        groups[mapped + 1] = tree
      end
    end
    if group_count == 1 then
      meta = nil
    else
      for index = 1, #image do
        image[index] = mapping[image[index]] + 1
      end
      meta = {
        image = image,
        bits = precision,
        xsize = image_width
      }
    end
  else
    groups = {
      read_huffman_group(reader, cache_bits)
    }
  end
  return {
    groups = groups,
    meta = meta
  }
end
local decode_vp8l
decode_vp8l = function(chunk)
  local reader = BitReader(chunk)
  if reader:read(8) ~= 0x2f then
    fail("signature VP8L invalide")
  end
  local width = reader:read(14) + 1
  local height = reader:read(14) + 1
  reader:read(1)
  if reader:read(3) ~= 0 then
    fail("version VP8L non prise en charge")
  end
  local pixels = decode_image_stream(reader, width, height, true)
  for index = 1, #pixels do
    local argb = pixels[index]
    pixels[index] = (math.floor(argb / 65536) % 256) * 16777216 + (math.floor(argb / 256) % 256) * 65536 + (argb % 256) * 256 + math.floor(argb / 16777216)
  end
  return {
    width = width,
    height = height,
    pixels = pixels
  }
end
M.decode = function(data)
  if type(data) ~= "string" or #data == 0 then
    return nil, "gabc_webp: données vides"
  end
  if is_avif(data) then
    return nil, "gabc_webp: AVIF non pris en charge ; convertissez l'image en PNG ou en WebP sans perte"
  end
  local lossless, err = find_lossless(data)
  if not (lossless) then
    return nil, "gabc_webp: " .. err
  end
  local ok, result = pcall(decode_vp8l, lossless)
  if ok then
    return result
  else
    return nil, tostring(result)
  end
end
local luminance
luminance = function(red, green, blue)
  return math.floor((red * 299 + green * 587 + blue * 114) / 1000 + 0.5)
end
M.mask = function(data, threshold)
  local image, err = M.decode(data)
  if not (image) then
    return nil, err
  end
  local width, height, pixels
  width, height, pixels = image.width, image.height, image.pixels
  local has_alpha = false
  for index = 1, #pixels do
    if pixels[index] % 256 ~= 255 then
      has_alpha = true
      break
    end
  end
  local rows = { }
  for y = 1, height do
    local row = { }
    local base = (y - 1) * width
    for x = 1, width do
      local pixel = pixels[base + x]
      if has_alpha then
        row[x] = pixel % 256
      else
        row[x] = 255 - luminance(channel(pixel, 24), channel(pixel, 16), channel(pixel, 8))
      end
    end
    rows[y] = row
  end
  return require("gabc_dropcap").mask_from_coverage(rows, width, height, threshold)
end
return M
