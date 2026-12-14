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
local radar = {
  getTracks = function()
    local tp = tpos()
    if not S.attached and LATCH then
      local dx, dz, dy = tp.x - S.pos.x, tp.z - S.pos.z, tp.y - S.pos.y
      if math.sqrt(dx * dx + dz * dz) < 1.5 and dy > 2 and dy < 6 then S.attached = true end
    end
    local q = math.floor(T * 20) / 20
    if T < tonumber(os.getenv("APPEAR") or 0) then
      return { { position = { x = S.pos.x, y = S.pos.y, z = S.pos.z }, velocity = { x = 0, y = 0, z = 0 }, category = "SABLE", id = "own-uuid", entityType = "Sable:ship" } }
    end
    return { { position = { x = S.pos.x, y = S.pos.y, z = S.pos.z }, velocity = { x = 0, y = 0, z = 0 }, category = "SABLE", id = "own-uuid", entityType = "Sable:ship" },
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
io.stderr:write("RELEASED=" .. tostring(RELEASED) .. "\n")
