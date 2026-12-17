# SpaceMC Rocket Guidance & Control Specification

## 1. Objective & Design Philosophy
Build a fast, decisive **cold-launch autonomous cargo docking rocket** in `SpaceMC.lua` for a 6-block-tall Valkyrien Skies / Sable rocket equipped with:
- **Rear Vector Thruster** (`Create: Propulsion`): `Base Thrust = 1000.0`, `Max Angle Degrees = 45.0`, `Max Angular Velocity Degrees = 720.0`.
- **4 Nose RCS Thrusters** (`Create: Propulsion`): `Full Thrust Per Nozzle = 120.0` (standard linear response range; avoids low-power non-linear deadzones).
- **Onboard Radar + Boat Link + SpaceMC Dock**: Dock mounted at the rocket tip (`NOSE_TIP = 4.0`), activated via redstone on `radarSide`.

**Core Goal:** Eliminate hesitation, false safety lockouts, and noisy acceleration over-reactions so the rocket executes a crisp cold launch, snaps onto the approach line, and docks with the station on the first pass without holding itself back.

---

## 2. Hardware & Server Config Baseline
Keep these exact `Create: Propulsion` server settings (with a world/server restart so they are active in memory):
- **Vector Thruster:**
  - `Base Thrust`: `1000.0`
  - `Max Angle Degrees`: `45.0`
  - `Max Angular Velocity Degrees`: `720.0`
- **RCS Thruster:**
  - `Full Thrust Per Nozzle`: `120.0` (do not set to `400.0–450.0` unless a multi-point power-curve calibration routine is implemented, as low-duty PID outputs `< 0.06` get dropped or behave non-linearly).

---

## 3. Flight Architecture: Cold Launch -> Direct Docking Approach
Replace multi-phase `TURN` / `CRUISE` / `VY_MARGIN` throttling with a clean, decisive 3-stage pipeline:

### Stage 1: `EJECT` (Vertical Cold Launch, `0.0 s – 0.8 s` or until `h >= 10` blocks)
- Lift off upward from the launch pad to clear surrounding blocks (`10–12` blocks altitude).
- **Important:** Do **not** run aggressive open-loop nozzle test pulses that tilt the rocket past `30°` and disable the gimbal (`GIMBAL test stopped`). Either use known/pre-calibrated actuator signs or very gentle bounded checks (`max tilt < 15°`) that **never** permanently disable the vector gimbal.

### Stage 2: `PITCH_OVER` (Mid-Air RCS Snap-Turn, `thr = 0.0` or minimal `0.05`)
- Near the apex of the cold launch (low vertical speed), keep main engine thrust off/minimal (`thr <= 0.05`) so the rocket does not waste energy flying straight up into high altitude.
- Use the **4 Nose RCS thrusters** at full PD authority to snap the nose directly toward the predicted rendezvous point `P_aim`.
- Transition immediately to Stage 3 (`APPROACH`) the moment pointing error drops below **`15°`** (or after a `1.2 s` timeout).

### Stage 3: `APPROACH` (Direct Terminal Docking Approach)
- No intermediate `CRUISE` altitude ceiling or `VY_MARGIN = 2` upward throttle choke.
- Full gimbal + RCS coupled steering active for the entire flight.

---

## 4. Tracking & Lead Calculation (Low-Jitter Predictive Lead)
Because the radar updates at `~8–10 Hz` (`0.10–0.12 s` intervals) with velocity noise (`~3.8 m/s`), double-differentiating velocity into acceleration (`APN`) causes aim-point jitter (`~4.5` blocks) against stations flying straight or in gentle curves.

### Step A: Timestamped α-β Position/Velocity Tracker
1. Stamp every fresh radar packet with true elapsed time `dt = (now - lastPacketTime)` instead of assuming fixed `0.05 s` ticks.
2. Run a clean **α-β filter** (`alpha ≈ 0.65`, `beta ≈ 0.30`) on radar position to get smooth station position `P_tgt` and velocity `V_tgt` without acceleration spike noise.
3. Preserve tracker state across brief `radar (held)` windows (`< 1.5 s`) instead of resetting to stale `boat` data mid-turn.

### Step B: 3-Iteration Predictive Lead Solver (`P_aim`)
Compute the exact future rendezvous point iteratively every tick:
```lua
local relP = sub(P_tgt, P_nose)
local dist = len(relP)
local closing = math.max(dot(sub(V_rocket, V_tgt), unit(relP)), 25.0)
local t_go = clamp(dist / closing, 0.05, 8.0)

local P_aim = P_tgt
for _ = 1, 3 do
  P_aim = add(P_tgt, mul(V_tgt, t_go))
  local newDist = len(sub(P_aim, P_nose))
  t_go = clamp(newDist / math.max(len(V_rocket), 30.0), 0.05, 8.0)
end
```
*(Optional light acceleration lead: only apply `0.5 * a_tgt * t_accel^2` if `|a_tgt| > 5.0 m/s²` sustained over `>= 0.3 s` with `t_accel <= 1.0 s`, so straight-flying stations have zero acceleration noise bias).*

### Step C: Lateral Velocity-Drift Cancellation (`V_perp` Nulling)
1. Define the unit line-of-sight vector to the predicted lead point: `L = unit(sub(P_aim, P_nose))`.
2. Decompose rocket velocity into parallel (`V_par = dot(V_rocket, L) * L`) and perpendicular drift (`V_perp = sub(V_rocket, V_par)`).
3. Command desired acceleration vector `W` to drive `P_nose` along `L` while canceling lateral drift and compensating for gravity (`+g`):
   ```lua
   local k_perp = 2.5
   local a_lat = mul(V_perp, -k_perp)
   local W = add(add(mul(L, tacc), a_lat), { x = 0, y = GRAV, z = 0 })
   ```

---

## 5. Key Behavioral Changes & Limiter & Safety Adjustments

1. **Throttle-by-Alignment (Tight Turnarounds + Full-Power Straights):**
   - **When `err > 35°` (turning back after a pass):** Cap main engine throttle to **`0.20–0.25`**. This keeps airflow/thrust through the vector gimbal so it steers at full torque while allowing the rocket to pivot in a tight radius instead of drifting `200+` blocks away sideways.
   - **When `10° < err <= 35°`:** Smoothly ramp throttle from `0.25` up to **`1.00`**.
   - **When `err <= 10°` (locked on the approach line):** Command **`1.00` (100%) throttle** with no `VY_MARGIN` artificial cap.

2. **Remove Permanent `GIMBAL OFF` Lockout:**
   - Never permanently set `G = false` (`gx = 0, gy = 0`) during flight. Keep the vector gimbal active continuously (`G_LAG = 0.08` for `720 °/s` slew speed).

3. **Unlock Gimbal Deflection (`GMAX`):**
   - Increase `GMAX` from `0.25` to **`0.60–0.70`** when `err > 15°` so the rocket uses its configured `45°` gimbal authority during hard turns, tapering smoothly near `err < 5°` to prevent terminal micro-oscillation.

4. **Exempt Terminal Approach Descents from `PULL UP`:**
   - Do **not** trigger `PULL UP` when locked onto a station (`P_tgt ~= nil`) and within `80` blocks (`dist < 80`) with `err < 25°` and predicted contact altitude above ground (`P_aim.y > padY + 2`). This prevents the rocket from aborting valid descents `6–10` blocks over a low-flying or landed station.

5. **True Geometry & Dock Timing:**
   - Keep **`NOSE_TIP = 4.0`** (matches the 6-block rocket's true tip offset).
   - Keep **`DOCK_N = 6`** (avoids amplifying `10 Hz` radar noise at `7+`).
   - Trigger redstone on `radarSide` when predicted time-to-contact `t_go <= 0.15 s` (or distance `<= dockRadius + 2.0`).
