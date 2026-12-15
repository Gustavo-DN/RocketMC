local C = {
  HOST = "dock",
  OWN_R = 24,
  DT = 0.05,
  TV_TAU = 1.5,
}

local args = { ... }
local want = args[1] and args[1] ~= "-" and tostring(args[1]) or nil
if tonumber(args[2]) then C.OWN_R = tonumber(args[2]) end

local function now() return os.epoch("utc") end
local function v3(t) t = t or {} return { x = t.x or t[1] or 0, y = t.y or t[2] or 0, z = t.z or t[3] or 0 } end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2) end
local function isShip(k) return tostring(k.entityType):lower():find("ship", 1, true) or tostring(k.category):upper() == "SABLE" end

local radar
for _, n in ipairs(peripheral.getNames()) do
  for _, m in ipairs(peripheral.getMethods(n) or {}) do
    if m == "getTracks" and not radar then radar = peripheral.wrap(n) end
  end
end
if not radar then print("No radar with getTracks() found.") return end

local function send(msg)
  local text = textutils.serialiseJSON(msg)
  local f = io.open("net." .. C.HOST .. ".tmp", "w")
  if not f then return end
  f:write(text)
  f:close()
  if fs.exists("net." .. C.HOST .. ".json") then fs.delete("net." .. C.HOST .. ".json") end
  fs.move("net." .. C.HOST .. ".tmp", "net." .. C.HOST .. ".json")
end

local function radarPos()
  local ok, rp = pcall(radar.getPosition)
  if ok and type(rp) == "table" then return v3(rp), "radar" end
  if sublevel and sublevel.getLogicalPose then
    local okS, pose = pcall(sublevel.getLogicalPose)
    if okS and type(pose) == "table" and pose.position then return v3(pose.position), "boat" end
  end
  return nil
end

local seq, lock, lp, lt, lst, vel = 0, nil, nil, nil, nil, { x = 0, y = 0, z = 0 }
local rp0, src = radarPos()
if not rp0 and not want then print("This radar gives no position: run BoatRadar <xan ship id prefix>") return end
print("BoatRadar: looking for " .. (want and ("ship " .. want) or "the nearest ship farther than " .. C.OWN_R .. " blocks") .. (src and (" (our position from " .. src .. ")") or "") .. ". Ctrl+T to stop.")
while true do
  local ok, tr = pcall(radar.getTracks)
  local rp = radarPos() or rp0 or { x = 0, y = 0, z = 0 }
  local best, bd
  for _, k in pairs(ok and type(tr) == "table" and tr or {}) do
    if type(k) == "table" and isShip(k) then
      local p, id = v3(k.position), tostring(k.id or "")
      local d = dist(p, rp)
      local match
      if lock then match = id == lock
      elseif want then match = id:sub(1, #want) == want
      else match = d > C.OWN_R end
      if match and (not bd or d < bd) then best, bd = k, d end
    end
  end
  local t = now()
  if best then
    local p = v3(best.position)
    local stn = tonumber(best.scannedTime)
    if not lock then
      lock = tostring(best.id or "")
      print(string.format("Locked %s at %.0f blocks", lock, bd))
    end
    local fresh = not lp or (stn and stn ~= lst) or (not stn and (p.x ~= lp.x or p.y ~= lp.y or p.z ~= lp.z))
    if fresh then
      if lp then
        local dt = (stn and lst) and (stn - lst) / 20 or (t - lt) / 1000
        if dt > 0.02 then
          local f = math.min(1, dt / C.TV_TAU)
          vel = { x = vel.x + ((p.x - lp.x) / dt - vel.x) * f, y = vel.y + ((p.y - lp.y) / dt - vel.y) * f, z = vel.z + ((p.z - lp.z) / dt - vel.z) * f }
        end
      end
      lp, lt, lst = p, t, stn
    end
    seq = seq + 1
    send({ seq = seq, t = lt, id = lock, p = lp, v = vel })
    term.setCursorPos(1, 3)
    term.clearLine()
    term.write(string.format("%s  %.0f blocks  %.1f m/s  scan %.1f s old  msg %d", lock:sub(1, 8), bd, math.sqrt(vel.x ^ 2 + vel.y ^ 2 + vel.z ^ 2), (t - lt) / 1000, seq))
  end
  sleep(C.DT)
end
