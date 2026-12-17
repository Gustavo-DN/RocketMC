local w = peripheral.wrap
local eng = w("bottom")
local side = os.getenv("SIDEWAYS") ~= nil
local A1, A2 = side and "y" or "x", "z"
local RK = tonumber(os.getenv("RCSK") or 1)
local AM = { { [A1] = -7 * RK }, { [A1] = 8 * RK }, { [A1] = -2 * RK, [A2] = -6 * RK }, { [A2] = 10 * RK } }
local base = "3,5,-2"
ship = { isOnShip = function() return true end, getGravity = function() return { x = 0, y = -(SIMG or 11), z = 0 } end }
thrusters = {
  list = function()
    local l = { { id = "0,-1,0", type = "liquid_vector_thruster", maxThrust = 470 } }
    local tq
    if os.getenv("APITQ") then
      local it = sublevel.getInertiaTensor()
      local d = { x = it[1][1] or it[1].x, y = it[2][2] or it[2].y, z = it[3][3] or it[3].z }
      tq = {}
      for i = 1, 4 do tq[i] = { x = (AM[i].x or 0) * d.x / 120, y = (AM[i].y or 0) * d.y / 120, z = (AM[i].z or 0) * d.z / 120 } end
    end
    for i = 1, 4 do l[#l + 1] = { id = base .. "#" .. i, type = "rcs_thruster", nozzle = i, maxThrust = 120, torque = tq and tq[i] } end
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
local RPN = tonumber(os.getenv("RPN") or 0)
local CR, CV = tonumber(os.getenv("CR") or 0), tonumber(os.getenv("CV") or 0)
local function tposAt(t)
  local cx, cz = 0, 0
  if CR > 0 and CV > 0 then cx, cz = CR * math.sin(CV / CR * t), CR * (1 - math.cos(CV / CR * t)) end
  return { x = DX0 + DVX * t + WOB * math.sin(0.7 * t) + cx, y = S.y0 + DY0 + DVY * t + 0.5 * WOB * math.sin(1.3 * t), z = DZ0 + DVZ * t + WOB * math.cos(0.5 * t) + cz }
end
local function tpos() return tposAt(T) end
local RVN = tonumber(os.getenv("RVN") or 3.8)
local function tvel()
  local a, b = tposAt(T - 0.05), tposAt(T + 0.05)
  return { x = ((b.x - a.x) * 10 + RVN * math.sin(T * 29.3)) / 20, y = ((b.y - a.y) * 10 + RVN * math.sin(T * 31.9)) / 20, z = ((b.z - a.z) * 10 + RVN * math.sin(T * 23.7)) / 20 }
end
local LATCH = false
local RR = tonumber(os.getenv("RR") or 256)
local BOAT = os.getenv("BOAT") ~= nil
local prevR
MINR = 1e9
local function latchCheck()
  local tp = tpos()
  local n = SIMNOSE()
  local tipP = { x = S.pos.x + 3 * n.x, y = S.pos.y + 3 * n.y, z = S.pos.z + 3 * n.z }
  local r = { x = tp.x - tipP.x, y = tp.y - 2 - tipP.y, z = tp.z - tipP.z }
  local a = prevR or r
  prevR = r
  local d = { x = r.x - a.x, y = r.y - a.y, z = r.z - a.z }
  local dd = d.x * d.x + d.y * d.y + d.z * d.z
  local f = dd > 1e-9 and math.max(0, math.min(1, -(a.x * d.x + a.y * d.y + a.z * d.z) / dd)) or 0
  local c = { x = a.x + d.x * f, y = a.y + d.y * f, z = a.z + d.z * f }
  local m = math.sqrt(c.x * c.x + c.y * c.y + c.z * c.z)
  if m < MINR then MINR = m MINC = string.format("%.2f %.2f %.2f T=%.2f", c.x, c.y, c.z, T) end
  if not S.attached and LATCH and m < 1.5 then S.attached = true io.stderr:write(string.format("ATTACHED T=%.2f\n", T)) end
  local HR = tonumber(os.getenv("HULLR") or 0)
  if HR > 0 and not S.attached then
    local hit = false
    local P0 = PREVP or S.pos
    PREVP = { x = S.pos.x, y = S.pos.y, z = S.pos.z }
    for sub = 0, 4 do
    local fs = sub / 4
    local pc = { x = P0.x + (S.pos.x - P0.x) * fs, y = P0.y + (S.pos.y - P0.y) * fs, z = P0.z + (S.pos.z - P0.z) * fs }
    for k = 0, 3 do
      local q = { x = pc.x + k * n.x, y = pc.y + k * n.y, z = pc.z + k * n.z }
      local hz = math.sqrt((q.x - tp.x) ^ 2 + (q.z - tp.z) ^ 2)
      if hz < HR and q.y > tp.y - 2 and q.y < tp.y + 3 then hit = true end
      if hz < HR + 1 and q.y > tp.y - 3 and q.y < tp.y + 4 and LATCH then S.attached = true end
    end
    end
    if S.attached then io.stderr:write(string.format("ATTACHED (hull) T=%.2f\n", T)) return end
    if hit then
      if not HIT then io.stderr:write(string.format("HULL HIT T=%.2f\n", T)) HITS = (HITS or 0) + 1 end
      HIT = true
      local rl = { x = S.vel.x - DVX, y = S.vel.y - DVY, z = S.vel.z - DVZ }
      if rl.x * (tp.x - S.pos.x) + rl.y * (tp.y - S.pos.y) + rl.z * (tp.z - S.pos.z) > 0 then S.vel = { x = DVX, y = DVY, z = DVZ } end
      if LATCH then S.attached = true io.stderr:write(string.format("ATTACHED (hull) T=%.2f\n", T)) end
    else
      HIT = false
    end
  end
end
local realExists, realOpen = fs.exists, fs.open
fs.exists = function(n) if n == "net.dock.json" then return BOAT and T >= tonumber(os.getenv("APPEAR") or 0) end return realExists(n) end
fs.open = function(n, m) if n == "net.dock.json" then return { readAll = function() return "BOAT" end, close = function() end } end return realOpen(n, m) end
textutils.unserialiseJSON = function(s)
  if s ~= "BOAT" then return nil end
  local tb = math.floor(T / 0.92) * 0.92
  local k = math.floor(T / 0.92)
  local function nz(i, a) return a * math.sin(k * 12.9898 + i * 78.233) end
  local BPN, BVN = tonumber(os.getenv("BPN") or 0), tonumber(os.getenv("BVN") or 0)
  local pa, pb = tposAt(tb), tposAt(tb - 0.92)
  return { seq = math.floor(T * 20), t = math.floor(tb * 1000), id = "xan-uuid", p = { x = pa.x + nz(1, BPN) + tonumber(os.getenv("BBX") or 0), y = pa.y + nz(2, BPN), z = pa.z + nz(3, BPN) + tonumber(os.getenv("BBZ") or 0) }, v = { x = (pa.x - pb.x) / 0.92 + nz(4, BVN), y = (pa.y - pb.y) / 0.92 + nz(5, BVN) * 0.3, z = (pa.z - pb.z) / 0.92 + nz(6, BVN) } }
end
local radar = {
  getTracks = function()
    local tp = tpos()
    latchCheck()
    local own = { position = { x = S.pos.x, y = S.pos.y, z = S.pos.z }, velocity = { x = 0, y = 0, z = 0 }, category = "SABLE", id = "own-uuid", entityType = "Sable:ship" }
    local boat = { position = { x = 3, y = S.y0 - 2, z = 2 }, velocity = { x = 0, y = 0, z = 0 }, category = "SABLE", id = "boat-uuid", entityType = "Sable:ship" }
    local far = math.sqrt((tp.x - S.pos.x) ^ 2 + (tp.y - S.pos.y) ^ 2 + (tp.z - S.pos.z) ^ 2) > RR
    local CONE = tonumber(os.getenv("CONE") or 0)
    if CONE > 0 and not far then
      local n, dx, dy, dz = SIMNOSE(), tp.x - S.pos.x, tp.y - S.pos.y, tp.z - S.pos.z
      local dm = math.sqrt(dx * dx + dy * dy + dz * dz)
      if dm > 1e-3 and (n.x * dx + n.y * dy + n.z * dz) / dm < math.cos(math.rad(CONE)) then far = true end
    end
    if T < tonumber(os.getenv("APPEAR") or 0) or far then return { own, boat } end
    local q = math.floor(T * 20) / 20
    return { own, boat,
             { position = { x = tp.x + RPN * math.sin(T * 37.1), y = tp.y + RPN * math.sin(T * 53.7), z = tp.z + RPN * math.sin(T * 41.3) }, velocity = tvel(), category = "SABLE", id = "xan-uuid", entityType = "Sable:ship" },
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
if m == "HOP" then assert(loadfile((os.getenv("PROG") or "/home/user/RocketMC/Rockets/SpaceMC.lua")))("HOP")
elseif m == "DOCK" then assert(loadfile((os.getenv("PROG") or "/home/user/RocketMC/Rockets/SpaceMC.lua")))("DOCK", os.getenv("DID"), os.getenv("DSIZE"))
else assert(loadfile((os.getenv("PROG") or "/home/user/RocketMC/Rockets/SpaceMC.lua")))(tonumber(os.getenv("TX")), tonumber(os.getenv("TY") or 0), tonumber(os.getenv("TZ")), m, os.getenv("COLD") and "COLD" or nil) end
io.stderr:write("RELEASED=" .. tostring(RELEASED) .. string.format(" MINR=%.2f %s HITS=%s ATT=%s\n", MINR, tostring(MINC), tostring(HITS), tostring(S.attached)))
