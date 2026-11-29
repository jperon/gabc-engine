local oop = require("exsurge.oop")
local Base = oop.extend(nil, {
  defaults = 42,
  init = function(self, value)
    self.value = value
  end,
  label = function(self)
    return "base:" .. tostring(self.value)
  end
})
local a = Base.new(1)
local b = Base.new(2)
assert(a.value == 1 and b.value == 2, "init was not called with the arguments")
assert(a.label(a) == "base:1", "base method is missing")
assert(a.label == b.label, "methods should be shared by instances")
local Child = oop.extend(Base, {
  init = function(self, value)
    return Base.init(self, value * 2)
  end,
  label = function(self)
    return "child(" .. tostring(Base.label(self)) .. ")"
  end
})
local c = Child.new(3)
assert(c.value == 6, "the derived init did not call the base init")
assert(c.label(c) == "child(base:6)", "explicit base call failed")
assert(c.defaults == 42, "class-level inheritance failed")
return print("oop_spec: ok (2 cases)")
