local C = {
  CLIMB = 80,
  SPLASH_CLIMB = 100,
  DRAG_K = 0.09,
  PRED_DT = 0.05,
  PRED_N = 400,
  K_CORR = 1,
  CORR_MIN = 0.5,
  COUNTDOWN = 5,
  GRAV = 10.5,
  START_TILT = 15,
  RAMP = 0.15,
  LIFTOFF_VY = 0.4,
  LIFTOFF_DH = 0.3,
  LIFT_MAX = 1,
  ID_SETTLE = 0.2,
  ID_POWER = 0.3,
  ID_T = 0.15,
  ID_GAP = 0.25,
  ID_MIN = 0.05,
  KP = 2.0,
  KD = 2.2,
  KP_FAST = 3.0,
  KD_FAST = 2.6,
  ERR_MAX_FAST = 1.0,
  ALPHA_MAX_FAST = 6,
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
  HOVER_T = 3,
  KZ = 0.15,
  KVZ = 0.8,
  KIZ = 0.03,
  KVH = 0.5,
  CMD_RATE = 30,
  DIVE_RATE = 60,
  V_CRUISE = 400,
  BOOST_T = 1,
  NO_LIFT_T = 2,
  TURN_RATE = 120,
  TURN_EL = 5,
  TURN_ERR = 12,
  TURN_SAFE_H = 15,
  TURN_MAX_T = 4,
  SLOW_MARGIN = 50,
  SPLASH_V = 60,
  SPLASH_ANG = 45,
  ARC_V = 120,
  ARC_ANG = 35,
  DRAG_DEC = 8,
  VY_MARGIN = 2,
  CRUISE_TILT = 55,
  LOW_ALT = 30,
  SWING_RATE = 25,
  SWING_K = 0.6,
  K_DIVE = 1.2,
  DIVE_SPEED_MAX = 1.3,
  HOLD_TGO = 0.4,
  BRAKE_TILT = 60,
  KBR = 0.5,
  STOP_VH = 2,
  MAX_DIST = 20000,
  LOG = "rcsdeliver.log",
  OUT = "rcsdeliver.txt",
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
local TGT = { x = tonumber(args[1]), y = tonumber(args[2]), z = tonumber(args[3]) }
local MODE = tostring(args[4] or "SPLASH"):upper()
if not (TGT.x and TGT.y and TGT.z) or (MODE ~= "SPLASH" and MODE ~= "ARC") then
  print("Usage: RCSDeliver <x> <y> <z> [SPLASH|ARC]")
  print("SPLASH: y = water surface. ARC: y = net height.")
  return
end
local V_APP = MODE == "ARC" and C.ARC_V or C.SPLASH_V
local DIVE_ANG = MODE == "ARC" and C.ARC_ANG or C.SPLASH_ANG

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
  f.writeLine("RCS DELIVER " .. MODE .. ": " .. status)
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
  local dist0 = math.sqrt((TGT.x - start.x) ^ 2 + (TGT.z - start.z) ^ 2)
  if dist0 > C.MAX_DIST then error(string.format("Target %.0f blocks away (max %d)", dist0, C.MAX_DIST), 0) end
  local cruiseY = math.max(start.y, TGT.y) + (MODE == "SPLASH" and C.SPLASH_CLIMB or C.CLIMB)
  local drop = cruiseY - TGT.y
  local dRange = V_APP * math.sqrt(2 * drop / C.GRAV)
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
  log = fs.open(C.LOG, "w")
  note(string.format("START %s to %d %d %d: %.0f blocks, cruise at Y %.0f, %d m/s, coast-dive at %d m/s from about %.0f blocks out", MODE, TGT.x, TGT.y, TGT.z, dist0, cruiseY, C.V_CRUISE, V_APP, dRange))
  note(string.format("mass %.2f, lift RCS on %s, steering RCS on %s (%d nozzles)", mass or 0, lift.name, steer.name, steerN))
  print("Backspace: abort and land.")
  for i = C.COUNTDOWN, 1, -1 do
    if abort then save("CANCELLED") return end
    print("Launch in " .. i) sleep(1)
  end
  log.writeLine("t stage lift n1 n2 n3 n4 h vy vh tilt wx wy wz ms x z dist speed")
  local t0, tl = now(), now()
  local stage, st = "LIFT", 0
  local hover, Iv, Iz = 0, 0, 0
  local idI, w0
  local iI = { x = 0, z = 0 }
  local landT, hoverT, hovSum, hovN = 0, 0, 0, 0
  local tacc, boostT, vy0, vyT0, waitTurn
  local cmd = { x = 0, y = 1, z = 0 }
  local prevTip, prevPos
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
    local speed = math.sqrt(dot(vel, vel))
    local spin = math.sqrt(om.x * om.x + om.z * om.z)
    local toT = { x = TGT.x - pos.x, y = 0, z = TGT.z - pos.z }
    local dh = math.sqrt(dot(toT, toT))
    if (stage == "CLIMB" or stage == "HOVER" or stage == "ID" or stage == "TURN") and h < 4 and st > 1 and (tilt > C.CUT_TILT or spin > C.CUT_SPIN) then
      allOff()
      note(string.format("CUT near the ground: tilt %.0f spin %.1f", tilt, spin))
      save("CUT")
      return
    end
    if abort and stage ~= "BRAKE" and stage ~= "DESCEND" then
      if stage == "LIFT" then allOff() save("CANCELLED") return end
      stage, st = "BRAKE", 0
      note(string.format("ABORT at %.1f m/s: braking and landing", speed))
    end
    if stage == "DIVE" or stage == "CRUISE" then
      local tipY = pos.y
      if prevPos and prevPos.y > TGT.y and tipY <= TGT.y then
        local f = (prevPos.y - TGT.y) / math.max(prevPos.y - tipY, 1e-6)
        local hx, hz = prevPos.x + (pos.x - prevPos.x) * f, prevPos.z + (pos.z - prevPos.z) * f
        allOff()
        note(string.format("ARRIVED: %.1f blocks from target, %.0f m/s, path %.0f deg down", math.sqrt((hx - TGT.x) ^ 2 + (hz - TGT.z) ^ 2), speed, math.deg(math.asin(clamp(-vel.y / math.max(speed, 1e-6), -1, 1)))))
        save("ARRIVED")
        return
      end
    end
    prevPos = pos
    if stage == "LIFT" then
      P.lift = 1
      stage, st, idI, w0, hover = "ID", 0, 1, nil, 0.4
      note("BOOST: full lift straight up")
    else
      if stage == "ID" then
        P.lift = 1
        if (boostT or 0) > C.NO_LIFT_T and h < 0.5 then
          allOff()
          note("NO LIFTOFF at full lift power")
          save("NO LIFTOFF")
          return
        end
        boostT = (boostT or 0) + dt
        if h > 0.3 and not vy0 then vy0, vyT0 = vel.y, boostT end
        local k = st - C.ID_SETTLE
        for i = 1, steerN do P.noz[i] = 0 end
        if k >= 0 then
          if not w0 then w0 = om end
          if k < C.ID_T then P.noz[idI] = C.ID_POWER end
          if k >= C.ID_T + C.ID_GAP then
            local s = 1 / (C.ID_POWER * C.ID_T)
            A[idI] = { x = (om.x - w0.x) * s, y = (om.y - w0.y) * s, z = (om.z - w0.z) * s }
            note(string.format("NOZZLE %d: pitch_x %+.2f  roll_y %+.2f  yaw_z %+.2f", idI, A[idI].x, A[idI].y, A[idI].z))
            idI, st, w0 = idI + 1, C.ID_SETTLE - 0.05, nil
            if idI > steerN then
              local okx, okz = false, false
              for i = 1, steerN do
                if math.abs(A[i].x) > C.ID_MIN then okx = true end
                if math.abs(A[i].z) > C.ID_MIN then okz = true end
              end
              if not (okx and okz) then
                stage, st, A = "DESCEND", 0, nil
                note("STEERING MAP INCOMPLETE: landing")
              else
                waitTurn = true
              end
            end
          end
        end
      end
      if stage == "ID" and waitTurn and boostT >= C.BOOST_T then
        local tb = boostT - (vyT0 or 0)
        tacc = clamp((vel.y - (vy0 or 0)) / math.max(tb, 0.2) + C.GRAV, C.GRAV * 1.2, 200)
        stage, st = "TURN", 0
        note(string.format("TURN: lift off, full lift measured %.1f m/s2, height +%.0f, climbing %.0f m/s (t %.1f)", tacc, h, vel.y, T))
      end
      local W
      if stage == "TURN" then
        local dir = dh > 1 and mul(toT, 1 / dh) or { x = 1, y = 0, z = 0 }
        local el = math.asin(clamp(C.GRAV / tacc, 0, 1)) + math.rad(C.TURN_EL)
        local want = unit(add(mul(dir, math.cos(el)), { x = 0, y = math.sin(el), z = 0 }))
        cmd = turnToward(cmd, want, math.rad(C.TURN_RATE) * dt)
        P.lift = 0
        local errW = math.deg(math.acos(clamp(dot(nose, want), -1, 1)))
        if errW < C.TURN_ERR or (vel.y < 0 and h < C.TURN_SAFE_H) or st > C.TURN_MAX_T then
          stage, st = "CRUISE", 0
          note(string.format("CRUISE: full power toward target, %.0f blocks (t %.1f)", dh, T))
          save("CRUISE")
        end
      elseif stage == "CLIMB" or stage == "HOVER" or stage == "DESCEND" or stage == "ID" then
        if stage == "ID" then hover = P.lift end
        local vyT = 0.5
        if stage == "CLIMB" then
          vyT = math.min(C.CLIMB_V, math.sqrt(2 * 0.8 * math.max(cruiseY - pos.y, 0)))
          if pos.y > cruiseY - 1 then stage, st = "HOVER", 0 note(string.format("AT CRUISE HEIGHT (t %.1f)", T)) end
        elseif stage == "HOVER" then
          vyT = clamp(0.4 * (cruiseY - pos.y), -1, 1)
          hoverT = hoverT + dt
          if hoverT > 1 then hovSum, hovN = hovSum + P.lift * math.max(nose.y, 0.5), hovN + 1 end
          if hoverT > C.HOVER_T then
            tacc = C.GRAV / math.max(hovSum / math.max(hovN, 1), 0.02)
            stage, st = "CRUISE", 0
            note(string.format("%s: full lift %.1f m/s2 (t %.1f)", stage, tacc, T))
            save(stage)
          end
        elseif stage == "DESCEND" then
          vyT = -C.DESC_V
          if st > 2 and math.abs(vel.y) < 0.3 and vh < 0.5 then landT = landT + dt else landT = 0 end
          if landT > C.LAND_T then
            allOff()
            note(string.format("LANDED at %.0f %.0f %.0f, %.0f blocks from target", pos.x, pos.y, pos.z, dh))
            save("LANDED")
            return
          end
        end
        Iv = clamp(Iv + C.KIV * (vyT - vel.y) * dt, -5, 5)
        local ay = C.GRAV + clamp(C.KV * (vyT - vel.y), -4, 4) + Iv
        hover = clamp(hover, 0.01, 1)
        P.lift = stage == "ID" and 1 or clamp(hover * ay / C.GRAV / math.max(nose.y, 0.5), 0, 1)
        local ax = clamp(-C.KHV * vel.x, -C.H_MAX, C.H_MAX)
        local az = clamp(-C.KHV * vel.z, -C.H_MAX, C.H_MAX)
        if stage ~= "DESCEND" then
          ax = clamp(-C.KH * (pos.x - start.x) - C.KHV * vel.x, -C.H_MAX, C.H_MAX)
          az = clamp(-C.KH * (pos.z - start.z) - C.KHV * vel.z, -C.H_MAX, C.H_MAX)
        end
        local lim = math.tan(math.rad(C.TILT_MAX)) * C.GRAV
        cmd = unit({ x = clamp(ax, -lim, lim), y = C.GRAV, z = clamp(az, -lim, lim) })
      else
        local altE = pos.y - cruiseY
        if stage == "CRUISE" then
          Iz = clamp(Iz - C.KIZ * altE * dt, -4, 4)
          local aY = C.GRAV + clamp(-C.KZ * altE - C.KVZ * vel.y, -5, 5) + Iz
          local vDes = math.min(C.V_CRUISE, V_APP + C.DRAG_K * math.max(dh - dRange - C.SLOW_MARGIN, 0))
          local dir = dh > 1 and mul(toT, 1 / dh) or { x = 0, y = 0, z = 0 }
          local hvv = { x = vel.x, y = 0, z = vel.z }
          local aH = mul(add(mul(dir, vDes), mul(hvv, -1)), C.KVH)
          if vh > 30 and dot(aH, hvv) < 0 then aH = add(aH, mul(hvv, -dot(aH, hvv) / (vh * vh))) end
          local aHm = math.sqrt(dot(aH, aH))
          local room = math.min(math.sqrt(math.max(tacc * tacc - aY * aY, 0)), aY * math.tan(math.rad(C.CRUISE_TILT)))
          if altE < -C.LOW_ALT then room = 0 end
          if aHm > room then aH = mul(aH, room / aHm) end
          W = add(aH, { x = 0, y = aY, z = 0 })
          local ix, iz = impact(pos, vel)
          local reach = (ix - pos.x) * dir.x + (iz - pos.z) * dir.z
          if reach >= dh and vh > 5 then
            stage, st = "DIVE", 0
            note(string.format("DIVE (coast) at %.0f blocks, %.0f m/s, height +%.0f over target (t %.1f)", dh, speed, pos.y - TGT.y, T))
          end
        elseif stage == "DIVE" then
          local ix, iz, tgo = impact(pos, vel)
          local m = { x = TGT.x - ix, y = 0, z = TGT.z - iz }
          local aC = mul(m, C.K_CORR * 2 / math.max(tgo, 0.6) ^ 2)
          local am = math.sqrt(dot(aC, aC))
          if am > tacc then aC = mul(aC, tacc / am) am = tacc end
          if am > C.CORR_MIN and tgo > C.HOLD_TGO then W = aC else W = mul(unit(vel), 0.001) end
        else
          local aY = C.GRAV + clamp(-C.KVZ * vel.y, -5, 5)
          local hv = { x = vel.x, y = 0, z = vel.z }
          local br = math.min(C.KBR * vh, aY * math.tan(math.rad(C.BRAKE_TILT)))
          W = add(vh > 0.1 and mul(hv, -br / vh) or { x = 0, y = 0, z = 0 }, { x = 0, y = aY, z = 0 })
          if vh < C.STOP_VH then stage, st = "DESCEND", 0 note(string.format("STOPPED at %.0f %.0f %.0f, descending", pos.x, pos.y, pos.z)) end
        end
        local want = unit(W)
        cmd = turnToward(cmd, want, math.rad(stage == "DIVE" and C.DIVE_RATE or C.CMD_RATE) * dt)
        local along = dot(W, nose)
        local liftP = along / tacc
        if stage == "DIVE" and dot(W, W) < 0.01 then liftP = 0 end
        if stage ~= "DIVE" and nose.y > 0.05 then liftP = math.min(liftP, (W.y + C.VY_MARGIN) / (tacc * nose.y)) end
        P.lift = clamp(liftP, 0, 1)
      end
      if stage ~= "ID" and A then
        local fast = stage == "CRUISE" or stage == "DIVE" or stage == "BRAKE" or stage == "TURN"
        local kp, kd = fast and C.KP_FAST or C.KP, fast and C.KD_FAST or C.KD
        local emax, amax = fast and C.ERR_MAX_FAST or C.ERR_MAX, fast and C.ALPHA_MAX_FAST or C.ALPHA_MAX
        local d = unit(toBody(w, u, cmd))
        local s = math.sqrt(d.x * d.x + d.z * d.z)
        local ex, ez = 0, 0
        if s > 1e-9 then
          local a = math.min(atan2(s, d.y), emax) / s
          ex, ez = d.z * a, -d.x * a
        end
        iI.x = clamp(iI.x + ex * dt, -C.I_MAX, C.I_MAX)
        iI.z = clamp(iI.z + ez * dt, -C.I_MAX, C.I_MAX)
        local axd = clamp(kp * ex + C.KI * iI.x - kd * om.x, -amax, amax)
        local azd = clamp(kp * ez + C.KI * iI.z - kd * om.z, -amax, amax)
        allocate(axd, azd)
      elseif stage ~= "ID" then
        for i = 1, steerN do P.noz[i] = 0 end
      end
    end
    log.writeLine(string.format("%.2f %s %.3f %.2f %.2f %.2f %.2f %.2f %+.2f %.2f %.1f %+.3f %+.3f %+.3f %.0f %.0f %.0f %.0f %.1f", T, stage, P.lift,
      P.noz[1] or 0, P.noz[2] or 0, P.noz[3] or 0, P.noz[4] or 0, h, vel.y, vh, tilt, om.x, om.y, om.z, loopMs, pos.x, pos.z, dh, speed))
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
