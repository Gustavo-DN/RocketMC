local C = {
  HOST = "dock",
  OWN_R = 24,
  DT = 0.05,
  TV_TAU = 0.75,
  DRAW_DT = 0.25,
  GONE_T = 5,
  DISH_PER_RPM = -0.74,
  DISH_OFF = -3,
  DISH_K = 3,
  DISH_RPM_MAX = 128,
  SEARCH_RPM = 256,
  LOCK_LOST = 2,
  MAX_JUMP_V = 150,
  JUMP_MAX = 3,
  STILL_BEAM = 25,
  SCAN_TIME = false,
  TICK_MS = 50,
  OFF_RELAX = 0.02,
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
local rsc
for _, n in ipairs(peripheral.getNames()) do
  for _, m in ipairs(peripheral.getMethods(n) or {}) do
    if m == "setTargetSpeed" and not rsc then rsc = peripheral.wrap(n) end
  end
end
if not radar.getRotation then rsc = nil end

local function radarPos()
  local ok, rp = pcall(radar.getPosition)
  if ok and type(rp) == "table" then return v3(rp) end
  if sublevel and sublevel.getLogicalPose then
    local okS, pose = pcall(sublevel.getLogicalPose)
    if okS and type(pose) == "table" and pose.position then return v3(pose.position) end
  end
  return nil
end

local LINK, TMP = "net." .. C.HOST .. ".json", "net." .. C.HOST .. ".tmp"
local function send(msg)
  local f = io.open(TMP, "w")
  if not f then return end
  f:write(textutils.serialiseJSON(msg))
  f:close()
  if fs.exists(LINK) then fs.delete(LINK) end
  fs.move(TMP, LINK)
end
local function unsend()
  if fs.exists(LINK) then fs.delete(LINK) end
end

local ships, list = {}, {}
local lock, seq, scroll, running = nil, 0, 0, true
local status = "Click a ship to send the rocket after it."
local myPos

local dishRot, dishRpm, dishMode = nil, nil, "SPIN"
local offEst, offT
local function setDish(rpm)
  rpm = math.floor(rpm + 0.5)
  if rpm ~= dishRpm then pcall(rsc.setTargetSpeed, rpm) dishRpm = rpm end
end
local function scan()
  local ok, tr
  if rsc then
    parallel.waitForAll(function() ok, tr = pcall(radar.getTracks) end, function() local okr, r = pcall(radar.getRotation) dishRot = okr and tonumber(r) or nil end)
  else
    ok, tr = pcall(radar.getTracks)
  end
  myPos = radarPos() or myPos
  local t = now()
  for _, k in pairs(ok and type(tr) == "table" and tr or {}) do
    if type(k) == "table" and isShip(k) then
      local id = tostring(k.id or "?")
      local p, stn = v3(k.position), tonumber(k.scannedTime)
      local ts = t
      if stn and C.SCAN_TIME then
        local o = t - stn * C.TICK_MS
        offEst = offEst and math.min(offEst + C.OFF_RELAX * math.max(t - (offT or t), 0), o) or o
        offT = t
        ts = math.min(t, offEst + stn * C.TICK_MS)
      end
      local s = ships[id]
      if not s then
        s = { id = id, p = p, t = ts, st = stn, v = { x = 0, y = 0, z = 0 }, seen = t, bad = 0 }
        ships[id] = s
      elseif math.abs(p.x - s.p.x) + math.abs(p.y - s.p.y) + math.abs(p.z - s.p.z) > 0.01 then
        local dt = (ts - s.t) / 1000
        local pr = { x = s.p.x + s.v.x * dt, y = s.p.y + s.v.y * dt, z = s.p.z + s.v.z * dt }
        if dt > 0.02 and dist(p, pr) > C.MAX_JUMP_V * dt + 3 and s.bad < C.JUMP_MAX then
          s.bad = s.bad + 1
        else
          if dt > 0.02 and s.bad < C.JUMP_MAX then
            local f = math.min(1, dt / C.TV_TAU)
            s.v = { x = s.v.x + ((p.x - s.p.x) / dt - s.v.x) * f, y = s.v.y + ((p.y - s.p.y) / dt - s.v.y) * f, z = s.v.z + ((p.z - s.p.z) / dt - s.v.z) * f }
          elseif s.bad >= C.JUMP_MAX then
            s.v = { x = 0, y = 0, z = 0 }
          end
          s.p, s.t, s.st, s.bad = p, ts, stn, 0
        end
      elseif stn and stn ~= s.st and dishRot and myPos and math.abs(((math.deg(math.atan2(p.x - myPos.x, p.z - myPos.z)) + C.DISH_OFF - dishRot + 180) % 360) - 180) < C.STILL_BEAM then
        local f = math.min(1, (ts - s.t) / 1000 / C.TV_TAU)
        s.v = { x = s.v.x * (1 - f), y = s.v.y * (1 - f), z = s.v.z * (1 - f) }
        s.t, s.st = ts, stn
      end
      s.seen = t
    end
  end
  list = {}
  for id, s in pairs(ships) do
    if t - s.seen > C.GONE_T * 1000 and id ~= lock then ships[id] = nil
    else
      s.d = myPos and dist(s.p, myPos) or nil
      s.own = s.d ~= nil and s.d < C.OWN_R
      list[#list + 1] = s
    end
  end
  table.sort(list, function(a, b) return (a.d or 1e9) < (b.d or 1e9) end)
  if not lock and want then
    for _, s in ipairs(list) do
      if s.id:sub(1, #want) == want and not s.own then
        lock = s.id
        status = "Locked " .. s.id:sub(1, 8) .. " (from the command line)."
        break
      end
    end
  end
  local s = lock and ships[lock]
  if s then
    seq = seq + 1
    send({ seq = seq, t = s.t, id = s.id, p = s.p, v = s.v, st = s.st })
  end
  if rsc then
    if s and myPos and dishRot and (t - s.t) < C.LOCK_LOST * 1000 then
      local age = (t - s.t) / 1000
      local q = { x = s.p.x + s.v.x * age, z = s.p.z + s.v.z * age }
      local dx, dz = q.x - myPos.x, q.z - myPos.z
      local want = (math.deg(math.atan2(dx, dz)) + C.DISH_OFF) % 360
      local err = (want - dishRot + 180) % 360 - 180
      local r2 = math.max(dx * dx + dz * dz, 1)
      local ff = math.deg((dz * s.v.x - dx * s.v.z) / r2)
      local rate = C.DISH_K * err + ff
      setDish(math.max(-C.DISH_RPM_MAX, math.min(C.DISH_RPM_MAX, rate / C.DISH_PER_RPM)))
      dishMode = "LOCK"
    else
      setDish(C.SEARCH_RPM)
      dishMode = "SEARCH"
    end
  end
end

local W, H = term.getSize()
local colour = term.isColour and term.isColour()
local function col(fg, bg)
  if not colour then return end
  if fg then term.setTextColour(fg) end
  if bg then term.setBackgroundColour(bg) end
end
local function at(x, y, txt, fg, bg)
  term.setCursorPos(x, y)
  col(fg, bg)
  term.write(txt)
end
local function pad(s) return (s .. string.rep(" ", W)):sub(1, W) end
local function heading(v)
  if math.sqrt(v.x * v.x + v.z * v.z) < 0.5 then return "-" end
  local a = (math.deg(math.atan2(v.x, -v.z)) + 360) % 360
  local names = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
  return string.format("%3d %s", math.floor(a + 0.5) % 360, names[math.floor((a + 22.5) / 45) % 8 + 1])
end
local ROW0 = 3
local function rows() return H - ROW0 - 1 end

local function draw()
  col(colours.white, colours.black)
  term.clear()
  at(1, 1, pad(" BOAT RADAR"), colours.black, colours.lightBlue)
  local hdr = string.format("%d ship%s ", #list, #list == 1 and "" or "s")
  at(W - #hdr + 1, 1, hdr, colours.black, colours.lightBlue)
  at(1, 2, pad(" ID         DIST    Y  SPEED  HEADING"), colours.lightGrey, colours.black)
  local t = now()
  for i = 1, rows() do
    local s = list[i + scroll]
    if s then
      local age = (t - s.seen) / 1000
      local spd = math.sqrt(s.v.x ^ 2 + s.v.y ^ 2 + s.v.z ^ 2)
      local line = string.format(" %-9s %6s %4d %4.0f m/s  %s", s.id:sub(1, 9), s.d and string.format("%.0f", s.d) or "?", math.floor(s.p.y + 0.5), spd, heading(s.v))
      if s.own then line = line .. "  BOAT/ROCKET" elseif age > 2 then line = line .. "  LOST" end
      local fg, bg = colours.white, colours.black
      if s.id == lock then fg, bg = colours.black, colours.lime
      elseif s.own then fg = colours.grey
      elseif age > 2 then fg = colours.orange end
      at(1, ROW0 + i - 1, pad(line), fg, bg)
    end
  end
  if scroll > 0 then at(W, ROW0, "^", colours.yellow, colours.black) end
  if #list > rows() + scroll then at(W, ROW0 + rows() - 1, "v", colours.yellow, colours.black) end
  local s = lock and ships[lock]
  if s then
    local age = (t - s.t) / 1000
    local ok = age < 2
    at(1, H - 1, pad(string.format(" TARGET %s  %s  scan %.1fs  msg %d  %s", s.id:sub(1, 8), ok and "SENDING" or "STALE", age, seq, rsc and dishMode or "")), colours.black, ok and colours.lime or colours.orange)
  else
    at(1, H - 1, pad(" " .. status), colours.white, colours.grey)
  end
  at(1, H, pad(""), colours.white, colours.black)
  at(2, H, "[ UNLOCK ]", colours.white, colours.red)
  at(14, H, "[ QUIT ]", colours.white, colours.grey)
  at(24, H, "click a ship, scroll", colours.lightGrey, colours.black)
  col(colours.white, colours.black)
end

local function unlock()
  lock = nil
  unsend()
  status = "Unlocked: the rocket gets nothing now."
end
local function pick(i)
  local s = list[i + scroll]
  if not s then return end
  if s.own then
    status = "That ship is within " .. C.OWN_R .. " blocks: it's the boat or the rocket."
    lock = nil
    unsend()
    return
  end
  lock, seq = s.id, 0
  status = "Locked " .. s.id:sub(1, 8)
end

local function radarLoop()
  while running do
    scan()
    sleep(C.DT)
  end
end
local function drawLoop()
  while running do
    draw()
    sleep(C.DRAW_DT)
  end
end
local function input()
  while running do
    local ev, a, x, y = os.pullEvent()
    if ev == "mouse_click" or ev == "monitor_touch" then
      if y >= ROW0 and y < ROW0 + rows() then pick(y - ROW0 + 1)
      elseif y == H and x >= 2 and x <= 11 then unlock()
      elseif y == H and x >= 14 and x <= 21 then running = false end
      draw()
    elseif ev == "mouse_scroll" then
      scroll = math.max(0, math.min(scroll + a, math.max(0, #list - rows())))
      draw()
    elseif ev == "key" and a == keys.q then
      running = false
    elseif ev == "key" and a == keys.u then
      unlock()
      draw()
    elseif ev == "term_resize" then
      W, H = term.getSize()
    end
  end
end

parallel.waitForAny(radarLoop, drawLoop, input)
unsend()
if rsc then pcall(rsc.setTargetSpeed, C.SEARCH_RPM) end
col(colours.white, colours.black)
term.clear()
term.setCursorPos(1, 1)
print("BoatRadar stopped. Link file removed.")
