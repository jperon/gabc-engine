-- Minimal object model for the port: no `class` keyword anywhere.
-- A class is a table with __index pointing at itself; its metatable's __index
-- points at the base class. new() allocates an instance, calls init() on it
-- and returns it. There is no implicit `super`: a derived method calls the
-- base explicitly, e.g. Base.method(self, ...).

extend = (base, methods) ->
    cls = {}
    for k, v in pairs methods or {}
        cls[k] = v

    cls.__index = cls
    cls.new = (...) ->
        instance = setmetatable {}, cls
        instance\init ... if instance.init
        instance

    setmetatable cls, __index: base if base
    cls

return extend: extend
