package.path = "./?.lua;./?/init.lua;" .. package.path
local Wrap = require("gabc_dropcap")
local eq
eq = function(got, expected, label)
  return assert(got == expected, tostring(label) .. ": " .. tostring(got) .. " au lieu de " .. tostring(expected))
end
local eq_list
eq_list = function(got, expected, label)
  eq(#got, #expected, label .. " (taille)")
  for i = 1, #expected do
    eq(got[i], expected[i], tostring(label) .. " bande " .. tostring(i))
  end
end
local rectangle = {
  width = 10,
  height = 10,
  rows = { }
}
for y = 1, 10 do
  rectangle.rows[y] = "##########"
end
eq_list(Wrap.wrap_offsets(rectangle, 5, 0), {
  10,
  10
}, "rectangle sans marge")
eq_list(Wrap.wrap_offsets(rectangle, 5, 3), {
  13,
  13
}, "rectangle avec marge")
eq_list(Wrap.wrap_offsets(rectangle, 4, 1), {
  11,
  11,
  11
}, "rectangle bandes de 4")
local triangle = {
  width = 10,
  height = 10,
  rows = { }
}
for y = 1, 10 do
  triangle.rows[y] = ("##########"):sub(1, y)
end
eq_list(Wrap.wrap_offsets(triangle, 5, 0), {
  5,
  10
}, "triangle")
eq_list(Wrap.wrap_offsets(triangle, 5, 2), {
  7,
  12
}, "triangle avec marge")
eq_list(Wrap.wrap_offsets(triangle, 2, 0), {
  2,
  4,
  6,
  8,
  10
}, "triangle bandes de 2")
local circle = {
  width = 10,
  height = 10,
  rows = { }
}
for y = 1, 10 do
  local row = { }
  for x = 1, 10 do
    if (x - 5.5) ^ 2 + (y - 5.5) ^ 2 <= 25 then
      row[x] = "#"
    else
      row[x] = "."
    end
  end
  circle.rows[y] = row
end
eq_list(Wrap.wrap_offsets(circle, 2, 0), {
  9,
  10,
  10,
  10,
  9
}, "cercle")
eq_list(Wrap.wrap_offsets(circle, 5, 1), {
  11,
  11
}, "cercle bandes de 5")
local sparse = {
  width = 4,
  height = 8,
  rows = {
    "####",
    "",
    "",
    "",
    "",
    "",
    "",
    ""
  }
}
eq_list(Wrap.wrap_offsets(sparse, 2, 0), {
  4,
  0,
  0,
  0
}, "bandes vides")
local short = {
  width = 6,
  height = 2,
  rows = {
    "##",
    "####"
  }
}
eq_list(Wrap.wrap_offsets(short, 1, 0), {
  2,
  4
}, "lignes courtes")
eq_list(Wrap.mask_from_coverage({
  {
    0,
    127,
    128,
    255
  }
}, 4, 1, 128).rows[1], {
  false,
  false,
  true,
  true
}, "seuil 128")
eq_list(Wrap.mask_from_coverage({
  {
    255,
    200,
    40
  }
}, 3, 1, 128).rows[1], {
  true,
  true,
  false
}, "seuil sur luminance")
return print("dropcap_wrap_spec: ok")
