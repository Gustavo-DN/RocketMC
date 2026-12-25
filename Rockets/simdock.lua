local function env(k, d) return tonumber(os.getenv(k) or "") or d end
local SEED = env("SEED", 1)
math.randomseed(SEED) for _ = 1, 5 do math.random() end
local SHIPV, DIST, ALT, TURN = env("SHIPV", 30), env("DIST", 200), env("ALT", 80), env("TURN", 0)
local WEAVE, MASS, THRUST = env("WEAVE", 0), env("MASS", 8), env("THRUST", 780)
local KD, ALPHA, GIMB = env("DRAG", 0.5), env("ALPHA", 15), env("GIMB", 30)
local RLAG, RRANGE, BLAG = env("RLAG", 0.1), env("RRANGE", 256), env("BLAG", 0.3)
local HITR, MASSUP, FUELM = env("HITR", 2.5), env("MASSUP", 1), env("FUELM", 0)
local ABORT, TMAX, BLIND = env("ABORT", 1e9), env("TMAX", 120), env("BLIND", 0)
local OWNSEE, JIT, CIRC = env("OWNSEE", 1), env("JIT", 0), env("CIRC", 0)
local SRC = arg[1]
T = 0
local v = {}
function v.add(a, b, s) s = s or 1 return { x = a.x + b.x * s, y = a.y + b.y * s, z = a.z + b.z * s } end
function v.dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function qmul(a, b)
  return { w = a.w*b.w - a.x*b.x - a.y*b.y - a.z*b.z, x = a.w*b.x + a.x*b.w + a.y*b.z - a.z*b.y,
    y = a.w*b.y - a.x*b.z + a.y*b.w + a.z*b.x, z = a.w*b.z + a.x*b.y - a.y*b.x + a.z*b.w }
end
local function qrot(q, a)
  local p = qmul(qmul(q, { w = 0, x = a.x, y = a.y, z = a.z }), { w = q.w, x = -q.x, y = -q.y, z = -q.z })
  return { x = p.x, y = p.y, z = p.z }
end
local S = { p = { x = 0, y = 64, z = 0 }, v = { x = 0, y = 0, z = 0 }, o = { x = 0, y = 0, z = 0 }, q = { w = 1, x = 0, y = 0, z = 0 }, thr = 0, tx = 0, ty = 0, gx = 0, gy = 0, noz = { 0, 0, 0, 0 }, fuel = 0 }
local brg, crs = math.random() * 2 * math.pi, math.random() * 2 * math.pi
local K = { p = { x = DIST * math.cos(brg), y = 64 + ALT, z = DIST * math.sin(brg) }, c = crs, v = { x = 0, y = 0, z = 0 } }
if CIRC > 0 then
  TURN = math.deg(SHIPV / CIRC)
  local a = math.random() * 2 * math.pi
  K.p = { x = DIST * math.cos(brg) + CIRC * math.cos(a), y = 64 + ALT, z = DIST * math.sin(brg) + CIRC * math.sin(a) }
  K.c = a + math.pi / 2
end
local start = 1e9
local hist = {}
local R = { best = 1e9, hits = 0, cutAir = false }
local docked = false
local latch = false
local function phys(dt)
  if T >= start then
    K.c = K.c + math.rad(TURN) * dt + math.rad(WEAVE) * math.sin(T * 0.8) * dt
    K.v = { x = SHIPV * math.cos(K.c), y = 0, z = SHIPV * math.sin(K.c) }
    K.p = v.add(K.p, K.v, dt)
  end
  local a = math.min(1, dt / 0.1)
  S.gx, S.gy = S.gx + (S.tx - S.gx) * a, S.gy + (S.ty - S.gy) * a
  local thr = math.floor(S.thr * 15 + 1e-6) / 15
  if docked then S.p, S.v = v.add(S.p, K.v, dt), K.v return end
  S.o.x = S.o.x + ((S.noz[1] - S.noz[2]) * ALPHA + S.gx * GIMB * thr) * dt
  S.o.z = S.o.z + ((S.noz[3] - S.noz[4]) * ALPHA + S.gy * GIMB * thr) * dt
  local o = S.o
  local d = qmul(S.q, { w = 1, x = o.x * dt / 2, y = 0, z = o.z * dt / 2 })
  local n = math.sqrt(d.w ^ 2 + d.x ^ 2 + d.y ^ 2 + d.z ^ 2)
  S.q = { w = d.w / n, x = d.x / n, y = d.y / n, z = d.z / n }
  local nose = qrot(S.q, { x = 0, y = 1, z = 0 })
  local acc = v.add({ x = -KD * S.v.x, y = -KD * S.v.y - 11, z = -KD * S.v.z }, nose, thr * THRUST / (MASS + FUELM * S.fuel / 1000))
  S.v = v.add(S.v, acc, dt)
  S.p = v.add(S.p, S.v, dt)
  if S.p.y < 64 then
    S.p.y = 64
    if S.v.y < -20 and T > 25 then R.crash = R.crash or T end
    if S.v.y < 0 then S.v = { x = 0, y = 0, z = 0 } end
  end
  local tip = v.add(S.p, nose, 4)
  local e = v.add(K.p, tip, -1)
  local em = math.sqrt(v.dot(e, e))
  if em < R.best then R.best, R.bestT = em, T end
  if em < HITR then
    local rv = v.add(S.v, K.v, -1)
    if not S.touch then
      R.hits = R.hits + 1
      R.first = R.first or { t = T, v = math.sqrt(v.dot(rv, rv)), on = latch }
    end
    S.touch = true
    if latch then docked = true R.dockT = T else S.v = v.add(K.v, rv, -0.3) end
  elseif em > HITR + 3 then S.touch = false end
end
local function adv(t)
  for _ = 1, math.max(1, math.floor(t / 0.05 + 0.5)) do
    if T > TMAX then error("SIMEND", 0) end
    for _ = 1, 10 do phys(0.005) end
    T = T + 0.05
    hist[#hist + 1] = { t = T, k = K.p, kv = K.v, p = S.p }
  end
end
local function past(l) return hist[math.max(1, #hist - math.floor(l / 0.05 + 0.5))] end
local kco
os.epoch = function() return math.floor(T * 1000 + 0.5) + 1000000 end
os.clock = function() return T end
os.pullEventRaw = function() return coroutine.yield() end
os.pullEvent = os.pullEventRaw
local afired
local function chk() if T >= ABORT and not afired and kco then afired = true coroutine.resume(kco, "key", 14) end end
sleep = function(s) adv(s) chk() end
parallel = { waitForAll = function(...) for _, f in ipairs({ ... }) do f() end adv(math.random() < JIT and 0.1 or 0.05) chk() end,
  waitForAny = function(f, g) kco = coroutine.create(g) coroutine.resume(kco) f() end }
keys = { backspace = 14 }
term = { setCursorPos = function() end, getCursorPos = function() return 1, 1 end, clearLine = function() end, write = function() end }
redstone = { setOutput = function(_, s) latch = s end }
local P = {
  eng = { t = { liquid_vector_thruster = true, fluid_storage = true }, m = {}, w = { setThrustNormalized = function(x) S.thr = x end, setVector = function(x, y) S.tx, S.ty = x, y end,
    pullFluid = function() local m = math.min(250, 1000 - S.fuel) S.fuel = S.fuel + m return m end, tanks = function() return { { amount = S.fuel } } end } },
  rcs = { t = { rcs_thruster = true }, m = {}, w = { getNozzleCount = function() return 4 end, setNozzlePowerNormalized = function(i, x) S.noz[i] = x end } },
  tank = { t = { fluid_storage = true }, m = {}, w = {} },
  top = { t = {}, m = { "getTracks" }, w = { getTracks = function()
    local h = past(RLAG)
    if not h then return {} end
    local r = { { id = "own1", entityType = "ship", category = "SABLE", position = h.p, velocity = { x = 0, y = 0, z = 0 } } }
    if OWNSEE == 0 then r = {} end
    local e = v.add(K.p, S.p, -1)
    if BLIND == 0 and v.dot(e, e) < RRANGE ^ 2 then r[#r + 1] = { id = "abc9", entityType = "ship", category = "SABLE", position = h.k, velocity = { x = h.kv.x / 20, y = 0, z = h.kv.z / 20 } } end
    return r
  end } } }
peripheral = { getNames = function() return { "eng", "rcs", "tank", "top" } end, hasType = function(n, t) return P[n].t[t] or false end,
  wrap = function(n) return P[n].w end, getMethods = function(n) return P[n].m end, call = function() return { { amount = 9000 } } end }
sublevel = {
  getLogicalPose = function() return { position = { x = S.p.x, y = S.p.y, z = S.p.z }, orientation = S.q } end,
  getLinearVelocity = function() return { x = S.v.x, y = S.v.y, z = S.v.z } end,
  getAngularVelocity = function() return { x = S.o.x, y = S.o.y, z = S.o.z } end,
  getMass = function() return MASS + FUELM * S.fuel / 1000 + ((docked and MASSUP == 1) and 40 or 0) end,
  getInertiaTensor = function() return { { 20, 0, 0 }, { 0, 3, 0 }, { 0, 0, 20 } } end }
fs = { exists = function(n) return n == "net.dock.json" and #hist > 0 end, combine = function(a, b) return a .. "/" .. b end,
  makeDir = function() end, list = function() return {} end, move = function() end, delete = function() end, getSize = function() return 0 end,
  open = function(n, m)
    if m == "r" then return { readAll = function() return "J" end, close = function() end } end
    local keep = n == "spacemc.log" and os.getenv("KEEP")
    local f = keep and io.open(keep, "w")
    return { writeLine = function(s) if f then f:write(s, "\n") end end, flush = function() if f then f:flush() end end, close = function() end }
  end }
textutils = { unserialiseJSON = function() local h = past(BLAG) return { p = h.k, v = h.kv, id = "abc9", seq = 1, t = math.floor(h.t * 1000) + 1000000 } end }
if env("API", 0) == 1 then
  P.rcs.t = {}
  P.rcs.w = {}
  local dirs = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
  ship = { isOnShip = function() return true end, getGravity = function() return { x = 0, y = -11, z = 0 } end }
  thrusters = { list = function()
    local r = {}
    for i, d in ipairs(dirs) do r[i] = { id = "rcs#" .. i, type = "rcs_thruster", nozzle = i, maxThrust = 120, torque = { x = d[1] * ALPHA * 20 / 120, y = 0, z = d[2] * ALPHA * 20 / 120 } } end
    return r
  end, setAll = function(t) for i = 1, 4 do S.noz[i] = (t["rcs#" .. i] or 0) / 120 end end, release = function() end, setThrottle = function() end }
end
local evs = {}
local launch
print0 = print
print = function(s)
  s = tostring(s)
  if s:find("^BOOST") then launch = T end
  if s:find("launching") and start > 1e8 then start = T end
  evs[#evs + 1] = string.format("%6.2f %s", T, s)
end
sleep(1)
local a = {}
for w in (os.getenv("ARGS") or "DOCK"):gmatch("%S+") do a[#a + 1] = w end
local ok, err = pcall(loadfile(SRC), (table.unpack or unpack)(a))
if os.getenv("EV") then for _, e in ipairs(evs) do io.stderr:write(e, "\n") end end
local f = R.first
local e1
for _, e in ipairs(evs) do if e:find("ERROR") and not e:find("SIMEND") then e1 = e end end
print0(string.format("dock=%s t=%.1f hits=%d best=%.1f firstV=%.0f firstOn=%s end=%.1f thrEnd=%.2f latch=%s crash=%s %s", docked and 1 or 0, R.dockT and R.dockT - (launch or 0) or -1, R.hits, R.best, f and f.v or -1, f and tostring(f.on) or "-", T, S.thr, tostring(latch), tostring(R.crash or "-"), e1 or (not ok and tostring(err) or "")))
