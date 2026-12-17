# SpaceMC Full Guidance & Attitude Rewrite (`20_20_Full_Rewrite.md`)

## Objective
Replace the existing guidance, attitude controller, and launch calibration in `SpaceMC.lua` with a clean, from-scratch **3D Body-Frame Attitude + True Proportional Navigation (TPN)** architecture built specifically for the `MODS_AND_APIS.md` hardware and API constraints. Keep existing peripheral bindings, file I/O (`net.dock.json`, `spacemc.log`), and single-batch `parallel.waitForAll` tick structure.

---

## 1. Hardware & `MODS_AND_APIS.md` Compliance Rules
- **Single-Batch Tick Loop:** Execute all peripheral (`plane_radar`, `eng`, `thrusters`, `redstone`), `sublevel`, and `ship` calls inside one `parallel.waitForAll` call per `0.05 s` (`50 ms`) tick using `os.epoch("utc") / 1000` for real wall-clock `dt`. Zero calls to `os.getenv`, `io.stderr`, or `loadstring`.
- **Target Filtering:** Filter `plane_radar:getTracks()` strictly for `category == "SABLE"` excluding `ship.getState().id`.
- **Hardware Baseline:**
  - `Liquid Vector Thruster`: `Base Thrust = 1000.0`, `Max Angle Degrees = 45.0`, `Max Angular Velocity Degrees = 720.0` (or `120.0`).
  - 4 Nose `RCS Thrusters`: `Full Thrust Per Nozzle = 120.0` (linear torque response range).
  - Tip Dock: Mounted at `NOSE_TIP = 4.0` blocks forward of center of mass, triggered via `redstone.setOutput(radarSide, true)`.

---

## 2. Replace Launch Auto-Calibration With Instant API Torque Mapping
- **Delete the open-loop nozzle test pulses** in `BOOST` (which tilt the shuttle `32°–69°` and trigger `GIMBAL test stopped`).
- On tick 0, read `ship.getState().computerAxes` for the exact forward nose axis and read `thrusters.list()` + `ship.getMomentOfInertia()` to compute each RCS nozzle's exact local pitch/yaw torque (`rad/s²`) and lateral force vector directly—with zero physical movement on the pad.
- Never permanently disable the vector gimbal (`G` stays active for the entire flight).

---

## 3. Clean 3-Stage Tor Cold-Launch Pipeline
1. **`EJECT` (`0.0–0.7 s` or until `h >= 10` blocks):** Vertical pop using gravity-compensated throttle (`~0.22`) while holding `0°` tilt via the API-mapped RCS.
2. **`ALIGN` (`thr = 0.0`, up to `2.0 s`):** Cut main engine thrust at the apex of the pop and use full nose RCS PD torque to snap the nose onto the predicted intercept vector (`errDeg <= 8.0°`) before igniting the main thruster. This prevents climbing to `+210` blocks and diving steeply.
3. **`DOCK_RUN` (Continuous until dock latch):** Keep main thruster and gimbal active all the way to contact; do not cut engine thrust to `0.00` during steep terminal angles, and exempt `PULL UP` when locked onto a station within `75` blocks with `errDeg < 20°` and predicted contact altitude above ground (`P_aim.y > padY + 2`).

---

## 4. Roll-Immune 3D Vector Attitude Controller + `1/15` Sigma-Delta Gimbal
Replace Euler pitch/yaw error angles (which cross-couple whenever the shuttle rolls) with pure 3D vector math:
- Read current world axes (`noseWorld`, `upWorld`, `rightWorld`) from `sublevel.getLogicalPose()` / `ship.getState()`.
- Compute exact 3D rotation error vector:
  ```lua
  local errVec = cross(noseWorld, unit(W))
  ```
- Project `errVec` and body angular velocity `omega` onto local `upWorld` and `rightWorld`, feeding one unified PD loop (`cmd = Kp * err - Kd * omega`) that drives **both the nose RCS and rear vector gimbal together** (no `G_SHARE` subtraction lag).
- **Sigma-Delta `1/15` Rounding:** Because `Create: Propulsion` quantizes `eng.setVector(x, y)` and `eng.setThrustNormalized(t)` to `1/15` (`0.0667`) increments, carry the sub-`0.0667` rounding remainder across ticks (`gRemX`, `gRemY`) so small terminal gimbal corrections never get lost in a deadband:
  ```lua
  local function quantizeGimbalSD(gxCmd, gyCmd)
    local step = 1 / 15
    local tx = gxCmd + gRemX
    local ty = gyCmd + gRemY
    local qx = clamp(math.floor(tx / step + 0.5) * step, -1, 1)
    local qy = clamp(math.floor(ty / step + 0.5) * step, -1, 1)
    gRemX = clamp(tx - qx, -step, step)
    gRemY = clamp(ty - qy, -step, step)
    return qx, qy
  end
  ```

---

## 5. Timestamped `α-β` Tracker + True Proportional Navigation (TPN) + Terminal RCS Side-Step
- **Tracker:** Stamp every fresh `plane_radar` position update with `os.epoch("utc") / 1000` and run a 2-state `α-β` filter (`alpha = 0.68`, `beta = 0.32`) to obtain smooth station position `P_tgt` and velocity `V_tgt` without noisy double-derivative acceleration jitter. Hold tracker state across brief `< 1.5 s` radar blind spots (`radar (held)`).
- **Guidance Law (TPN + Closing Bias):**
  ```lua
  local P_nose = add(pos, mul(noseWorld, 4.0))
  local R = sub(P_tgt, P_nose)
  local dist = len(R)
  local L = unit(R)
  local Vrel = sub(V_tgt, vel)
  local Vc = math.max(-dot(Vrel, L), 25.0)
  local omegaLOS = mul(cross(R, Vrel), 1 / math.max(dist * dist, 1.0))
  local a_pn = mul(cross(omegaLOS, L), 4.5 * Vc)
  local W = add(add(a_pn, mul(L, 55.0)), { x = 0, y = GRAV, z = 0 })
  ```
- **Throttle-by-Alignment:** Scale throttle to `0.22` when `errDeg > 35°` (tight pivot turns), ramping linearly to `1.00` as `errDeg -> 10°`.
- **Final-30m Coupled RCS Side-Step:** When `dist < 30` blocks and `errDeg < 15°`, project perpendicular miss distance (`ZEM_perp`) onto `rightWorld` and `upWorld` and apply paired translational RCS thrust (`~14 m/s²` capability) via `thrusters.setAll(...)` while attitude PD retains top priority (`clamp(attCmd + latCmd, 0, 1)`) to slide the tip dead-center onto the dock without waiting for hull rotation.
- **Dock Trigger:** Activate `redstone.setOutput(radarSide, true)` when `dist / Vc <= 0.12` or `dist <= dockRadius + 1.5`.

---

## 6. Validation Plan (`simrocket.lua` & Live Flight)
1. **Simulator Verification (`simrocket.lua`):** Model `1/15` actuator quantization (`0.0667` steps) and `10 Hz` / `3.8 m/s` radar noise, then benchmark this full rewrite against the previous `SpaceMC.lua` across **12 straight-line approaches** and **8 circling/weaving approaches**.
2. **Live Flight Verification:** Confirm zero launch tilt (`< 5°`), `GIMBAL` active throughout flight, level `ALIGN -> DOCK_RUN` transition without `+210`-block altitude overshoots, and clean first-pass docking.
