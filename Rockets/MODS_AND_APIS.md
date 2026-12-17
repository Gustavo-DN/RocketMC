# Mods, APIs and programs used by the RocketMC craft

Everything here was either used in our code or measured in a real flight log.
"Measured" values come from `Rockets/logs/`. Anything not tested yet is marked **untested**.

---

## 0. Read this first (for another AI helping with this project)
- **Lua 5.1 (CC:Tweaked).** No `goto`, no integer division `//`, no `os.getenv`, no `io.stderr`. Max 200 locals per function.
- **All tunables live in the `local C = { ... }` table** at the top of `SpaceMC.lua`. Name the exact `C.X` key when you suggest a change.
- **Every peripheral, sublevel, `ship` or `thrusters` call in the flight loop must be inside the one `parallel.waitForAll` batch per tick.** A call added outside it costs 50 ms per call and makes the steering late.
- **Never cut the engine in the air.** Only ground-level safety cuts exist.
- **Reading logs:**
  - `dist` is the distance to the launch pad in DOCK mode, not to the target. Use `rng` for the target.
  - `PASSED x` / `IMPACT ... nose x` = distance of the nose tip from the target's **centre**, not from its hull.
  - The closing speed in a `DOCK ON` line can be measured after an impact.
  - When the log just stops right after `DOCK ON` / `IMPACT`, the rocket docked: joining the other ship resets the computer.
- **Ideas already tested and rejected:** in the simulator, real flights or both, with numbers in `Rockets/CLAUDE.md`:
  - braking to 15–40 m/s before contact;
  - throttle cut or floor by nose alignment;
  - an explicit lead point;
  - DOCK_N above 6;
  - an aT dead-zone;
  - α-β without γ;
  - turning the dock on 0.15–0.25 s early;
  - PULL_TFLIP 1.0;
  - removing the pull-up near low targets;
  - RCS 400.

  Please give new evidence from a log before suggesting these again.
- **Values that change between builds:** thruster and nozzle strengths, gimbal map and mass are measured at every launch (`NOZZLE`, `GIMBAL`, `THRUST` lines). Don't hard-code them.

---

## 1. Mods in the build

| Mod | What we use it for |
|---|---|
| **CC:Tweaked** (CraftOS, Lua 5.1) | The flight computers. Every program in `Rockets/` runs on it. |
| **Sable** | Physics for assembled ships (sub-levels). Gives the `sublevel` API: position, velocity, spin, mass, inertia. |
| **Create** | The base the other Create mods build on: tanks, fluids, contraptions. |
| **Create Aeronautics** | Flying ships. Sails (aero drag, lift and turning torque), levitite (the target ships float without rotors), and the Aeronautics staff (freezes and drags ships; it froze the first PlaneTest for 4.2 s). |
| **Sail patch mod** (name not recorded) | The newer sails from the 2026-12-14 HOP 4 flight. Much calmer than the old sails. |
| **Create Propulsion** ("simulated" fork) | Engines: `liquid_vector_thruster` (main engine with a gimbal), `rcs_thruster` (4 nozzles), plain `thruster`. Fuel `createpropulsion:turpentine`. Adds the `ship`, `thrusters` and `links` globals on assembled ships. |
| **Create Radar** | `create_radar:plane_radar` (on the rocket) and `create_radar:radar_bearing` (on the boat). |
| **Advanced Peripherals** | Optional Player Detector for the owner check in `Transport.lua`. |
| **Docking block** (mod name not recorded) | The rocket's nose dock. Switched on by redstone; grabs any hull it touches and joins the two ships. |
| **Gravity regulator** (mod name not recorded) | On the launch pad. Used by the COLD launch. |

---

## 2. CC:Tweaked APIs we use

| Call | Notes |
|---|---|
| `peripheral.getNames()`, `peripheral.wrap(n)`, `peripheral.hasType(n, t)`, `peripheral.getType(n)`, `peripheral.getMethods(n)`, `peripheral.call(n, m, ...)`, `peripheral.find(t)` | Finding thrusters, tanks and radars. Thrusters also report type `fluid_storage`, so exclude them when looking for tanks. |
| `parallel.waitForAll(f1, f2, ...)` | **Required in every flight loop.** Each peripheral or sublevel call costs one game tick (50 ms) when called one after another; batched, the whole loop takes about one tick. |
| `parallel.waitForAny` | Running the radar scan, screen and keyboard together (`BoatRadar.lua`). |
| `redstone.setOutput(side, on)`, `redstone.getInput(side)`, `redstone.getSides()` | Dock magnet (`radarSide`), plane flare pulse, launch triggers. |
| `os.epoch("utc")` | Millisecond timing. **`os.clock()` only advances in ticks**, so don't use it for dt. |
| `os.startTimer`, `os.pullEvent`, `os.pullEventRaw`, `os.queueEvent` | Countdown, keys (Backspace cancels), mouse clicks. `os.pullEventRaw` ignores Ctrl+T (Transport security). |
| `fs.open`, `fs.exists`, `fs.delete`, `fs.move`, `fs.getFreeSpace` | Logs (`spacemc.log`, `spacemc.txt`), the boat link file, lock files. The disk is about 1 MB, so keep logs small. |
| `textutils.serialize` / `unserialize`, `serialiseJSON` / `unserialiseJSON` | Saving state; the `net.dock.json` boat link. |
| **Not available in CraftOS:** `os.getenv`, `io.stderr` | They exist in the simulator only. Using them crashed a real flight. Always run `grep -n "os.getenv\|io.stderr" SpaceMC.lua` before shipping. |

**Modemless link trick:** two computers with the **same computer ID** share the same folder. `BoatRadar.lua` writes `net.dock.json` and the rocket reads it, with no modem needed. The boat's chunk must stay loaded.

---

## 3. Sable `sublevel` API (flight state)

| Call | Returns |
|---|---|
| `sublevel.getLogicalPose()` | `{position, orientation}`. The quaternion comes in different shapes (w,x,y,z / a,v / arrays); use the `quat()` helper. |
| `sublevel.getLinearVelocity()` | World frame, m/s. |
| `sublevel.getAngularVelocity()` | **Body** frame, rad/s. |
| `sublevel.getMass()` | Mass. A jump of more than 15% means the rocket joined another ship (docked). |
| `sublevel.getInertiaTensor()` | 3×3 table. The smallest diagonal value is the long (nose) axis, which is how `SpaceMC.lua` finds its nose. |
| `sublevel.isInPlotGrid()` | Whether the computer is on an assembled ship. |

Notes:
- The body frame follows the way the ship was facing when assembled. Re-assembling it facing another way changes the axes, so detect them from the inertia; never hard-code them.
- When the rocket docks into another ship, its computer **resets**, so the log simply stops.

---

## 4. Create Propulsion

### 4.1 `liquid_vector_thruster` (wrapped peripheral `eng`)
| Call | Notes |
|---|---|
| `eng.setThrustNormalized(0..1)` | Throttle. **Quantized to 1/15 steps**: anything under one step (0.067) is zero thrust. |
| `eng.setVector(x, y)` | Gimbal angle, −1..1, also in 1/15 steps. |
| `eng.getVectorX()`, `eng.getVectorY()` | The actual gimbal angle. Getters return instantly; setters cost a tick. |
| `eng.getThrust()` | Current thrust step. |
| `eng.tanks()` | Fluid in the engine (about 1 bucket of its own). Logged as `fuel` when no tank is attached. |
| `eng.pullFluid(tankName)` | Pulls fuel from an attached tank (pad refuel). |
| `getFuelAmountMb`, `getFuelCapacityMb`, `getCurrentThrustPN`, `getMaxThrustPN` | Probed; not used in flight. |

Measured on the SpaceMC rocket (mass 8.0–9.3): full thrust **78–96 m/s²** (hover throttle 0.11–0.14). Gimbal at the old 120°/s setting acts like a first-order lag of about 0.23 s. Gimbal map (rad/s² per unit gimbal at full throttle): X ≈ yaw +16..+27, Y ≈ pitch −9..−28. Every launch re-measures it.

### 4.2 `rcs_thruster` (4 nozzles)
| Call | Notes |
|---|---|
| `setNozzlePowerNormalized(i, 0..1)` | Nozzle i = 1..4. Needs no fuel. |
| `getNozzleCount()`, `getNozzlePower(i)`, `getNozzleThrustPN(i)`, `getMaxThrustPN()` | Probing (`RCSInfo.lua`). |

- Pushes sideways only: pitch and yaw, no roll.
- At **120 pN per nozzle** each nozzle gives about 5–12 rad/s² at full power on the SpaceMC rocket. This setup docked in 2–4 passes.
- At **400 pN** the steering commands became tiny (0.01–0.06) and the rocket barely turned. Low power seems not to scale linearly, so stay at 120 unless we measure a power curve.

### 4.3 Ship API globals (on any computer on an assembled ship)
Used when the RCS is not wired directly to the computer.

| Call | Notes |
|---|---|
| `thrusters.list()` | Every thruster: `id` (`"x,y,z"`, RCS nozzles `"x,y,z#1..#4"`), `type`, `nozzle`, `maxThrust` (pN), `position`, `direction`, `torque` (ship-local). |
| `thrusters.setAll({[id] = pN, ...})` | Sets many thrusters in **one** tick (we drive all 4 nozzles with it). |
| `thrusters.setThrottle(id, 0..1)` | One thruster. |
| `thrusters.release()` | Hands the thrusters back to redstone control. Call it after a clean finish. |
| `ship.getGravity()` | World gravity vector (blocks/s²). Our world: 11. |
| `ship.getState()` | The ship's own Sable UUID (`id`), mass, position, velocity, orientation, inertia, gravity, `computerAxes`. |
| `ship.getAngularVelocity()` | World frame, **degrees**/s (we use Sable's instead). |
| `ship.isOnShip()` | Whether the computer is on a ship. |

Each `ship` / `thrusters` call costs a tick, so it goes in the same `parallel.waitForAll` batch.

### 4.4 Server config (Create Propulsion)
| Setting | Value that works |
|---|---|
| Vector thruster Base Thrust | 1000 |
| Vector thruster Max Angle Degrees | 30 (45 also tested) |
| Vector thruster Max Angular Velocity Degrees | 120 (720 tested; the simulator suggests 120 is better) |
| RCS Full Thrust Per Nozzle | **120** |

Restart the server or world after changing these. The `NOZZLE` lines at launch show whether the change took effect: about 7 / −10 / 8 / −10 at 120.

---

## 5. Create Radar

| Call | Plane radar (rocket) | Radar bearing (boat) |
|---|---|---|
| `getTracks()` | List of `{position, velocity, category, id, scannedTime, entityType}` | Same |
| `getRange()` | 256 | 1313 |
| `getPosition()` | Works | Returns nothing; the boat's position comes from `sublevel` |
| Update rate | Fresh position about every 0.1–0.12 s | Each track only once per sweep, about every 0.9 s (max 1.8 s) |
| Field of view | A cone along the nose (blind during a vertical launch) | All around |

Notes:
- Ships show as category `SABLE`, type `Sable:ship`; `id` is a stable UUID (no ship name). Mobs show as `ANIMAL`; the bearing itself shows as `CONTRAPTION`.
- `velocity` is in **blocks per tick** (×20 for m/s) and noisy (about 3.8 m/s error). We work out velocity from positions instead.
- The rocket sees its own ship in the track list; skip the track whose `id` matches `ship.getState().id`.
- No acceleration and no orientation are given.

---

## 6. Our programs (`Rockets/`)

| File | What it is |
|---|---|
| `SpaceMC.lua` | Main rocket program. `SpaceMC DOCK [id] [ship width]`, `SpaceMC <x> <y> <z> SPLASH\|DIVE\|NET [COLD]`, `SpaceMC HOP`. |
| `BoatRadar.lua` | Boat computer (Advanced): clickable ship list, writes `net.dock.json` for the rocket. |
| `RadarTest.lua` | Read-only radar test (update rate, prediction error). |
| `RCSInfo.lua`, `PeriphInfo.lua` | Read-only probes for peripherals and methods. |
| `ThrusterID.lua` | Fires each thruster briefly (throttle 0.15) to identify it. Not read-only. |
| `RCSTest.lua`, `RCSHop.lua`, `RCSSpeed.lua`, `RCSDeliver.lua` | RCS-only builds and tests. |
| `Rocket.lua`, `SmallTest.lua`, `RocketLimitTest.lua` | Small single-thruster rocket. |
| `Rocket4.lua`, `Transport.lua`, `Transport2.lua`, `TransportStartup.lua` | 4-thruster cargo rocket and its server build (password-locked). |
| `FlightTest.lua`, `ManeuverTest.lua`, `ARCManeuverTest.lua`, `SpeedTest.lua`, `VectorMap.lua` | Rocket4 tests. |
| `Plane.lua`, `PlaneTest.lua`, `PlaneFlightTest.lua`, `TakeoffTest.lua` | The plane. |
| `simrocket.lua` + `sim_fixture_dock.lua`, `sim4.lua` | Offline simulators (PC only, never copy into the game). |

### Log format (`spacemc.log`)
`t stage thr n1 n2 n3 n4 h vy vh tilt dist speed fuel x y z gx gy rng err`
- `dist` = distance to the **launch pad** in DOCK mode, not to the target.
- `rng` = nose tip to the target's centre; `err` = how far the nose is from where it wants to point (degrees).
- `fuel` = tank amount, or the engine's own fuel when no tank is attached.

`spacemc.txt` is a short event summary, rewritten every flight. Copy it fresh from the rocket's computer.

---

## 7. Things the APIs could do that we don't use yet
- **`ship.getState().computerAxes`**: could replace the inertia-based nose detection. **Untested.**
- **`thrusters.list()` `torque` per nozzle**: could give the RCS map without the launch test pulses. **Untested.**
- **RCS sideways push**: the nozzles also push the rocket sideways (about 14 m/s²). That could side-step it in the last metres before contact. The simulator doesn't model this yet.
- **`links` global**: added by Create Propulsion. Never explored.
