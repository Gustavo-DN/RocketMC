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
  LOCK_LOST = 5,
  MAX_JUMP_V = 150,
  JUMP_MAX = 3,
  STILL_BEAM = 25,
  SCAN_TIME = false,
  TICK_MS = 50,
  OFF_RELAX = 0.02,
  MON_SIDE = "right",
  MON_SCALE = 0.5,
  GFX = true,
  SCOPE_DT = 0.25,
  SCALES = { 250, 500, 1000, 2000, 4000 },
  LEAD_T = 10,
  TRAIL_DT = 1,
  TRAIL_N = 30,
  THREAT_T = 30,
  THREAT_R = 150,
  BV_TAU = 1,
  SOUND = true,
  FRIENDS_FILE = "boatradar.friends",
  BLOG = "boatradar.log",
  BLOG_DT = 0.5,
  BLOG_KB = 40,
  BLOG_OLD = "boatradar.old.log",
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
local sendErr
local function send(msg)
  local f, err = io.open(TMP, "w")
  if not f then sendErr = tostring(err) return end
  f:write(textutils.serialiseJSON(msg))
  f:close()
  if fs.exists(LINK) then fs.delete(LINK) end
  local ok, mErr = pcall(fs.move, TMP, LINK)
  sendErr = (not ok) and tostring(mErr) or (not fs.exists(LINK) and "file missing after write" or nil)
end
local function unsend()
  if fs.exists(LINK) then fs.delete(LINK) end
end

local ships, list = {}, {}
local blog, blogT, blogBytes = nil, 0, 0
do
  local ok, f = pcall(fs.open, C.BLOG, "w")
  if ok and f then
    blog = f
    blog.writeLine("ms locked fresh_age_s dist seen_age_s seq dish rot")
  end
end
local boatV, lastMy, lastMyT = { x = 0, y = 0, z = 0 }, nil, nil
local friends = {}
if fs.exists(C.FRIENDS_FILE) then
  local f = fs.open(C.FRIENDS_FILE, "r")
  for l in (f.readAll() or ""):gmatch("[^\r\n]+") do friends[l] = true end
  f.close()
end
local function saveFriends()
  local f = fs.open(C.FRIENDS_FILE, "w")
  for id in pairs(friends) do f.writeLine(id) end
  f.close()
end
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
  local t = now()
  local np = radarPos()
  if np and lastMyT and t - lastMyT > 200 then
    local dt = (t - lastMyT) / 1000
    local f = math.min(1, dt / C.BV_TAU)
    boatV = { x = boatV.x + ((np.x - lastMy.x) / dt - boatV.x) * f, y = 0, z = boatV.z + ((np.z - lastMy.z) / dt - boatV.z) * f }
    lastMy, lastMyT = np, t
  elseif np and not lastMyT then lastMy, lastMyT = np, t end
  myPos = np or myPos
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
        s = { id = id, p = p, t = ts, st = stn, v = { x = 0, y = 0, z = 0 }, seen = t, bad = 0, trail = {}, born = myPos ~= nil and dist(p, myPos) < C.OWN_R }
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
      local spd = math.sqrt(s.v.x ^ 2 + s.v.y ^ 2 + s.v.z ^ 2)
      s.rocket = s.born and not s.own and spd > 10
      s.friend = friends[id] == true
      s.threat = false
      if myPos and not s.own and not s.friend and not s.rocket and id ~= lock then
        local rx, ry, rz = s.p.x - myPos.x, s.p.y - myPos.y, s.p.z - myPos.z
        local wx, wy, wz = s.v.x - boatV.x, s.v.y, s.v.z - boatV.z
        local vv = wx * wx + wy * wy + wz * wz
        if vv > 25 then
          local tc = -(rx * wx + ry * wy + rz * wz) / vv
          local dc = math.sqrt((rx + wx * tc) ^ 2 + (ry + wy * tc) ^ 2 + (rz + wz * tc) ^ 2)
          s.tc, s.dc = tc, dc
          s.threat = tc > 0 and tc < C.THREAT_T and dc < C.THREAT_R
        end
      end
      if t - (s.trT or 0) > C.TRAIL_DT * 1000 then
        s.trT = t
        table.insert(s.trail, { x = s.p.x, z = s.p.z })
        if #s.trail > C.TRAIL_N then table.remove(s.trail, 1) end
      end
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
  if blog and t - blogT >= C.BLOG_DT * 1000 then
    blogT = t
    blog.writeLine(string.format("%d %s %s %s %s %d %s %s", t, s and s.id:sub(1, 8) or "-", s and string.format("%.2f", (t - s.t) / 1000) or "-",
      (s and s.d) and string.format("%.0f", s.d) or "-", s and string.format("%.0f", (t - s.seen) / 1000) or "-", seq, dishMode, dishRot and string.format("%.0f", dishRot) or "-"))
    blog.flush()
    blogBytes = blogBytes + 60
    if blogBytes > C.BLOG_KB * 1024 then
      blog.close()
      if fs.exists(C.BLOG_OLD) then fs.delete(C.BLOG_OLD) end
      fs.move(C.BLOG, C.BLOG_OLD)
      blog = fs.open(C.BLOG, "w")
      blogBytes = 0
    end
  end
  if rsc then
    if s and myPos and dishRot and (t - math.max(s.t, s.seen)) < C.LOCK_LOST * 1000 then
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
      if s.own then line = line .. "  BOAT/ROCKET" elseif age > 2 then line = line .. "  LOST"
      elseif s.rocket then line = line .. "  ROCKET" elseif s.threat then line = line .. string.format("  INBOUND %ds", s.tc) elseif s.friend then line = line .. "  FRIEND" end
      local fg, bg = colours.white, colours.black
      if s.id == lock then fg, bg = colours.black, colours.lime
      elseif s.own then fg = colours.grey
      elseif age > 2 then fg = colours.orange
      elseif s.threat then fg = colours.red
      elseif s.rocket then fg = colours.cyan
      elseif s.friend then fg = colours.lightBlue end
      at(1, ROW0 + i - 1, pad(line), fg, bg)
    end
  end
  if scroll > 0 then at(W, ROW0, "^", colours.yellow, colours.black) end
  if #list > rows() + scroll then at(W, ROW0 + rows() - 1, "v", colours.yellow, colours.black) end
  local s = lock and ships[lock]
  if s and sendErr then
    at(1, H - 1, pad(" LINK WRITE FAILED: " .. sendErr), colours.white, colours.red)
  elseif s then
    local age = (t - s.t) / 1000
    local ok = age < 2
    at(1, H - 1, pad(string.format(" TARGET %s  %s  scan %.1fs  msg %d  %s", s.id:sub(1, 8), ok and "SENDING" or "STALE", age, seq, rsc and dishMode or "")), colours.black, ok and colours.lime or colours.orange)
  else
    at(1, H - 1, pad(" " .. status), colours.white, colours.grey)
  end
  at(1, H, pad(""), colours.white, colours.black)
  at(2, H, "[ UNLOCK ]", colours.white, colours.red)
  at(14, H, "[ QUIT ]", colours.white, colours.grey)
  at(24, H, "click a ship, F friend", colours.lightGrey, colours.black)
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

local function toggleFriend()
  if not lock then status = "Lock a ship first, then F marks it friendly." return end
  if friends[lock] then friends[lock] = nil status = "Unmarked " .. lock:sub(1, 8) .. " as friendly."
  else friends[lock] = true status = "Marked " .. lock:sub(1, 8) .. " as friendly." end
  saveFriends()
end

local SC = {}
do
  local m
  local okT, ty = pcall(peripheral.getType, C.MON_SIDE)
  if okT and ty == "monitor" then m = peripheral.wrap(C.MON_SIDE) else m = peripheral.find("monitor") end
  SC.mon = m
end
local FONT = {
  ["0"] = { 7, 5, 5, 5, 7 }, ["1"] = { 2, 6, 2, 2, 7 }, ["2"] = { 7, 1, 7, 4, 7 }, ["3"] = { 7, 1, 3, 1, 7 },
  ["4"] = { 5, 5, 7, 1, 1 }, ["5"] = { 7, 4, 7, 1, 7 }, ["6"] = { 7, 4, 7, 5, 7 }, ["7"] = { 7, 1, 1, 2, 2 },
  ["8"] = { 7, 5, 7, 5, 7 }, ["9"] = { 7, 5, 7, 1, 7 }, A = { 2, 5, 7, 5, 5 }, B = { 6, 5, 6, 5, 6 },
  C = { 3, 4, 4, 4, 3 }, D = { 6, 5, 5, 5, 6 }, E = { 7, 4, 6, 4, 7 }, F = { 7, 4, 6, 4, 4 },
  G = { 3, 4, 5, 5, 3 }, H = { 5, 5, 7, 5, 5 }, I = { 7, 2, 2, 2, 7 }, J = { 1, 1, 1, 5, 2 },
  K = { 5, 5, 6, 5, 5 }, L = { 4, 4, 4, 4, 7 }, M = { 5, 7, 5, 5, 5 }, N = { 5, 7, 7, 7, 5 },
  O = { 2, 5, 5, 5, 2 }, P = { 6, 5, 6, 4, 4 }, Q = { 2, 5, 5, 6, 3 }, R = { 6, 5, 6, 5, 5 },
  S = { 3, 4, 2, 1, 6 }, T = { 7, 2, 2, 2, 2 }, U = { 5, 5, 5, 5, 7 }, V = { 5, 5, 5, 5, 2 },
  W = { 5, 5, 7, 7, 5 }, X = { 5, 5, 2, 5, 5 }, Y = { 5, 5, 2, 2, 2 }, Z = { 7, 1, 2, 4, 7 },
  ["."] = { 0, 0, 0, 0, 2 }, ["-"] = { 0, 0, 7, 0, 0 }, ["+"] = { 0, 2, 7, 2, 0 }, ["/"] = { 1, 1, 2, 4, 4 },
  [":"] = { 0, 2, 0, 2, 0 }, ["%"] = { 5, 1, 2, 4, 5 }, ["^"] = { 2, 5, 0, 0, 0 }, v = { 0, 0, 5, 5, 2 },
  ["<"] = { 1, 2, 4, 2, 1 }, [">"] = { 4, 2, 1, 2, 4 }, ["["] = { 6, 4, 4, 4, 6 }, ["]"] = { 3, 1, 1, 1, 3 },
  ["="] = { 0, 7, 0, 7, 0 }, [" "] = { 0, 0, 0, 0, 0 },
}
local function cidx(c) local i = 0 while c > 1 do c = c / 2 i = i + 1 end return i end
local K = {
  bg = cidx(colours.black), grid = cidx(colours.green), wedge = cidx(colours.brown), hi = cidx(colours.lime),
  own = cidx(colours.grey), dim = cidx(colours.lightGrey), cont = cidx(colours.yellow), threat = cidx(colours.red),
  lost = cidx(colours.orange), rocket = cidx(colours.cyan), friend = cidx(colours.blue), white = cidx(colours.white),
  edge = cidx(colours.purple), btn = cidx(colours.grey), panel = cidx(colours.black),
}
local PAL = {
  [colours.green] = 0x1d6e2a, [colours.brown] = 0x0c2e12, [colours.lime] = 0x5cff5c, [colours.yellow] = 0xffd23f,
  [colours.red] = 0xff3030, [colours.orange] = 0xff8c1a, [colours.cyan] = 0x30e0ff, [colours.blue] = 0x5a78ff,
  [colours.purple] = 0x5a1818, [colours.grey] = 0x444444, [colours.lightGrey] = 0x9a9a9a, [colours.black] = 0x000000,
}
local HEX = "0123456789abcdef"

function SC.init()
  local m = SC.mon
  if not m then return end
  pcall(m.setTextScale, C.MON_SCALE)
  for c, rgb in pairs(PAL) do pcall(m.setPaletteColour, c, rgb) end
  SC.cw, SC.ch = m.getSize()
  SC.gfx = false
  if C.GFX and m.setGraphicsMode and m.drawPixels then
    SC.gfx = pcall(m.setGraphicsMode, 1) or pcall(m.setGraphicsMode, true)
  end
  if SC.gfx then
    local ok, pw, ph = pcall(m.getSize, 1)
    if not ok or type(pw) ~= "number" or pw <= SC.cw then pw, ph = SC.cw * 6, SC.ch * 9 end
    SC.uw, SC.uh, SC.ay = pw, ph, 1
    SC.fs = math.min(pw, ph) >= 240 and 2 or 1
  else
    pcall(m.setBackgroundColour, colours.black)
    pcall(m.clear)
    SC.uw, SC.uh, SC.ay, SC.fs = SC.cw, SC.ch, 6 / 9, 1
  end
  SC.lh = SC.gfx and 7 * SC.fs or 1
  local top, bot = SC.lh + 2, 3 * SC.lh + (SC.gfx and 6 * SC.fs + 4 or 3)
  local avail = SC.uh - top - bot
  SC.R = math.floor(math.max(4, math.min(SC.uw / 2 - 2, avail / 2 / SC.ay)))
  SC.cx = math.floor(SC.uw / 2)
  SC.cy = math.floor(top + avail / 2)
  SC.zi = 0
  SC.frame = 0
  local okF, fov = pcall(radar.getFov)
  SC.fov = okF and tonumber(fov) or nil
  local okR, rr = pcall(radar.getRange)
  SC.rmax = okR and tonumber(rr) or nil
  SC.sound = C.SOUND and peripheral.find("speaker") or nil
  SC.known, SC.t0, SC.noteT = {}, now(), 0
  SC.buildBG()
end

local fb, ov
local function plot(x, y, c, under)
  x, y = math.floor(x + 0.5), math.floor(y + 0.5)
  if x < 0 or y < 0 or x >= SC.uw or y >= SC.uh then return end
  local row = fb[y + 1]
  if not under or row[x + 1] == K.bg then row[x + 1] = c end
end
local function rect(x, y, w, h, c)
  for j = math.floor(y), math.floor(y + h - 1) do
    for i = math.floor(x), math.floor(x + w - 1) do plot(i, j, c) end
  end
end
local function line(x0, y0, x1, y1, c, dot, under)
  local n = math.max(1, math.floor(math.max(math.abs(x1 - x0), math.abs(y1 - y0) / SC.ay) + 0.5))
  for i = 0, n, dot or 1 do
    local f = i / n
    plot(x0 + (x1 - x0) * f, y0 + (y1 - y0) * f, c, under)
  end
end
local function ring(r, c, step)
  local n = math.max(12, math.floor(2 * math.pi * r / (step or 1)))
  for i = 0, n - 1 do
    local a = 2 * math.pi * i / n
    plot(SC.cx + r * math.sin(a), SC.cy + r * math.cos(a) * SC.ay, c)
  end
end
local function tw(s, sc)
  if not SC.gfx then return #s end
  sc = sc or SC.fs
  return #s * 4 * sc - sc
end
local function txt(x, y, s, c, sc, bgc)
  s = tostring(s)
  if bgc then rect(x - 1, y - 1, tw(s, sc) + 2, (SC.gfx and 5 * (sc or SC.fs) or 1) + (SC.gfx and 2 or 0), bgc) end
  if not SC.gfx then
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    if y < 0 or y >= SC.uh then return end
    for i = 1, #s do
      if x + i - 1 >= 0 and x + i - 1 < SC.uw then ov[y + 1][x + i] = { s:sub(i, i), c } end
    end
    return
  end
  sc = sc or SC.fs
  for i = 1, #s do
    local ch = s:sub(i, i)
    local g = FONT[ch] or FONT[ch:upper()]
    if g then
      local gx = x + (i - 1) * 4 * sc
      for r = 1, 5 do
        local bits = g[r]
        for b = 0, 2 do
          if math.floor(bits / 2 ^ (2 - b)) % 2 == 1 then
            if sc == 1 then plot(gx + b, y + r - 1, c) else rect(gx + b * sc, y + (r - 1) * sc, sc, sc, c) end
          end
        end
      end
    end
  end
end

function SC.buildBG()
  fb = {}
  for y = 1, SC.uh do
    local row = {}
    for x = 1, SC.uw do row[x] = K.bg end
    fb[y] = row
  end
  for i = 1, 4 do ring(SC.R * i / 4, i == 4 and K.hi or K.grid, i == 4 and 1 or 3) end
  line(SC.cx - SC.R, SC.cy, SC.cx + SC.R, SC.cy, K.grid, 3)
  line(SC.cx, SC.cy - SC.R * SC.ay, SC.cx, SC.cy + SC.R * SC.ay, K.grid, 3)
  for a = 0, 330, 30 do
    local r = math.rad(a)
    local s, c = math.sin(r), -math.cos(r)
    line(SC.cx + s * SC.R * 0.94, SC.cy + c * SC.R * 0.94 * SC.ay, SC.cx + s * SC.R, SC.cy + c * SC.R * SC.ay, K.hi)
  end
  SC.bg = {}
  for y = 1, SC.uh do SC.bg[y] = { unpack(fb[y]) } end
end

local function range()
  if SC.zi > 0 then return C.SCALES[SC.zi] end
  local need = 0
  local s = lock and ships[lock]
  if s and s.d then need = s.d * 1.2
  else
    for _, k in ipairs(list) do if not k.own and k.d then need = math.max(need, k.d * 1.1) end end
  end
  if need <= 0 then need = SC.rmax or 2000 end
  for _, r in ipairs(C.SCALES) do if r >= need then return r end end
  return C.SCALES[#C.SCALES]
end

local function toScreen(p, rng)
  local k = SC.R / rng
  local dx, dz = (p.x - myPos.x) * k, (p.z - myPos.z) * k
  local d = math.sqrt(dx * dx + dz * dz)
  local out = d > SC.R
  if out then dx, dz = dx * SC.R / d, dz * SC.R / d end
  return SC.cx + dx, SC.cy + dz * SC.ay, out
end

local function note(inst, vol, pitch, gap)
  local t = now()
  if not SC.sound or t - SC.noteT < (gap or 300) then return end
  SC.noteT = t
  pcall(SC.sound.playNote, inst, vol, pitch)
end

local function button(x, y, label, fn, c)
  local w = tw(label) + (SC.gfx and 4 or 0)
  rect(x, y, w, SC.lh, c or K.btn)
  txt(x + (SC.gfx and 2 or 0), y + (SC.gfx and SC.fs or 0), label, K.white)
  SC.btn[#SC.btn + 1] = { x = x, y = y, w = w, h = SC.lh, fn = fn }
  return x + w + (SC.gfx and 3 or 1)
end

local function compass(v)
  if math.sqrt(v.x * v.x + v.z * v.z) < 0.5 then return "---" end
  return string.format("%03d", math.floor((math.deg(math.atan2(v.x, -v.z)) + 360.5) % 360))
end

function SC.draw()
  local m = SC.mon
  SC.frame = SC.frame + 1
  local blink = SC.frame % 2 == 0
  fb = {}
  for y = 1, SC.uh do fb[y] = { unpack(SC.bg[y]) } end
  if not SC.gfx then
    ov = {}
    for y = 1, SC.uh do ov[y] = {} end
  end
  SC.btn, SC.hit = {}, {}
  local t = now()
  local rng = range()
  local big, small = SC.fs, 1
  if dishRot then
    local b = dishRot - C.DISH_OFF
    local half = (SC.fov or 0) / 2
    local step = SC.gfx and 2 or 5
    for a = b - half, b + half, step do
      local r = math.rad(a)
      line(SC.cx, SC.cy, SC.cx + math.sin(r) * SC.R, SC.cy + math.cos(r) * SC.R * SC.ay, K.wedge, SC.gfx and 2 or 1, true)
    end
    local r = math.rad(b)
    line(SC.cx, SC.cy, SC.cx + math.sin(r) * SC.R, SC.cy + math.cos(r) * SC.R * SC.ay, dishMode == "LOCK" and K.hi or K.grid, 1, true)
  end
  if SC.rmax and SC.rmax < rng then ring(SC.R * SC.rmax / rng, K.edge, SC.gfx and 4 or 2) end
  local lab = { "N", "E", "S", "W" }
  for i = 0, 3 do
    local a = math.rad(i * 90)
    local x, y = SC.cx + math.sin(a) * (SC.R + (SC.gfx and 2 * big + 2 or 1)), SC.cy - math.cos(a) * (SC.R + (SC.gfx and 2 * big + 2 or 1)) * SC.ay
    txt(x - tw(lab[i + 1], big) / 2, y - (SC.gfx and 2.5 * big or 0), lab[i + 1], K.hi, big)
  end
  for i = 1, 3 do
    local d = rng * i / 4
    txt(SC.cx + 2, SC.cy - SC.R * i / 4 * SC.ay + (SC.gfx and 1 or 0), d >= 1000 and string.format("%gK", d / 1000) or tostring(d), K.grid, small)
  end
  if myPos then
    if math.abs(boatV.x) + math.abs(boatV.z) > 1 then
      local x1, y1 = toScreen({ x = myPos.x + boatV.x * C.LEAD_T, z = myPos.z + boatV.z * C.LEAD_T }, rng)
      line(SC.cx, SC.cy, x1, y1, K.white, 2)
    end
    rect(SC.cx - 1, SC.cy - 1, 3, SC.gfx and 3 or 1, K.white)
    local tgt = lock and ships[lock]
    local rocketS
    for _, s in ipairs(list) do
      if s.rocket then rocketS = s end
    end
    for i = #list, 1, -1 do
      local s = list[i]
      do
        local age = math.min((t - s.t) / 1000, 3)
        local p = { x = s.p.x + s.v.x * age, y = s.p.y, z = s.p.z + s.v.z * age }
        local x, y, out = toScreen(p, rng)
        local c = K.cont
        if s.own then c = K.own
        elseif (t - s.seen) / 1000 > 2 then c = K.lost
        elseif s.threat then c = blink and K.threat or K.white
        elseif s.rocket then c = K.rocket
        elseif s.friend then c = K.friend end
        if s.id == lock then c = K.hi end
        if not s.own then
          for _, q in ipairs(SC.gfx and s.trail or {}) do
            local tx, ty, tout = toScreen(q, rng)
            if not tout then plot(tx, ty, K.dim) end
          end
          if not out and (math.abs(s.v.x) + math.abs(s.v.z)) > 1 then
            local x1, y1 = toScreen({ x = p.x + s.v.x * C.LEAD_T, z = p.z + s.v.z * C.LEAD_T }, rng)
            line(x, y, x1, y1, c)
          end
        end
        if SC.gfx then
          if out then rect(x - 1, y - 1, 3, 3, c) rect(x, y, 1, 1, K.bg)
          else rect(x - 1, y - 1, 3, 3, c) end
          if s.id == lock then
            local b = 5
            line(x - b, y - b, x + b, y - b, K.hi) line(x + b, y - b, x + b, y + b, K.hi)
            line(x + b, y + b, x - b, y + b, K.hi) line(x - b, y + b, x - b, y - b, K.hi)
          end
        else
          plot(x, y, c)
          txt(x, y, s.id == lock and "@" or s.rocket and "R" or s.own and "o" or s.threat and "!" or "+", K.white)
        end
        if not s.own and (SC.gfx or s.id == lock or s.threat or s.rocket) then
          local dy = s.p.y - myPos.y
          local tag = s.rocket and "RKT" or s.id:sub(1, 4):upper()
          if dy > 15 then tag = tag .. "^" elseif dy < -15 then tag = tag .. "v" end
          txt(x + (SC.gfx and 8 or 2), y - (SC.gfx and 2 or 0), tag, c, small)
        end
        SC.hit[#SC.hit + 1] = { x = x, y = y, s = s }
      end
    end
    if rocketS and tgt then
      local x0, y0 = toScreen(rocketS.p, rng)
      local x1, y1 = toScreen(tgt.p, rng)
      line(x0, y0, x1, y1, K.rocket, 3)
    end
  else
    txt(SC.cx - tw("NO POSITION") / 2, SC.cy + 3, "NO POSITION", K.threat, big)
  end
  local cur = #C.SCALES
  for i, r in ipairs(C.SCALES) do if r == rng then cur = i end end
  local nx = button(1, 1, "-", function() SC.zi = math.max(1, cur - 1) end)
  txt(nx, 1 + (SC.gfx and big or 0), (rng >= 1000 and string.format("%gK", rng / 1000) or tostring(rng)), K.hi, big)
  nx = nx + tw("4K A") + (SC.gfx and 4 or 1)
  nx = button(nx, 1, "+", function() SC.zi = math.min(#C.SCALES, cur + 1) end)
  button(nx, 1, "AUTO", function() SC.zi = 0 end, SC.zi == 0 and K.wedge or K.btn)
  local rx = SC.uw - tw("UNLOCK") - (SC.gfx and 4 or 0) - 1
  button(rx, 1, "UNLOCK", function() unlock() end, K.edge)
  button(rx - tw("FRIEND") - (SC.gfx and 7 or 1), 1, "FRIEND", function() toggleFriend() end)
  local y0 = SC.uh - 3 * SC.lh
  local s = lock and ships[lock]
  local threat
  for _, k in ipairs(list) do if k.threat and (not threat or k.tc < threat.tc) then threat = k end end
  if s and myPos then
    local age = (t - s.t) / 1000
    local spd = math.sqrt(s.v.x ^ 2 + s.v.y ^ 2 + s.v.z ^ 2)
    local brg = math.floor((math.deg(math.atan2(s.p.x - myPos.x, -(s.p.z - myPos.z))) + 360.5) % 360)
    txt(1, y0, string.format("TGT %s %s", s.id:sub(1, 8):upper(), age < 2 and "SENDING" or "STALE"), age < 2 and K.hi or K.lost, big)
    txt(1, y0 + SC.lh, string.format("D %d BRG %03d Y %d %+d", s.d or 0, brg, math.floor(s.p.y + 0.5), math.floor(s.p.y - myPos.y + 0.5)), K.hi, big)
    local r3 = string.format("SPD %d HDG %s %s", spd, compass(s.v), dishMode)
    local rk
    for _, k in ipairs(list) do if k.rocket then rk = k end end
    if rk then
      local rr = dist(rk.p, s.p)
      local cl = -((rk.p.x - s.p.x) * (rk.v.x - s.v.x) + (rk.p.y - s.p.y) * (rk.v.y - s.v.y) + (rk.p.z - s.p.z) * (rk.v.z - s.v.z)) / math.max(rr, 1)
      r3 = string.format("RKT %d CLS %d T %s", rr, cl, cl > 5 and string.format("%.1f", rr / cl) or "-")
    end
    txt(1, y0 + 2 * SC.lh, r3, rk and K.rocket or K.hi, big)
  else
    local n = 0
    for _, k in ipairs(list) do if not k.own then n = n + 1 end end
    txt(1, y0, string.format("%d CONTACT%s %s", n, n == 1 and "" or "S", rsc and dishMode or ""), K.hi, big)
    txt(1, y0 + SC.lh, "TAP A CONTACT TO LOCK", K.dim, big)
  end
  if threat then
    local w = string.format("INBOUND %s %dS", threat.id:sub(1, 4):upper(), threat.tc)
    if blink then txt(SC.uw / 2 - tw(w, big) / 2, SC.lh + (SC.gfx and 4 or 1), w, K.threat, big, K.bg) end
  end
  for _, k in ipairs(list) do
    if not SC.known[k.id] then
      SC.known[k.id] = true
      if not k.own and not k.born and t - SC.t0 > 3000 then note("bell", 1, 18) end
    end
  end
  if threat then note("bit", 3, 24, 2000) end
  if s and (t - s.t) / 1000 > C.LOCK_LOST then
    if not SC.lostNoted then note("bass", 3, 4, 0) SC.lostNoted = true end
  else SC.lostNoted = false end
  if SC.gfx then
    local rows = {}
    for y = 1, SC.uh do rows[y] = string.char(unpack(fb[y])) end
    if m.setFrozen then pcall(m.setFrozen, true) end
    m.drawPixels(0, 0, rows)
    if m.setFrozen then pcall(m.setFrozen, false) end
  else
    for y = 1, SC.uh do
      local tx, fg, bg = {}, {}, {}
      local row, o = fb[y], ov[y]
      for x = 1, SC.uw do
        local e = o[x]
        tx[x] = e and e[1] or " "
        fg[x] = HEX:sub((e and e[2] or 0) + 1, (e and e[2] or 0) + 1)
        bg[x] = HEX:sub(row[x] + 1, row[x] + 1)
      end
      m.setCursorPos(1, y)
      m.blit(table.concat(tx), table.concat(fg), table.concat(bg))
    end
  end
end

function SC.touch(x, y)
  if not SC.uw then return end
  local ux, uy
  if SC.gfx then
    if x > SC.cw or y > SC.ch then ux, uy = x, y else ux, uy = (x - 0.5) * 6, (y - 0.5) * 9 end
  else ux, uy = x - 1, y - 1 end
  for _, b in ipairs(SC.btn or {}) do
    if ux >= b.x - 1 and ux <= b.x + b.w + 1 and uy >= b.y - 1 and uy <= b.y + b.h + 1 then b.fn() return end
  end
  local best, bd = nil, SC.gfx and 12 or 2.5
  for _, h in ipairs(SC.hit or {}) do
    local d = math.sqrt((h.x - ux) ^ 2 + ((h.y - uy) / SC.ay) ^ 2)
    if d < bd then best, bd = h.s, d end
  end
  if best then
    if best.own then status = "That ship is within " .. C.OWN_R .. " blocks: it's the boat or the rocket." return end
    lock, seq = best.id, 0
    status = "Locked " .. best.id:sub(1, 8)
    note("pling", 1, 18, 0)
  end
end

function SC.close()
  local m = SC.mon
  if not m then return end
  if SC.gfx then pcall(m.setGraphicsMode, 0) pcall(m.setGraphicsMode, false) end
  for c in pairs(PAL) do pcall(m.setPaletteColour, c, term.nativePaletteColour(c)) end
  pcall(m.setBackgroundColour, colours.black)
  pcall(m.clear)
end

local function scopeLoop()
  if not SC.mon then while running do sleep(1) end return end
  SC.init()
  while running do
    local ok, err = pcall(SC.draw)
    if not ok then status = "Scope error: " .. tostring(err) end
    sleep(C.SCOPE_DT)
  end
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
    if ev == "monitor_touch" and SC.mon then
      SC.touch(x, y)
    elseif ev == "mouse_click" or ev == "monitor_touch" then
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
    elseif ev == "key" and a == keys.f then
      toggleFriend()
      draw()
    elseif ev == "term_resize" then
      W, H = term.getSize()
    end
  end
end

parallel.waitForAny(radarLoop, drawLoop, input, scopeLoop)
unsend()
SC.close()
if blog then blog.close() end
if rsc then pcall(rsc.setTargetSpeed, C.SEARCH_RPM) end
col(colours.white, colours.black)
term.clear()
term.setCursorPos(1, 1)
print("BoatRadar stopped. Link file removed.")
