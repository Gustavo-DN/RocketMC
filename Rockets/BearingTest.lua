local C = {
  SPIN_RPM = 16,
  SPIN_T = 4,
  HOLD_T = 10,
  SECTOR_T = 20,
  SECTOR_W = 12,
  SECTOR_RPM = 8,
  OWN_R = 24,
  LOG = "bearingtest.log",
  TXT = "bearingtest.txt",
}

local args = { ... }
local want = args[1]
local radar, rsc, radarName, rscName
for _, n in ipairs(peripheral.getNames()) do
  local ok, ms = pcall(peripheral.getMethods, n)
  local has = {}
  for _, m in ipairs(ok and ms or {}) do has[m] = true end
  if has.getTracks and has.getRotation and not radar then radar, radarName = peripheral.wrap(n), n end
  if has.setTargetSpeed and not rsc then rsc, rscName = peripheral.wrap(n), n end
end
if not radar then print("No bearing radar (getTracks + getRotation) found.") return end
if not rsc then print("No rotation speed controller (setTargetSpeed) found.") return end

local log = fs.open(C.LOG, "w")
local lines = {}
local function note(s)
  print(s)
  lines[#lines + 1] = s
  log.writeLine("EVENT " .. s)
  log.flush()
end
local function now() return os.epoch("utc") / 1000 end
local function call(f, ...)
  local ok, v = pcall(f, ...)
  if ok then return v end
  return nil
end
local function str(v)
  if type(v) == "table" then return textutils.serialize(v, { compact = true }) end
  return tostring(v)
end
local function setSpeed(s) pcall(rsc.setTargetSpeed, s) end

local myPos
local function boatPos()
  local p = call(radar.getPosition)
  if type(p) == "table" and (p.x or p[1]) then return { x = p.x or p[1], y = p.y or p[2], z = p.z or p[3] } end
  if sublevel then
    local pose = call(sublevel.getLogicalPose)
    if type(pose) == "table" and type(pose.position) == "table" then
      local q = pose.position
      return { x = q.x or q[1], y = q.y or q[2], z = q.z or q[3] }
    end
  end
  return nil
end

note(string.format("RADAR %s, speed controller %s", radarName, rscName))
note("dishCount " .. str(call(radar.getDishCount)) .. ", fov " .. str(call(radar.getFov)) .. ", range " .. str(call(radar.getRange)))
note("rotationSpeed " .. str(call(radar.getRotationSpeed)) .. ", rotation " .. str(call(radar.getRotation)) .. ", running " .. str(call(radar.isRunning)) .. ", assembled " .. str(call(radar.isAssembled)))
myPos = boatPos()
note("boat position " .. str(myPos))

local rot, tracks
local function read()
  parallel.waitForAll(function() rot = call(radar.getRotation) end, function() tracks = call(radar.getTracks) end)
end

local period
local lastRot, unwrapped, maxRaw = nil, 0, 0
local function updateAngle()
  local r = tonumber(rot)
  if not r then return end
  maxRaw = math.max(maxRaw, math.abs(r))
  local P = period or 360
  if lastRot then
    local d = r - lastRot
    if d > P / 2 then d = d - P elseif d < -P / 2 then d = d + P end
    unwrapped = unwrapped + d
  end
  lastRot = r
end

local tgtId
local function pickTarget()
  local best, bd
  for _, k in pairs(type(tracks) == "table" and tracks or {}) do
    if type(k) == "table" and (tostring(k.category):upper() == "SABLE" or tostring(k.entityType):lower():find("ship", 1, true)) then
      local id = tostring(k.id or "")
      local p = k.position or {}
      local d = myPos and math.sqrt(((p.x or 0) - myPos.x) ^ 2 + ((p.y or 0) - myPos.y) ^ 2 + ((p.z or 0) - myPos.z) ^ 2) or 1e9
      local ok = (want and id:sub(1, #want) == want) or (not want and d > C.OWN_R)
      if ok and (not bd or d < bd) then best, bd = k, d end
    end
  end
  return best, bd
end
local function findTarget()
  for _, k in pairs(type(tracks) == "table" and tracks or {}) do
    if type(k) == "table" and tostring(k.id or "") == tgtId then return k end
  end
end

local det = {}
local lastSt
local function checkDetect(phase, t)
  local k = tgtId and findTarget()
  if not k then return false end
  local st = tonumber(k.scannedTime)
  local p = k.position or {}
  local fresh = st and st ~= lastSt
  if fresh then
    lastSt = st
    det[#det + 1] = { phase = phase, t = t, rot = tonumber(rot), unw = unwrapped }
    log.writeLine(string.format("%.2f DETECT %s rot %s unw %.1f st %s pos %.1f %.1f %.1f", t, phase, str(rot), unwrapped, str(st), p.x or 0, p.y or 0, p.z or 0))
  end
  return fresh
end

local function stats(phase)
  local n, gaps, mx, prev = 0, 0, 0, nil
  for _, d in ipairs(det) do
    if d.phase == phase then
      n = n + 1
      if prev then
        local g = d.t - prev
        gaps = gaps + g
        mx = math.max(mx, g)
      end
      prev = d.t
    end
  end
  return n, n > 1 and gaps / (n - 1) or 0, mx
end

note("WAITING for a target ship (spinning to find it)...")
setSpeed(C.SPIN_RPM)
local t0 = now()
while not tgtId and now() - t0 < 30 do
  read()
  updateAngle()
  local k, d = pickTarget()
  if k then
    tgtId = tostring(k.id)
    note(string.format("TARGET %s at %.0f blocks", tgtId, d or -1))
  end
  sleep(0)
end
if not tgtId then
  setSpeed(0)
  note("No target ship found in 30 s. Give an id prefix: BearingTest <id>")
  log.close()
  return
end

note(string.format("PHASE 1 SPIN: %d RPM for %d s, then %d RPM", C.SPIN_RPM, C.SPIN_T, -C.SPIN_RPM))
local function spin(rpm, label)
  setSpeed(rpm)
  sleep(0.5)
  read()
  updateAngle()
  local ts, us = now(), unwrapped
  while now() - ts < C.SPIN_T do
    read()
    updateAngle()
    checkDetect(label, now() - t0)
    log.writeLine(string.format("%.2f %s rot %s unw %.1f", now() - t0, label, str(rot), unwrapped))
    sleep(0)
  end
  local rate = (unwrapped - us) / (now() - ts)
  note(string.format("%s %d RPM: rotation changes %.1f per s (raw values up to %.2f)", label, rpm, rate, maxRaw))
  return rate
end
local r1 = spin(C.SPIN_RPM, "SPIN+")
if maxRaw < 7 then period = 2 * math.pi note("rotation looks like RADIANS") else period = 360 note("rotation looks like DEGREES") end
local r2 = spin(-C.SPIN_RPM, "SPIN-")
local perRpm = (r1 - r2) / (2 * C.SPIN_RPM)
note(string.format("RESULT: %.2f units of rotation per s per RPM (sign: + RPM makes rotation %s)", perRpm, perRpm >= 0 and "INCREASE" or "DECREASE"))
local n1, g1, m1 = stats("SPIN+")
local n2, g2, m2 = stats("SPIN-")
note(string.format("detections while spinning: %d + %d, mean gap %.2f / %.2f s, max %.2f / %.2f s", n1, n2, g1, g2, m1, m2))

local lastDet
for i = #det, 1, -1 do if det[i].rot then lastDet = det[i] break end end
if not lastDet then
  setSpeed(0)
  note("Target never detected while spinning: stopping.")
  log.close()
  return
end

local function wrapDiff(a, b)
  local P = period
  local d = a - b
  while d > P / 2 do d = d - P end
  while d < -P / 2 do d = d + P end
  return d
end
local scale = period == 360 and 1 or (2 * math.pi / 360)
local sgn = perRpm >= 0 and 1 or -1

note(string.format("PHASE 2 HOLD: point at the last detection angle %.2f and stay %d s", lastDet.rot, C.HOLD_T))
local center = lastDet.rot
local th = now()
while now() - th < C.HOLD_T do
  read()
  updateAngle()
  local e = wrapDiff(center, tonumber(rot) or center)
  local rpm = math.max(-C.SPIN_RPM, math.min(C.SPIN_RPM, sgn * e / (scale * 2)))
  if math.abs(e) < 1 * scale then rpm = 0 end
  setSpeed(math.floor(rpm + 0.5))
  checkDetect("HOLD", now() - t0)
  log.writeLine(string.format("%.2f HOLD rot %s err %.2f rpm %d", now() - t0, str(rot), e, math.floor(rpm + 0.5)))
  sleep(0)
end
local nh, gh, mh = stats("HOLD")
note(string.format("HOLD: %d detections in %d s, mean gap %.2f s, max %.2f s", nh, C.HOLD_T, gh, mh))

note(string.format("PHASE 3 SECTOR: sweep +-%d around the target at %d RPM, %d s, re-centred on each detection", C.SECTOR_W, C.SECTOR_RPM, C.SECTOR_T))
local dir = 1
local tsct = now()
while now() - tsct < C.SECTOR_T do
  read()
  updateAngle()
  if checkDetect("SECTOR", now() - t0) and tonumber(rot) then center = tonumber(rot) end
  local e = wrapDiff(tonumber(rot) or center, center)
  if e > C.SECTOR_W * scale then dir = -sgn elseif e < -C.SECTOR_W * scale then dir = sgn end
  setSpeed(dir * C.SECTOR_RPM)
  log.writeLine(string.format("%.2f SECTOR rot %s off %.2f dir %d", now() - t0, str(rot), e, dir))
  sleep(0)
end
local ns, gs, ms = stats("SECTOR")
note(string.format("SECTOR: %d detections in %d s, mean gap %.2f s, max %.2f s", ns, C.SECTOR_T, gs, ms))

setSpeed(C.SPIN_RPM)
note("DONE: radar back to spinning at " .. C.SPIN_RPM .. " RPM. Send bearingtest.txt and bearingtest.log.")
log.close()
local f = fs.open(C.TXT, "w")
f.writeLine("BEARING TEST")
for _, s in ipairs(lines) do f.writeLine(s) end
f.close()
