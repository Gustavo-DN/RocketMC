local C = {
  OUT = "pack.txt",
  RUNS_DIR = "runs",
  LIMIT_KB = 250,
  SPARE_KB = 20,
  EXT = { log = true, txt = true },
}

local args = { ... }
if tonumber(args[1]) then C.LIMIT_KB = tonumber(args[1]) end

local function wanted(name)
  if name == C.OUT or name:sub(1, 4) == "net." then return false end
  local ext = name:match("%.(%w+)$")
  return ext and C.EXT[ext:lower()] or false
end

local list = {}
for _, n in ipairs(fs.list("")) do
  if not fs.isDir(n) and wanted(n) then list[#list + 1] = n end
end
local function rank(n)
  if n == "spacemc.txt" or n == "score.txt" then return 1 end
  if n == "spacemc.log" then return 2 end
  if n:match("^drone") or n:match("^score") or n:match("^boatradar") then return 3 end
  return 5
end
table.sort(list, function(a, b)
  if rank(a) ~= rank(b) then return rank(a) < rank(b) end
  return a < b
end)
if fs.exists(C.RUNS_DIR) and fs.isDir(C.RUNS_DIR) then
  local runs = {}
  for _, n in ipairs(fs.list(C.RUNS_DIR)) do
    if wanted(n) then runs[#runs + 1] = n end
  end
  table.sort(runs, function(a, b) return a > b end)
  for _, n in ipairs(runs) do list[#list + 1] = fs.combine(C.RUNS_DIR, n) end
end

if fs.exists(C.OUT) then fs.delete(C.OUT) end
local limit = C.LIMIT_KB * 1024
local okF, free = pcall(fs.getFreeSpace, "")
if okF and type(free) == "number" then limit = math.min(limit, free - C.SPARE_KB * 1024) end
if limit <= 0 then print("Disk is full: delete old files in " .. C.RUNS_DIR .. " first.") return end

local out = fs.open(C.OUT, "w")
local used, packed, skipped, stopOld = 0, 0, {}, false
out.writeLine(string.format("PACK computer %s, %s files listed, made at epoch %d ms", tostring(os.getComputerID and os.getComputerID() or "?"), #list, os.epoch("utc")))
for _, p in ipairs(list) do
  local size = fs.getSize(p)
  local old = p:sub(1, #C.RUNS_DIR + 1) == C.RUNS_DIR .. "/"
  if (old and stopOld) or used + size + 100 > limit then
    if old then stopOld = true end
    skipped[#skipped + 1] = p
  else
    local f = fs.open(p, "r")
    local data = f and f.readAll() or ""
    if f then f.close() end
    out.writeLine(string.format("===== FILE %s %d =====", p, #data))
    out.write(data)
    if data:sub(-1) ~= "\n" then out.write("\n") end
    used, packed = used + #data + 60, packed + 1
  end
end
out.writeLine("===== END =====")
out.close()
print(string.format("Packed %d files (%d KB) into %s. Free disk left: %s KB.", packed, math.floor(used / 1024 + 0.5), C.OUT, okF and tostring(math.floor((free - used) / 1024)) or "?"))
if #skipped > 0 then print(string.format("Left out %d older files (size limit %d KB): %s ...", #skipped, C.LIMIT_KB, skipped[1])) end
print("Send me " .. C.OUT .. ", then DELETE it (rm " .. C.OUT .. "): it fills the disk.")
