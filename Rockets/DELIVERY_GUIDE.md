# How our delivery rockets work (handoff for another AI)

Minecraft only. Craft are built with **Create Aeronautics / Sable** (physics "sub-levels") and flown by a **CC:Tweaked** computer (Lua 5.1, CraftOS) sitting on the craft. They carry items between bases and arrive in a **water pool (SPLASH/WATER)**, a big **rope net (ARC/NET)** or land upright.

Repo: `Gustavo-DN/RocketMC`, folder `Rockets/`. Full history with every real flight is in `Rockets/CLAUDE.md`; the 4‑thruster knowledge base is `Rockets/ROCKET4_HANDOFF.md`.

---

## 1. The game API (what everything is built on)

**Sub-level (the craft itself)**, global `sublevel`:
- `getLogicalPose()` → `position` (world) and `orientation` (quaternion; handle `w,x,y,z`, `a,v` or `a,b,c,d` forms).
- `getLinearVelocity()` (world, m/s = blocks/s) and `getAngularVelocity()` (**body frame**, rad/s).
- `getMass()` and `getInertiaTensor()` (3×3; the diagonal tells you which body axis is long).
- The body frame follows the facing **at assembly**. Re-assembling the craft rotated changes which body axis is "forward", so never hard-code axes; detect them (inertia) or measure them in flight.

**Liquid vector thruster** (`liquid_vector_thruster`):
- `setThrustNormalized(0..1)`, `setVector(gx, gy)` (gimbal, −1..1), getters `getVectorX/Y` return the *actual* gimbal instantly, and `pullFluid(tankName)` for fuel.
- Throttle and gimbal are **quantized to 1/15**. Use sigma-delta dithering to get in-between values.
- The gimbal **slews slowly**, about 0.9–1 unit per second. Big gimbal commands lag and cause overshoot and loops. Keep the gimbal small (≤ 0.3) when you have lots of thrust.
- Thrust is about 427–510 force per thruster. Its steering power scales with throttle, so near hover throttle the steering is very weak.

**Plain thruster** (`thruster`): push only, no gimbal. We drive it with the same throttle as the vector thruster.

**RCS** (`rcs_thruster`):
- Two kinds: a **single-nozzle** RCS that only pushes one way, used for lift, and a **4-nozzle** RCS whose nozzles push sideways, used for steering.
- `getNozzleCount()`, `setNozzlePowerNormalized(nozzle 1..N, power 0..1)`, `getMaxThrustPN()` (120 each), and `getCurrentThrustPN`.
- **Needs no fuel.**
- Nozzles push only (no negative). A centred 4-nozzle block gives strong pitch and yaw but **no roll**.

**Speed of calls:** every sequential peripheral or sublevel call costs one game tick (50 ms). Put **all reads and writes of one loop in a single `parallel.waitForAll`** (a `tick()` function), so the loop runs at 20 Hz.

**CC disk** is about 1 MB. Log at 4 Hz with short rows, never 20 Hz with 30 columns.

---

## 2. Physics we measured (real flights)

- Gravity is **10.5 m/s²**.
- **Drag is linear in speed and depends on the build, not on mass.**

  | Build | Push | Top speed | Drag force per m/s |
  |---|---|---|---|
  | Rocket4 (4 vector thrusters) | ~2025 | 322 m/s | ~6.3 |
  | Single-vector rocket | ~510 | 73.8 m/s | ~6.9 |
  | **RCS rocket (mass 4)** | **~115** | **317.8 m/s** | **~0.36** |

  Small, clean builds slip through the air. Top speed ≈ push ÷ (that build's drag per m/s).
- **Tilted bodies make lift.** The RCS rocket held its height at only 9% lift power while flying 55° tilted. So don't trust a "thrust holds the weight" model when the body is at a big angle to the airflow. Fly nose-first to avoid it.
- **Turning at speed is slow.** The turn radius is about v² ÷ (push + g): roughly 1 km at 200 m/s for the RCS rocket. A dive has to start far out.
- Chunks: a rocket that leaves the player's loaded area stops (the computer unloads). Fly alongside it or use a chunk loader.

---

## 3. Shared building blocks (used in every program)

1. **Batched `tick()`:** read pose, velocity and angular velocity, write every actuator, all in one `parallel.waitForAll`.
2. **Attitude steering in "angular acceleration space":**
   - Error = the angle between the nose and the commanded direction, in body x/z (pitch/yaw).
   - Desired angular acceleration α = KP·error + KI·∫error − KD·rate.
   - Typical values: KP 2–3, KD 2.2–2.6, small KI, α capped.
   - Then turn α into actuator commands through the **measured map** (actuator → α).
3. **In-flight map identification ("ID"):** right after liftoff, kick each actuator briefly (vector gimbal X/Y, or each RCS nozzle). Measure the change in angular velocity. Least squares gives the map (and the push it needs).
   - This makes the program work whatever way the craft was assembled, whatever the mass.
   - It also catches wrong-sign builds before they climb high.
4. **Thrust-vector guidance:** decide the acceleration you want (forward, sideways, altitude PD) and add +g up to get W.
   - Nose = unit(W). Throttle = |W| ÷ thrust per unit, corrected by how far the nose actually points along W.
   - Full speed: give vertical the priority (hold height), put all the remaining thrust forward.
5. **Measure thrust in flight:** from the hover throttle (g ÷ hover power) or from the boost acceleration. Don't trust config numbers.
6. **Safety:**
   - Never cut engines in the air. Only cut when it's sitting still on the ground (landing detected), or when tipped over within a few blocks of the ground.
   - Backspace (and Ctrl+T, via `os.pullEventRaw`) means: abort, brake, descend, land.
7. **Logs:** a summary `.txt`, rewritten at each stage, plus a short-row `.log`. The user sends these back after real flights.

---

## 4. The craft and their programs

### Rocket4 / Transport (4 vector thrusters, the big cargo rocket)
- Files: `Rocket4.lua`, `Transport.lua` (server build with password, NET only).
- **Flight:** IGNITION, ASCENT, EXPRESS (full-throttle level cruise, pitch = asin((g + a) ÷ T), ~320 m/s), then one of:
  - **NET:** brake by FLIP + RETRO burn. Measured brake distance D(v) ≈ 4.2·v + 0.00317·v².
  - **ARC:** fast nose-first dive into the net. The dive starts when the target is a set angle below the horizon, plus a lead.
  - **WATER:** dive into a pool.
- **Roll:** with 4 thrusters roll is controlled by tilting them in opposite directions. `ENGINE_ORDER` maps thruster numbers to slots. If the order is wrong, roll runs away: the `roll` command sits at ±0.30 while `wy` keeps growing. Reverse the order.
- **Password:** salted, iterated SHA-256 hash only. Never put a plaintext password anywhere.

### Small single-vector rocket (`Rocket.lua`, `RocketLimitTest.lua`)
- One thruster on the bottom, mass ~5.5–8.5. It turned out drag-limited at **73.8 m/s**.
- `RocketLimitTest`: lift, gimbal ID, climb, hold, then a full-throttle run to its top speed, then brake and land.
- **Lessons:**
  - Keep the gimbal small; its slow slew caused loops.
  - Estimate steady off-balance torque online and cancel it.
  - Let throttle dither below one 1/15 step, or a high-thrust craft can never hover or descend.

### Plane (`Plane.lua`)
- Tail-sitter: takes off vertically, pitches over, cruises.
- Glide-slope approach to water, flares (redstone pulse) at the moment of impact, detected by a sudden deceleration.

### RCS rocket (the fastest and simplest, current focus)
**Build:** computer, a **single-nozzle RCS on the bottom** (lift), a **4-nozzle RCS on top** (steering), mass ~4. No fuel needed.

1. **`RCSHop.lua`:** first test. Ramp lift to liftoff, ID each top nozzle, hover at +10, land.
   - Real result: landed 1.1 blocks from the start.
   - Nozzle map ≈ N1 −pitch, N2 +pitch, N3 −yaw (with some pitch), N4 +yaw, 5–12 rad/s² each. Roll ≈ 0.
2. **`RCSSpeed.lua`:** top-speed run at full lift in a chosen direction.
   - Real result: **317.8 m/s** in 55 s over 12.9 km. The computer then unloaded because it left the loaded chunks.
3. **`RCSDeliver.lua <x> <y> <z> [SPLASH|ARC]`:** the delivery program. `y` = water surface (SPLASH) or net height (ARC).
   - **Boost:** full lift straight up at once. The nozzle ID runs during the boost (~2 s), and it measures its lift from the boost.
   - **Turn:** the **bottom RCS switches off**; the top RCS swings the nose toward the target fast.
   - **Cruise:** full power toward the target. Height held at start/target + 100 (SPLASH) or + 80 (ARC). No speed limit, no tilt limit.
   - **Dive (coast):** each tick it predicts the ballistic impact point (gravity + linear drag k ≈ 0.09/s, 0.05 s steps).
     - When that point reaches the target, it **cuts the lift and coasts**.
     - During the coast it corrects with sideways pushes of 2·miss ÷ tgo², pointing the nose along the needed push.
   - **Arrival:** when it crosses the target height, everything off. The log records the miss distance, speed and path angle.
   - Abort: brake (tilt ≤ 60°), descend 1.5 m/s, cut when still.
   - Steering gains: gentle near the ground (KP 2 / KD 2.2), strong in flight (KP 3 / KD 2.6, α ≤ 6), because the RCS is very strong.
   - Simulator: most 100–3,000 block targets within 0.3–2.6 blocks, e.g. 1,200 blocks in 17 s.
   - Real flights so far:
     - v1: 11 blocks off, but slow (50 s).
     - v2: slow and sideways, because of the body lift and the old speed limits.
     - v3 (no limits) is not flown yet.

**What didn't work (avoid):**
- Pure "aim at the target at max speed" or intercept steering at 150–400 m/s. The turn radius is about 1 km, so it overflies the pool or hits the ground short.
- A slow 5 m/s climb plus hover before the cruise (too slow).
- A speed plan that coasts down early (it crawled).
- Limiting tilt while the body's own lift holds it up.

---

## 5. Testing workflow

- **Offline simulator:** `Rockets/simrocket.lua` runs any program with stubbed APIs: `lua5.1 simrocket.lua Program.lua`, with env vars for the physics:
  - `TACC`, `MASS`, `INERTIA` (thrust, mass, inertia);
  - `DRAG` (linear drag);
  - `AX`, `AY`, `CPL` (gimbal map);
  - `LAG` (command delay in ticks), `SLEW` (gimbal rate);
  - `BIASX`, `BIASZ` (steady torque), `KAERO`, `TQMAX` (air torque);
  - `TX`, `TY`, `TZ` (pool).
- RCS craft are simulated with a small fixture: the bottom RCS maps to the sim engine, and the top nozzles add torque.
- **Always test a matrix:** delays (LAG 0–4), off-balance torque, air torque ±, drag, mass, distances (100 to 8,000 blocks).
- The simulator is missing body lift and real aero. **Real flights decide.** After each flight, read the user's `.txt`/`.log`, find what physically happened, write it down in `CLAUDE.md`, fix, re-simulate.
- Deliver the `.lua` file. The user copies it to `saves/<world>/computercraft/computer/<id>/` (instance "Example1", computer 3) or uses `wget` with the raw GitHub link of branch `claude/zen-thompson-co3k5t`.
