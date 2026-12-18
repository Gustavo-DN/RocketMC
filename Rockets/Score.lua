local C = {
  DRONE = "drone.log",
  ROCKET = "spacemc.log",
  LINK = "net.dock.json",
  LOG = "score.log",
  OUT = "score.txt",
  HIT_R = 5,
  LOG_KB = 60,
  OLD = "score.old.log",
  DRONE_OLD = "drone.old.log",
  AFTER_T = 1,
  DT = 0.2,
  LOG_DT = 0.1,
  KEEP = 6000,
  BOAT_KEEP = 400,
  RUNS_DIR = "runs",
  RUNS_KB = 200,
}

local args = { ... }
local LIVE = fs ~= nil and args[1] ~= "offline"
local DIR = ""
if not LIVE and args[1] == "offline" then DIR = args[2] and (args[2] .. "/") or "" end
local MONSIDE
for _, a in ipairs(args) do
  if tonumber(a) then C.HIT_R = tonumber(a)
  elseif a ~= "offline" and LIVE then MONSIDE = a end
end

local function num(s) return tonumber(s) end
local function sub3(a, b) return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z } end
local function dot3(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function len3(a) return math.sqrt(dot3(a, a)) end

local function newTail(name) return { name = DIR .. name, off = 0, reset = false } end
local function readNew(tl, fn)
  local f = io.open(tl.name, "r")
  if not f then return end
  local s
  local okS, size = pcall(f.seek, f, "end")
  if okS and type(size) == "number" then
    if size < tl.off then tl.off = 0 tl.reset = true end
    pcall(f.seek, f, "set", tl.off)
    s = f:read("*a") or ""
  else
    local all = f:read("*a") or ""
    if #all < tl.off then tl.off = 0 tl.reset = true end
    s = all:sub(tl.off + 1)
  end
  f:close()
  local last = s:match(".*()\n")
  if not last then return end
  tl.off = tl.off + last
  for line in s:sub(1, last):gmatch("([^\n]*)\n") do fn(line) end
end

local D = {}
local R, rIdx = {}, 1
local trials, curTrial, lastTrial = {}, nil, nil
local t0ms
local last = {}
local boatQ, boatSeq = {}, nil
local boat = { n = 0, sum2 = 0, lagN = 0, lagSum = 0 }
local logF, lastLogMs = nil, 0
local droneSeg, rocketStage = "-", "-"
local doneNote

local function droneAt(ms)
  local n = #D
  if n < 2 or ms < D[1].ms or ms > D[n].ms then return nil end
  local lo, hi = 1, n
  while hi - lo > 1 do
    local mid = math.floor((lo + hi) / 2)
    if D[mid].ms <= ms then lo = mid else hi = mid end
  end
  local a, b = D[lo], D[hi]
  local f = b.ms > a.ms and (ms - a.ms) / (b.ms - a.ms) or 0
  return {
    x = a.x + (b.x - a.x) * f, y = a.y + (b.y - a.y) * f, z = a.z + (b.z - a.z) * f,
    vx = a.vx + (b.vx - a.vx) * f, vy = a.vy + (b.vy - a.vy) * f, vz = a.vz + (b.vz - a.vz) * f,
  }
end

local logBytes = 0
local function logLine(s)
  if not logF then return end
  logF.writeLine(s)
  logF.flush()
  logBytes = logBytes + #s + 1
  if LIVE and logBytes > C.LOG_KB * 1024 then
    logF.close()
    if fs.exists(C.OLD) then fs.delete(C.OLD) end
    fs.move(C.LOG, C.OLD)
    logF = fs.open(C.LOG, "w") or { writeLine = function() end, write = function() end, flush = function() end, close = function() end }
    logBytes = 0
  end
end

local function resetRocket()
  if LIVE and next(trials) then
    local okD, st = pcall(os.date, "!%Y%m%d-%H%M%S")
    local stamp = okD and type(st) == "string" and st or string.format("%d", math.floor(os.epoch("utc") / 1000))
    if not fs.exists(C.RUNS_DIR) then fs.makeDir(C.RUNS_DIR) end
    if fs.exists(C.OUT) then pcall(fs.copy, C.OUT, fs.combine(C.RUNS_DIR, stamp .. "_score_run.txt")) end
  end
  R, rIdx, trials, curTrial, lastTrial, t0ms, last, doneNote = {}, 1, {}, nil, nil, nil, {}, nil
  logLine("EVENT rocket log restarted")
end

local function onDrone(line)
  local a = {}
  for w in line:gmatch("%S+") do a[#a + 1] = w end
  local ms = num(a[1])
  if not ms or #a < 8 then return end
  D[#D + 1] = { ms = ms, x = num(a[2]), y = num(a[3]), z = num(a[4]), vx = num(a[5]), vy = num(a[6]), vz = num(a[7]) }
  droneSeg = a[8]
  if #D > C.KEEP then
    local keep = {}
    for i = #D - C.KEEP / 2, #D do keep[#keep + 1] = D[i] end
    D = keep
  end
end

local function startTrial(n, T)
  curTrial = { n = n, start = T, min = math.huge, done = false }
  trials[n] = curTrial
end

local function onRocket(line)
  if line:sub(1, 6) == "EVENT " then
    local e = line:sub(7)
    local T = num(e:match("%(t ([%-%d%.]+)%)"))
    local ep = e:match("^CLOCK: t 0 = epoch (%d+) ms")
    if ep then
      t0ms = num(ep)
      startTrial(1, T or 0)
    end
    local n = num(e:match("^TRIAL (%d+): attack"))
    if n then startTrial(n, T or 0) end
    local rn, how = e:match("^TRIAL (%d+) RESULT: (%a+)")
    if not rn then rn, how = e:match("^TRIAL (%d+) RESULT corrected: (%a+)") end
    rn = num(rn)
    if rn and trials[rn] then
      local tr = trials[rn]
      tr.resultT = T
      tr.claimHit = how == "HIT"
      tr.claim = num(e:match("closest ([%d%.]+)")) or num(e:match("nose ([%d%.]+)"))
      if tr == curTrial then curTrial = nil lastTrial = tr end
    end
    if curTrial and e:match("^GUIDANCE: radar %(t") and not curTrial.radarT then curTrial.radarT = T end
    if curTrial and e:match("DOCK ON") and not curTrial.onT then
      curTrial.onT = T
      curTrial.onNose = num(e:match("nose ([%d%.]+)"))
    end
    if e:match("^TEST done") then doneNote = e end
    return
  end
  local a = {}
  for w in line:gmatch("%S+") do a[#a + 1] = w end
  local T = num(a[1])
  if not T or #a < 21 then return end
  local tr = curTrial
  if not tr and lastTrial and lastTrial.resultT and T <= lastTrial.resultT + C.AFTER_T then tr = lastTrial end
  R[#R + 1] = { T = T, stage = a[2], thr = num(a[3]), speed = num(a[13]), x = num(a[15]), y = num(a[16]), z = num(a[17]), rng = num(a[20]), trial = tr }
  rocketStage = a[2]
end

local function processRocket()
  if not t0ms then return end
  while rIdx <= #R do
    local r = R[rIdx]
    local ms = t0ms + r.T * 1000
    local d = droneAt(ms)
    if not d then
      if #D > 0 and ms < D[1].ms then rIdx = rIdx + 1 else break end
    else
      local rel = { x = r.x - d.x, y = r.y - d.y, z = r.z - d.z }
      local dist = len3(rel)
      local closing
      if last.rel and ms > last.ms then
        closing = (last.dist - dist) / ((ms - last.ms) / 1000)
        local tr = r.trial
        if tr and tr == last.trial and r.stage == "CHASE" then
          local dr = sub3(rel, last.rel)
          local dd = dot3(dr, dr)
          local s = dd > 0 and math.max(0, math.min(1, -dot3(last.rel, dr) / dd)) or 0
          local m = len3({ x = last.rel.x + dr.x * s, y = last.rel.y + dr.y * s, z = last.rel.z + dr.z * s })
          if m < tr.min then
            tr.min, tr.minT = m, last.T + (r.T - last.T) * s
            tr.speed = r.speed
            tr.closing = len3(dr) / ((ms - last.ms) / 1000)
            tr.ry = r.y - d.y
          end
          if tr.radarT and not tr.radarD and r.T >= tr.radarT then tr.radarD = dist end
        end
      end
      last = { rel = rel, dist = dist, ms = ms, T = r.T, trial = r.trial, closing = closing, rng = r.rng, stage = r.stage, speed = r.speed }
      if ms - lastLogMs >= C.LOG_DT * 1000 then
        lastLogMs = ms
        logLine(string.format("%d %s %s %.1f %.0f %.0f %.1f %.2f %.1f", ms, r.trial and r.trial.n or "-", r.stage, dist, closing or 0, r.rng or -1, boat.err or -1, boat.lag or 0, boat.across or -1))
      end
      rIdx = rIdx + 1
    end
  end
  if rIdx > 2000 then
    local keep = {}
    for i = rIdx, #R do keep[#keep + 1] = R[i] end
    R, rIdx = keep, 1
  end
  for _, tr in pairs(trials) do
    if tr.resultT and not tr.done and last.T and last.T >= tr.resultT + C.AFTER_T then
      tr.done = true
      tr.hit = tr.min <= C.HIT_R
      logLine(string.format("TRIAL %d: true closest %.1f (centres) at t %.1f, %s, speed %.0f, relative %.0f m/s, dy %+.1f, rocket said %s %.1f, own radar from %s blocks", tr.n, tr.min, tr.minT or -1,
        tr.hit and "HIT" or "MISS", tr.speed or 0, tr.closing or 0, tr.ry or 0, tr.claimHit and "HIT" or "miss", tr.claim or -1, tr.radarD and string.format("%.0f", tr.radarD) or "never"))
    end
  end
end

local function processBoat()
  if not LIVE then return end
  if fs.exists(C.LINK) then
    local f = fs.open(C.LINK, "r")
    local s = f and f.readAll()
    if f then f.close() end
    local ok, m = pcall(textutils.unserialiseJSON, s or "")
    if ok and type(m) == "table" and m.seq ~= boatSeq and m.p and m.t then
      boatSeq = m.seq
      boatQ[#boatQ + 1] = { t = m.t, p = m.p }
      if #boatQ > C.BOAT_KEEP then table.remove(boatQ, 1) end
    end
  else
    boat.err = nil
  end
  while #boatQ > 0 do
    local b = boatQ[1]
    local d = droneAt(b.t)
    if not d then
      if #D > 0 and b.t < D[1].ms then table.remove(boatQ, 1) else break end
    else
      table.remove(boatQ, 1)
      local e = { x = b.p.x - d.x, y = b.p.y - d.y, z = b.p.z - d.z }
      local v = { x = d.vx, y = d.vy, z = d.vz }
      local sp = len3(v)
      local along = sp > 1 and dot3(e, v) / sp or 0
      boat.err = len3(e)
      boat.across = math.sqrt(math.max(0, boat.err ^ 2 - along ^ 2))
      boat.lag = sp > 5 and -along / sp or 0
      boat.n, boat.sum2 = boat.n + 1, boat.sum2 + boat.err ^ 2
      if sp > 5 then boat.lagN, boat.lagSum = boat.lagN + 1, boat.lagSum + boat.lag end
    end
  end
end

local function sortedTrials()
  local out = {}
  for _, tr in pairs(trials) do out[#out + 1] = tr end
  table.sort(out, function(a, b) return a.n < b.n end)
  return out
end

local function summary()
  local L = {}
  local hits, done, misses = 0, 0, {}
  for _, tr in ipairs(sortedTrials()) do
    if tr.done then
      done = done + 1
      if tr.hit then hits = hits + 1 end
      misses[#misses + 1] = tr.min
    end
  end
  table.sort(misses)
  local med = #misses > 0 and misses[math.floor((#misses + 1) / 2)] or nil
  local first = trials[1] and trials[1].done and (trials[1].hit and "HIT" or "MISS") or "-"
  L[#L + 1] = string.format("HITS %d/%d%s  FIRST PASS %s  MEDIAN %s", hits, done, done > 0 and string.format(" (%d%%)", math.floor(100 * hits / done + 0.5)) or "", first, med and string.format("%.1f", med) or "-")
  if boat.n > 0 then
    L[#L + 1] = string.format("BOAT rms %.1f, mean lag %.2f s (%d samples)", math.sqrt(boat.sum2 / boat.n), boat.lagN > 0 and boat.lagSum / boat.lagN or 0, boat.n)
  end
  return L
end

local function tableLines()
  local L = { " #  TRUE  SAID  SPEED  REL V  RADAR@  RESULT" }
  for _, tr in ipairs(sortedTrials()) do
    local res = tr.done and (tr.hit and "HIT" or "MISS") or (tr.min < math.huge and "..." or "")
    L[#L + 1] = string.format("%2d %5s %5s %6s %6s %7s  %s", tr.n,
      tr.min < math.huge and string.format("%.1f", tr.min) or "-",
      tr.claim and string.format("%.1f", tr.claim) or "-",
      tr.speed and string.format("%.0f", tr.speed) or "-",
      tr.closing and string.format("%.0f", tr.closing) or "-",
      tr.radarD and string.format("%.0f", tr.radarD) or (tr.done and "never" or "-"), res)
  end
  return L
end

local function writeOut()
  local f = io.open(DIR .. C.OUT, "w")
  if not f then return end
  f:write(string.format("SCORE (hit = true centre distance <= %.1f)\n", C.HIT_R))
  for _, l in ipairs(tableLines()) do f:write(l .. "\n") end
  for _, l in ipairs(summary()) do f:write(l .. "\n") end
  if doneNote then f:write(doneNote .. "\n") end
  f:close()
end

if not LIVE then
  readNew(newTail(C.DRONE_OLD), onDrone)
  readNew(newTail(C.DRONE), onDrone)
  readNew(newTail(C.ROCKET), onRocket)
  processRocket()
  for _, tr in pairs(trials) do
    if not tr.done and tr.min < math.huge then tr.done, tr.hit = true, tr.min <= C.HIT_R end
  end
  print(string.format("drone rows %d, rocket rows %d, clock %s", #D, #R, tostring(t0ms)))
  for _, l in ipairs(tableLines()) do print(l) end
  for _, l in ipairs(summary()) do print(l) end
  writeOut()
  return
end

local out = term
if MONSIDE and peripheral.getType(MONSIDE) == "monitor" then
  out = peripheral.wrap(MONSIDE)
  pcall(out.setTextScale, 0.5)
end
do
  local any = false
  for _, n in ipairs({ C.LOG, C.OUT }) do if fs.exists(n) then any = true end end
  if any then
    local okD, st = pcall(os.date, "!%Y%m%d-%H%M%S")
    local stamp = okD and type(st) == "string" and st or string.format("%d", math.floor(os.epoch("utc") / 1000))
    if not fs.exists(C.RUNS_DIR) then fs.makeDir(C.RUNS_DIR) end
    for _, n in ipairs({ C.LOG, C.OUT }) do
      if fs.exists(n) then pcall(fs.move, n, fs.combine(C.RUNS_DIR, stamp .. "_" .. n)) end
    end
    local files = fs.list(C.RUNS_DIR)
    table.sort(files, function(a, b) return a > b end)
    local total = 0
    for _, f in ipairs(files) do
      local p = fs.combine(C.RUNS_DIR, f)
      total = total + fs.getSize(p)
      if total > C.RUNS_KB * 1024 then fs.delete(p) end
    end
  end
end
logF = fs.open(C.LOG, "w") or { writeLine = function() end, write = function() end, flush = function() end, close = function() end }
logLine(string.format("EVENT SCORE start, hit radius %.1f", C.HIT_R))
local tD, tR = newTail(C.DRONE), newTail(C.ROCKET)
local col = out.isColour and out.isColour()
local function put(y, s, c)
  out.setCursorPos(1, y)
  if col then out.setTextColour(c or colours.white) end
  out.write(s)
end

local running = true
local function loop()
  local lastDone = 0
  while running do
    readNew(tD, onDrone)
    if tD.reset then tD.reset = false end
    readNew(tR, onRocket)
    if tR.reset then tR.reset = false resetRocket() tR.off = 0 readNew(tR, onRocket) end
    processRocket()
    processBoat()
    local nd = 0
    for _, tr in pairs(trials) do if tr.done then nd = nd + 1 end end
    if nd ~= lastDone then lastDone = nd writeOut() end
    local W, H = out.getSize()
    if col then out.setBackgroundColour(colours.black) end
    out.clear()
    put(1, string.format("SCORE  trial %s  rocket %s  drone %s", curTrial and curTrial.n or "-", rocketStage, droneSeg), colours.yellow)
    local gap = #D > 0 and (os.epoch("utc") - D[#D].ms) / 1000 or nil
    if not gap then put(2, "No drone.log yet (start Drone)", colours.orange)
    elseif gap > 3 then put(2, string.format("drone.log is %.0f s old", gap), colours.orange)
    elseif not t0ms then put(2, "Waiting for the rocket's CHASE (CLOCK line)", colours.lightGrey)
    elseif last.dist then
      local tgo = last.closing and last.closing > 5 and string.format("%.1f s", last.dist / last.closing) or "-"
      put(2, string.format("TRUE DIST %7.1f  closing %4.0f m/s  %s", last.dist, last.closing or 0, tgo), last.dist < 50 and colours.lime or colours.white)
      put(3, string.format("ROCKET SEES %s (nose tip to its estimate)", last.rng and last.rng >= 0 and string.format("%.0f", last.rng) or "-"), colours.lightGrey)
    end
    if boat.err then
      put(4, string.format("BOAT ERR %5.1f  late %+.2f s  across %.1f", boat.err, boat.lag or 0, boat.across or 0), boat.err < 5 and colours.lime or boat.err < 15 and colours.yellow or colours.red)
    else
      put(4, "BOAT link: none (BoatRadar not locked?)", colours.grey)
    end
    local y = 6
    local tl = tableLines()
    local first = math.max(2, #tl - (H - 9) + 1)
    put(y, tl[1], colours.lightBlue)
    y = y + 1
    for i = first, #tl do
      local res = tl[i]:match("(%S+)$")
      put(y, tl[i], res == "HIT" and colours.lime or res == "MISS" and colours.red or colours.white)
      y = y + 1
    end
    local sm = summary()
    for i, l in ipairs(sm) do put(H - #sm - 1 + i, l, colours.yellow) end
    put(H, string.format("Q quit  hit <= %.1f  score.txt/score.log", C.HIT_R), colours.grey)
    sleep(C.DT)
  end
end
local function keysLoop()
  while running do
    local _, k = os.pullEvent("key")
    if k == keys.q then running = false end
  end
end
parallel.waitForAny(loop, keysLoop)
writeOut()
if logF then logF.close() end
if col then out.setTextColour(colours.white) end
out.clear()
out.setCursorPos(1, 1)
print("Score stopped. Summary in " .. C.OUT)
