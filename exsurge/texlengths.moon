-- Port of texLengths.ts (40a2f01): TeX lengths in exsurge's staff intervals.

js = require "exsurge.js"
R = require "exsurge.regex"

-- texLengths.ts:7
texLengthRegex = R.compile [[^\s*([+-]?(?:\d+(?:[.,]\d*)?|[.,]\d+))\s*(?:true\s*)?([a-z]{2})(?:\s*(?:plus|minus).*)?\s*$]], "i"

-- texLengths.ts:9
texUnits = {
  sp: 1
  pt: 65536
  bp: (65536 * 72.27) / 72
  pc: 65536 * 12
  in: 65536 * 72.27
  cm: (65536 * 72.27) / 2.54
  mm: (65536 * 72.27) / 25.4
  dd: (65536 * 1238) / 1157
  cc: (65536 * 12 * 1238) / 1157
  em: 65536 * 10
  ex: 65536 * 4.30554
}

-- texLengths.ts:25
gregorioStaffIntervalInSp = ((30000 + 1500) * 17) / 2

-- texLengths.ts:31
texLengthToStaffIntervals = (length) ->
  results = R.exec_at texLengthRegex, length, 0
  unit = results and js.lower results[2]
  return nil if not unit or texUnits[unit] == nil
  n = tonumber js.replace_literal results[1], ",", ".", false
  (n * texUnits[unit]) / gregorioStaffIntervalInSp

return { :texLengthToStaffIntervals, :texUnits, :gregorioStaffIntervalInSp }
