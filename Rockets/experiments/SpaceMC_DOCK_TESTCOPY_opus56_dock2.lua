local C = {
  GRAV = 11,
  THRUST_FORCE = 780,
  COUNTDOWN = 5,
  DOCK_COUNT = 3,
  DOCK_SIZE_MAX = 200,
  START_TILT = 20,
  BOOST_THR = 0.5,
  BOOST_VY = 15,
  BOOST_ACC = 10,
  BOOST_K = 1.5,
  LIFT_RAMP = 0.3,
  DESC_FAST = 8,
  DESC_A = 3,
  GO_VY = 15,
  GO_ACC = 25,
  GO_H = 60,
  BOOST_T = 1,
  NO_LIFT_T = 3,
  ID_SETTLE = 0.2,
  ID_POWER = 0.3,
  ID_DW = 0.8,
  ID_POWER_FIRST = 0.3,
  ID_POWER_MIN = 0.05,
  ID_T = 0.15,
  ID_GAP = 0.25,
  ID_MIN = 0.05,
  KP = 2.0,
  KD = 2.2,
  KP_FAST = 5.0,
  KD_FAST = 3.5,
  KI = 0.3,
  I_MAX = 1,
  ERR_MAX = 0.6,
  ERR_MAX_FAST = 2.0,
  ALPHA_MAX = 3,
  ALPHA_MAX_FAST = 10,
  TURN_RATE = 120,
  TURN_EL = 5,
  TURN_ERR = 12,
  TURN_SAFE_H = 15,
  TURN_MAX_T = 4,
  TURN_MIN_NY = 0.25,
  CMD_RATE = 30,
  DIVE_RATE = 240,
  CLIMB = 100,
  ARC_CLIMB = 150,
  V_CRUISE = 400,
  SPLASH_ANGLE = 12,
  K_RUN = 3,
  RUN_LEAD = 1.5,
  SKIM_EL = 3,
  SKIM_T = 0,
  DIVE_H = 40,
  DOCK_GO_H = 15,
  DOCK_FLOOR = 10,
  NOSE_TIP = 4,
  DOCK_N = 6,
  API_MAP = true,
  TPN_N = 4.5,
  RAD_VEL_W = 0.7,
  LEAD_TMAX = 30,
  LEAD_TMIN = 0.05,
  LEAD_VMIN = 35,
  LEAD_SMIN = 45,
  VMAX_CHASE = 250,
  ICPT = true,
  TEST_RUNOUT = 500,
  TEST_AH = 60,
  TEST_KH = 0.3,
  TEST_KVY = 0.8,
  TEST_DY = 30,
  TEST_FUEL = 300,
  TEST_FIX_T = 1,
  ORBIT_R = 60,
  ORBIT_VC = 10,
  ORBIT_ERR = 60,
  ORBIT_T = 3,
  ORBIT_RUNOUT = 200,
  SINK_FAST_K = 0.15,
  SINK_FAST_H = 20,
  TEST_MAX = 8,
  TEST_FINE_R = 400,
  TEST_LOG_DT = 0.05,
  ICPT_K = 0.55,
  ICPT_TMAX = 60,
  ICPT_BACK = 0.2,
  ICPT_HOLD = 0,
  ICPT_VK = 30,
  ICPT_KMIN = 0.1,
  ICPT_KMAX = 1.5,
  LAT_K = 1.5,
  PAR_K = 1.0,
  PAR_MIN = 8,
  TPN_VCMIN = 25,
  TPN_CLOSE = 65,
  ALIGN_HI = 55,
  ALIGN_LO = 25,
  ALIGN_THR = 0.45,
  RUN_LATCH_T = 0.06,
  LATCH_MIN = 0,
  RUN_LATCH_R = 2,
  LATCH_CPA_M = 0,
  RUN_PULL_R = 140,
  RUN_PULL_ERR = 40,
  RUN_PULL_PAD = 2,
  DOCK_KP = 1,
  TA_TAU = 0.5,
  ABG = 1,
  ABG_A = 0.68,
  ABG_B = 0.32,
  ABG_G = 0,
  TA_MAX = 0,
  TGT_LAG = 0.05,
  APN_T = 2,
  TURN_WIN = 0.4,
  TURN_WMAX = 1.2,
  TURN_HOR = 3,
  TURN_VMIN = 5,
  APN_K = 0,
  TGO_VMIN = 5,
  FINAL_T = 1.5,
  FINAL_MIN_H = 25,
  PULL_A = 0.6,
  PULL_TFLIP = 2.5,
  PULL_THR = 0.3,
  PULL_NY = -0.35,
  PULL_MIN_H = 4,
  SHIP_R = 2.5,
  RADAR_HOLD = 0.3,
  BOAT_BIAS = false,
  BIAS_MAX = 150,
  MISS_R = 10,
  MISS_GROW = 3,
  LATCH_LEAD = 0.06,
  LATCH_HIT_R = 15,
  LATCH_HOLD = 3,
  TOUCH_V = 1,
  LINK_FILE = "net.dock.json",
  LINK_AGE = 4,
  LINK_NOTE_DT = 3,
  DOCK_MASS = 0.15,
  DOCK_STILL_R = 3,
  DOCK_STILL_T = 1.5,
  OWN_R = 8,
  WAIT_R = 256,
  RADAR_LAUNCH = false,
  WAIT_DT = 0.2,
  TV_TAU = 0.4,
  LOST_WAIT = 5,
  LOST_LAND = 30,
  DROP_DONE = 250,
  DROP_V = 12,
  IMPACT_DV = 15,
  DIVE_PUSH = 6,
  DIVE_STRAIGHT_T = 0.8,
  H_DIVE = 15,
  KZ = 0.15,
  KVZ = 0.8,
  KIZ = 0.03,
  KVH = 0.5,
  KSIDE = 2,
  VY_MARGIN = 2,
  LOW_ALT = 30,
  UP_MAX = 12,
  DRAG_K = 0.5,
  PRED_DT = 0.05,
  PRED_N = 400,
  K_CORR = 1,
  CORR_MIN = 0.5,
  HOLD_TGO = 0.4,
  ARC_ANGLE = 50,
  ARC_NOSE_T = 2,
  BRAKE_TILT = 60,
  KBR = 0.6,
  RETRO_THR = 0.9,
  RETRO_PLAN = 0.8,
  KE_TAU = 2,
  ARC_BRAKE_A = 12,
  ARC_FLIP_T = 1.5,
  ARC_MARGIN = 60,
  VIA_UP = 0.3,
  K_RETRO = 1.5,
  FLIP_RATE = 90,
  FLIP_THR = 0.3,
  FLIP_DONE = 20,
  FLIP_END_V = 10,
  FAR_D = 25,
  H_FAR = 8,
  TILT_FAR = 35,
  FLIP_T = 2,
  BRAKE_MARGIN = 20,
  NET_H = 25,
  KH = 0.15,
  KHV = 0.6,
  H_MAX = 3,
  TILT_MAX = 15,
  TRANSFER_R = 2,
  TRANSFER_V = 1,
  SINK_V = 2,
  CLIMB_V = 5,
  KV = 1.0,
  KIV = 0.3,
  LAND_T = 0.8,
  HOP_H = 12,
  HOP_T = 6,
  CUT_TILT = 60,
  CUT_SPIN = 4,
  FUEL_DT = 1,
  REFUEL_SAME = 4,
  REFUEL_MAX = 30,
  REFUEL_DT = 0.25,
  ENGINE_FUEL = 1000,
  MAX_DIST = 30000,
  LOG = "spacemc.log",
  OUT = "spacemc.txt",
  RUNS_DIR = "runs",
  RUNS_KB = 200,
  LOG_DT = 0.25,
  POP_VY = 15,
  POP_H = 6,
  COLD_EL_ADD = 15,
  COLD_EL_MIN = 15,
  COLD_ERR = 8,
  RELIGHT_H = 4,
  COAST_MAX = 2,
  COAST_NEED = 0.7,
  BURN_RAMP = 0.3,
  BURN_OK = 30,
  G_ID = 0.27,
  G_ID_T = 0.3,
  G_ID_GAP = 0.5,
  G_ID_T_S = 0.2,
  G_ID_GAP_S = 0.3,
  G_SETTLE_S = 0.1,
  G_MIN = 2,
  G_TAU = 0.08,
  G_LAG = 0.05,
  GMAX = 0.35,
  G_SHARE = 0,
  G_ID_TILT = 30,
  G_RATIO = 2.5,
  G_SHARE_ERR = 10,
  G_OFF_ERR = 15,
  G_OFF_T = 1.5,
  G_ON_ERR = 20,
  G_ON_T = 1,
  GROUND_H = 15,
  LIE_T = 2,
  STUCK_K = 1.6,
  STUCK_T = 5,
  G_THR_MIN = 0.04,
}

local atan2 = math.atan2 or math.atan
local unpack = table.unpack or unpack
local function v3(a) return { x = a.x or a[1], y = a.y or a[2], z = a.z or a[3] } end
local function add(a, b) return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z } end
local function sub(a, b) return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z } end
local function mul(a, s) return { x = a.x * s, y = a.y * s, z = a.z * s } end
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function cross(a, b) return { x = a.y * b.z - a.z * b.y, y = a.z * b.x - a.x * b.z, z = a.x * b.y - a.y * b.x } end
local function unit(a) local l = math.sqrt(dot(a, a)) if l < 1e-9 then return { x = 0, y = 1, z = 0 } end return mul(a, 1 / l) end
local function clamp(x, lo, hi) return math.max(lo, math.min(hi, x)) end
local function quat(q)
  if q.w then return q.w, { x = q.x, y = q.y, z = q.z } end
  if q.a and q.v then return q.a, v3(q.v) end
  if q.a then return q.a, { x = q.b, y = q.c, z = q.d } end
  return q[4], { x = q[1], y = q[2], z = q[3] }
end
local function rotate(w, u, v)
  local t = mul(cross(u, v), 2)
  return add(add(v, mul(t, w)), cross(u, t))
end
local function toBody(w, u, v) return rotate(w, mul(u, -1), v) end
local function now() return os.epoch("utc") / 1000 end
local function turnToward(a, b, maxStep)
  local c = clamp(dot(a, b), -1, 1)
  local ang = math.acos(c)
  if ang <= maxStep then return b end
  local ax = cross(a, b)
  if dot(ax, ax) < 1e-12 then ax = { x = 1, y = 0, z = 0 } end
  local p = unit(cross(unit(ax), a))
  return unit(add(mul(a, math.cos(maxStep)), mul(p, math.sin(maxStep))))
end

-- Erika V2.5 predictFuturePosition: solve for intercept using relative velocity (quadratic) and refine by projection
local function predictFuturePosition(pT, vT, from, vMe)
  -- Solve for the interception: find t such that pT + vT * t = from - vMe * t (relative motion).
  -- Use a quadratic-ish projection loop of refinement passes instead of a fixed-count guess.
  local d = sub(pT, from)
  local dist = math.sqrt(dot(d, d))
  local L = dist > 1e-6 and mul(d, 1 / dist) or { x = 0, y = 1, z = 0 }
  local aim = pT
  for _ = 1, 12 do
    local da = add(aim, mul(from, -1))
    local da_m = math.sqrt(dot(da, da))
    local La = da_m > 1e-6 and mul(da, 1 / da_m) or L
    local closing = math.max( dot(sub(vMe, vT), La), math.sqrt(dot(vMe, vMe)), C.LEAD_VMIN )
    local tgo = clamp(da_m / closing, C.LEAD_TMIN, C.LEAD_TMAX)
    aim = add(pT, mul(vT, tgo))
  end
  return aim
end

local function turnPath(vT, om, t)
  local tt = math.min(t, C.TURN_HOR)
  if math.abs(om) < 0.01 then return mul(vT, t) end
  local s, c = math.sin(om * tt), math.cos(om * tt)
  local x, z = (vT.x * s - vT.z * (1 - c)) / om, (vT.z * s + vT.x * (1 - c)) / om
  local r = t - tt
  return { x = x + (vT.x * c - vT.z * s) * r, y = vT.y * t, z = z + (vT.z * c + vT.x * s) * r }
end

local function turnRate(hist, T, v, src)
  if hist.src ~= src then
    for i = #hist, 1, -1 do hist[i] = nil end
    hist.src = src
  end
  local l = hist[#hist]
  if not l or l.x ~= v.x or l.z ~= v.z or T - l.t > 0.12 then hist[#hist + 1] = { t = T, x = v.x, z = v.z } end
  while #hist > 2 and T - hist[2].t >= C.TURN_WIN do table.remove(hist, 1) end
  if #hist > 0 and T - hist[1].t > 3 * C.TURN_WIN then table.remove(hist, 1) end
  local a, b = hist[1], hist[#hist]
  if not a or b.t - a.t < 0.5 * C.TURN_WIN then return 0 end
  if a.x * a.x + a.z * a.z < C.TURN_VMIN ^ 2 or b.x * b.x + b.z * b.z < C.TURN_VMIN ^ 2 then return 0 end
  return clamp(atan2(a.x * b.z - a.z * b.x, a.x * b.x + a.z * b.z) / (b.t - a.t), -C.TURN_WMAX, C.TURN_WMAX)
end

local function intercept(Pd, vT, vMe, A, k, om)
  local function miss(t)
    local f1 = k > 1e-3 and (1 - math.exp(-k * t)) / k or t
    local f2 = k > 1e-3 and (t - f1) / k or 0.5 * t * t
    local q = add(add(Pd, turnPath(vT, om or 0, t)), mul(vMe, -f1))
    return math.sqrt(dot(q, q)) - A * f2, q
  end
  if miss(C.ICPT_TMAX) > 0 then return nil end
  local lo, hi = 0, C.ICPT_TMAX
  for _ = 1, 30 do
    local mid = 0.5 * (lo + hi)
    if miss(mid) > 0 then lo = mid else hi = mid end
  end
  local _, q = miss(hi)
  local qm = math.sqrt(dot(q, q))
  if qm < 1e-6 then return nil end
  -- Return the unit vector pointing from Pd toward the target's predicted
  -- position (q), not a stale direction. Callers use this to steer W.
  return hi, mul(q, 1 / qm)
end

local args = { ... }
if type(args[1]) == "table" then args = {} end
local MODE = tostring((args[4] and tostring(args[4]):upper() ~= "TEST" and args[4]) or args[1] or ""):upper()
if MODE == "ARC" then MODE = "DIVE" end
local NETLIKE = MODE == "NET" or MODE == "DIVE"
local COLD = tostring(args[5] or ""):upper() == "COLD" or MODE == "DOCK"
local TGT
local TEST = false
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
for i = 2, #args do if tostring(args[i]):upper() == "TEST" then TEST = true end end
local DOCK_ID, DOCK_SIZE
if MODE == "DOCK" then
  local a = {}
  for i = 2, #args do
    local v = tostring(args[i])
    if v:upper() ~= "TEST" then a[#a + 1] = v end
  end
  local n = #a == 1 and a[1]:match("^%d+%.?%d*$") and tonumber(a[1])
  if n and n <= C.DOCK_SIZE_MAX then DOCK_SIZE = n else DOCK_ID, DOCK_SIZE = a[1], tonumber(a[2]) end
end
if MODE == "HOP" or MODE == "DOCK" then
  TGT = nil
else
  TGT = { x = tonumber(args[1]), y = tonumber(args[2]), z = tonumber(args[3]) }
  if not (TGT.x and TGT.y and TGT.z) or (MODE ~= "SPLASH" and MODE ~= "DIVE" and MODE ~= "NET") then
    print("Usage: SpaceMC <x> <y> <z> SPLASH|DIVE|NET [COLD]")
    print("       SpaceMC HOP   (test: hop and land)")
    print("       SpaceMC DOCK [id] [ship width]   (catch a ship seen by the radar)")
    print("y = water surface, slime top or net height")
    return
  end
end

if not sublevel then print("Not on a Sable sub-level.") return end
local engName, eng, steer, steerN, tankName
for _, n in ipairs(peripheral.getNames()) do
  if peripheral.hasType(n, "liquid_vector_thruster") and not eng then engName, eng = n, peripheral.wrap(n) end
  if peripheral.hasType(n, "rcs_thruster") then
    local p = peripheral.wrap(n)
    local ok, c = pcall(p.getNozzleCount)
    c = ok and c or 0
    if c > 1 and not steer then steer, steerN = { p = p, name = n }, c end
  end
end
for _, n in ipairs(peripheral.getNames()) do
  if n ~= engName and peripheral.hasType(n, "fluid_storage") and not peripheral.hasType(n, "rcs_thruster") and not peripheral.hasType(n, "liquid_vector_thruster") then tankName = tankName or n end
end
local shipApi = type(thrusters) == "table" and type(ship) == "table" and pcall(ship.isOnShip) and ship.isOnShip()
local engId
if shipApi then
  local ok, list = pcall(thrusters.list)
  local noz = {}
  if ok and type(list) == "table" then
    for k, t in pairs(list) do
      if type(t) == "table" then
        local id = t.id or k
        if t.type == "rcs_thruster" then noz[#noz + 1] = { id = id, n = t.nozzle or 0, max = t.maxThrust or 120, tq = type(t.torque) == "table" and t.torque or nil, base = tostring(id):match("^(.-)#") or tostring(id) }
        elseif t.type == "liquid_vector_thruster" and not eng and not engId then engId = id end
      end
    end
  end
  local groups, best = {}, nil
  for _, z in ipairs(noz) do
    groups[z.base] = groups[z.base] or {}
    table.insert(groups[z.base], z)
  end
  for b, g in pairs(groups) do if #g > 1 and (not best or #g > #groups[best]) then best = b end end
  if not steer and best then
    local g = groups[best]
    table.sort(g, function(a, b) return a.n < b.n end)
    steer, steerN = { ship = g, name = "ship " .. best }, #g
  end
  local okg, gv = pcall(ship.getGravity)
  if okg and type(gv) == "table" and (gv.y or gv[2]) and math.abs(gv.y or gv[2]) > 1 then C.GRAV = math.abs(gv.y or gv[2]) end
end
if not eng and engId then
  engName = "ship " .. tostring(engId)
  eng = {
    setThrustNormalized = function(x) thrusters.setThrottle(engId, x) end,
    setVector = function() end,
    noGimbal = true,
    pullFluid = function() end,
  }
end
if not eng then print("No liquid vector thruster found.") return end
local radar, radarSide
for _, n in ipairs(peripheral.getNames()) do
  local okm, ms = pcall(peripheral.getMethods, n)
  if okm and type(ms) == "table" then
    for _, m in ipairs(ms) do if m == "getTracks" and not radar then radar, radarSide = peripheral.wrap(n), n end end
  end
end
if MODE == "DOCK" and not radar then print("DOCK needs a radar (getTracks) next to the computer.") return end
if not steer then print("No multi-nozzle RCS found (steering), not even through the ship API.") return end

local P = { hist = {}, om = 0, trial = 1, kC = 0.55, thr = 0, eT = 0, gx = 0, gy = 0, eX = 0, eY = 0, noz = {}, fuel = nil, nextFuel = 0, latch = false }
for i = 1, steerN do P.noz[i] = 0 end
local pos, w, u, vel, om, loopMs
local function tick()
  local p, v, o
  local q = P.thr * 15 + P.eT
  local steps = math.floor(q + 0.5)
  P.eT = clamp(q - steps, -1, 1)
  local thr = clamp(steps / 15, 0, 1)
  local qx, qy = P.gx * 15 + P.eX, P.gy * 15 + P.eY
  local sx, sy = math.floor(qx + 0.5), math.floor(qy + 0.5)
  P.eX, P.eY = clamp(qx - sx, -1, 1), clamp(qy - sy, -1, 1)
  local gx, gy = clamp(sx / 15, -1, 1), clamp(sy / 15, -1, 1)
  local fns = {
    function() p = sublevel.getLogicalPose() end,
    function() v = sublevel.getLinearVelocity() end,
    function() o = sublevel.getAngularVelocity() end,
    function() pcall(eng.setThrustNormalized, thr) end,
    function() pcall(eng.setVector, gx, gy) end,
  }
  if steer.ship then
    fns[#fns + 1] = function()
      local t = {}
      for i, z in ipairs(steer.ship) do t[z.id] = clamp(P.noz[i], 0, 1) * z.max end
      pcall(thrusters.setAll, t)
    end
  else
    for i = 1, steerN do fns[#fns + 1] = function() pcall(steer.p.setNozzlePowerNormalized, i, P.noz[i]) end end
  end
  if MODE == "DOCK" and radar then
    fns[#fns + 1] = function()
      local ok, tr = pcall(radar.getTracks)
      if ok and type(tr) == "table" then P.tracks = tr end
    end
    fns[#fns + 1] = function()
      local ok, m = pcall(sublevel.getMass)
      if ok and type(m) == "number" then P.mass = m end
    end
  end
  if radar and P.latchSent ~= P.latch then
    local want = P.latch and not TEST
    fns[#fns + 1] = function() pcall(redstone.setOutput, radarSide, want) end
    P.latchSent = want
  end
  local t = now()
  if t >= P.nextFuel then
    P.nextFuel = t + C.FUEL_DT
    if tankName then
      fns[#fns + 1] = function() pcall(eng.pullFluid, tankName) end
      fns[#fns + 1] = function()
        local ok, c = pcall(peripheral.call, tankName, "tanks")
        if ok and type(c) == "table" then
          local a = 0
          for _, f in pairs(c) do a = a + (type(f) == "table" and f.amount or 0) end
          P.fuel = a
        end
      end
    elseif eng.tanks then
      fns[#fns + 1] = function()
        local ok, c = pcall(eng.tanks)
        if ok and type(c) == "table" then
          local a = 0
          for _, f in pairs(c) do a = a + (type(f) == "table" and (f.amount or 0) or 0) end
          P.fuel = a
        end
      end
    end
  end
  parallel.waitForAll(unpack(fns))
  loopMs = (now() - t) * 1000
  w, u = quat(p.orientation)
  pos, vel, om = v3(p.position), v3(v), v3(o)
end
local function allOff()
  P.thr, P.eT, P.gx, P.gy, P.eX, P.eY = 0, 0, 0, 0, 0, 0
  for i = 1, steerN do P.noz[i] = 0 end
  pcall(tick)
end

local out, log = {}, nil
local function note(s)
  out[#out + 1] = s
  if log then log.writeLine("EVENT " .. s) log.flush() end
  print(s)
end
local function save(status)
  local f = fs.open(C.OUT, "w")
  if not f then return end
  f.writeLine("SPACEMC " .. MODE .. ": " .. status)
  for _, s in ipairs(out) do f.writeLine(s) end
  f.close()
end

local function readLink()
  if not fs.exists(C.LINK_FILE) then return nil end
  local f = fs.open(C.LINK_FILE, "r")
  if not f then return nil end
  local s = f.readAll()
  f.close()
  local ok, m = pcall(textutils.unserialiseJSON, s)
  if not ok or type(m) ~= "table" or type(m.p) ~= "table" or not m.t then return nil end
  return m, now() - m.t / 1000
end
local NB, PB, QB
local function rf(v) return { x = dot(v, PB), y = dot(v, NB), z = dot(v, QB) } end

local A = {}
local abort = false
local function allocate(ax, az)
  for i = 1, steerN do P.noz[i] = 0 end
  local rx, rz = ax, az
  for _ = 1, 2 do
    local best, bi = 0, nil
    for i = 1, steerN do
      local a = A[i]
      local m2 = a.x * a.x + a.z * a.z
      if m2 > 1e-6 and P.noz[i] == 0 then
        local s = (rx * a.x + rz * a.z) / m2
        if s > best then best, bi = s, i end
      end
    end
    if not bi then break end
    local p = math.min(best, 1)
    P.noz[bi] = p
    rx, rz = rx - A[bi].x * p, rz - A[bi].z * p
  end
end

local function findAxes()
  local it = sublevel.getInertiaTensor()
  local d = { it[1][1] or it[1].x, it[2][2] or it[2].y, it[3][3] or it[3].z }
  local k = 1
  for i = 2, 3 do if d[i] < d[k] then k = i end end
  local e = { { x = 1, y = 0, z = 0 }, { x = 0, y = 1, z = 0 }, { x = 0, y = 0, z = 1 } }
  NB = e[k]
  if rotate(w, u, NB).y < 0 then NB = mul(NB, -1) end
  PB = e[(k + 1) % 3 + 1]
  QB = cross(PB, NB)
  local names = { "x", "y", "z" }
  return string.format("%s%s", rotate(w, u, NB).y >= 0 and (dot(NB, e[k]) > 0 and "+" or "-") or "?", names[k]), d
end

local function run()
  local mass = sublevel.getMass()
  tick()
  local axisName, diag = findAxes()
  local apiA
  if C.API_MAP and steer and steer.ship and diag then
    apiA = {}
    for i, z in ipairs(steer.ship) do
      if not z.tq then apiA = nil break end
      local aB = { x = (z.tq.x or 0) * z.max / diag[1], y = (z.tq.y or 0) * z.max / diag[2], z = (z.tq.z or 0) * z.max / diag[3] }
      apiA[i] = rf(aB)
    end
  end
  local nose = rotate(w, u, NB)
  if nose.y < math.cos(math.rad(C.START_TILT)) then error("Stand the rocket upright first", 0) end
  local start = pos
  if MODE == "HOP" or MODE == "DOCK" then TGT = { x = start.x, y = start.y, z = start.z } end
  local dist0 = math.sqrt((TGT.x - start.x) ^ 2 + (TGT.z - start.z) ^ 2)
  if dist0 > C.MAX_DIST then error(string.format("Target %.0f blocks away (max %d)", dist0, C.MAX_DIST), 0) end
  local cruiseY = math.max(start.y, TGT.y) + (MODE == "DIVE" and C.ARC_CLIMB or C.CLIMB)
  local netY = TGT.y + (MODE == "DIVE" and C.DIVE_H or C.NET_H)
  local tacc = C.THRUST_FORCE / math.max(mass or 8, 0.5)
  local Ib, thrSum = 0, 0
  local function impact(p, v)
    local x, y, z, vx, vy, vz = p.x, p.y, p.z, v.x, v.y, v.z
    local k, h = C.DRAG_K, C.PRED_DT
    for i = 1, C.PRED_N do
      vx, vz = vx - k * vx * h, vz - k * vz * h
      vy = vy + (-C.GRAV - k * vy) * h
      x, y, z = x + vx * h, y + vy * h, z + vz * h
      if y <= TGT.y then return x, z, i * h end
    end
    return x, z, C.PRED_N * h
  end
  log = fs.open(C.LOG, "w") or { writeLine = function() end, write = function() end, flush = function() end, close = function() end }
  note(string.format("START %s to %.0f %.0f %.0f: %.0f blocks. Nose = body %s, inertia %.2f %.2f %.2f, mass %.2f", MODE, TGT.x, TGT.y, TGT.z, dist0, axisName, diag[1], diag[2], diag[3], mass or 0))
  if DOCK_SIZE then note(string.format("DOCK: target ship about %.0f blocks wide, dock turns on within %.1f of its centre", DOCK_SIZE, math.max(C.SHIP_R, DOCK_SIZE / 2))) end
  note(string.format("engine %s, steering RCS %s (%d nozzles), tank %s, gravity %.2f", engName, steer.name, steerN, tostring(tankName), C.GRAV))
  if tankName and eng.pullFluid then
    local function engLevel()
      local ok, c = pcall(eng.tanks)
      if not ok or type(c) ~= "table" then return nil end
      local a = 0
      for _, f in pairs(c) do a = a + (type(f) == "table" and (f.amount or 0) or 0) end
      return a
    end
    local lv0, lv, same, t0 = engLevel(), engLevel(), 0, now()
    print("REFUEL: filling the engine from " .. tankName .. "...")
    while same < C.REFUEL_SAME and now() - t0 < C.REFUEL_MAX do
      local okP, moved = pcall(eng.pullFluid, tankName)
      local nl = engLevel()
      if (okP and type(moved) == "number" and moved > 0) or (nl and lv and nl > lv) then same = 0 else same = same + 1 end
      lv = nl
      if lv then term.setCursorPos(1, select(2, term.getCursorPos())) term.clearLine() term.write(string.format("REFUEL: engine %d mB", lv)) end
      sleep(C.REFUEL_DT)
    end
    print("")
    note(string.format("REFUEL: engine %s -> %s mB in %.1f s (you can remove the refuel tank now)", tostring(lv0 or "?"), tostring(lv or "?"), now() - t0))
  end
  print("Backspace: abort and land.")
  local ownId, tgtId, ownOff, ownB = nil, nil, { x = 0, y = 0, z = 0 }, nil
  if MODE == "DOCK" then
    local warnedSelf = false
    local function dist3(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2) end
    print("DOCK: engine off, waiting for the boat link (" .. C.LINK_FILE .. ")" .. (C.RADAR_LAUNCH and (" or " .. (DOCK_ID and ("ship " .. DOCK_ID) or "another ship") .. " on the radar") or "") .. "...")
    while true do
      if abort then save("CANCELLED") return end
      local okP, pp0 = pcall(sublevel.getLogicalPose)
      if okP and type(pp0) == "table" and pp0.position then pos = v3(pp0.position) end
      local lm, la = readLink()
      local selfLock = lm and dist3(v3(lm.p), pos) < C.OWN_R
      if selfLock and not warnedSelf then
        note("BOAT IS LOCKED ON THIS ROCKET (" .. tostring(lm.id) .. "): not launching. Restart BoatRadar with Xan's id.")
        warnedSelf = true
      end
      if lm and not selfLock and la < C.LINK_AGE and (not DOCK_ID or tostring(lm.id):sub(1, #DOCK_ID) == DOCK_ID) then
        tgtId = tostring(lm.id or "")
        local lp = v3(lm.p)
        note(string.format("BOAT LINK: ship %s at %.0f blocks, %.0f m/s (msg %s, %.2f s old): launching", tgtId, math.sqrt((lp.x - pos.x) ^ 2 + (lp.y - pos.y) ^ 2 + (lp.z - pos.z) ^ 2), math.sqrt(dot(v3(type(lm.v) == "table" and lm.v or { 0, 0, 0 }), v3(type(lm.v) == "table" and lm.v or { 0, 0, 0 }))), tostring(lm.seq), la))
        local ok, tr = pcall(radar.getTracks)
        local ownD
        for _, k in pairs(ok and type(tr) == "table" and tr or {}) do
          if type(k) == "table" and tostring(k.id or "") ~= tgtId and (tostring(k.entityType):lower():find("ship", 1, true) or tostring(k.category):upper() == "SABLE") then
            local kp = v3(k.position)
            local d = math.sqrt((kp.x - pos.x) ^ 2 + (kp.y - pos.y) ^ 2 + (kp.z - pos.z) ^ 2)
            if d < C.OWN_R and (not ownD or d < ownD) then ownId, ownD, ownB = tostring(k.id or ""), d, toBody(w, u, add(kp, mul(pos, -1))) end
          end
        end
        if ownId then note(string.format("OWN ship on radar: id %s, %.1f blocks from the pose", ownId, ownD)) end
        break
      end
      local ok, tr = pcall(radar.getTracks)
      local own, ownD, cand, candD = nil, nil, nil, nil
      for _, k in pairs(ok and type(tr) == "table" and tr or {}) do
        if type(k) == "table" and (tostring(k.entityType):lower():find("ship", 1, true) or tostring(k.category):upper() == "SABLE") then
          local kp, kid = v3(k.position), tostring(k.id or "")
          local d = math.sqrt((kp.x - pos.x) ^ 2 + (kp.y - pos.y) ^ 2 + (kp.z - pos.z) ^ 2)
          if d < C.OWN_R and (not ownD or d < ownD) then own, ownD = k, d end
          if (not DOCK_ID or kid:sub(1, #DOCK_ID) == DOCK_ID) and d >= C.OWN_R and d <= C.WAIT_R and (not candD or d < candD) then cand, candD = k, d end
        end
      end
      if own then ownId, ownB = tostring(own.id or ""), toBody(w, u, add(v3(own.position), mul(pos, -1))) end
      if cand and C.RADAR_LAUNCH then
        tgtId = tostring(cand.id or "")
        note(string.format("SEEN ship %s at %.0f blocks: launching", tgtId, candD))
        if ownId then note(string.format("OWN ship on radar: id %s", ownId)) end
        break
      end
      sleep(C.WAIT_DT)
    end
    for i = TEST and 0 or C.DOCK_COUNT, 1, -1 do
      if abort then save("CANCELLED") return end
      print("DOCK launch in " .. i .. " (Backspace cancels)") sleep(1)
    end
  else
    for i = C.COUNTDOWN, 1, -1 do
      if abort then save("CANCELLED") return end
      print("Launch in " .. i) sleep(1)
    end
  end
  local okM, m1 = pcall(sublevel.getMass)
  if okM and type(m1) == "number" and m1 > 0 then
    mass = m1
    tacc = C.THRUST_FORCE / math.max(mass, 0.5)
  end
  log.writeLine("t stage thr n1 n2 n3 n4 h vy vh tilt dist speed fuel x y z gx gy rng err tx ty tz turn")
  local t0, tl, nextLog = now(), now(), 0
  local stage, st = "BOOST", 0
  local Iv, Iz = 0, 0
  local idI, w0, boostT, vy0, vyT0, waitTurn = 1, nil, 0, nil, nil, false
  local iI = { x = 0, z = 0 }
  local gI, gThr, G, Mg, rI = nil, 0, false, {}, { x = 0, z = 0 }
  local flipA, flipCmd, fwdB, dropA = nil, nil, nil, 0
  local kE, prevVh, vhNow, prevSpeed = C.DRAG_K, nil, nil, nil
  local tgtP, tgtV, tgtT, lostT = nil, nil, 0, 0
  local dockE, radarHas, lastSrc, reAtt, latchHold, lastEm = 1000, false, nil, false, 0, 1000
  local passMin, radT, pullNoted, finalRam = 1000, -100, false, false
  local aT, tvPrev, tvT, src0 = { x = 0, y = 0, z = 0 }, nil, 0, nil
  local aG, gA = { x = 0, z = 0 }, { x = 0, y = 0 }
  local landT, hopT, lieT, stuckT, gSatT = 0, 0, 0, 0, 0
  local cmd = nose
  local prevPos
  local fuel0
  local vArc
  note("BOOST")
  while true do
    tick()
    if P.fuel and not fuel0 then fuel0 = P.fuel end
    local tn = now()
    local dt = clamp(tn - tl, 0.01, 0.3)
    tl = tn
    local T = tn - t0
    st = st + dt
    nose = rotate(w, u, NB)
    local tilt = math.deg(math.acos(clamp(nose.y, -1, 1)))
    local h = pos.y - start.y
    local hT = pos.y - TGT.y
    local vh = math.sqrt(vel.x * vel.x + vel.z * vel.z)
    local speed = math.sqrt(dot(vel, vel))
    local omr = rf(om)
    if stage ~= "BRAKE" then flipA, flipCmd = nil, nil end
    prevVh, vhNow = vhNow, math.sqrt(vel.x * vel.x + vel.z * vel.z)
    local spin = math.sqrt(omr.x * omr.x + omr.z * omr.z)
    local toT = { x = TGT.x - pos.x, y = 0, z = TGT.z - pos.z }
    local dh = math.sqrt(dot(toT, toT))
    local dir = dh > 1 and mul(toT, 1 / dh) or { x = 0, y = 0, z = 0 }
    if (stage == "BOOST" or stage == "TURN") and h < 4 and st > 1 and (tilt > C.CUT_TILT or spin > C.CUT_SPIN) then
      allOff()
      note(string.format("CUT near the ground: tilt %.0f spin %.1f", tilt, spin))
      save("CUT")
      return
    end
    local low = math.abs(h) < C.GROUND_H or math.abs(pos.y - TGT.y) < C.GROUND_H
    if low and stage ~= "BOOST" and stage ~= "COAST" and stage ~= "BURN" and stage ~= "SKIM" and not (stage == "CHASE" and lastEm < C.LATCH_HIT_R) and speed < 1 and tilt > C.CUT_TILT then lieT = lieT + dt else lieT = 0 end
    if low and (stage == "TRANSFER" or stage == "SINK") and speed < 0.3 and P.thr > C.STUCK_K * C.GRAV / tacc then stuckT = stuckT + dt else stuckT = 0 end
    if lieT > C.LIE_T or stuckT > C.STUCK_T then
      allOff()
      note(string.format("CUT on the ground: %s (tilt %.0f, %.0f blocks from target)", lieT > C.LIE_T and "lying on its side" or "stuck, not moving at high throttle", tilt, dh))
      save("CUT")
      return
    end
    if abort and stage ~= "BRAKE" and stage ~= "APPROACH" and stage ~= "TRANSFER" and stage ~= "SINK" and stage ~= "STOP" then
      note(string.format("ABORT at %.1f m/s: braking and landing below", speed))
      P.latch = false
      stage, st, MODE = "STOP", 0, "ABORT"
    end
    local hit = (stage == "DROP" or stage == "RUNIN") and prevSpeed and prevSpeed - speed > C.IMPACT_DV and math.abs(pos.y - TGT.y) < C.GROUND_H
    local preSpeed = prevSpeed
    prevSpeed = speed
    if hit then
      allOff()
      note(string.format("ARRIVED (impact): %.1f blocks from target, %.0f m/s before impact, nose %.0f deg from vertical, fuel used %s mB",
        dh, preSpeed, tilt, (fuel0 and P.fuel) and tostring(fuel0 - P.fuel) or "?"))
      save("ARRIVED")
      return
    end
    if (stage == "DIVE" or stage == "CRUISE" or stage == "RUNIN" or stage == "DROP") and MODE ~= "NET" and prevPos and prevPos.y > TGT.y and pos.y <= TGT.y then
      local f = (prevPos.y - TGT.y) / math.max(prevPos.y - pos.y, 1e-6)
      local hx, hz = prevPos.x + (pos.x - prevPos.x) * f, prevPos.z + (pos.z - prevPos.z) * f
      local skim = MODE == "SPLASH" and C.SKIM_T > 0
      if not skim then allOff() end
      note(string.format("ARRIVED: %.1f blocks from target, %.0f m/s, path %.0f deg down, nose %.0f deg from vertical, fuel used %s mB",
        math.sqrt((hx - TGT.x) ^ 2 + (hz - TGT.z) ^ 2), speed, math.deg(math.asin(clamp(-vel.y / math.max(speed, 1e-6), -1, 1))), tilt,
        (fuel0 and P.fuel) and tostring(fuel0 - P.fuel) or "?"))
      if skim then
        stage, st = "SKIM", 0
      else
        save("ARRIVED")
        return
      end
    end
    prevPos = pos
    local W
    if stage == "BOOST" and MODE == "DOCK" and not ownId then
      local bd
      for _, k in pairs(P.tracks or {}) do
        if type(k) == "table" and (tostring(k.entityType):lower():find("ship", 1, true) or tostring(k.category):upper() == "SABLE") then
          local kp = v3(k.position)
          local d = math.sqrt((kp.x - pos.x) ^ 2 + (kp.y - pos.y) ^ 2 + (kp.z - pos.z) ^ 2)
          if d < C.OWN_R and (not bd or d < bd) then ownId, bd, ownOff = tostring(k.id or ""), d, add(kp, mul(pos, -1)) ownB = toBody(w, u, ownOff) end
        end
      end
      if ownId then note(string.format("OWN ship on radar: id %s, radar centre %.1f %.1f %.1f from the pose", ownId, ownOff.x, ownOff.y, ownOff.z)) end
    end
    if stage == "BOOST" then
      local hop = MODE == "HOP" or MODE == "ABORT"
      local vyB = hop and math.min(C.BOOST_VY, math.sqrt(2 * 0.7 * C.GRAV * math.max(C.HOP_H - h, 0))) or (COLD and math.max(C.POP_VY, 1.5 * C.GRAV) or C.GO_VY)
      if h <= 0.3 then
        if boostT > 0.5 then Ib = Ib + C.LIFT_RAMP * dt end
      else
        Ib = Ib * (1 - math.min(1, dt / 0.5))
        thrSum = thrSum + P.thr * dt
      end
      local aCmd = clamp(C.BOOST_K * (vyB - vel.y), -0.8 * C.GRAV, hop and C.BOOST_ACC or C.GO_ACC)
      P.thr = clamp((C.GRAV + aCmd) / (tacc * math.max(nose.y, 0.5)) + Ib, 0.03, C.BOOST_THR)
      boostT = boostT + dt
      if boostT > C.NO_LIFT_T and h < 0.5 then
        allOff()
        note("NO LIFTOFF (empty, docked or too heavy?)")
        save("NO LIFTOFF")
        return
      end
      if h > 0.3 and not vy0 then vy0, vyT0 = vel.y, boostT end
      local k = st - C.ID_SETTLE
      for i = 1, steerN do P.noz[i] = 0 end
      if not waitTurn and not gI and k >= 0 then
        local fin = false
        if apiA and idI == 1 then
          for i = 1, steerN do
            A[i] = apiA[i]
            note(string.format("NOZZLE %d (API, no pulse): pitch %+.2f  roll %+.2f  yaw %+.2f rad/s2", i, A[i].x, A[i].y, A[i].z))
          end
          idI, st, w0, fin = steerN + 1, C.ID_SETTLE - 0.05, nil, true
        else
        if not w0 then w0 = omr end
        if not P.idPow then
          P.idPow = idI == 1 and C.ID_POWER_FIRST or C.ID_POWER
          for i = 1, idI - 1 do
            local m = math.sqrt(A[i].x * A[i].x + A[i].z * A[i].z)
            if m > 1e-6 then P.idPow = math.min(P.idPow, C.ID_DW / (m * C.ID_T)) end
          end
          P.idPow = math.max(P.idPow, C.ID_POWER_MIN)
        end
        if k < C.ID_T then P.noz[idI] = P.idPow end
        if k >= C.ID_T + C.ID_GAP then
          local s = 1 / (P.idPow * C.ID_T)
          P.idPow = nil
          A[idI] = { x = (omr.x - w0.x) * s, y = (omr.y - w0.y) * s, z = (omr.z - w0.z) * s }
          note(string.format("NOZZLE %d: pitch %+.2f  roll %+.2f  yaw %+.2f rad/s2", idI, A[idI].x, A[idI].y, A[idI].z))
          idI, st, w0 = idI + 1, C.ID_SETTLE - 0.05, nil
          fin = idI > steerN
        end
        end
        if fin then do
            local okx, okz = false, false
            for i = 1, steerN do
              if math.abs(A[i].x) > C.ID_MIN then okx = true end
              if math.abs(A[i].z) > C.ID_MIN then okz = true end
            end
            if not (okx and okz) then
              A = nil
              note("STEERING MAP INCOMPLETE: landing straight down")
              stage, st, MODE = "SINK", 0, "ABORT"
            elseif COLD and MODE ~= "DOCK" then
              waitTurn = true
              note("GIMBAL test skipped (" .. (COLD and "COLD launch" or "DOCK") .. "): RCS steering only")
            elseif eng.noGimbal then
              waitTurn = true
              note("GIMBAL not available (engine via ship API): RCS steering only")
            else
              gI, st, w0 = 1, 0, nil
            end
          end
        end
      end
      if gI and not waitTurn and tilt > C.G_ID_TILT then
        gI, G, waitTurn, P.gx, P.gy = nil, false, true, 0, 0
        note(string.format("GIMBAL test stopped: tilt %.0f deg, RCS steering only", tilt))
      end
      if gI and not waitTurn then
        local shortG = MODE == "DOCK"
        local gT, gGap = shortG and C.G_ID_T_S or C.G_ID_T, shortG and C.G_ID_GAP_S or C.G_ID_GAP
        local kg = st - (shortG and C.G_SETTLE_S or C.ID_SETTLE)
        P.gx, P.gy = 0, 0
        if kg >= 0 then
          if not w0 then w0, gThr, rI = omr, 0, { x = 0, z = 0 } end
          local ax2, sg = math.ceil(gI / 2), gI % 2 == 1 and 1 or -1
          if kg < gT then
            if ax2 == 1 then P.gx = sg * C.G_ID else P.gy = sg * C.G_ID end
            gThr = gThr + P.thr * dt
          end
          if kg >= gT + gGap then
            local sc = sg / (2 * C.G_ID * math.max(gThr, 1e-3))
            if sg > 0 then Mg[ax2] = { x = 0, z = 0 } end
            Mg[ax2].x, Mg[ax2].z = Mg[ax2].x + (omr.x - w0.x - rI.x) * sc, Mg[ax2].z + (omr.z - w0.z - rI.z) * sc
            if sg < 0 then note(string.format("GIMBAL %s: pitch %+.1f  yaw %+.1f rad/s2 per unit gimbal at full throttle", ax2 == 1 and "X" or "Y", Mg[ax2].x, Mg[ax2].z)) end
            gI, st, w0 = gI + 1, 0, nil
            if gI > 4 then
              local det = Mg[1].x * Mg[2].z - Mg[2].x * Mg[1].z
              local m1, m2 = math.sqrt(Mg[1].x ^ 2 + Mg[1].z ^ 2), math.sqrt(Mg[2].x ^ 2 + Mg[2].z ^ 2)
              G = m1 > C.G_MIN and m2 > C.G_MIN and math.abs(det) > 0.3 * m1 * m2 and math.max(m1, m2) < C.G_RATIO * math.min(m1, m2)
              note(G and "GIMBAL steering ON (slow part), RCS fast part" or "GIMBAL map weak or skewed: RCS steering only")
              waitTurn, gA.x, gA.y = true, 0, 0
            end
          end
        end
      end
      if waitTurn and boostT >= C.BOOST_T and vy0 and (hop or (COLD and h >= C.POP_H and vel.y >= C.COAST_NEED * C.GRAV) or (not COLD and h >= (MODE == "DOCK" and C.DOCK_GO_H or C.GO_H))) then
        local tb = math.max(boostT - vyT0, 0.2)
        tacc = clamp(((vel.y - vy0) / tb + C.GRAV) / math.max(thrSum / tb, 0.02), C.GRAV * 1.2, 400)
        note(string.format("THRUST %.1f m/s2 at full throttle (hover %.2f), height +%.0f, climbing %.0f m/s (t %.1f)", tacc, C.GRAV / tacc, h, vel.y, T))
        if MODE == "HOP" then
          stage, st, Iv = "TRANSFER", 0, 0
          netY = start.y + C.HOP_H
        elseif COLD then
          stage, st = "COAST", 0
          note(string.format("COAST: engine off, pointing at the target (t %.1f)", T))
        else
          stage, st = "TURN", 0
        end
      end
      cmd = { x = 0, y = 1, z = 0 }
    elseif stage == "CHASE" or (MODE == "DOCK" and stage == "COAST") then
      local best, bd
      if ownB then ownOff = rotate(w, u, ownB) end
      local me = add(pos, ownOff)
      for _, k in pairs(P.tracks or {}) do
        if type(k) == "table" and (tostring(k.entityType):lower():find("ship", 1, true) or tostring(k.category):upper() == "SABLE") then
          local kp, kid = v3(k.position), tostring(k.id or "")
          local d = math.sqrt((kp.x - me.x) ^ 2 + (kp.y - me.y) ^ 2 + (kp.z - me.z) ^ 2)
          local ok = kid ~= ownId
          if tgtId then ok = kid == tgtId
          elseif not C.RADAR_LAUNCH then ok = false
          elseif DOCK_ID then ok = kid:sub(1, #DOCK_ID) == DOCK_ID
          elseif not ownId then ok = d > C.OWN_R end
          if ok and (not bd or d < bd) then best, bd = k, d end
        end
      end
      local src
      if best then
        local kp = v3(best.position)
        if not tgtId then
          tgtId = tostring(best.id or "")
          note(string.format("TARGET locked: id %s, %.0f blocks away (t %.1f)", tgtId, bd, T))
        end
        if not radarHas then
          radarHas = true
          note(string.format("OWN RADAR has the target, %.0f blocks (t %.1f)", bd, T))
        end
        local rvv = best.velocity
        P.vRaw = type(rvv) == "table" and mul(v3(rvv), 20) or nil
        if not tgtP or src0 ~= "radar" then
          -- source switch (boat link -> own radar) or first fix: restart the alpha-beta filter on the fresh radar
          -- sample with zero residual, so a BoatRadar/plane_radar offset never reads as a velocity spike
          if tgtP and src0 then
            local bx = add(tgtP, mul(tgtV, T - tgtT))
            local jv = add(kp, mul(bx, -1))
            local spd = math.sqrt(dot(tgtV, tgtV))
            local al = spd > 1 and dot(jv, tgtV) / spd or 0
            local cr = math.sqrt(math.max(dot(jv, jv) - al * al, 0))
            note(string.format("FILTER RESET: %s -> radar, jump %.1f blocks (dx %.0f dy %.0f dz %.0f, along %+.1f = %+.2f s, across %.1f, boat msg %.1f s old, boat speed %.0f) (t %.1f)", src0, math.sqrt(dot(jv, jv)), jv.x, jv.y, jv.z, al, spd > 1 and al / spd or 0, cr, P.linkAge or -1, spd, T))
          end
          if tgtP and src0 == "boat" and C.BOAT_BIAS then
            local bn = add(tgtP, mul(tgtV, T - tgtT))
            local b = add(add(kp, mul(bn, -1)), P.bBias or { x = 0, y = 0, z = 0 })
            local bm = math.sqrt(dot(b, b))
            if bm > C.BIAS_MAX then b = mul(b, C.BIAS_MAX / bm) end
            P.bBias = b
            note(string.format("BOAT OFFSET now %.0f %.0f %.0f (t %.1f)", b.x, b.y, b.z, T))
          end
          tgtP, tgtT, tgtV = kp, T, P.vRaw or { x = 0, y = 0, z = 0 }
          aT, tvPrev, tvT, src0 = { x = 0, y = 0, z = 0 }, nil, T, "radar"
        elseif (kp.x - tgtP.x) ^ 2 + (kp.y - tgtP.y) ^ 2 + (kp.z - tgtP.z) ^ 2 > 1e-8 then
          local dtp = T - tgtT
          if C.ABG > 0 and src0 == "radar" and dtp > 0.02 and dtp < 1 then
            local xp = add(add(tgtP, mul(tgtV, dtp)), mul(aT, 0.5 * dtp * dtp))
            local r = add(kp, mul(xp, -1))
            tgtP = add(xp, mul(r, C.ABG_A))
            tgtV = add(add(tgtV, mul(aT, dtp)), mul(r, C.ABG_B / dtp))
            aT = add(aT, mul(r, 2 * C.ABG_G / (dtp * dtp)))
            local am = math.sqrt(dot(aT, aT))
            if am > C.TA_MAX then aT = mul(aT, C.TA_MAX / am) end
            tgtT, tvPrev, tvT = T, tgtV, T
          else
            if dtp > 0.02 then
              local f = math.min(1, dtp / C.TV_TAU)
              tgtV = add(tgtV, mul(add(mul(add(kp, mul(tgtP, -1)), 1 / dtp), mul(tgtV, -1)), f))
            end
            tgtP, tgtT = kp, T
          end
          src0 = "radar"
        end
        src, radT = "radar", T
      elseif radarHas and tgtP and T - radT < C.RADAR_HOLD then
        src = "radar (held)"
      end
      if not src then
        local lm, la = readLink()
        if lm and not (la < C.LINK_AGE and (not tgtId or tostring(lm.id) == tgtId)) and T - (P.rejT or -99) > C.LINK_NOTE_DT then
          P.rejT = T
          note(string.format("BOAT LINK ignored: msg %s, %.1f s old, ship %s%s (t %.1f)", tostring(lm.seq), la, tostring(lm.id):sub(1, 8), (tgtId and tostring(lm.id) ~= tgtId) and " (not the locked target)" or "", T))
        elseif not lm and T - (P.rejT or -99) > C.LINK_NOTE_DT then
          P.rejT = T
          note(string.format("BOAT LINK: no %s file (t %.1f)", C.LINK_FILE, T))
        end
        if lm and la < C.LINK_AGE and (not tgtId or tostring(lm.id) == tgtId) then
          tgtId = tgtId or tostring(lm.id or "")
          tgtP, tgtT = add(v3(lm.p), P.bBias or { x = 0, y = 0, z = 0 }), T - la
          P.linkAge = la
          tgtV = v3(type(lm.v) == "table" and lm.v or { 0, 0, 0 })
          src, src0 = "boat", "boat"
        end
      end
      if src ~= "radar" then P.vRaw = nil end
      if src then lostT = 0 else lostT = lostT + dt end
      if tgtV and tvPrev and (tgtV.x ~= tvPrev.x or tgtV.y ~= tvPrev.y or tgtV.z ~= tvPrev.z) then
        local dtv = T - tvT
        if dtv > 0.05 then
          local f = math.min(1, dtv / C.TA_TAU)
          aT = add(aT, mul(add(mul(add(tgtV, mul(tvPrev, -1)), 1 / dtv), mul(aT, -1)), f))
          local am = math.sqrt(dot(aT, aT))
          if am > C.TA_MAX then aT = mul(aT, C.TA_MAX / am) end
          tvPrev, tvT = tgtV, T
        end
      elseif tgtV and not tvPrev then
        tvPrev, tvT = tgtV, T
      end
      if src ~= lastSrc then
        note(string.format("GUIDANCE: %s (t %.1f)", src or "none", T))
        lastSrc = src
      end
      if tgtP and lostT < C.LOST_WAIT then
        local age = math.min(T - tgtT + C.TGT_LAG, C.APN_T)
        if src then P.om = turnRate(P.hist, T, P.vRaw or tgtV, src == "boat" and "boat" or "radar") end
        local pp = add(add(tgtP, turnPath(P.vRaw or tgtV, P.om, T - tgtT + C.TGT_LAG)), mul(aT, 0.5 * age * age))
        local tip = add(me, mul(nose, C.NOSE_TIP))
        local eT = add(pp, mul(tip, -1))
        local emT = math.sqrt(dot(eT, eT))
        local e = add(pp, mul(me, -1))
        local em = math.sqrt(dot(e, e))
        local rv = add(vel, mul(tgtV, -1))
        local rvm = math.sqrt(dot(rv, rv))
        dockE = math.min(dockE, emT)
        local L = unit(e)
        local vc = dot(rv, L)
        finalRam = vc > 1 and em / vc < C.FINAL_T and h > C.FINAL_MIN_H
        local vp = add(rv, mul(L, -vc))
        local Qc = mul(vp, -math.max(C.DOCK_KP, C.DOCK_N * math.max(vc, 1) / math.max(em, 1)))
        local tgo = em / math.max(vc, C.TGO_VMIN)
        local ta = math.min(tgo, C.APN_T)
        local aTp = add(aT, mul(L, -dot(aT, L)))
        Qc = add(Qc, mul(aTp, C.APN_K * C.DOCK_N * 0.5 * ta * ta / math.max(tgo * tgo, 0.01)))
        local stopH = vel.y < 0 and (vel.y * vel.y) / (2 * C.PULL_A * math.max(tacc - C.GRAV, 1)) + C.DOCK_FLOOR + (-vel.y) * C.PULL_TFLIP * (1 - nose.y) / 2 or C.DOCK_FLOOR
        local pull = h < stopH and vel.y < 0 and not (emT < C.RUN_PULL_R and (P.err or 180) < C.RUN_PULL_ERR and pp.y > start.y + C.RUN_PULL_PAD)
        P.pull = pull and h > C.PULL_MIN_H
        if pull then
          if not pullNoted then note(string.format("PULL UP: falling %.0f m/s at +%.0f (t %.1f)", -vel.y, h, T)) pullNoted = true end
          Qc = { x = Qc.x * 0.3, y = math.max(Qc.y, 0) - C.K_RUN * vel.y + (tacc - C.GRAV), z = Qc.z * 0.3 }
        elseif h > stopH + 10 then
          pullNoted = false
        end
        local qm = math.sqrt(dot(Qc, Qc))
        local qlim = 0.9 * tacc - C.GRAV
        if qm > qlim then Qc = mul(Qc, qlim / qm) end
        local Q = add(Qc, { x = 0, y = C.GRAV, z = 0 })
        if pull then
          local Lf = L.y < 0 and unit({ x = L.x, y = 0, z = L.z }) or L
          local qPar = dot(Q, Lf)
          local qPerp = add(Q, mul(Lf, -qPar))
          local aL = -qPar + math.sqrt(math.max(tacc * tacc - dot(qPerp, qPerp), 0))
          W = add(mul(Lf, qPar + aL), qPerp)
        else
          local vF = P.vRaw and add(mul(P.vRaw, C.RAD_VEL_W), mul(tgtV, 1 - C.RAD_VEL_W)) or tgtV
          local aim = predictFuturePosition(pp, vF, tip, vel)
          local R = add(aim, mul(tip, -1))
          local Lt = unit(R)
          -- thrust-only vehicle: steer the velocity, not just the nose. Along the lead line hold VMAX_CHASE closing,
          -- across it null the drift (gain rises as range drops, like DOCK_N).
          local rR = math.sqrt(dot(R, R))
          local vr = add(vel, mul(vF, -1))
          local vpar = dot(vr, Lt)
          local vperp = add(vr, mul(Lt, -vpar))
          local kl = math.max(C.LAT_K, C.TPN_N * math.max(vpar, C.TPN_VCMIN) / math.max(rR, 1))
          local aperp = mul(vperp, -kl)
          local apm = math.sqrt(dot(aperp, aperp))
          if apm > 0.9 * tacc then aperp = mul(aperp, 0.9 * tacc / apm) end
          local W0 = add(aperp, { x = 0, y = C.GRAV, z = 0 })
          local b0 = dot(W0, Lt)
          local apar = math.max(-b0 + math.sqrt(math.max(tacc * tacc - dot(W0, W0) + b0 * b0, 0)), C.PAR_MIN)
          if vpar > C.VMAX_CHASE then apar = clamp(C.PAR_K * (C.VMAX_CHASE - vpar), C.PAR_MIN, C.TPN_CLOSE) end
          W = add(mul(Lt, apar), W0)
          if C.ICPT then
            local gv = { x = 0, y = C.GRAV, z = 0 }
            local uP = P.icU or Lt
            local ug = dot(uP, gv)
            local Aav = -ug + math.sqrt(math.max(tacc * tacc - C.GRAV * C.GRAV + ug * ug, 1))
            if preSpeed and speed > C.ICPT_VK and dt > 0.02 then
              local vu = mul(vel, 1 / speed)
              local kNow = (P.thr * tacc * dot(nose, vu) - C.GRAV * vu.y - (speed - preSpeed) / dt) / speed
              P.kC = P.kC + (clamp(kNow, 0, 2) - P.kC) * math.min(1, dt / C.KE_TAU)
            end
            local tI, u = intercept(add(pp, mul(tip, -1)), vF, vel, Aav, clamp(P.kC, C.ICPT_KMIN, C.ICPT_KMAX), P.om)
            local Lc = unit(add(pp, mul(tip, -1)))
            if tI and dot(u, Lc) < C.ICPT_BACK and dot(add(vel, mul(vF, -1)), Lc) > 0 then tI = nil end
            if tI then
              -- Use the fresh intercept direction u, not the stale P.icU.
              -- (P.icU was set to the previous call's u; reusing it here
              -- made the drone circle the target instead of cutting in.)
              P.icU = u
              ug = dot(u, gv)
              Aav = -ug + math.sqrt(math.max(tacc * tacc - C.GRAV * C.GRAV + ug * ug, 1))
              W = add(mul(u, Aav), gv)
              if tI < C.ICPT_HOLD and P.Wh then W = P.Wh else P.Wh = W end
            end
          end
        end
        if emT < C.ORBIT_R and math.abs(vc) < C.ORBIT_VC and (P.err or 0) > C.ORBIT_ERR and not P.runout then P.orbT = (P.orbT or 0) + dt else P.orbT = 0 end
        if P.orbT > C.ORBIT_T then
          P.orbT = 0
          note(string.format("ORBIT: circling %.0f from your centre at %.0f m/s, running out to re-attack (t %.1f)", emT, speed, T))
          if TEST then note(string.format("TRIAL %d RESULT: miss (orbit), closest %.1f from the centre (t %.1f)", P.trial, math.min(passMin, emT), T)) end
          P.runout = true
        end
        if P.runout and not pull then
          local aw = { x = me.x - pp.x, y = 0, z = me.z - pp.z }
          local am = math.sqrt(aw.x * aw.x + aw.z * aw.z)
          aw = am > 1 and mul(aw, 1 / am) or { x = 1, y = 0, z = 0 }
          local ay = clamp(C.TEST_KH * (pp.y + C.TEST_DY - me.y) - C.TEST_KVY * vel.y, -C.UP_MAX, C.UP_MAX)
          W = add(mul(aw, C.TEST_AH), { x = 0, y = C.GRAV + ay, z = 0 })
          if emT > (TEST and C.TEST_RUNOUT or C.ORBIT_RUNOUT) then
            P.runout = false
            reAtt, passMin, dockE = false, 1000, 1000
            if TEST then
              P.trial = P.trial + 1
              note(string.format("TRIAL %d: attack from %.0f blocks (t %.1f)", P.trial, emT, T))
            else
              note(string.format("RE-ATTACK from %.0f blocks (t %.1f)", emT, T))
            end
          end
        end
        if passMin < C.MISS_R and emT > passMin + C.MISS_GROW and vc < 0 and not reAtt then
          note(string.format("PASSED %.1f from your centre: turning back for another ram, drag %.2f (t %.1f)", passMin, P.kC, T))
          reAtt = true
          if TEST and not P.runout then
            note(string.format("TRIAL %d RESULT: miss, closest %.1f from the centre (t %.1f)", P.trial, passMin, T))
            P.runout, P.missT = true, T
          end
        end
        passMin = math.min(passMin, emT)
        if emT > C.MISS_R + C.MISS_GROW and vc > 0 then reAtt, passMin = false, 1000 end
        local rv2 = dot(rv, rv)
        local tca = rv2 > 1e-6 and clamp(dot(eT, rv) / rv2, 0, math.max(C.LATCH_LEAD, C.RUN_LATCH_T)) or 0
        local cpa = add(eT, mul(rv, -tca))
        local dockR = DOCK_SIZE and math.max(C.SHIP_R, DOCK_SIZE / 2) or C.SHIP_R
        local cpaD = math.sqrt(dot(cpa, cpa))
        local near = emT <= dockR + C.RUN_LATCH_R or (vc > 1 and emT / vc <= C.RUN_LATCH_T and cpaD <= dockR + C.RUN_LATCH_R + C.LATCH_CPA_M)
        lastEm = emT
        P.rel = eT
        if emT < C.LATCH_HIT_R and preSpeed and preSpeed - speed > C.IMPACT_DV then
          latchHold = C.LATCH_HOLD
          note(string.format("IMPACT (%.0f -> %.0f m/s, nose %.1f from your centre): dock ON (t %.1f)", preSpeed, speed, emT, T))
          if TEST and not P.runout then
            note(string.format("TRIAL %d RESULT: HIT at %.0f m/s, nose %.1f from the centre (t %.1f)", P.trial, preSpeed, emT, T))
            P.runout = true
          elseif TEST and P.missT and T - P.missT <= C.TEST_FIX_T then
            note(string.format("TRIAL %d RESULT corrected: HIT at %.0f m/s, nose %.1f from the centre (t %.1f)", P.trial, preSpeed, emT, T))
            P.missT = nil
          end
        end
        if emT < C.LATCH_HIT_R and rvm < C.TOUCH_V then latchHold = math.max(latchHold, 0.5) end
        if near then latchHold = math.max(latchHold, C.LATCH_MIN) end
        if latchHold > 0 then near, latchHold = true, latchHold - dt end
        if near and not P.latch then note(string.format((TEST and "WOULD " or "") .. "DOCK ON: nose %.1f from your centre, %.1f at closest, closing %.0f m/s, drag %.2f (t %.1f)", emT, math.sqrt(dot(cpa, cpa)), rvm, P.kC, T)) end
        P.latch = near
      else
        P.pull = false
        W = { x = -0.5 * vel.x, y = C.GRAV - 0.8 * vel.y, z = -0.5 * vel.z }
        if lostT >= C.LOST_LAND then
          P.latch = false
          note(string.format("TARGET LOST for %.0f s: landing (t %.1f)", lostT, T))
          stage, st, MODE = "STOP", 0, "ABORT"
        end
      end
      if stage == "COAST" then
        local aim = unit(W)
        cmd = turnToward(cmd, aim, math.rad(C.TURN_RATE) * dt)
        P.thr = 0
        local err = math.deg(math.acos(clamp(dot(nose, aim), -1, 1)))
        local why = err < C.COLD_ERR and "aimed" or ((h < C.RELIGHT_H and vel.y < 0) and "SAFETY RELIGHT (too low)" or (st > C.COAST_MAX and "coast time limit" or nil))
        W = nil
        if why then
          stage, st = "CHASE", 0
          note(string.format("CHASE: full power ram, %s, %.0f deg off, height +%.1f, closest %.0f (t %.1f)", why, err, h, dockE, T))
          note(string.format("CLOCK: t 0 = epoch %.0f ms%s", t0 * 1000, TEST and ", TEST mode (dock stays off), TRIAL 1" or ""))
        end
      end
      if stage == "CHASE" and P.latch and not TEST and src and P.rel and lastEm < C.LATCH_HIT_R then
        local dr = P.still0 and add(P.rel, mul(P.still0, -1))
        if dr and dot(dr, dr) < C.DOCK_STILL_R ^ 2 then P.stillT = P.stillT + dt else P.still0, P.stillT = P.rel, 0 end
      else
        P.still0, P.stillT = nil, 0
      end
      if P.stillT >= C.DOCK_STILL_T then
        allOff()
        note(string.format("DOCKED: holding on to the ship for %.1f s, latch stays on (t %.1f)", P.stillT, T))
        save("DOCKED")
        return
      end
      if P.mass and mass and P.mass > mass * (1 + C.DOCK_MASS) then
        allOff()
        note(string.format("DOCKED: mass %.1f -> %.1f, latch stays on (t %.1f)", mass, P.mass, T))
        save("DOCKED")
        return
      end
    elseif stage == "RUNIN" or stage == "SKIM" then
      if stage == "RUNIN" then
        local L = unit({ x = TGT.x - pos.x, y = TGT.y - pos.y, z = TGT.z - pos.z })
        local vp = add(vel, mul(L, -dot(vel, L)))
        local Q = add(mul(vp, -C.K_RUN), { x = 0, y = C.GRAV, z = 0 })
        local qm = math.sqrt(dot(Q, Q))
        if qm > 0.9 * tacc then Q = mul(Q, 0.9 * tacc / qm) end
        local qPar = dot(Q, L)
        local qPerp = add(Q, mul(L, -qPar))
        local aL = -qPar + math.sqrt(math.max(tacc * tacc - dot(qPerp, qPerp), 0))
        W = add(mul(L, qPar + aL), qPerp)
      else
        local hvd = vh > 1 and { x = vel.x / vh, y = 0, z = vel.z / vh } or dir
        local r = math.rad(C.SKIM_EL)
        W = mul(unit(add(mul(hvd, math.cos(r)), { x = 0, y = math.sin(r), z = 0 })), tacc)
        if st > C.SKIM_T then
          allOff()
          note(string.format("SKIM done: engine off, %.0f m/s (t %.1f)", speed, T))
          save("SPLASHED")
          return
        end
      end
    elseif stage == "DROP" then
      if dropA < C.DROP_DONE then
        dropA = math.min(dropA + C.FLIP_RATE * dt, 270)
        local r = math.rad(dropA)
        cmd = unit(add(mul(fwdB, math.cos(r)), { x = 0, y = math.sin(r), z = 0 }))
        P.thr = 0
      else
        local aDown = C.GRAV + C.DIVE_PUSH
        local hh = math.max(pos.y - TGT.y, 0)
        local tgo = math.max((vel.y + math.sqrt(vel.y * vel.y + 2 * aDown * hh)) / aDown, 0.3)
        local ax, az = 0, 0
        if tgo > C.DIVE_STRAIGHT_T then
          ax = clamp(2 * (TGT.x - pos.x - vel.x * tgo) / (tgo * tgo), -C.H_DIVE, C.H_DIVE)
          az = clamp(2 * (TGT.z - pos.z - vel.z * tgo) / (tgo * tgo), -C.H_DIVE, C.H_DIVE)
        end
        W = { x = ax, y = -C.DIVE_PUSH, z = az }
      end
    elseif stage == "COAST" or stage == "BURN" then
      local el = math.max(math.rad(C.COLD_EL_MIN), math.asin(clamp(C.GRAV / tacc, 0, 1)) + math.rad(C.COLD_EL_ADD))
      local aim = dh > 1 and unit(add(mul(dir, math.cos(el)), { x = 0, y = math.sin(el), z = 0 })) or { x = 0, y = 1, z = 0 }
      if stage == "COAST" then
        cmd = turnToward(cmd, aim, math.rad(C.TURN_RATE) * dt)
        P.thr = 0
        local err = math.deg(math.acos(clamp(dot(nose, aim), -1, 1)))
        local why = err < C.COLD_ERR and "aimed" or ((h < C.RELIGHT_H and vel.y < 0) and "SAFETY RELIGHT (too low)" or (st > C.COAST_MAX and "coast time limit" or nil))
        if why then
          stage, st = "BURN", 0
          note(string.format("BURN: full power, %s, %.0f deg off, height +%.1f (t %.1f)", why, err, h, T))
        end
      else
        if math.deg(math.acos(clamp(dot(nose, aim), -1, 1))) < C.BURN_OK then W = mul(aim, tacc) else W = { x = 0, y = C.GRAV + 10, z = 0 } end
        if pos.y >= cruiseY - C.LOW_ALT then
          stage, st = "CRUISE", 0
          note(string.format("CRUISE: %.0f blocks to go, %.0f m/s, height +%.0f (t %.1f)", dh, speed, h, T))
          save("CRUISE")
        end
      end
    elseif stage == "TURN" then
      local el = math.asin(clamp(C.GRAV / tacc, 0, 1)) + math.rad(C.TURN_EL)
      local want = unit(add(mul(dir, math.cos(el)), { x = 0, y = math.sin(el), z = 0 }))
      cmd = turnToward(cmd, want, math.rad(C.TURN_RATE) * dt)
      P.thr = clamp((C.GRAV + clamp(-C.KVZ * vel.y, -5, C.UP_MAX)) / (tacc * math.max(nose.y, C.TURN_MIN_NY)), 0, 1)
      if math.deg(math.acos(clamp(dot(nose, want), -1, 1))) < C.TURN_ERR or (vel.y < 0 and h < C.TURN_SAFE_H) or st > C.TURN_MAX_T then
        stage, st = "CRUISE", 0
        note(string.format("CRUISE: full power, %.0f blocks to go (t %.1f)", dh, T))
        save("CRUISE")
      end
    elseif stage == "CRUISE" then
      if prevVh and vh > 20 and st > 2 then
        local fwdN = vh > 1 and (nose.x * vel.x + nose.z * vel.z) / vh or 0
        local kNow = (P.thr * tacc * fwdN - (vh - prevVh) / dt) / vh
        kE = kE + (clamp(kNow, 0, 3) - kE) * math.min(1, dt / C.KE_TAU)
      end
      local altE = pos.y - cruiseY
      Iz = clamp(Iz - C.KIZ * altE * dt, -4, 4)
      local aY = C.GRAV + clamp(-C.KZ * altE - C.KVZ * vel.y, -5, C.UP_MAX) + Iz
      local side = { x = -dir.z, y = 0, z = dir.x }
      local hd = add(dir, mul(side, clamp(-C.KSIDE * dot(vel, side) / math.max(vh, 10), -0.5, 0.5)))
      local room = math.sqrt(math.max(tacc * tacc - aY * aY, 0))
      room = math.min(room, math.max(0, 0.5 * (C.V_CRUISE - vh) + C.DRAG_K * vh))
      W = add(mul(unit(hd), room), { x = 0, y = aY, z = 0 })
      if MODE == "SPLASH" then
        if dh <= hT / math.tan(math.rad(C.SPLASH_ANGLE)) + speed * C.RUN_LEAD then
          stage, st = "RUNIN", 0
          note(string.format("RUN-IN: full power at the water, %.0f blocks, %.0f m/s, +%.0f (t %.1f)", dh, speed, hT, T))
        end
      else
        vArc = MODE == "ARC" and math.sqrt(2 * C.GRAV * math.max(hT, 1)) / math.tan(math.rad(C.ARC_ANGLE)) or 0
        local coast = MODE == "ARC" and vArc * math.sqrt(2 * math.max(hT, 1) / C.GRAV) or 0
        local aRet = C.RETRO_PLAN * math.sqrt(math.max((C.RETRO_THR * tacc) ^ 2 - C.GRAV ^ 2, 1))
        local k = clamp(kE, 0.01, 2)
        local v1 = vh * math.exp(-k * C.FLIP_T)
        local d1 = (vh - v1) / k
        local d2 = math.max((v1 - vArc) / k - aRet / (k * k) * math.log((aRet + k * v1) / (aRet + k * math.min(vArc, v1))), 0)
        local dBrake = d1 + d2 + coast + C.BRAKE_MARGIN
        if MODE == "ARC" then dBrake = math.max(vh * vh - vArc * vArc, 0) / (2 * C.ARC_BRAKE_A) + vh * C.ARC_FLIP_T + coast + C.ARC_MARGIN end
        if dh <= dBrake then
          stage, st = "BRAKE", 0
          fwdB = vh > 1 and { x = vel.x / vh, y = 0, z = vel.z / vh } or dir
          flipA = NETLIKE and math.deg(atan2(nose.y, dot(nose, fwdB))) or nil
          note(string.format("BRAKE at %.0f blocks, %.0f m/s (to %.0f m/s), drag %.2f /s (t %.1f)", dh, vh, vArc, kE, T))
        end
      end
    elseif stage == "BRAKE" then
      local altE = pos.y - (NETLIKE and math.max(cruiseY, netY) or cruiseY)
      local aY = C.GRAV + clamp(-C.KZ * altE - C.KVZ * vel.y, -5, C.UP_MAX)
      local hv = { x = vel.x, y = 0, z = vel.z }
      local side = math.sqrt(math.max((C.RETRO_THR * tacc) ^ 2 - aY * aY, 0))
      local br = math.min(side, C.K_RETRO * math.max(vh - vArc, 0))
      if MODE == "ARC" then br = math.min(C.KBR * vh, aY * math.tan(math.rad(C.BRAKE_TILT))) end
      W = add(vh > 0.1 and mul(hv, -br / vh) or { x = 0, y = 0, z = 0 }, { x = 0, y = aY, z = 0 })
      if flipA and MODE == "DIVE" then
        local retroA = 180 - math.deg(atan2(aY, math.max(br, 0.1)))
        if flipA < retroA or vh < C.DROP_V then flipA = math.min(flipA + C.FLIP_RATE * dt, 270) end
        local r = math.rad(flipA)
        flipCmd = unit(add(mul(fwdB, math.cos(r)), { x = 0, y = math.sin(r), z = 0 }))
        if flipA >= C.DROP_DONE then
          stage, st, dropA = "DROP", 0, flipA
          flipA, flipCmd = nil, nil
          note(string.format("DIVE: nose down at +%.0f, %.0f blocks off, %.0f m/s, steering to the slime (t %.1f)", pos.y - TGT.y, dh, speed, T))
        end
      elseif flipA then
        local endA = 180 - math.deg(atan2(aY, math.max(br, 0.1)))
        flipA = math.min(flipA + C.FLIP_RATE * dt, endA)
        local r = math.rad(flipA)
        flipCmd = unit(add(mul(fwdB, math.cos(r)), { x = 0, y = math.sin(r), z = 0 }))
        W = { x = 0, y = aY, z = 0 }
        if (flipA >= endA and math.deg(math.acos(clamp(dot(nose, flipCmd), -1, 1))) < C.FLIP_DONE) or vh < C.FLIP_END_V then
          flipA, flipCmd = nil, nil
          note(string.format("RETRO burn at %.0f m/s, %.0f blocks (t %.1f)", vh, dh, T))
        end
      end
      if MODE == "ARC" then
        local ix, iz = impact(pos, vel)
        local reach = (ix - pos.x) * dir.x + (iz - pos.z) * dir.z
        if reach >= dh then
          stage, st = "DIVE", 0
          note(string.format("DIVE (coast) at %.0f blocks, %.0f m/s, +%.0f over target (t %.1f)", dh, speed, hT, T))
        elseif vh <= vArc + 2 then
          stage, st = "APPROACH", 0
          note(string.format("APPROACH at %.0f m/s, %.0f blocks (t %.1f)", vh, dh, T))
        end
      elseif MODE == "DIVE" and stage == "BRAKE" and not flipA then
        stage, st = "DROP", 0
        fwdB = fwdB or dir
        dropA = math.deg(atan2(nose.y, dot(nose, fwdB)))
        if dropA < 0 then dropA = dropA + 360 end
      elseif MODE ~= "DIVE" and vh < C.TRANSFER_V * 3 then
        stage, st = "TRANSFER", 0
        note(string.format("TRANSFER: %.0f blocks from the net (t %.1f)", dh, T))
      end
    elseif stage == "APPROACH" then
      local altE = pos.y - cruiseY
      Iz = clamp(Iz - C.KIZ * altE * dt, -4, 4)
      local aY = C.GRAV + clamp(-C.KZ * altE - C.KVZ * vel.y, -5, C.UP_MAX) + Iz
      local aH = mul(add(mul(dir, vArc), mul({ x = vel.x, y = 0, z = vel.z }, -1)), C.KVH)
      local aHm = math.sqrt(dot(aH, aH))
      local room = math.min(math.sqrt(math.max(tacc * tacc - aY * aY, 0)), aY * math.tan(math.rad(C.BRAKE_TILT)))
      if aHm > room then aH = mul(aH, room / aHm) end
      W = add(aH, { x = 0, y = aY, z = 0 })
      local ix, iz = impact(pos, vel)
      if (ix - pos.x) * dir.x + (iz - pos.z) * dir.z >= dh then
        stage, st = "DIVE", 0
        note(string.format("DIVE (coast) at %.0f blocks, %.0f m/s, +%.0f over target (t %.1f)", dh, speed, hT, T))
      end
    elseif stage == "DIVE" then
      local ix, iz, tgo = impact(pos, vel)
      local m = { x = TGT.x - ix, y = 0, z = TGT.z - iz }
      local aC = mul(m, C.K_CORR * 2 / math.max(tgo, 0.6) ^ 2)
      local am = math.sqrt(dot(aC, aC))
      if am > tacc then aC = mul(aC, tacc / am) am = tacc end
      local holdT = MODE == "ARC" and C.ARC_NOSE_T or C.HOLD_TGO
      if am > C.CORR_MIN and tgo > holdT then W = aC else W = mul(unit(vel), 0.001) end
    else
      local vyT = 0
      local hold = { x = TGT.x, z = TGT.z }
      if stage == "STOP" then
        hold = { x = pos.x, z = pos.z }
        if vh < 2 then stage, st = "SINK", 0 note(string.format("STOPPED at %.0f %.0f %.0f, descending", pos.x, pos.y, pos.z)) end
      elseif stage == "TRANSFER" then
        local e = netY - pos.y
        vyT = clamp(e >= 0 and 0.4 * e or -math.min(0.8 * -e, math.sqrt(2 * C.DESC_A * -e)), -C.DESC_FAST, C.CLIMB_V)
        if dh < C.TRANSFER_R and vh < C.TRANSFER_V and math.abs(netY - pos.y) < 3 then
          if MODE == "HOP" then
            hopT = hopT + dt
            if hopT > C.HOP_T then stage, st = "SINK", 0 note(string.format("HOVER done, landing (t %.1f)", T)) end
          elseif MODE == "DIVE" then
            stage, st = "DROP", 0
            fwdB = dh > 1 and dir or { x = 1, y = 0, z = 0 }
            dropA = math.deg(atan2(nose.y, dot(nose, fwdB)))
            if dropA < 0 then dropA = dropA + 360 end
            note(string.format("DROP: flip to nose down over the slime from +%.0f (t %.1f)", pos.y - TGT.y, T))
          else
            stage, st = "SINK", 0
            note(string.format("SINK onto the net from +%.0f (t %.1f)", pos.y - TGT.y, T))
          end
        end
      end
      if stage == "SINK" then
        if MODE == "ABORT" then hold = { x = pos.x - vel.x, z = pos.z - vel.z } end
        vyT = -C.SINK_V
        if MODE == "ABORT" then vyT = -clamp(C.SINK_FAST_K * (h - C.SINK_FAST_H), C.SINK_V, C.DESC_FAST) end
        if st > 2 and math.abs(vel.y) < 0.3 and vh < 0.5 then landT = landT + dt else landT = 0 end
        if landT > C.LAND_T then
          allOff()
          note(string.format("LANDED at %.0f %.0f %.0f: %.1f blocks from target, tilt %.0f deg, fuel used %s mB",
            pos.x, pos.y, pos.z, dh, tilt, (fuel0 and P.fuel) and tostring(fuel0 - P.fuel) or "?"))
          save("LANDED")
          return
        end
      end
      if not ((P.thr <= 0.04 and vyT < vel.y) or (P.thr >= 0.99 and vyT > vel.y)) then
        Iv = clamp(Iv + C.KIV * (vyT - vel.y) * dt, -5, 5)
      end
      local ay = C.GRAV + clamp(C.KV * (vyT - vel.y), -4, 8) + Iv
      local hm = (stage == "TRANSFER" and dh > C.FAR_D) and C.H_FAR or C.H_MAX
      local ax = clamp(C.KH * (hold.x - pos.x) - C.KHV * vel.x, -hm, hm)
      local az = clamp(C.KH * (hold.z - pos.z) - C.KHV * vel.z, -hm, hm)
      if stage == "STOP" then
        local br = math.min(C.KBR * vh, ay * math.tan(math.rad(C.BRAKE_TILT)))
        ax, az = vh > 0.1 and -vel.x / vh * br or 0, vh > 0.1 and -vel.z / vh * br or 0
      end
      local lim = math.tan(math.rad(stage == "STOP" and C.BRAKE_TILT or (hm > C.H_MAX and C.TILT_FAR or C.TILT_MAX))) * ay
      W = { x = clamp(ax, -lim, lim), y = ay, z = clamp(az, -lim, lim) }
    end
    if W then
      local want = unit(W)
      if stage ~= "DIVE" and stage ~= "DROP" and stage ~= "CHASE" and not flipCmd and dot(cmd, want) < C.VIA_UP and cmd.x * want.x + cmd.z * want.z < 0 then want = turnToward(cmd, { x = 0, y = 1, z = 0 }, math.rad(C.DIVE_RATE) * dt) end
      cmd = turnToward(cmd, want, math.rad((stage == "DIVE" or stage == "DROP" or stage == "CHASE" or stage == "BURN" or stage == "RUNIN" or stage == "SKIM" or (stage == "BRAKE" and MODE ~= "ARC")) and C.DIVE_RATE or C.CMD_RATE) * dt)
      if stage == "TRANSFER" or stage == "SINK" or stage == "STOP" then cmd = want end
      if flipCmd then cmd = flipCmd end
      local liftP = dot(W, nose) / tacc
      if stage == "CHASE" and MODE == "DOCK" and not P.pull then
        local wm = math.sqrt(dot(W, W))
        local eW = math.deg(math.acos(clamp(dot(W, nose) / math.max(wm, 1e-6), -1, 1)))
        local f = eW >= C.ALIGN_HI and C.ALIGN_THR or (eW <= C.ALIGN_LO and 1 or C.ALIGN_THR + (1 - C.ALIGN_THR) * (C.ALIGN_HI - eW) / (C.ALIGN_HI - C.ALIGN_LO))
        liftP = math.min(wm / tacc, 1) * f
      end
      if stage == "CHASE" and P.pull and nose.y > C.PULL_NY then liftP = math.max(liftP, C.PULL_THR) end
      if flipCmd and MODE ~= "DIVE" then liftP = clamp(liftP, 0, C.FLIP_THR) end
      if stage == "BURN" then liftP = liftP * math.min(1, st / C.BURN_RAMP) end
      if stage == "DIVE" and dot(W, W) < 0.01 then liftP = 0 end
      if stage ~= "DIVE" and stage ~= "CRUISE" and stage ~= "BURN" and stage ~= "CHASE" and nose.y > 0.05 then liftP = math.min(liftP, (W.y + C.VY_MARGIN) / (tacc * nose.y)) end
      P.thr = clamp(liftP, 0, 1)
    end
    local idQuiet = stage == "BOOST" and not waitTurn and not gI
    if A and A[steerN] and not idQuiet then
      local fast = stage == "CHASE" or stage == "RUNIN" or stage == "SKIM" or stage == "DROP" or stage == "COAST" or stage == "BURN" or stage == "CRUISE" or stage == "DIVE" or stage == "BRAKE" or stage == "TURN" or stage == "STOP" or stage == "APPROACH"
      local kp, kd = fast and C.KP_FAST or C.KP, fast and C.KD_FAST or C.KD
      local emax, amax = fast and C.ERR_MAX_FAST or C.ERR_MAX, fast and C.ALPHA_MAX_FAST or C.ALPHA_MAX
      local d = unit(rf(toBody(w, u, cmd)))
      local s = math.sqrt(d.x * d.x + d.z * d.z)
      local errDeg = math.deg(atan2(s, d.y))
      P.err = errDeg
      local ex, ez = 0, 0
      if s > 1e-9 then
        local a = math.min(atan2(s, d.y), emax) / s
        ex, ez = d.z * a, -d.x * a
      end
      iI.x = clamp(iI.x + ex * dt, -C.I_MAX, C.I_MAX)
      iI.z = clamp(iI.z + ez * dt, -C.I_MAX, C.I_MAX)
      local ax = clamp(kp * ex + C.KI * iI.x - kd * omr.x, -amax, amax)
      local az = clamp(kp * ez + C.KI * iI.z - kd * omr.z, -amax, amax)
      if P.gOff and not G then
        P.gOnT = errDeg < C.G_ON_ERR and P.gOnT + dt or 0
        if P.gOnT > C.G_ON_T then
          G, P.gOff, gSatT = true, false, 0
          note(string.format("GIMBAL back ON: error %.0f deg (t %.1f)", errDeg, T))
        end
      end
      if G and P.thr >= C.G_THR_MIN and stage ~= "BOOST" or (G and stage == "BOOST" and waitTurn) then
        local f = math.min(1, dt / C.G_TAU)
        aG.x, aG.z = aG.x + (ax - aG.x) * f, aG.z + (az - aG.z) * f
        local tx, tz = aG.x / math.max(P.thr, C.G_THR_MIN), aG.z / math.max(P.thr, C.G_THR_MIN)
        local det = Mg[1].x * Mg[2].z - Mg[2].x * Mg[1].z
        P.gx = clamp((tx * Mg[2].z - Mg[2].x * tz) / det, -C.GMAX, C.GMAX)
        P.gy = clamp((Mg[1].x * tz - tx * Mg[1].z) / det, -C.GMAX, C.GMAX)
      elseif not (gI and not waitTurn) then
        aG.x, aG.z, P.gx, P.gy = 0, 0, 0, 0
      end
      if G then
        local f = math.min(1, dt / C.G_LAG)
        gA.x, gA.y = gA.x + (P.gx - gA.x) * f, gA.y + (P.gy - gA.y) * f
        if (math.abs(P.gx) >= C.GMAX * 0.95 or math.abs(P.gy) >= C.GMAX * 0.95) and errDeg > C.G_OFF_ERR then gSatT = gSatT + dt else gSatT = 0 end
        if gSatT > C.G_OFF_T then
          G, P.gx, P.gy, P.gOff, P.gOnT = false, 0, 0, true, 0
          note(string.format("GIMBAL OFF: saturated %.1f s with %.0f deg error, RCS only (t %.1f)", gSatT, errDeg, T))
        elseif errDeg < C.G_SHARE_ERR then
          ax = ax - C.G_SHARE * (Mg[1].x * gA.x + Mg[2].x * gA.y) * P.thr
          az = az - C.G_SHARE * (Mg[1].z * gA.x + Mg[2].z * gA.y) * P.thr
        end
      end
      allocate(ax, az)
      if gI and not waitTurn and w0 then
        for i = 1, steerN do rI.x, rI.z = rI.x + A[i].x * P.noz[i] * dt, rI.z + A[i].z * P.noz[i] * dt end
      end
    elseif stage ~= "BOOST" then
      P.gx, P.gy = 0, 0
      for i = 1, steerN do P.noz[i] = 0 end
    end
    if tn >= nextLog then
      nextLog = tn + ((TEST and stage == "CHASE" and lastEm < C.TEST_FINE_R) and C.TEST_LOG_DT or C.LOG_DT)
      if TEST and stage == "CHASE" and ((P.fuel and P.fuel < C.TEST_FUEL) or P.trial > C.TEST_MAX) then
        P.latch = false
        note(string.format("TEST done: %d trials, fuel %s: landing (t %.1f)", P.trial - (P.runout and 0 or 1), tostring(P.fuel), T))
        stage, st, MODE = "STOP", 0, "ABORT"
      end
      log.writeLine(string.format("%.2f %s %.2f %.2f %.2f %.2f %.2f %.1f %+.1f %.1f %.0f %.0f %.1f %s %.0f %.0f %.0f %.2f %.2f %.1f %.0f %s", T, stage, P.thr,
        P.noz[1] or 0, P.noz[2] or 0, P.noz[3] or 0, P.noz[4] or 0, h, vel.y, vh, tilt, dh, speed, tostring(P.fuel or "NA"), pos.x, pos.y, pos.z, P.gx, P.gy, MODE == "DOCK" and lastEm or -1, P.err or 0, tgtP and string.format("%.1f %.1f %.1f %+.0f", tgtP.x, tgtP.y, tgtP.z, math.deg(P.om)) or "- - - -"))
      log.flush()
    end
  end
end

local function keys_()
  while true do
    local ev, k = os.pullEventRaw()
    if ev == "terminate" or (ev == "key" and k == keys.backspace) then abort = true end
  end
end
local old = os.pullEvent
os.pullEvent = os.pullEventRaw
local ok, err = pcall(parallel.waitForAny, run, keys_)
os.pullEvent = old
if not ok then
  note("ERROR " .. tostring(err))
  save("ERROR")
  if pos and P.thr > 0 then
    P.thr = clamp(P.thr, 0.05, 0.3)
    P.gx, P.gy, P.eX, P.eY = 0, 0, 0, 0
    for i = 1, #P.noz do P.noz[i] = 0 end
    pcall(tick)
    print("Engine left on low. Take over manually.")
  else
    allOff()
  end
end
if steer and steer.ship and P.thr == 0 then pcall(thrusters.release) end
if log then pcall(log.close) end
print("Results: " .. C.OUT .. " and " .. C.LOG)
