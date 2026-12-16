-- Port of Exsurge.Core.ts (40a2f01), line comments give the TS line of each
-- member.

oop = require "exsurge.oop"
js = require "exsurge.js"

-- Exsurge.Core.ts:29
Units = {
  DeviceIndepenedent: 0
  Centimeters: 1
  Millimeters: 2
  Inches: 3
  DIU_PER_INCH: 96
  DIU_PER_CENTIMETER: 96 / 2.54
}

-- Exsurge.Core.ts:40
Units.ToDeviceIndependent = (n, inputUnits) ->
  switch inputUnits
    when Units.Centimeters then n * Units.DIU_PER_CENTIMETER
    when Units.Millimeters then n * Units.DIU_PER_CENTIMETER / 10
    when Units.Inches then n * Units.DIU_PER_INCH
    else n

-- Exsurge.Core.ts:53
Units.FromDeviceIndependent = (n, outputUnits) ->
  switch outputUnits
    when Units.Centimeters then n / Units.DIU_PER_CENTIMETER
    when Units.Millimeters then n / Units.DIU_PER_CENTIMETER * 10
    when Units.Inches then n / Units.DIU_PER_INCH
    else n

-- Exsurge.Core.ts:67
Units.StringToUnitsType = (s) ->
  switch js.lower(s)
    when "in", "inches" then Units.Inches
    when "cm", "centimeters" then Units.Centimeters
    when "mm", "millimeters" then Units.Millimeters
    when "di", "device-independent" then Units.DeviceIndepenedent
    else Units.DeviceIndepenedent

-- Exsurge.Core.ts:90
Units.UnitsTypeToString = (units) ->
  switch units
    when Units.Inches then "in"
    when Units.Centimeters then "cm"
    when Units.Millimeters then "mm"
    when Units.DeviceIndepenedent then "device-independent"
    else "device-independent"

-- Exsurge.Core.ts:101
DeviceIndependent = (n) -> n

-- Exsurge.Core.ts:105
Centimeters = (n) -> Units.ToDeviceIndependent n, Units.Centimeters

-- Exsurge.Core.ts:109
Millimeters = (n) -> Units.ToDeviceIndependent n, Units.Millimeters

-- Exsurge.Core.ts:113
Inches = (n) -> Units.ToDeviceIndependent n, Units.Inches

-- Exsurge.Core.ts:117
ToCentimeters = (n) -> Units.FromDeviceIndependent n, Units.Centimeters

-- Exsurge.Core.ts:121
ToMillimeters = (n) -> Units.FromDeviceIndependent n, Units.Millimeters

-- Exsurge.Core.ts:125
ToInches = (n) -> Units.FromDeviceIndependent n, Units.Inches

-- Exsurge.Core.ts:133
Point = oop.extend nil, {
  init: (self, x, y) ->
    self.x = if x != nil then x else 0
    self.y = if y != nil then y else 0

  -- Exsurge.Core.ts:142
  clone: (self) -> getmetatable(self).new self.x, self.y

  -- Exsurge.Core.ts:146
  equals: (self, point) -> self.x == point.x and self.y == point.y
}

-- Exsurge.Core.ts:154
Rect = oop.extend nil, {
  x: nil, y: nil, width: nil, height: nil

  init: (self, x, y, width, height) ->
    self.x = if x != nil then x else math.huge
    self.y = if y != nil then y else math.huge
    self.width = if width != nil then width else -math.huge
    self.height = if height != nil then height else -math.huge

  -- Exsurge.Core.ts:167
  clone: (self) -> getmetatable(self).new self.x, self.y, self.width, self.height

  -- Exsurge.Core.ts:171
  isEmpty: (self) ->
    self.x == math.huge and self.y == math.huge and
      self.width == -math.huge and self.height == -math.huge

  -- Exsurge.Core.ts:179
  right: (self) -> self.x + self.width

  -- Exsurge.Core.ts:183
  bottom: (self) -> self.y + self.height

  -- Exsurge.Core.ts:187
  equals: (self, rect) ->
    self.x == rect.x and self.y == rect.y and
      self.width == rect.width and self.height == rect.height

  -- Exsurge.Core.ts:193 (other can be a Point or a Rect)
  contains: (self, other) ->
    if js.isa other, Point
      other.x >= self.x and other.x <= self.x + self.width and
        other.y >= self.y and other.y <= self.y + self.height
    else
      self.x <= other.x and self.x + self.width >= other.x + other.width and
        self.y <= other.y and self.y + self.height >= other.y + other.height

  -- Exsurge.Core.ts:207
  union: (self, rect) ->
    self\unionWith rect.x, rect.y, rect.width, rect.height

  -- Exsurge.Core.ts:212
  unionWith: (self, x, y, width, height) ->
    right = math.max self.x + self.width, x + width
    bottom = math.max self.y + self.height, y + height
    self.x = math.min self.x, x
    self.y = math.min self.y, y
    self.width = right - self.x
    self.height = bottom - self.y
}

-- Exsurge.Core.ts:230
Margins = oop.extend nil, {
  init: (self, left, top, right, bottom) ->
    self.left = if left != nil then left else 0
    self.top = if top != nil then top else 0
    self.right = if right != nil then right else 0
    self.bottom = if bottom != nil then bottom else 0

  -- Exsurge.Core.ts:243
  clone: (self) -> getmetatable(self).new self.left, self.top, self.right, self.bottom

  -- Exsurge.Core.ts:247
  equals: (self, margins) ->
    self.left == margins.left and self.top == margins.top and
      self.right == margins.right and self.bottom == margins.bottom
}

-- Exsurge.Core.ts:260
Size = oop.extend nil, {
  init: (self, width, height) ->
    self.width = if width != nil then width else 0
    self.height = if height != nil then height else 0

  -- Exsurge.Core.ts:269
  clone: (self) -> getmetatable(self).new self.width, self.height

  -- Exsurge.Core.ts:273
  equals: (self, size) -> self.width == size.width and self.height == size.height
}

-- Exsurge.Core.ts:282
Step = {
  Do: 0, Du: 1, Re: 2, Me: 3, Mi: 4, Fa: 5, Fu: 6
  So: 7, La: 9, Te: 10, Ti: 11
}

-- Exsurge.Core.ts:306 (indexed by step, 1-based here)
__StepToStaffPosition = { 0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 6, 6 }
-- Exsurge.Core.ts:307
__StaffOffsetToStep = { Step.Do, Step.Re, Step.Mi, Step.Fa, Step.So, Step.La, Step.Ti }

-- Exsurge.Core.ts:310
Pitch = oop.extend nil, {
  init: (self, step, octave) ->
    if octave == nil
      octave = math.floor step / 12
      step = js.jsmod step, 12
    self.step = step
    self.octave = octave

  -- Exsurge.Core.ts:328
  toInt: (self) -> self.octave * 12 + self.step

  -- Exsurge.Core.ts:332
  transpose: (self, step) -> getmetatable(self).new self\toInt! + step

  -- Exsurge.Core.ts:336
  isHigherThan: (self, pitch) -> self\toInt! > pitch\toInt!

  -- Exsurge.Core.ts:340
  isLowerThan: (self, pitch) -> self\toInt! < pitch\toInt!

  -- Exsurge.Core.ts:344
  equals: (self, pitch) -> self\toInt! == pitch\toInt!
}

-- Exsurge.Core.ts:348
-- La suite des degrés est périodique : 12 demi-tons valent une octave, soit
-- 7 postes sur la portée. Un bémol sur Do donne step -1 (Do♭ = Si de
-- l'octave précédente) : sans cette extension, la table rendrait nil.
Pitch.stepToStaffOffset = (step) ->
  octave = math.floor step / 12
  __StepToStaffPosition[(step % 12) + 1] + octave * 7

-- Exsurge.Core.ts:352
Pitch.staffOffsetToStep = (offset) ->
  n = #__StaffOffsetToStep
  while offset < 0
    offset = n + offset
  __StaffOffsetToStep[js.jsmod(offset, n) + 1]

-- Exsurge.Core.ts:360
generateRandomGuid = ->
  s4 = ->
    floor = math.floor (1 + math.random!) * 0x10000
    s = string.format "%x", floor
    s\sub 2
  s4! .. s4!

-- Exsurge.Core.ts:369
-- Objects keep their insertion order where the original relied on
-- Object.entries: `properties` is an array of {key, value} pairs or a map.
getCssForProperties = (properties) ->
  out = {}
  entries = properties
  if properties.entries
    entries = properties.entries
  for entry in *entries
    key = entry[1]
    val = entry[2]
    if key and js.truthy(val) and key != "class" and key != "dy"
      out[#out + 1] = "#{key}: #{js.jsstring(val)};"
  table.concat out

return {
  :Units, :DeviceIndependent, :Centimeters, :Millimeters, :Inches
  :ToCentimeters, :ToMillimeters, :ToInches
  :Point, :Rect, :Margins, :Size, :Step, :Pitch
  :generateRandomGuid, :getCssForProperties
}
