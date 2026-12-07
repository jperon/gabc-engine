-- SHA1 pur Lua/LuaJIT (bit), sans FFI ni KOReader. Sert de repli hors
-- KOReader à `ffi/sha2.sha1` pour les clés de gabc_norm. Vérifié sur les
-- vecteurs FIPS 180-4 et sur les 497 clés de test/norm_vectors.tsv.

bit = require "bit"

rol = (x, n) ->
  bit.bor(bit.lshift(x, n), bit.rshift(x, 32 - n))

K = {
  0x5A827999, 0x6ED9EBA1, 0x8F1BBCDC, 0xCA62C1D6
}

sha1 = (message) ->
  msg = tostring message or ""
  len = #msg
  bitlen = len * 8
  pad = "\128" .. string.rep("\0", (56 - (len + 1) % 64) % 64) ..
    string.rep("\0", 4) .. string.char(
      math.floor(bitlen / 0x1000000) % 256,
      math.floor(bitlen / 0x10000) % 256,
      math.floor(bitlen / 0x100) % 256,
      bitlen % 256)
  padded = msg .. pad
  h = {0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0}
  w = {}
  pos = 1
  while pos <= #padded
    for i = 1, 16
      w[i] = padded\byte(pos + (i - 1) * 4) * 0x1000000 +
        padded\byte(pos + (i - 1) * 4 + 1) * 0x10000 +
        padded\byte(pos + (i - 1) * 4 + 2) * 0x100 +
        padded\byte(pos + (i - 1) * 4 + 3)
    for i = 17, 80
      w[i] = rol bit.bxor(w[i - 3], w[i - 8], w[i - 14], w[i - 16]), 1
    a, b, c, d, e = h[1], h[2], h[3], h[4], h[5]
    for i = 1, 80
      f = nil
      k = K[1]
      if i <= 20
        f = bit.bor(bit.band(b, c), bit.band(bit.bnot(b), d))
      elseif i <= 40
        f = bit.bxor b, c, d
        k = K[2]
      elseif i <= 60
        f = bit.bor bit.band(b, c), bit.band(b, d), bit.band(c, d)
        k = K[3]
      else
        f = bit.bxor b, c, d
        k = K[4]
      temp = bit.band(rol(a, 5) + f + e + k + w[i], 0xFFFFFFFF)
      e = d
      d = c
      c = rol b, 30
      b = a
      a = temp
    h[1] = bit.band(h[1] + a, 0xFFFFFFFF)
    h[2] = bit.band(h[2] + b, 0xFFFFFFFF)
    h[3] = bit.band(h[3] + c, 0xFFFFFFFF)
    h[4] = bit.band(h[4] + d, 0xFFFFFFFF)
    h[5] = bit.band(h[5] + e, 0xFFFFFFFF)
    pos += 64
  bit.tohex(h[1], 8) .. bit.tohex(h[2], 8) .. bit.tohex(h[3], 8) ..
    bit.tohex(h[4], 8) .. bit.tohex(h[5], 8)

sha1
