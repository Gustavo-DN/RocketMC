# Math brief: rocket that rams a moving airship (Minecraft game physics)

Context: this is a **Minecraft modpack** project (Create Aeronautics / Sable physics, CC:Tweaked Lua computers).
A small player-built rocket launches from a pad and must fly nose-first into another player's airship,
where a "docking block" on its nose grabs the hull. All numbers below are game units:
1 block = 1 m, time in seconds, gravity 11 blocks/s² downward. Axes: y is up.

I want help with the **math and the algorithm**, checked numerically in Python (Code Interpreter),
then written as **Lua 5.1 pseudo-code** (rules at the end). The real code is tested afterwards in my own
simulator, which is fitted to real flight logs.

---

## 1. Rocket model (measured in real flights)

| Quantity | Value |
|---|---|
| Mass | 8.0 |
| Inertia (nose/roll axis, pitch, yaw) | 3.33, 20.8, 20.8 |
| Main engine | one gimballed thruster along the nose axis, **max acceleration T ≈ 81–85 blocks/s²** (≈ 7.5 g) |
| Throttle | 0..1, quantized to 1/15 steps (dithered) |
| Drag | linear in velocity: a_drag = −k·v, **k ≈ 0.41–0.76 /s** (measured online, typical 0.5) → top speed ≈ 160 blocks/s |
| Gravity | 11 blocks/s² down (the rocket has no lift; only thrust supports it) |
| Steering | the nose must be **rotated** to point the thrust. Torque from 4 RCS nozzles (each up to ±12.25 rad/s² pitch or yaw at full power) + engine gimbal (≈ 10 rad/s² at full throttle, limit 0.25, lag ≈ 0.08 s) |
| Observed big turns | about 100–150 °/s peak, so a 90° swing takes ≈ 1 s including stopping |
| Control loop | ~0.05–0.1 s per tick; occasional server lag spikes freeze it for 0.5–1 s |
| Own state | position, velocity, orientation and angular velocity are known exactly every tick |
| Nose tip | the docking block is 4 blocks ahead of the centre of mass along the nose |

**Key point:** the rocket can only change its path by rotating its nose. There is no sideways thrust,
and any guidance law that assumes thrust can point anywhere instantly fails in the last ~1 s.

Attitude controller (already exists): given a desired thrust direction W, it rotates the nose toward W
(PD on the angle error, angular acceleration capped at ~10 rad/s²). Throttle = |W|/T, reduced when the nose
is far from W (to 0.45 if the error > 55°, 1.0 under 25°).

## 2. Target

- An airship (levitite: no gravity acting on it), about 10 blocks wide. Speed 0–76 blocks/s.
- Normally flies **straight** (long-range use, 300–2,000 blocks away). Sometimes circles (radius ≥ 150) or speeds up.
- Acceleration unknown, estimated ≤ 10 blocks/s².
- **Success:** the nose tip passes within **~5 blocks of the target centre** (any hull contact also counts).
  Goal: hit on the **first pass**, as fast as possible (the user wants full speed, no braking).

## 3. Sensors

| Source | Rate | Quality |
|---|---|---|
| Boat radar link (external station that tracks the target) | 4 Hz | position error ~7–16 blocks, latency ~0.1 s; velocity = smoothed position difference (time constant 0.75 s, so it lags when the target accelerates) |
| Rocket's own radar | ~10 Hz | only sees inside a cone of about ±30° around the nose, range ≤ 256; position error < 1 block; its velocity field is noisy |

Both give position + velocity + timestamp. The rocket often loses its own radar when the nose points away.

## 4. Flight phases (fixed, not part of the question)

Launch: vertical pop to ~+30 at 14 blocks/s up, then ~2 s coasting while the nose turns toward the target,
then **CHASE at full throttle** (the part this brief is about).

## 5. Current CHASE guidance (what I want checked and improved)

Each tick, solve for the time t at which **one fixed thrust direction u** (with full thrust) puts the nose tip on the target,
including linear drag k:

    P  = target position (extrapolated to now) − nose tip position
    vT = target velocity, v = rocket velocity
    f1(t) = (1 − e^(−k t)) / k        (→ t when k → 0)
    f2(t) = (t − f1(t)) / k           (→ t²/2 when k → 0)
    q(t)  = P + vT·t − v·f1(t)         (where the target is relative to the coasting rocket)
    solve |q(t)| = A·f2(t)  for t > 0  (earliest root; bisection)
    u = q / |q|
    A = thrust left after gravity along u:  A = −(u·g) + sqrt(T² − |g|² + (u·g)²),  g = (0, 11, 0)
    commanded thrust W = A·u + g

If there is no root (t > 60 s), it falls back to a simpler law (thrust along the line of sight to a lead point,
plus damping of the sideways relative velocity).

**Guard added after a real failure:** if u points backward (u·LOS < 0.2) while still closing, the fallback law is used.
(Real case: head-on, closing at ~236 blocks/s, 220 blocks apart. The predicted sideways miss was larger than the rocket
can correct in the ~1.2 s left, about ½·A·t² ≈ 50 blocks. So the only "intercept" was to brake and turn around, and
the rocket did a 180°.)

Simulator results with this law (realistic sensor noise): long range 10/10 docked, 9/10 on the first pass;
straight targets 12/12, 9/12; circling targets 8/8, 7/8.

**Remaining misses** happen when the needed correction appears late, inside the last ~1–1.5 s, and the nose cannot rotate in time.

## 6. What I want from you

1. **Check the intercept equation** above (derivation, the earliest-root search, numerical edge cases such as k → 0,
   head-on closure, target directly above or below). Say whether one fixed u is the right idea, or better
   (e.g. re-solving each tick is fine or makes it unstable).
2. **Guidance that includes the nose rotation limit.** Design a law or a small planner (for example model-predictive /
   shooting over a few candidate thrust-direction profiles, simulated forward with the rocket model incl. rotation
   rate limits and drag) that minimises the predicted miss. **Budget:** must run in Lua 5.1 in a few milliseconds per
   tick (think ≤ ~20 candidates × ≤ ~40 integration steps).
3. **Commit point / reach rule:** a condition like "by ~2–3 s before contact the rocket must be on a collision line
   with spare sideways reach ≥ the target-position uncertainty", and what to do if it cannot (pass through and
   re-attack versus slowing down). I prefer full speed, so only slow down if it is truly needed.
4. **Target estimator:** a small Kalman filter (constant velocity or coordinated turn, or an IMM of both) that fuses the
   4 Hz boat data and the 10 Hz own radar with timestamps, handles the 7–16 block jump between the two sources and
   gives an uncertainty for item 3.
5. **Prove it in Python:** a Monte-Carlo test (hundreds of runs) with the rocket model above: targets 300–2,000 blocks
   away, 0–76 blocks/s, straight / head-on / crossing / circling (R 150–400), sensor noise as in section 3, control
   lag 0.05–0.15 s. Report the first-pass hit rate (nose tip within 5 blocks of the centre) for the current law vs yours.

## 7. Output rules

- Formulas + a short explanation of why it works.
- The Python test script (so I can re-run it).
- **Lua 5.1 pseudo-code** for the guidance (and filter): no libraries, vectors as tables `{x=, y=, z=}`, all tunable
  numbers in one table `C = { NAME = value, ... }`, no more than ~60 upvalues per function, no `print`, no `os.getenv`.
- State every assumption you make that is not in this brief.
