-- Two cases for the no-`class` object model: inheritance and explicit super.

oop = require "exsurge.oop"

-- 1. A base class: new() calls init(), instances share methods but not state.
Base = oop.extend nil, {
    defaults: 42,
    init: (self, value) -> self.value = value,
    label: (self) -> "base:#{self.value}",
}

a = Base.new 1
b = Base.new 2
assert a.value == 1 and b.value == 2, "init was not called with the arguments"
assert a.label(a) == "base:1", "base method is missing"
assert a.label == b.label, "methods should be shared by instances"

-- 2. A derived class overrides init/label and reaches its base explicitly.
Child = oop.extend Base, {
    init: (self, value) -> Base.init self, value * 2,
    label: (self) -> "child(#{Base.label self})",
}

c = Child.new 3
assert c.value == 6, "the derived init did not call the base init"
assert c.label(c) == "child(base:6)", "explicit base call failed"
assert c.defaults == 42, "class-level inheritance failed"

print "oop_spec: ok (2 cases)"
