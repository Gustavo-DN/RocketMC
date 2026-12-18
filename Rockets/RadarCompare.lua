local C = {
  LINK = "net.dock.json",
  DT = 0.1,
  DUR = 600,
  OWN_R = 8,
  RANGE = 256,
  LOG = "radarcompare.log",
  TXT = "radarcompare.txt",
  CONE_BIN = 10,
  SPD_MIN = 5,
}

local args = { ... }
if tonumber(args[1]) then C.DUR = tonumber(args[1]) end

local radar
for _, n in ipairs(peripheral.getNames()) do
  for _, m in ipairs(peripheral.getMethods(n) or {}) do
    if m == "getTracks" and not radar then radar = peripheral.wrap(n) end
  end
end
if not radar then print("No plane radar (getTracks) on this computer.") return end

local function now() return os.epoch("utc") end
local function v3(t) t = t or {} return { x = t.x or t[1] or 0, y = t.y or t[2] or 0, z = t.z or t[3] or 0 } end
local function sub(a, b) return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z } end
local function add(a, b) return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z } end
local function mul(a, k) return { x = a.x * k, y = a.y * k, z = a.z * k } end
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function len(a) return math.sqrt(dot(a, a)) end
local function isShip(k) return tostring(k.entityType):lower():find("ship", 1, true) or tostring(k.category):upper() == "SABLE" end

local function readLink()
  if not fs.exists(C.LINK) then return nil end
  local f = fs.open(C.LINK, "r")
  if not f then return nil end
  local s = f.readAll()
  f.close()
  local ok, m = pcall(textutils.unserialiseJSON, s)
  if not ok or type(m) ~= "table" or type(m.p) ~= "table" or not m.t then return nil end
  return m
end

local function myPos()
  if sublevel and sublevel.getLogicalPose then
    local ok, p = pcall(sublevel.getLogicalPose)
    if ok and type(p) == "table" and p.position then return v3(p.position) end
  end
  local ok, p = pcall(radar.getPosition)
  if ok and type(p) == "table" then return v3(p) end
  return nil
end

local log = fs.open(C.LOG, "w")
log.writeLine("t seen dist ang rx ry rz rst bx by bz bage vbx vby vbz bst")
local t0, rows, running = now(), {}, true
local lastRP, lastRst, liveSame, liveStep, stepSame = nil, nil, 0, 0, 0
local status = "starting"

local function loop()
  local pos = myPos()
  while running and (now() - t0) / 1000 < C.DUR do
    local tr, okT
    parallel.waitForAll(function() okT, tr = pcall(radar.getTracks) end, function() pos = myPos() or pos end)
    local t = now()
    local m = readLink()
    local tgt, own
    if okT and type(tr) == "table" and pos then
      for _, k in pairs(tr) do
        if type(k) == "table" and isShip(k) and k.position then
          local d = len(sub(v3(k.position), pos))
          if d < C.OWN_R then own = k
          elseif m and tostring(k.id) == tostring(m.id) then tgt = k
          elseif not m and (not tgt or d < len(sub(v3(tgt.position), pos))) then tgt = k end
        end
      end
    end
    local b, bage, bv
    if m and pos then
      bage = (t - m.t) / 1000
      bv = v3(m.v)
      b = add(v3(m.p), mul(bv, bage))
    end
    local r, rst = tgt and v3(tgt.position) or nil, tgt and tonumber(tgt.scannedTime) or nil
    if r and lastRP then
      local moved = len(sub(r, lastRP)) > 0.001
      if rst == lastRst then if moved then liveSame = liveSame + 1 else stepSame = stepSame + 1 end
      elseif moved then liveStep = liveStep + 1 end
    end
    lastRP, lastRst = r, rst
    local ref = r or b
    local d = ref and pos and len(sub(ref, pos)) or nil
    local ang = (ref and pos and d and d > 0.1) and math.deg(math.acos(math.max(-1, math.min(1, (ref.y - pos.y) / d)))) or nil
    local row = { t = (t - t0) / 1000, seen = r ~= nil, d = d, ang = ang, r = r, b = b, bage = bage, bv = bv }
    rows[#rows + 1] = row
    local function f(v) return v and string.format("%.2f", v) or "-" end
    log.writeLine(table.concat({ f(row.t), r and 1 or 0, f(d), f(ang), f(r and r.x), f(r and r.y), f(r and r.z), rst or "-",
      f(b and b.x), f(b and b.y), f(b and b.z), f(bage), f(bv and bv.x), f(bv and bv.y), f(bv and bv.z), m and m.st or "-" }, " "))
    if #rows % 10 == 0 then log.flush() end
    status = string.format("%5.1f s  radar %s  boat %s  dist %s  angle %s", row.t, r and "SEES" or "----", b and "OK" or "--", f(d), f(ang))
    sleep(C.DT)
  end
  running = false
end

local function draw()
  while running do
    term.clear()
    term.setCursorPos(1, 1) print("RADAR COMPARE (rocket parked on the pad)")
    print("Keep BoatRadar locked on your ship.")
    print("Fly past and around the pad, 20/50/75 m/s,")
    print("heights 50-250 above it, within 250 blocks.")
    print("")
    print(status)
    print(string.format("rows %d", #rows))
    print("")
    print("Q = stop and write the summary")
    sleep(0.25)
  end
end

local function input()
  while running do
    local _, k = os.pullEvent("key")
    if k == keys.q then running = false end
  end
end

parallel.waitForAny(loop, draw, input)
log.close()

local out = fs.open(C.TXT, "w")
local function w(s) out.writeLine(s) print(s) end
local nSeen, nBoth = 0, 0
local sA, sAA, sSS, sAS, sC2, nE, sE2, maxD = 0, 0, 0, 0, 0, 0, 0, 0
local bins = {}
for _, row in ipairs(rows) do
  if row.seen then nSeen = nSeen + 1 maxD = math.max(maxD, row.d or 0) end
  if row.ang and row.d and row.d < C.RANGE then
    local k = math.floor(row.ang / C.CONE_BIN)
    bins[k] = bins[k] or { n = 0, s = 0 }
    bins[k].n = bins[k].n + 1
    if row.seen then bins[k].s = bins[k].s + 1 end
  end
  if row.r and row.b then
    nBoth = nBoth + 1
    local e = sub(row.r, row.b)
    sE2 = sE2 + dot(e, e)
    nE = nE + 1
    local spd = len(row.bv)
    if spd > C.SPD_MIN then
      local al = dot(e, row.bv) / spd
      sA, sAA, sSS, sAS = sA + al, sAA + al * al, sSS + spd * spd, sAS + al * spd
      sC2 = sC2 + math.max(dot(e, e) - al * al, 0)
    end
  end
end
w(string.format("RADAR COMPARE  rows %d  radar saw the ship %d  both radar+boat %d", #rows, nSeen, nBoth))
w(string.format("Plane radar max range seen: %.0f blocks", maxD))
w(string.format("Plane radar positions: changed with same scannedTime %d, changed with new scannedTime %d, same %d", liveSame, liveStep, stepSame))
w("Cone (angle from straight up, rocket on the pad): seen / samples")
local ks = {}
for k in pairs(bins) do ks[#ks + 1] = k end
table.sort(ks)
for _, k in ipairs(ks) do w(string.format("  %3d-%3d deg: %d / %d", k * C.CONE_BIN, (k + 1) * C.CONE_BIN, bins[k].s, bins[k].n)) end
if nE > 0 then
  w(string.format("Boat error vs plane radar (boat extrapolated to now): rms %.1f blocks", math.sqrt(sE2 / nE)))
end
if sSS > 0 then
  local nA = 0
  for _, row in ipairs(rows) do if row.r and row.b and len(row.bv) > C.SPD_MIN then nA = nA + 1 end end
  w(string.format("  along your travel: mean %+.1f blocks, fitted delay %+.3f s (positive = boat is behind)", sA / nA, sAS / sSS))
  w(string.format("  across your travel: rms %.1f blocks", math.sqrt(sC2 / nA)))
end
out.close()
