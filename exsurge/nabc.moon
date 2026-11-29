-- Hook for Exsurge.Nabc.ts, which is not ported (see docs/agents/port.md).
-- Everything that needs NABC raises this, with the NABC entry points kept so
-- the rest of the port calls them as the TS does.

notPorted = -> error "NABC non porté"

parseNabc = notPorted
layoutNabc = notPorted
glyphNameOfNabc = notPorted
nabcFont = notPorted

return { :parseNabc, :layoutNabc, :glyphNameOfNabc, :nabcFont, :notPorted }
