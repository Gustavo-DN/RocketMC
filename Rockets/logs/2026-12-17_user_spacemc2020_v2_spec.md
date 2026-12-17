# SpaceMC2020 Direct-Approach & Zero-Lag Control Spec (`SpaceMC2020_v2.md`)

## Objective
Upgrade `SpaceMC2020.lua` into a true **Predictive Direct-Approach** docking controller built on direct-pursuit guidance for Valkyrien Skies, adapted specifically for `plane_radar`, `Liquid Vector Thruster` (`720 °/s`, `45°`), and `RCS Thrusters` (`120.0`).

Key fixes over the first `SpaceMC2020.lua`:
1. **True Future Rendezvous Point (`P_aim = P_tgt + V_tgt * t_go`):** Replaces current-position aiming (`T - tgtT` only) with a 3-pass iterative rendezvous solver so the shuttle points directly at where the station *will be* at contact from tick 1, both during `COAST` pitch-over and `CHASE`.
2. **Direct `plane_radar` Velocity Fusion (Zero Filter Lag):** Uses `track.velocity` directly from `plane_radar:getTracks()` (`70%` weight) blended with the timestamped `α-β` velocity (`30%` weight) to eliminate the `0.3 s` position-differentiation delay while damping `3.8 m/s` radar jitter.
3. **Remove Artificial Gimbal Delay (`G_TAU = 0.08`, `G_LAG = 0.05`):** Removes the hardcoded `0.4 s` software lag that was holding back the `720 °/s` vector thruster.
4. **High-Commitment Thrust & Terminal Descent Authority:** Widens throttle-by-alignment (`ALIGN_HI = 55°`, `ALIGN_LO = 25°`, `ALIGN_THR = 0.45`) and relaxes `RUN_PULL_R = 140` / `RUN_PULL_ERR = 40` so the shuttle accelerates straight down the approach line without throttling down to `22%` on gentle curves or pulling up over the station.

---

## 1. `MODS_AND_APIS.md` Compliance & Hardware Baseline
- **Single-Batch Execution:** Keep all peripheral (`plane_radar`, `eng`, `thrusters`, `redstone`), `sublevel`, and `ship` calls inside one `parallel.waitForAll` call per `0.05 s` tick using `os.epoch("utc") / 1000`.
- **Track Filtering:** Filter `plane_radar:getTracks()` for `category == "SABLE"` excluding `ship.getState().id`.
- **Server Config Baseline:**
  - `Liquid Vector Thruster`: `Base Thrust = 1000.0`, `Max Angle Degrees = 45.0`, `Max Angular Velocity Degrees = 720.0`.
  - `RCS Thruster`: `Full Thrust Per Nozzle = 120.0`.

---

## 2. Updated `C` Table Parameters (`SpaceMC2020.lua`)

```lua
C.NOSE_TIP     = 4.0
C.LATCH_LEAD   = 0.12

C.G_TAU        = 0.08
C.G_LAG        = 0.05
C.GMAX         = 0.35

C.RAD_VEL_W    = 0.70
C.TPN_N        = 4.5
C.TPN_CLOSE    = 65.0
C.LEAD_TMAX    = 6.0

C.ALIGN_HI     = 55.0
C.ALIGN_LO     = 25.0
C.ALIGN_THR    = 0.45
C.VMAX_CHASE   = 125.0
C.RUN_PULL_R   = 140.0
C.RUN_PULL_ERR = 40.0
```

What each value does and what it replaces:
- `NOSE_TIP = 4.0`: true tip offset on the 6-block shuttle.
- `LATCH_LEAD = 0.12`: pre-trigger redstone 0.12 s (about 2 to 3 ticks) before contact.
- `G_TAU = 0.08` (was `0.40`): eliminates the 0.4 s software smoothing lag.
- `G_LAG = 0.05` (was `0.23`): matches the 1-tick physical slew at 720 deg/s.
- `GMAX = 0.35` (was `0.25`): unlocked slightly for crisp terminal turns.
- `RAD_VEL_W = 0.70`: weight on direct `plane_radar` `track.velocity` (0.30 on the alpha-beta velocity).
- `TPN_N = 4.5`: true proportional navigation gain for residual line-of-sight rate cleanup.
- `TPN_CLOSE = 65.0`: forward closing acceleration along the predicted approach line (m/s^2).
- `LEAD_TMAX = 6.0`: maximum future rendezvous lookahead (s).
- `ALIGN_HI = 55.0` (was `35.0`): only throttle down on a turnaround wider than 55 deg.
- `ALIGN_LO = 25.0` (was `10.0`): 100% throttle whenever aligned within 25 deg.
- `ALIGN_THR = 0.45` (was `0.22`): keeps strong thrust feeding the vector gimbal during turns.
- `VMAX_CHASE = 125.0`: soft top-speed cap (m/s) so the 10 Hz radar step stays under 12 blocks per update.
- `RUN_PULL_R = 140.0`: exempts terminal descents from PULL UP inside 140 blocks.
- `RUN_PULL_ERR = 40.0`: allows steep terminal angles up to 40 deg without aborting the descent.

---

## 3. Core Guidance & Tracking Algorithms (`SpaceMC2020.lua`)

### A. Zero-Lag `plane_radar` Velocity Fusion
Read `track.velocity` directly from `plane_radar:getTracks()` whenever a SABLE station is detected, and fuse it with the timestamped α-β tracker velocity (`vAB`):
```lua
local vRaw = track.velocity
local vFused = vRaw and add(mul(vRaw, C.RAD_VEL_W), mul(vAB, 1 - C.RAD_VEL_W)) or vAB
```
Why this works: `vRaw` reacts on the exact tick the station accelerates or turns (zero filter lag), while the 30% `vAB` blend and the TPN loop suppress the ~3.8 m/s radar velocity jitter.

### B. 3-Iteration Future Rendezvous-Point Solver (`P_aim`)
Use this exact future-point solver in both `COAST` (pitch-over alignment) and `CHASE` (terminal flight) so the nose points directly at the rendezvous point from liftoff:
```lua
local P_nose = add(pos, mul(nose, C.NOSE_TIP))
local relNow = sub(tgtP, P_nose)
local distNow = math.sqrt(dot(relNow, relNow))
local Lnow = distNow > 0.01 and mul(relNow, 1 / distNow) or nose
local vCloseEst = math.max(dot(sub(vel, vFused), Lnow), 35.0)
local t_go = clamp(distNow / vCloseEst, 0.05, C.LEAD_TMAX)

local P_aim = tgtP
for _ = 1, 3 do
  P_aim = add(tgtP, mul(vFused, t_go))
  local dFuture = math.sqrt(dot(sub(P_aim, P_nose), sub(P_aim, P_nose)))
  local spdRef = math.max(math.sqrt(dot(vel, vel)), 45.0)
  t_go = clamp(dFuture / spdRef, 0.05, C.LEAD_TMAX)
end
```

### C. Direct-Approach Steering + TPN Cleanup (`CHASE`)
Aim directly at `P_aim` (`R = sub(P_aim, P_nose)`), apply True Proportional Navigation (`Om`) to cancel any residual drift or gentle curve, and drive forward along `L` with gravity compensation:
```lua
local R = sub(P_aim, P_nose)
local em = math.sqrt(dot(R, R))
local L = em > 0.01 and mul(R, 1 / em) or nose
local Vrel = sub(vFused, vel)
local Vc = math.max(-dot(Vrel, L), 25.0)

local Om = mul(cross(R, Vrel), 1 / math.max(em * em, 1.0))
local a_tpn = mul(cross(Om, L), C.TPN_N * Vc)

local W = add(add(a_tpn, mul(L, C.TPN_CLOSE)), { x = 0, y = C.GRAV, z = 0 })
```
`Om` is the residual line-of-sight rotation rate used for curve cleanup. The `TPN_CLOSE` term is the direct push toward the future rendezvous point, with the gravity bias added in `W`.

### D. High-Commitment Throttle & 1/15 Sigma-Delta Gimbal
1. **Throttle-by-Alignment + Soft Speed Cap:**
   - Compute pointing error `errDeg` between `nose` and `unit(W)`.
   - Scale throttle from `C.ALIGN_THR` (`0.45`) at `errDeg >= C.ALIGN_HI` (`55°`) up to `1.00` at `errDeg <= C.ALIGN_LO` (`25°`).
   - If forward speed exceeds `C.VMAX_CHASE` (`125 m/s`), taper forward acceleration along the nose so the shuttle never outruns the 10 Hz radar update window.
2. **Sigma-Delta 1/15 Gimbal Quantization:**
   - Keep the `1/15` (`0.0667`) remainder accumulator (`P.eX`, `P.eY`) active on `eng.setVector(x, y)` with `C.G_TAU = 0.08` and `C.G_LAG = 0.05` so the `720 °/s` nozzle responds on the very next 50 ms tick with sub-degree average precision.

---

## 4. Validation Checklist (`simrocket.lua` & Live Test)
1. **Simulator (`simrocket.lua`):** Benchmark `SpaceMC2020_v2` against `SpaceMC2020` across 12 straight-line and 8 circling/weaving runs with 10 Hz radar noise and sail forces.
2. **Live Flight (`SpaceMC2020 DOCK 15`):**
   - Verify `BOOST` uses `API_MAP = true` (0° launch tilt, GIMBAL steering ON).
   - Verify `COAST` pitches straight onto `P_aim` (`errDeg <= 8°`) without climbing to +210 blocks.
   - Verify `CHASE` holds 100% thrust down the approach line and latches on Pass 1.
