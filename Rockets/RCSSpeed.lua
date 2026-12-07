local C = {
  HEIGHT = 60,
  HOVER_T = 4,
  RUN_RATE = 20,
  RUN_MIN = 0.5,
  KZ = 0.15,
  KVZ = 0.8,
  KIZ = 0.03,
  KC = 0.1,
  KCV = 0.6,
  TOP_WIN = 10,
  TOP_GAIN = 1,
  TOP_MIN_T = 15,
  MIN_ALT = 25,
  ERR_BAD = 45,
  SPIN_BAD = 3,
  RUN_MAX_T = 300,
  BRAKE_TILT = 60,
  KBR = 0.5,
  STOP_VH = 2,
  COUNTDOWN = 5,
  GRAV = 10.5,
  START_TILT = 15,
  RAMP = 0.15,
  LIFTOFF_VY = 0.4,
  LIFTOFF_DH = 0.3,
  LIFT_MAX = 1,
  ID_SETTLE = 0.4,
  ID_POWER = 0.3,
  ID_T = 0.15,
  ID_GAP = 0.35,
  ID_MIN = 0.05,
  KP = 2.0,
  KD = 2.2,
  KI = 0.3,
  I_MAX = 1,
  ERR_MAX = 0.6,
  ALPHA_MAX = 3,
  KH = 0.15,
  KHV = 0.6,
  H_MAX = 2,
  TILT_MAX = 15,
  CLIMB_V = 5,
  KV = 1.0,
  KIV = 0.3,
  DESC_V = 1.5,
  LAND_T = 1,
  CUT_TILT = 60,
  CUT_SPIN = 4,
  LOG = "rcsspeed.log",
  OUT = "rcsspeed.txt",
}
local atan2 = math.atan2 or math.atan
local function v3(a) return { x = a.x or a[1], y = a.y or a[2], z = a.z or a[3] } end
local function add(a, b) return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z } end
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
local args = { ... }
if type(args[1]) == "table" then args = {} end
local named = { north = 180, n = 180, south = 0, s = 0, east = -90, e = -90, west = 90, w = 90 }
local yawIn = named[tostring(args[1] or "north"):lower()] or tonumber(args[1])
if not yawIn then print("Usage: RCSSpeed [north|south|east|west|F3 yaw]") return end
local FWD = { x = -math.sin(math.rad(yawIn)), y = 0, z = math.cos(math.rad(yawIn)) }
local RGT = { x = -FWD.z, y = 0, z = FWD.x }

if not sublevel then print("Not on a Sable sub-level.") return end
local lift, steer, steerN
for _, n in ipairs(peripheral.getNames()) do
  if peripheral.hasType(n, "rcs_thruster") then
    local p = peripheral.wrap(n)
    local ok, c = pcall(p.getNozzleCount)
    c = ok and c or 0
    if c == 1 and not lift then lift = { p = p, name = n }
    elseif c > 1 and not steer then steer, steerN = { p = p, name = n }, c end
  end
end
if not lift then print("No single-nozzle RCS found (lift).") return end
if not steer then print("No multi-nozzle RCS found (steering).") return end

local P = { lift = 0, noz = {} }
for i = 1, steerN do P.noz[i] = 0 end
local pos, w, u, vel, om, loopMs
local function tick()
  local p, v, o
  local fns = {
    function() p = sublevel.getLogicalPose() end,
    function() v = sublevel.getLinearVelocity() end,
    function() o = sublevel.getAngularVelocity() end,
    function() pcall(lift.p.setNozzlePowerNormalized, 1, P.lift) end,
  }
  for i = 1, steerN do fns[#fns + 1] = function() pcall(steer.p.setNozzlePowerNormalized, i, P.noz[i]) end end
  local t = now()
  parallel.waitForAll(table.unpack(fns))
  loopMs = (now() - t) * 1000
  w, u = quat(p.orientation)
  pos, vel, om = v3(p.position), v3(v), v3(o)
end
local function allOff()
  P.lift = 0
  for i = 1, steerN do P.noz[i] = 0 end
  pcall(tick)
end

local out = {}
local log
local function note(s)
  out[#out + 1] = s
  if log then log.writeLine("EVENT " .. s) log.flush() end
  print(s)
end
local function save(status)
  local f = fs.open(C.OUT, "w")
  if not f then return end
  f.writeLine("RCS SPEED: " .. status)
  for _, s in ipairs(out) do f.writeLine(s) end
  f.close()
end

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

local function run()
  local mass = sublevel.getMass()
  tick()
  local nose = rotate(w, u, { x = 0, y = 1, z = 0 })
  if nose.y < math.cos(math.rad(C.START_TILT)) then error("Stand it upright first", 0) end
  local start = pos
  log = fs.open(C.LOG, "w")
  note(string.format("START mass %.2f, lift RCS on %s, steering RCS on %s (%d nozzles)", mass or 0, lift.name, steer.name, steerN))
  print("Backspace: land now.")
  for i = C.COUNTDOWN, 1, -1 do
    if abort then save("CANCELLED") return end
    print("Lift in " .. i) sleep(1)
  end
  log.writeLine("t stage lift n1 n2 n3 n4 h vy vh tilt wx wy wz ms x z")
  local t0, tl = now(), now()
  local stage, st = "LIFT", 0
  local hover, Iv = 0, 0
  local idI, w0
  local iI = { x = 0, z = 0 }
  local landT, hoverT = 0, 0
  local hovSum, hovN, tacc, Iz, cmd, runT, peak, hist, bad = 0, 0, nil, 0, { x = 0, y = 1, z = 0 }, 0, 0, {}, 0
  local runStart
  while true do
    tick()
    local tn = now()
    local dt = clamp(tn - tl, 0.01, 0.3)
    tl = tn
    local T = tn - t0
    st = st + dt
    nose = rotate(w, u, { x = 0, y = 1, z = 0 })
    local tilt = math.deg(math.acos(clamp(nose.y, -1, 1)))
    local h = pos.y - start.y
    local vh = math.sqrt(vel.x * vel.x + vel.z * vel.z)
    local spin = math.sqrt(om.x * om.x + om.z * om.z)
    if stage ~= "LIFT" and h < 4 and (tilt > C.CUT_TILT or spin > C.CUT_SPIN) then
      allOff()
      note(string.format("CUT near the ground: tilt %.0f spin %.1f", tilt, spin))
      save("CUT")
      return
    end
    if abort and stage == "RUN" then
      stage, st = "BRAKE", 0
      note(string.format("STOP pressed at %.1f m/s: braking", vh))
    end
    if abort and (stage == "LIFT" or stage == "ID" or stage == "CLIMB" or stage == "HOVER") then
      if stage == "LIFT" then allOff() save("CANCELLED") return end
      stage, st = "DESCEND", 0
      note("STOP pressed: landing")
    end
    if stage == "LIFT" then
      P.lift = math.min(P.lift + C.RAMP * dt, C.LIFT_MAX)
      if vel.y > C.LIFTOFF_VY or h > C.LIFTOFF_DH then
        hover = 0.85 * P.lift
        note(string.format("LIFTOFF at lift power %.3f, %.1f s", P.lift, T))
        stage, st, idI, w0 = "ID", 0, 1, nil
      elseif P.lift >= C.LIFT_MAX and st > 12 then
        allOff()
        note("NO LIFTOFF at full lift power (too heavy or nozzle pointing wrong)")
        save("NO LIFTOFF")
        return
      end
    else
      if stage == "ID" then
        local k = st - C.ID_SETTLE
        for i = 1, steerN do P.noz[i] = 0 end
        if k >= 0 then
          if not w0 then w0 = om end
          if k < C.ID_T then P.noz[idI] = C.ID_POWER end
          if k >= C.ID_T + C.ID_GAP then
            local s = 1 / (C.ID_POWER * C.ID_T)
            A[idI] = { x = (om.x - w0.x) * s, y = (om.y - w0.y) * s, z = (om.z - w0.z) * s }
            note(string.format("NOZZLE %d: pitch_x %+.2f  roll_y %+.2f  yaw_z %+.2f rad/s2 at full power", idI, A[idI].x, A[idI].y, A[idI].z))
            idI, st, w0 = idI + 1, C.ID_SETTLE - 0.05, nil
            if idI > steerN then
              local okx, okz = false, false
              for i = 1, steerN do
                if math.abs(A[i].x) > C.ID_MIN then okx = true end
                if math.abs(A[i].z) > C.ID_MIN then okz = true end
              end
              if not (okx and okz) then
                stage, st = "DESCEND", 0
                note("STEERING MAP INCOMPLETE (a nozzle did nothing?): landing without steering")
                A = nil
              else
                stage, st = "CLIMB", 0
              end
              save("ID DONE")
            end
          end
        end
      end
      local vyT = 0.5
      if stage == "CLIMB" then
        vyT = math.min(C.CLIMB_V, math.sqrt(2 * 0.5 * math.max(C.HEIGHT - h, 0)))
        if h > C.HEIGHT - 0.5 then stage, st = "HOVER", 0 note(string.format("HOVER at +%d (t %.1f)", C.HEIGHT, T)) end
      elseif stage == "HOVER" then
        vyT = clamp(0.4 * (C.HEIGHT - h), -1, 1)
        hoverT = hoverT + dt
        if hoverT > 1 then hovSum, hovN = hovSum + P.lift * math.max(nose.y, 0.5), hovN + 1 end
        if hoverT > C.HOVER_T then
          tacc = C.GRAV / math.max(hovSum / math.max(hovN, 1), 0.02)
          stage, st, runStart, Iz = "RUN", 0, pos, 0
          note(string.format("RUN %s: full lift is %.1f m/s2 (hover power %.3f) (t %.1f)", tostring(args[1] or "north"), tacc, hovSum / math.max(hovN, 1), T))
          save("RUNNING")
        end
      elseif stage == "DESCEND" then
        vyT = -C.DESC_V
        if st > 2 and math.abs(vel.y) < 0.3 and vh < 0.5 then landT = landT + dt else landT = 0 end
        if landT > C.LAND_T then
          allOff()
          note(string.format("LANDED, tilt %.0f deg, %.1f blocks from start", tilt, math.sqrt((pos.x - start.x) ^ 2 + (pos.z - start.z) ^ 2)))
          save("LANDED")
          return
        end
      end
      local want
      if stage == "RUN" or stage == "BRAKE" then
        local altE = pos.y - (start.y + C.HEIGHT)
        Iz = clamp(Iz - C.KIZ * altE * dt, -4, 4)
        local aY = C.GRAV + clamp(-C.KZ * altE - C.KVZ * vel.y, -5, 5) + Iz
        local W
        if stage == "RUN" then
          runT = runT + dt
          local crossT, sideV = dot({ x = pos.x - runStart.x, y = 0, z = pos.z - runStart.z }, RGT), dot(vel, RGT)
          local aL = clamp(-C.KC * crossT - C.KCV * sideV, -4, 4)
          local aF = math.sqrt(math.max(tacc * tacc - aY * aY - aL * aL, 0))
          W = add(add(mul(FWD, aF), mul(RGT, aL)), { x = 0, y = aY, z = 0 })
          local along = dot(vel, FWD)
          peak = math.max(peak, along)
          hist[#hist + 1] = { t = runT, v = along }
          while #hist > 2 and hist[1].t < runT - C.TOP_WIN do table.remove(hist, 1) end
          local errNow = math.deg(math.acos(clamp(dot(nose, cmd), -1, 1)))
          bad = (errNow > C.ERR_BAD or spin > C.SPIN_BAD) and bad + dt or 0
          local why
          if runT > C.TOP_MIN_T and runT - hist[1].t > C.TOP_WIN - 0.2 and along - hist[1].v < C.TOP_GAIN then why = "TOP SPEED"
          elseif h < C.MIN_ALT then why = "TOO LOW"
          elseif bad > 1 then why = "UNSTABLE"
          elseif runT > C.RUN_MAX_T then why = "TIME LIMIT" end
          if why then
            note(string.format("%s at %.1f m/s (peak %.1f) after %.1f s, %.0f blocks, height +%.0f", why, along, peak, runT, dot({ x = pos.x - runStart.x, y = 0, z = pos.z - runStart.z }, FWD), h))
            save("BRAKING")
            stage, st = "BRAKE", 0
          end
        else
          local hv = { x = vel.x, y = 0, z = vel.z }
          local br = math.min(C.KBR * vh, aY * math.tan(math.rad(C.BRAKE_TILT)))
          W = add(vh > 0.1 and mul(hv, -br / vh) or { x = 0, y = 0, z = 0 }, { x = 0, y = aY, z = 0 })
          if vh < C.STOP_VH then stage, st = "DESCEND", 0 note(string.format("STOPPED at %.0f %.0f %.0f, descending", pos.x, pos.y, pos.z)) end
        end
        want = unit(W)
        cmd = turnToward(cmd, want, math.rad(C.RUN_RATE) * dt)
        local Wl = math.sqrt(dot(W, W))
        if stage == "RUN" then
          P.lift = clamp(math.max(aY / (tacc * math.max(nose.y, 0.02)), C.RUN_MIN), 0, 1)
        else
          P.lift = clamp(Wl / tacc / math.max(dot(nose, want), 0.5), 0, 1)
        end
      else
        Iv = clamp(Iv + C.KIV * (vyT - vel.y) * dt, -5, 5)
        local ay = C.GRAV + clamp(C.KV * (vyT - vel.y), -4, 4) + Iv
        hover = clamp(hover, 0.01, 1)
        P.lift = clamp(hover * ay / C.GRAV / math.max(nose.y, 0.5), 0, 1)
        local ax = clamp(-C.KH * (pos.x - start.x) - C.KHV * vel.x, -C.H_MAX, C.H_MAX)
        local az = clamp(-C.KH * (pos.z - start.z) - C.KHV * vel.z, -C.H_MAX, C.H_MAX)
        if stage == "DESCEND" then
          ax, az = clamp(-C.KHV * vel.x, -C.H_MAX, C.H_MAX), clamp(-C.KHV * vel.z, -C.H_MAX, C.H_MAX)
        end
        local lim = math.tan(math.rad(C.TILT_MAX)) * C.GRAV
        want = unit({ x = clamp(ax, -lim, lim), y = C.GRAV, z = clamp(az, -lim, lim) })
        cmd = want
      end
      if stage ~= "ID" and A then
        local d = unit(toBody(w, u, cmd))
        local s = math.sqrt(d.x * d.x + d.z * d.z)
        local ex, ez = 0, 0
        if s > 1e-9 then
          local a = math.min(atan2(s, d.y), C.ERR_MAX) / s
          ex, ez = d.z * a, -d.x * a
        end
        iI.x = clamp(iI.x + ex * dt, -C.I_MAX, C.I_MAX)
        iI.z = clamp(iI.z + ez * dt, -C.I_MAX, C.I_MAX)
        local axd = clamp(C.KP * ex + C.KI * iI.x - C.KD * om.x, -C.ALPHA_MAX, C.ALPHA_MAX)
        local azd = clamp(C.KP * ez + C.KI * iI.z - C.KD * om.z, -C.ALPHA_MAX, C.ALPHA_MAX)
        allocate(axd, azd)
      elseif stage ~= "ID" then
        for i = 1, steerN do P.noz[i] = 0 end
      end
    end
    log.writeLine(string.format("%.2f %s %.3f %.2f %.2f %.2f %.2f %.2f %+.2f %.2f %.1f %+.3f %+.3f %+.3f %.0f", T, stage, P.lift,
      P.noz[1] or 0, P.noz[2] or 0, P.noz[3] or 0, P.noz[4] or 0, h, vel.y, vh, tilt, om.x, om.y, om.z, loopMs) .. string.format(" %.0f %.0f", pos.x, pos.z))
    log.flush()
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
  local high = pos and P.lift > 0
  if not high then allOff() end
  note("ERROR " .. tostring(err))
  save("ERROR")
  if high then print("Lift left on. Take over manually.") end
end
if log then pcall(log.close) end
print("Results: " .. C.OUT .. " and " .. C.LOG)
