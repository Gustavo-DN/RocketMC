local C = {
  GRAV = 11,
  HEIGHT = 120,
  KV = 1.5,
  KP_POS = 0.4,
  V_POS_MAX = 30,
  A_MAX = 25,
  KP_ATT = 8,
  KD_ATT = 5,
  ALPHA_MAX = 12,
  W_TORQUE = 3,
  ITER = 40,
  LIDAR_RANGE = 64,
  LOW = 35,
  FLOOR = 12,
  K_LOW = 1.5,
  CLIMB_V = 10,
  LAND_V = 3,
  LAND_H = 1.2,
  TILT_MAX = 60,
  SPIN_MAX = 3,
  LOG = "drone.log",
  OLD = "drone.old.log",
  LOG_KB = 80,
  RUNS_DIR = "runs",
  RUNS_KB = 200,
  LOG_DT = 0.2,
  DRAW_DT = 0.25,
}

local SCEN = {
  { name = "CLIMB",   t = 15, go = { 0, 0, 0 } },
  { name = "HOLD",    t = 10, go = { 0, 0, 0 } },
  { name = "EAST30",  t = 20, v = { 30, 0, 0 } },
  { name = "WEST30",  t = 20, v = { -30, 0, 0 } },
  { name = "SOUTH60", t = 10, v = { 0, 0, 60 } },
  { name = "NORTH60", t = 10, v = { 0, 0, -60 } },
  { name = "EASTUP",  t = 10, v = { 40, 10, 0 } },
  { name = "WESTDN",  t = 10, v = { -40, -10, 0 } },
  { name = "SPEEDUP", t = 10, ramp = { 0, 0, 1 }, v0 = 10, v1 = 75 },
  { name = "BACK",    t = 12, go = { 0, 0, 0 } },
  { name = "CIRCLE",  t = 19, circle = 150, speed = 50 },
  { name = "SQUARE",  t = 24, leg = 6, zig = { { 40, 0, 0 }, { 0, 0, -40 }, { -40, 0, 0 }, { 0, 0, 40 } } },
  { name = "RETURN",  t = 15, go = { 0, 0, 0 } },
}

local args = { ... }
local nums, pick = {}, {}
for _, a in ipairs(args) do
  if tonumber(a) then nums[#nums + 1] = tonumber(a)
  else for w in string.gmatch(string.upper(a), "[^,%s]+") do pick[#pick + 1] = w end end
end
if nums[1] then C.HEIGHT = nums[1] end
local SCALE = math.max(0.2, math.min(10, nums[2] or 1))
local LOOP1 = 1
if #pick > 0 then
  local byName, names = {}, {}
  for _, sg in ipairs(SCEN) do byName[sg.name] = sg names[#names + 1] = sg.name end
  local list, needBack = { byName.CLIMB }, false
  for _, w in ipairs(pick) do
    local sg = byName[w]
    if not sg then
      print("Unknown scenario " .. w .. ". Choose from: " .. table.concat(names, " "))
      print("Example: Drone 120 1 CIRCLE   or   Drone 120 1 EAST30,WEST30")
      return
    end
    if sg.name ~= "CLIMB" then list[#list + 1] = sg end
    if sg.v or sg.ramp then needBack = true end
  end
  if #list == 2 and (list[2].circle or list[2].zig or list[2].name == "HOLD") then list[2].t = math.huge end
  if needBack and list[#list].name ~= "BACK" and list[#list].name ~= "RETURN" then list[#list + 1] = byName.BACK end
  SCEN, LOOP1 = list, 2
end
for _, sg in ipairs(SCEN) do
  if (sg.v or sg.ramp or sg.circle) and sg.t < math.huge then sg.t = sg.t * SCALE end
  if sg.zig then sg.leg = sg.leg * SCALE if sg.t < math.huge then sg.t = sg.t * SCALE end end
  if sg.go and (sg.name == "BACK" or sg.name == "RETURN") then sg.t = sg.t * math.max(1, SCALE) end
end

if type(thrusters) ~= "table" or type(thrusters.list) ~= "function" or not sublevel then
  print("Needs the Create Propulsion ship API (thrusters) and Sable (sublevel): run it on the assembled drone.")
  return
end

local function v3(t) t = t or {} return { x = t.x or t[1] or 0, y = t.y or t[2] or 0, z = t.z or t[3] or 0 } end
local function add(a, b) return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z } end
local function sub(a, b) return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z } end
local function mul(a, k) return { x = a.x * k, y = a.y * k, z = a.z * k } end
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
local function cross(a, b) return { x = a.y * b.z - a.z * b.y, y = a.z * b.x - a.x * b.z, z = a.x * b.y - a.y * b.x } end
local function len(a) return math.sqrt(dot(a, a)) end
local function clamp(x, lo, hi) return math.max(lo, math.min(hi, x)) end
local function cap(a, m) local l = len(a) if l > m then return mul(a, m / l) end return a end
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
local function qmul(w1, u1, w2, u2)
  return w1 * w2 - dot(u1, u2), add(add(mul(u2, w1), mul(u1, w2)), cross(u1, u2))
end
local function now() return os.epoch("utc") end

local noz, sgn = {}, 1
do
  local ok, lst = pcall(thrusters.list)
  if not ok or type(lst) ~= "table" then print("thrusters.list() failed") return end
  local agree, disagree = 0, 0
  for _, t in pairs(lst) do
    if type(t) == "table" and t.type == "rcs_thruster" and t.direction and t.position then
      local n = { id = t.id, max = t.maxThrust or 120, dir = v3(t.direction), pos = v3(t.position), tq = t.torque and v3(t.torque) or nil }
      noz[#noz + 1] = n
      if n.tq then
        local d = dot(n.tq, cross(n.pos, n.dir))
        if d > 1e-6 then agree = agree + 1 elseif d < -1e-6 then disagree = disagree + 1 end
      end
    end
  end
  if disagree > agree then sgn = -1 end
end
if #noz < 6 then print("Only " .. #noz .. " RCS nozzles found through thrusters.list().") return end

local mass = sublevel.getMass()
local it = sublevel.getInertiaTensor()
local Ixx, Iyy, Izz
if type(it) == "table" and type(it[1]) == "table" then Ixx, Iyy, Izz = it[1][1], it[2][2], it[3][3]
else local d = v3(it) Ixx, Iyy, Izz = d.x, d.y, d.z end
do
  local ok, g = pcall(ship and ship.getGravity)
  if ok and type(g) == "table" then local gg = len(v3(g)) if gg > 0.1 then C.GRAV = gg end end
end
local lidar = peripheral.find and peripheral.find("lidar") or nil

local A = {}
for i, n in ipairs(noz) do
  local f = mul(n.dir, sgn * n.max / mass)
  local tq = n.tq and mul(n.tq, n.max) or mul(cross(n.pos, n.dir), sgn * n.max)
  A[i] = { f.x, f.y, f.z, C.W_TORQUE * tq.x / Ixx, C.W_TORQUE * tq.y / Iyy, C.W_TORQUE * tq.z / Izz }
end
local L = 0
for i = 1, #noz do for r = 1, 6 do L = L + A[i][r] * A[i][r] end end
local eta = 1 / L
local U = {}
for i = 1, #noz do U[i] = 0 end

local function allocate(aB, alB)
  local b = { aB.x, aB.y, aB.z, C.W_TORQUE * alB.x, C.W_TORQUE * alB.y, C.W_TORQUE * alB.z }
  for _ = 1, C.ITER do
    local r = { -b[1], -b[2], -b[3], -b[4], -b[5], -b[6] }
    for i = 1, #noz do
      local u = U[i]
      if u ~= 0 then for k = 1, 6 do r[k] = r[k] + A[i][k] * u end end
    end
    for i = 1, #noz do
      local g = 0
      for k = 1, 6 do g = g + A[i][k] * r[k] end
      U[i] = clamp(U[i] - eta * g, 0, 1)
    end
  end
end

local pos, vel, om, w, u, hgt
local function io(cmd)
  local p, v, o, hit
  local fns = {
    function() p = sublevel.getLogicalPose() end,
    function() v = sublevel.getLinearVelocity() end,
    function() o = sublevel.getAngularVelocity() end,
  }
  if cmd then fns[#fns + 1] = function() pcall(thrusters.setAll, cmd) end end
  if lidar then fns[#fns + 1] = function()
    local ok, h = pcall(lidar.raycast, { range = C.LIDAR_RANGE, entities = false, players = false, subLevels = false })
    hit = ok and h or false
  end end
  parallel.waitForAll(unpack(fns))
  w, u = quat(p.orientation)
  pos, vel, om = v3(p.position), v3(v), v3(o)
  if hit then hgt = hit.distance elseif hit == nil then hgt = nil else hgt = false end
end

io(nil)
local start = { x = pos.x, y = pos.y + C.HEIGHT, z = pos.z }
local w0, u0 = w, u
do
  local any = false
  for _, n in ipairs({ C.LOG }) do if fs.exists(n) then any = true end end
  if any then
    local okD, st = pcall(os.date, "!%Y%m%d-%H%M%S")
    local stamp = okD and type(st) == "string" and st or string.format("%d", math.floor(os.epoch("utc") / 1000))
    if not fs.exists(C.RUNS_DIR) then fs.makeDir(C.RUNS_DIR) end
    for _, n in ipairs({ C.LOG }) do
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
local log = fs.open(C.LOG, "w") or { writeLine = function() end, write = function() end, flush = function() end, close = function() end }
local logBytes = 0
log.writeLine(string.format("EVENT DRONE leg scale %.2f (legs %.0f-%.0f blocks)", SCALE, 30 * 20 * SCALE, 60 * 10 * SCALE))
log.writeLine(string.format("EVENT DRONE start %.1f %.1f %.1f, mass %.2f, inertia %.2f %.2f %.2f, nozzles %d, force sign %d, gravity %.2f, lidar %s", pos.x, pos.y, pos.z, mass, Ixx, Iyy, Izz, #noz, sgn, C.GRAV, lidar and "yes" or "no"))
log.writeLine("ms x y z vx vy vz seg h")

local mode, seg, segT, loopN = "RUN", 1, 0, 1
local running, lastLog, lastDraw, last = true, 0, 0, now()
local circC, circA, hold

local function segVel(s, tIn)
  if s.go then
    local d = sub(add(start, v3(s.go)), pos)
    return cap(mul(d, C.KP_POS), C.V_POS_MAX)
  elseif s.v then
    return v3(s.v)
  elseif s.ramp then
    local f = clamp(tIn / s.t, 0, 1)
    return mul(v3(s.ramp), s.v0 + (s.v1 - s.v0) * f)
  elseif s.circle then
    if not circC then circC = { x = pos.x - s.circle, y = pos.y, z = pos.z } circA = 0 end
    circA = s.speed / s.circle * tIn
    local tan = { x = -math.sin(circA) * s.speed, y = 0, z = math.cos(circA) * s.speed }
    local want = { x = circC.x + s.circle * math.cos(circA), y = circC.y, z = circC.z + s.circle * math.sin(circA) }
    return add(tan, mul(sub(want, pos), C.KP_POS))
  elseif s.zig then
    return v3(s.zig[math.floor(tIn / s.leg) % #s.zig + 1])
  end
  return { x = 0, y = 0, z = 0 }
end

local function control()
  while running do
    local t = now()
    local dt = (t - last) / 1000
    last = t
    local vDes
    if mode == "RUN" then
      segT = segT + dt
      local s = SCEN[seg]
      vDes = segVel(s, segT)
      if segT >= s.t then
        seg, segT, circC = seg + 1, 0, nil
        if seg > #SCEN then seg, loopN = LOOP1, loopN + 1 end
        log.writeLine("EVENT segment " .. SCEN[seg].name .. " (loop " .. loopN .. ")")
      end
    elseif mode == "HOLD" then
      if not hold then hold = pos end
      vDes = cap(mul(sub(hold, pos), C.KP_POS), C.V_POS_MAX)
    else
      vDes = { x = -vel.x * 0.5, y = -C.LAND_V, z = -vel.z * 0.5 }
    end
    if hgt and mode ~= "LAND" then
      if hgt < C.FLOOR then vDes.y = math.max(vDes.y, C.CLIMB_V) vDes.x, vDes.z = vDes.x * 0.3, vDes.z * 0.3
      elseif hgt < C.LOW then vDes.y = math.max(vDes.y, C.K_LOW * (C.LOW - hgt)) end
    end
    local aW = cap(mul(sub(vDes, vel), C.KV), C.A_MAX)
    aW.y = aW.y + C.GRAV
    local cw = clamp(w * w0 + dot(u, u0), -1, 1)
    local ew, eu = qmul(w, mul(u, -1), w0, u0)
    if ew < 0 then ew, eu = -ew, mul(eu, -1) end
    local eB = mul(eu, 2)
    local alB = cap(sub(mul(eB, C.KP_ATT), mul(om, C.KD_ATT)), C.ALPHA_MAX)
    local tilt = math.deg(math.acos(cw * cw * 2 - 1))
    if tilt > C.TILT_MAX or len(om) > C.SPIN_MAX then aW = { x = 0, y = C.GRAV, z = 0 } end
    allocate(toBody(w, u, aW), alB)
    if mode == "LAND" and hgt and hgt < C.LAND_H then
      for i = 1, #noz do U[i] = 0 end
      running = false
    end
    local cmd = {}
    for i, n in ipairs(noz) do cmd[n.id] = U[i] * n.max end
    io(cmd)
    if t - lastLog >= C.LOG_DT * 1000 then
      lastLog = t
      local row = string.format("%d %.1f %.1f %.1f %.1f %.1f %.1f %s %s", t, pos.x, pos.y, pos.z, vel.x, vel.y, vel.z, mode == "RUN" and SCEN[seg].name or mode, hgt and string.format("%.1f", hgt) or "-")
      log.writeLine(row)
      logBytes = logBytes + #row + 1
      if logBytes > C.LOG_KB * 1024 then
        log.close()
        if fs.exists(C.OLD) then fs.delete(C.OLD) end
        fs.move(C.LOG, C.OLD)
        log = fs.open(C.LOG, "w") or { writeLine = function() end, write = function() end, flush = function() end, close = function() end }
        log.writeLine("ms x y z vx vy vz seg h")
        logBytes = 0
      end
    end
  end
end

local function draw()
  while running do
    term.clear()
    term.setCursorPos(1, 1)
    print("TEST DRONE  (truth log: " .. C.LOG .. ")")
    print(string.format("Mode %s  segment %s  loop %d", mode, SCEN[seg].name, loopN))
    print(string.format("Speed %.1f  height +%.0f over start", len(vel or { x = 0, y = 0, z = 0 }), (pos and pos.y or 0) - (start.y - C.HEIGHT)))
    print("Ground " .. (hgt and string.format("%.1f blocks below", hgt) or "not within 64"))
    print("")
    print("H = hold here   R = resume scenarios")
    print("L = land and stop   (no Q: it would fall)")
    sleep(C.DRAW_DT)
    log.flush()
  end
end

local function input()
  while running do
    local _, k = os.pullEvent("key")
    if k == keys.h then mode, hold = "HOLD", nil log.writeLine("EVENT HOLD")
    elseif k == keys.r then mode = "RUN" log.writeLine("EVENT RESUME")
    elseif k == keys.l then mode = "LAND" log.writeLine("EVENT LAND") end
  end
end

parallel.waitForAny(control, draw, input)
pcall(thrusters.setAll, (function() local t = {} for _, n in ipairs(noz) do t[n.id] = 0 end return t end)())
pcall(thrusters.release)
log.writeLine("EVENT DRONE stopped")
log.close()
term.clear()
term.setCursorPos(1, 1)
print("Drone landed and stopped. Truth log: " .. C.LOG)
