local C = {
  SECONDS = 30,
  OUT = "radartest.txt",
  LOG = "radartest.log",
}

local args = { ... }
local filter = args[1] and tostring(args[1]):lower() or nil
local secs = tonumber(args[2]) or C.SECONDS

local function now() return os.epoch("utc") / 1000 end
local function v3(t) t = t or {} return { x = t.x or t[1] or 0, y = t.y or t[2] or 0, z = t.z or t[3] or 0 } end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2) end

local radar, rname
for _, n in ipairs(peripheral.getNames()) do
  for _, m in ipairs(peripheral.getMethods(n) or {}) do
    if m == "getTracks" then radar, rname = peripheral.wrap(n), n end
  end
  if radar then break end
end
if not radar then print("No radar with getTracks() found.") return end

local out = {}
local function say(s) out[#out + 1] = s print(s) end
local function save()
  local f = fs.open(C.OUT, "w")
  for _, s in ipairs(out) do f.writeLine(s) end
  f.close()
end

local okR, range = pcall(radar.getRange)
local okP, rpos = pcall(radar.getPosition)
say(string.format("RADAR %s (%s), range %s, at %s", rname, tostring(peripheral.getType(rname)), tostring(okR and range or "?"),
  okP and string.format("%.1f %.1f %.1f", v3(rpos).x, v3(rpos).y, v3(rpos).z) or "?"))

local function tracks()
  local ok, t = pcall(radar.getTracks)
  if not ok or type(t) ~= "table" then return {} end
  local r = {}
  for _, k in pairs(t) do
    if type(k) == "table" then
      local cat, et, id = tostring(k.category or ""), tostring(k.entityType or ""), tostring(k.id or "")
      if not filter or cat:lower():find(filter, 1, true) or et:lower():find(filter, 1, true) or id:lower():find(filter, 1, true) then
        r[#r + 1] = { id = id, cat = cat, et = et, p = v3(k.position), v = v3(k.velocity), st = k.scannedTime }
      end
    end
  end
  return r
end

local first = tracks()
say(string.format("%d track(s)%s:", #first, filter and (" matching '" .. filter .. "'") or ""))
for _, k in ipairs(first) do
  say(string.format("  id=%s category=%q type=%s pos %.1f %.1f %.1f vel %.2f %.2f %.2f scanned %s",
    k.id, k.cat, k.et, k.p.x, k.p.y, k.p.z, k.v.x, k.v.y, k.v.z, tostring(k.st)))
end
save()

local log = fs.open(C.LOG, "w")
log.writeLine("t id scanned px py pz vx vy vz")
say(string.format("Recording %d s...", secs))
local t0 = now()
local S = {}
while now() - t0 < secs do
  local t = now() - t0
  for _, k in ipairs(tracks()) do
    local key = k.id ~= "" and k.id or (k.cat .. "/" .. k.et)
    local s = S[key]
    if not s then
      s = { name = k.cat ~= "" and k.cat or k.et, n = 0, ch = 0, gaps = {}, err = 0, errN = 0, vdiff = 0, vdN = 0 }
      S[key] = s
    end
    s.n = s.n + 1
    if s.lp and (dist(s.lp, k.p) > 1e-6 or k.st ~= s.lst) then
      local dt = t - s.lt
      s.ch = s.ch + 1
      s.gaps[#s.gaps + 1] = dt
      local pred = { x = s.lp.x + s.lv.x * dt, y = s.lp.y + s.lv.y * dt, z = s.lp.z + s.lv.z * dt }
      s.err, s.errN = s.err + dist(pred, k.p), s.errN + 1
      if dt > 0.02 then
        local vf = { x = (k.p.x - s.lp.x) / dt, y = (k.p.y - s.lp.y) / dt, z = (k.p.z - s.lp.z) / dt }
        s.vdiff, s.vdN = s.vdiff + dist(vf, k.v), s.vdN + 1
      end
      s.lt = t
    elseif not s.lp then
      s.lt = t
    end
    s.lp, s.lv, s.lst = k.p, k.v, k.st
    log.writeLine(string.format("%.2f %s %s %.2f %.2f %.2f %.2f %.2f %.2f", t, key, tostring(k.st), k.p.x, k.p.y, k.p.z, k.v.x, k.v.y, k.v.z))
  end
  log.flush()
  sleep(0)
end
log.close()

say("TRACK SUMMARY (reads, position updates, mean/max time between updates, prediction error, velocity vs position-derived):")
for key, s in pairs(S) do
  local sum, mx = 0, 0
  for _, g in ipairs(s.gaps) do sum, mx = sum + g, math.max(mx, g) end
  say(string.format("  %s (%s): %d reads, %d updates, every %.2f s (max %.2f), pred err %.2f blocks, vel diff %.2f m/s",
    s.name, key, s.n, s.ch, #s.gaps > 0 and sum / #s.gaps or 0, mx,
    s.errN > 0 and s.err / s.errN or 0, s.vdN > 0 and s.vdiff / s.vdN or 0))
end
save()
print("Saved " .. C.OUT .. " and " .. C.LOG)
