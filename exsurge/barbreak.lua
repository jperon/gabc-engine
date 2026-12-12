local weights = {
  ["bar@virgula"] = 1,
  ["bar@minimis"] = 1,
  ["bar@minima"] = 1.5,
  ["bar@minor"] = 2,
  ["bar@maior"] = 3,
  ["bar@finalis"] = 4,
  ["bar@dominican"] = 2
}
local weight
weight = function(divider)
  return weights[divider.spaceName] or 1
end
return {
  weights = weights,
  weight = weight
}
