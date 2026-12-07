local name
for _, n in ipairs(peripheral.getNames()) do
  if peripheral.hasType(n, "rcs_thruster") then name = n break end
end
if not name then print("No rcs_thruster attached.") return end
local r = peripheral.wrap(name)
local out = fs.open("rcs.txt", "w")
local function line(s) out.writeLine(s) print(s) end
local function show(label, ok, ...)
  local vals = { ... }
  for i = 1, #vals do vals[i] = type(vals[i]) == "table" and textutils.serialize(vals[i], { compact = true }) or tostring(vals[i]) end
  line(label .. (ok and " = " or " ERROR ") .. table.concat(vals, ", "))
end
line("RCS on " .. name)
for _, m in ipairs({ "getNozzleCount", "getMaxThrustPN", "getCurrentThrustPN", "getFuelAmountMb", "getFuelCapacityMb", "isBoosted", "isVectorCoreEnabled", "getNozzlePower", "getNozzleThrustPN", "tanks" }) do
  show(m .. "()", pcall(r[m]))
end
local okc, count = pcall(r.getNozzleCount)
count = (okc and type(count) == "number") and count or 6
for i = 0, count do
  show("getNozzlePower(" .. i .. ")", pcall(r.getNozzlePower, i))
  show("getNozzleThrustPN(" .. i .. ")", pcall(r.getNozzleThrustPN, i))
end
out.close()
print("Saved to rcs.txt")
