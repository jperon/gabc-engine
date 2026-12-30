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
eq_list(Wrap.band_rightmosts(rectangle, 2), {
  10,
  10
}, "rectangle 2 bandes")
eq_list(Wrap.band_rightmosts(rectangle, 3), {
  10,
  10,
  10
}, "rectangle 3 bandes")
local triangle = {
  width = 10,
  height = 10,
  rows = { }
}
for y = 1, 10 do
  triangle.rows[y] = ("##########"):sub(1, y)
end
eq_list(Wrap.band_rightmosts(triangle, 2), {
  5,
  10
}, "triangle")
eq_list(Wrap.band_rightmosts(triangle, 5), {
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
eq_list(Wrap.band_rightmosts(circle, 5), {
  9,
  10,
  10,
  10,
  9
}, "cercle")
eq_list(Wrap.band_rightmosts(circle, 2), {
  10,
  10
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
eq_list(Wrap.band_rightmosts(sparse, 4), {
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
eq_list(Wrap.band_rightmosts(short, 2), {
  2,
  4
}, "lignes courtes")
local shifted = {
  width = 4,
  height = 10,
  rows = { }
}
for y = 1, 10 do
  if y == 1 then
    shifted.rows[y] = "####"
  else
    shifted.rows[y] = ""
  end
end
eq_list(Wrap.band_rightmosts(shifted, 2), {
  4,
  0
}, "sans décalage")
eq_list(Wrap.band_rightmosts(shifted, 2, 5), {
  0,
  4
}, "décalage de 5 pixels")
local border = {
  width = 4,
  height = 10,
  rows = { }
}
for y = 1, 10 do
  if y == 5 then
    border.rows[y] = "####"
  else
    border.rows[y] = ""
  end
end
eq_list(Wrap.band_rightmosts(border, 2), {
  4,
  0
}, "sans recouvrement")
eq_list(Wrap.band_rightmosts(border, 2, 0, 1), {
  4,
  4
}, "recouvrement d'un pixel")
local bottom = {
  width = 4,
  height = 10,
  rows = { }
}
for y = 1, 10 do
  if y == 10 then
    bottom.rows[y] = "####"
  else
    bottom.rows[y] = ""
  end
end
eq_list(Wrap.band_rightmosts(bottom, 2, 2), {
  0,
  4
}, "dernière bande jusqu'au bas")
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
local precomputed = {
  width = 10,
  height = 10,
  rows = { },
  rightmosts = {
    0,
    3,
    10,
    2,
    0,
    0,
    7,
    1,
    0,
    4
  }
}
for y = 1, 10 do
  precomputed.rows[y] = "##########"
end
eq_list(Wrap.band_rightmosts(precomputed, 2), {
  10,
  7
}, "rightmosts 2 bandes")
eq_list(Wrap.band_rightmosts(precomputed, 5), {
  3,
  10,
  0,
  7,
  4
}, "rightmosts 5 bandes")
eq_list(Wrap.band_rightmosts(precomputed, 10), {
  0,
  3,
  10,
  2,
  0,
  0,
  7,
  1,
  0,
  4
}, "rightmosts 10 bandes")
eq_list(Wrap.band_rightmosts(precomputed, 2, 2, 1), {
  10,
  10
}, "rightmosts décalage et recouvrement")
eq_list(Wrap.band_rightmosts({
  width = 10,
  height = 10,
  rows = precomputed.rows
}, 2), {
  10,
  10
}, "sans rightmosts")
return print("dropcap_wrap_spec: ok")
