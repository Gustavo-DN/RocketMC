local C = {
  LINK = "net.dock.json",
  TMP = "net.dock.tmp",
  DT = 0,
  DRAW_DT = 0.25,
  VOTE_V = 2,
  VOTES = 5,
}

if type(ship) ~= "table" or type(ship.getState) ~= "function" then
  print("No ship API: put this computer on the assembled airship.")
  return
end

local function now() return os.epoch("utc") end
local function v3(t) t = t or {} return { x = t.x or t[1] or 0, y = t.y or t[2] or 0, z = t.z or t[3] or 0 } end
local function len(a) return math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z) end
local function sub(a, b) return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z } end
local function mul(a, k) return { x = a.x * k, y = a.y * k, z = a.z * k } end

local seq, running, scale, v20, v1 = 0, true, 1, 0, 0
local last, lastP, lastT, err = nil, nil, nil, nil

local function send(msg)
  local f = io.open(C.TMP, "w")
  if not f then return false end
  f:write(textutils.serialiseJSON(msg))
  f:close()
  if fs.exists(C.LINK) then fs.delete(C.LINK) end
  fs.move(C.TMP, C.LINK)
  return true
end

local function unsend()
  if fs.exists(C.LINK) then fs.delete(C.LINK) end
end

local function beacon()
  while running do
    local ok, s = pcall(ship.getState)
    local t = now()
    if ok and type(s) == "table" and type(s.position) == "table" then
      local p, v = v3(s.position), v3(s.velocity)
      if lastP and t > lastT then
        local vd = mul(sub(p, lastP), 1000 / (t - lastT))
        if len(vd) > C.VOTE_V then
          if len(sub(mul(v, 20), vd)) < len(sub(v, vd)) then v20 = v20 + 1 else v1 = v1 + 1 end
          if v20 >= C.VOTES and v20 > 2 * v1 then scale = 20 elseif v1 >= C.VOTES then scale = 1 end
        end
      end
      lastP, lastT = p, t
      v = mul(v, scale)
      seq = seq + 1
      last = { seq = seq, t = t, id = tostring(s.id or ""), p = p, v = v, src = "beacon" }
      if not send(last) then err = "cannot write " .. C.LINK end
    else
      err = "ship.getState failed"
    end
    if C.DT > 0 then sleep(C.DT) else os.queueEvent("beacon") os.pullEvent("beacon") end
  end
end

local function draw()
  while running do
    term.setBackgroundColour(colours.black)
    term.clear()
    term.setCursorPos(1, 1)
    term.setTextColour(colours.yellow)
    term.write("SHIP BEACON (writes " .. C.LINK .. ")")
    term.setTextColour(colours.white)
    if last then
      term.setCursorPos(1, 3) term.write("Ship  " .. last.id:sub(1, 18))
      term.setCursorPos(1, 4) term.write(string.format("Pos   %.1f %.1f %.1f", last.p.x, last.p.y, last.p.z))
      term.setCursorPos(1, 5) term.write(string.format("Speed %.1f m/s  (velocity x%d)", len(last.v), scale))
      term.setCursorPos(1, 6) term.write(string.format("Msgs  %d   age %d ms", seq, now() - last.t))
    else
      term.setCursorPos(1, 3) term.write("Waiting for ship.getState ...")
    end
    if err then term.setCursorPos(1, 8) term.setTextColour(colours.red) term.write(err) term.setTextColour(colours.white) end
    term.setCursorPos(1, 10) term.write("Don't run BoatRadar at the same time.")
    term.setCursorPos(1, 11) term.write("Q = quit (removes the link file)")
    sleep(C.DRAW_DT)
  end
end

local function input()
  while running do
    local _, k = os.pullEvent("key")
    if k == keys.q then running = false end
  end
end

parallel.waitForAny(beacon, draw, input)
unsend()
term.setBackgroundColour(colours.black)
term.clear()
term.setCursorPos(1, 1)
print("ShipBeacon stopped. Link file removed.")
