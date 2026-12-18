local C = {
  LOG = "magnettest.log",
  DT = 0.1,
}

local args = { ... }
local side = args[1]
if not side then
  for _, n in ipairs(peripheral.getNames()) do
    for _, m in ipairs(peripheral.getMethods(n) or {}) do
      if m == "getTracks" and not side then side = n end
    end
  end
end
if not side or not redstone or not rs.getSides then print("Usage: MagnetTest <side of the Magnetic Dock redstone>") return end
local okSide = false
for _, s in ipairs(rs.getSides()) do if s == side then okSide = true end end
if not okSide then print("'" .. tostring(side) .. "' is not a side. Usage: MagnetTest <top|bottom|left|right|front|back>") return end

local function now() return os.epoch("utc") end
local on, onT, trial, running = false, nil, 0, true
local log = fs.open(C.LOG, fs.exists(C.LOG) and "a" or "w")
log.writeLine("EVENT MagnetTest start, dock redstone on " .. side .. " (epoch " .. now() .. ")")
log.flush()
redstone.setOutput(side, false)

local function setOn(v)
  on = v
  redstone.setOutput(side, v)
  if v then
    trial = trial + 1
    onT = now()
    log.writeLine(string.format("ON trial %d", trial))
  else
    log.writeLine(string.format("OFF trial %d after %.2f s", trial, (now() - (onT or now())) / 1000))
  end
  log.flush()
end

local function ticker()
  while running do
    if on then
      log.writeLine(string.format("trial %d on %.2f s", trial, (now() - onT) / 1000))
      log.flush()
    end
    sleep(C.DT)
  end
end

local function draw()
  while running do
    term.clear()
    term.setCursorPos(1, 1)
    print("MAGNET TEST  (dock redstone: " .. side .. ")")
    print("")
    print("SPACE = dock ON / OFF")
    print("N     = touched but NO grab (logs it)")
    print("Q     = quit")
    print("")
    if on then
      print(string.format("DOCK ON  trial %d  %.1f s", trial, (now() - onT) / 1000))
    else
      print("DOCK OFF")
    end
    print("")
    print("Touch the nose with your ship N seconds")
    print("after ON. If it grabs, this computer")
    print("resets: the last line of " .. C.LOG)
    print("shows how long the dock had been on.")
    sleep(0.1)
  end
end

local function input()
  while running do
    local _, k = os.pullEvent("key")
    if k == keys.space then setOn(not on)
    elseif k == keys.n then
      log.writeLine(string.format("NO GRAB trial %d at %.2f s on", trial, on and (now() - onT) / 1000 or -1))
      log.flush()
    elseif k == keys.q then running = false end
  end
end

parallel.waitForAny(ticker, draw, input)
redstone.setOutput(side, false)
log.writeLine("EVENT MagnetTest stopped")
log.close()
term.clear()
term.setCursorPos(1, 1)
print("MagnetTest stopped, dock off. Results in " .. C.LOG)
