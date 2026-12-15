local w = peripheral.wrap
local eng = w("bottom")
local side = os.getenv("SIDEWAYS") ~= nil
local A1, A2 = side and "y" or "x", "z"
local AM = { { [A1] = -7 }, { [A1] = 8 }, { [A1] = -2, [A2] = -6 }, { [A2] = 10 } }
local base = "3,5,-2"
ship = { isOnShip = function() return true end, getGravity = function() return { x = 0, y = -(SIMG or 11), z = 0 } end }
thrusters = {
  list = function()
    local l = { { id = "0,-1,0", type = "liquid_vector_thruster", maxThrust = 470 } }
    for i = 1, 4 do l[#l + 1] = { id = base .. "#" .. i, type = "rcs_thruster", nozzle = i, maxThrust = 120 } end
    return l
  end,
  setAll = function(t)
    for i = 1, 4 do
      local pn = t[base .. "#" .. i] or 0
      for k, v in pairs(AM[i]) do S.om[k] = S.om[k] + v * (pn / 120) * 0.05 end
    end
  end,
  release = function() RELEASED = true end,
  setThrottle = function() end,
}
peripheral.getNames = function() return { "right", "left", "back" } end
local DX0, DY0, DZ0 = tonumber(os.getenv("DX0") or 150), tonumber(os.getenv("DY0") or 40), tonumber(os.getenv("DZ0") or 80)
local DVX, DVY, DVZ = tonumber(os.getenv("DVX") or 0), tonumber(os.getenv("DVY") or 0), tonumber(os.getenv("DVZ") or 0)
local WOB = tonumber(os.getenv("WOB") or 0)
local function tpos()
  return { x = DX0 + DVX * T + WOB * math.sin(0.7 * T), y = S.y0 + DY0 + DVY * T + 0.5 * WOB * math.sin(1.3 * T), z = DZ0 + DVZ * T + WOB * math.cos(0.5 * T) }
end
local LATCH = false
local RR = tonumber(os.getenv("RR") or 256)
local BOAT = os.getenv("BOAT") ~= nil
local prevR
MINR = 1e9
local function latchCheck()
  local tp = tpos()
  local r = { x = tp.x - S.pos.x, y = tp.y - S.pos.y - 2, z = tp.z - S.pos.z }
  local a = prevR or r
  prevR = r
  local d = { x = r.x - a.x, y = r.y - a.y, z = r.z - a.z }
  local dd = d.x * d.x + d.y * d.y + d.z * d.z
  local f = dd > 1e-9 and math.max(0, math.min(1, -(a.x * d.x + a.y * d.y + a.z * d.z) / dd)) or 0
  local c = { x = a.x + d.x * f, y = a.y + d.y * f, z = a.z + d.z * f }
  local m = math.sqrt(c.x * c.x + c.y * c.y + c.z * c.z)
  if m < MINR then MINR = m MINC = string.format("%.2f %.2f %.2f T=%.2f v=%.0f %.0f %.0f", c.x, c.y, c.z, T, S.vel.x, S.vel.y, S.vel.z) end
  if not S.attached and not HELD and LATCH and math.sqrt(c.x * c.x + c.z * c.z) < 1.5 and math.abs(c.y) < 1 then
    if os.getenv("HOLD") then HELD = true else S.attached = true end
    io.stderr:write(string.format("ATTACHED T=%.2f\n", T))
  end
  local HULL = tonumber(os.getenv("HULL") or 0)
  if HULL > 0 and not S.attached then
    local dc = { x = S.pos.x - tp.x, y = S.pos.y - tp.y, z = S.pos.z - tp.z }
    local dm = math.sqrt(dc.x * dc.x + dc.y * dc.y + dc.z * dc.z)
    if dm < HULL then
      if not HIT then io.stderr:write(string.format("HULL HIT T=%.2f\n", T)) end
      HIT = true
      S.vel = { x = DVX, y = DVY, z = DVZ }
      if LATCH then S.attached = true io.stderr:write(string.format("ATTACHED (hull) T=%.2f\n", T)) end
    end
  end
  if HELD then
    local vx, vy, vz = DVX, DVY, DVZ
    S.pos = { x = tp.x, y = tp.y - 2, z = tp.z }
    S.vel = { x = vx, y = vy, z = vz }
  end
end
local realExists, realOpen = fs.exists, fs.open
fs.exists = function(n) if n == "net.dock.json" then return BOAT and T >= tonumber(os.getenv("APPEAR") or 0) end return realExists(n) end
fs.open = function(n, m) if n == "net.dock.json" then return { readAll = function() return "BOAT" end, close = function() end } end return realOpen(n, m) end
textutils.unserialiseJSON = function(s)
  if s ~= "BOAT" then return nil end
  local tb = math.floor(T / 0.92) * 0.92
  return { seq = math.floor(T * 20), t = math.floor(tb * 1000), id = "xan-uuid", p = { x = DX0 + DVX * tb, y = S.y0 + DY0 + DVY * tb, z = DZ0 + DVZ * tb }, v = { x = DVX, y = DVY, z = DVZ } }
end
local radar = {
  getTracks = function()
    local tp = tpos()
    latchCheck()
    local own = { position = { x = S.pos.x, y = S.pos.y, z = S.pos.z }, velocity = { x = 0, y = 0, z = 0 }, category = "SABLE", id = "own-uuid", entityType = "Sable:ship" }
    local boat = { position = { x = 3, y = S.y0 - 2, z = 2 }, velocity = { x = 0, y = 0, z = 0 }, category = "SABLE", id = "boat-uuid", entityType = "Sable:ship" }
    local far = math.sqrt((tp.x - S.pos.x) ^ 2 + (tp.y - S.pos.y) ^ 2 + (tp.z - S.pos.z) ^ 2) > RR
    if T < tonumber(os.getenv("APPEAR") or 0) or far then return { own, boat } end
    local q = math.floor(T * 20) / 20
    return { own, boat,
             { position = tp, velocity = { x = DVX / 20, y = DVY / 20, z = DVZ / 20 }, category = "SABLE", id = "xan-uuid", entityType = "Sable:ship" },
             { position = { x = 30, y = S.y0, z = -20 }, velocity = { x = 0, y = 0, z = 0 }, category = "ANIMAL", id = "sheep", entityType = "entity.minecraft.sheep" } }
  end,
  getPosition = function() return S.pos end,
  getRange = function() return 256 end,
}
peripheral.getMethods = function(n) if n == "back" then return { "getTracks", "getPosition", "getRange" } end return {} end
redstone.setOutput = function(side, v) if side == "back" then LATCH = v end end
peripheral.hasType = function(n, t)
  if n == "right" then return t == "liquid_vector_thruster" end
  return t == "fluid_storage"
end
peripheral.wrap = function(n) if n == "right" then return eng end if n == "back" then return radar end return {} end
local m = os.getenv("SMODE")
if m == "HOP" then assert(loadfile("/home/user/RocketMC/Rockets/SpaceMC.lua"))("HOP")
elseif m == "DOCK" then assert(loadfile("/home/user/RocketMC/Rockets/SpaceMC.lua"))("DOCK", os.getenv("DID"))
else assert(loadfile("/home/user/RocketMC/Rockets/SpaceMC.lua"))(tonumber(os.getenv("TX")), tonumber(os.getenv("TY") or 0), tonumber(os.getenv("TZ")), m, os.getenv("COLD") and "COLD" or nil) end
io.stderr:write("RELEASED=" .. tostring(RELEASED) .. string.format(" MINR=%.2f %s ATT=%s\n", MINR, tostring(MINC), tostring(S.attached)))
