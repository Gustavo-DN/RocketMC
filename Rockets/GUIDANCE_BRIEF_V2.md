# Brief v2: fast cargo docking between my own two craft (Minecraft)

## 0. What this is

I play **Minecraft** on a **Star Wars–themed multiplayer server** (mods: Create Aeronautics with the Sable physics
engine, Create Propulsion thrusters, CC:Tweaked programmable computers, and the **Magnetic Dock** block from the
Gadgets & Gizmos mod). Nothing here is real hardware; all physics is the game's.

**The problem I am solving:** I fly a big cargo airship. To collect cargo from it I used to fly a small craft up,
slow down, line up and dock by hand. That slow approach is a window where other players on the server can attack me.
So I built a small **rocket courier** that launches from my base, flies to **my own airship**, docks with it in one
quick pass, and leaves right after. Speed is the whole point: the shorter the window, the safer I am.

**How the dock works (from my own tests):**
- The Magnetic Dock block sits on the rocket's nose. The rocket's computer switches it on with a redstone signal.
- When the nose touches **any part of my airship's hull** while the dock is on, the game joins the rocket to the
  airship (it becomes part of my ship). The rocket's computer resets at that moment, which is how I know it docked.
- The magnet is strongest right after it switches on and then fades, so the computer switches it on just before
  contact (the last tick or two), not early.
- Real docks so far: the nose was 3.7–10 blocks from the airship's centre when the dock switched on, at
  34–100 blocks/s closing speed. The airship is about 10–15 blocks wide.
- Success = the nose touches the hull with the dock on. As a geometric stand-in I use "nose tip passes within
  ~5 blocks of the airship's centre".

**Both craft are mine and cooperate.** My airship can run its own computer and send its exact position, velocity
and timestamp to the rocket every tick (see section 4). It flies straight most of the time; sometimes it turns or
speeds up.

## 1. Rocket model (measured in real flights)

Units: 1 block = 1 m, seconds, gravity 11 blocks/s² down, y is up.

| Quantity | Value |
|---|---|
| Mass | 8.0 |
| Inertia (nose/roll axis, pitch, yaw) | 3.33, 20.8, 20.8 |
| Engine | one gimballed thruster along the nose axis, max acceleration T ≈ 81–85 blocks/s² |
| Throttle | 0..1, quantized to 1/15 steps (dithered) |
| Drag | linear: a_drag = −k·v, k ≈ 0.41–0.76 /s (measured in flight), so top speed ≈ 160 blocks/s |
| Lift | none; only thrust holds it up |
| Steering | the nose must be rotated to aim the thrust: 4 RCS nozzles (±12.25 rad/s² each, pitch or yaw) + engine gimbal (~10 rad/s² at full throttle, lag ~0.08 s) |
| Observed turns | 100–150 °/s peak; a 90° swing takes about 1 s including stopping |
| Control loop | 0.05–0.1 s per tick; server lag sometimes freezes it for 0.5–1 s |
| Own state | exact every tick (position, velocity, orientation, angular velocity) |
| Nose tip | 4 blocks ahead of the centre of mass |

Attitude controller (exists): rotates the nose toward the commanded thrust vector W (PD, angular acceleration
capped ~10 rad/s²). Throttle = |W|/T, reduced to 0.45 when the nose is more than 55° from W (full under 25°).

## 2. How it flies now (works, docks in real flights)

1. Short vertical pop to ~+30, about 2 s coasting while the nose turns toward the airship, then CHASE at full throttle.
2. **CHASE law:** each tick, solve for the time t at which one fixed thrust direction u (full thrust, linear drag k)
   brings the nose tip onto the airship, assuming it flies straight:

        P = airship position (extrapolated to now) − nose tip
        f1(t) = (1 − e^(−k t))/k ,  f2(t) = (t − f1)/k        (k → 0: t and t²/2)  [verified correct]
        q(t) = P + vT·t − v·f1(t) ;  solve |q(t)| = A·f2(t), earliest t (bisection)
        u = q/|q| ;  A = −(u·g) + sqrt(T² − |g|² + (u·g)²) ;  W = A·u + g ,  g = (0, 11, 0)

   If u would point backward while still closing (u·LOS < 0.2), a simpler law is used: drive through at full
   thrust and come back for a second pass. This guard prevents a 180° turn when a head-on approach can't be
   corrected in time.
3. The dock switches on when the predicted nose-to-centre distance within the next tick is small, or on contact.

**Where the airship data comes from today:** a radar station on my boat tracks the airship (4 Hz, 7–16 block
error, ~0.1 s latency, velocity smoothed over 0.75 s). The rocket's own radar sees only a ±30° cone ahead of the
nose (range ≤ 256, < 1 block error) and usually picks the airship up only ~150 blocks out, about 1 s before
contact.

**Simulator results** (my own simulator, fitted to real logs; docked / docked on the first pass):
long range 300–2,000 blocks 10/10 / 9; straight 12/12 / 9; circling 8/8 / 7.
**With perfect airship data every straight case docks on the first pass.** The remaining misses come from
(a) the 7–16 block jump when the rocket's own radar takes over ~1 s before contact, and (b) tight circles.
A rotation-aware planner (14 candidate directions simulated 6 s ahead) was built and tied with the current law,
because the needed correction arrives too late to act on.

## 3. What I need

1. **Cooperative data link design** (section 4): message content and rate, how to time-align it (latency and
   server lag), and how the rocket should use exact airship state plus the airship's planned path.
2. **Pass-timing and approach plan:** given exact airship state, a rule for when the rocket must already be lined
   up (e.g. 2–3 s before contact) with spare sideways reach for the remaining uncertainty, and what to do if not
   (pass through and come back, or ease off speed, only if truly needed; speed is what keeps me safe).
3. **State estimator:** a small Kalman filter (constant velocity and/or coordinated turn) that fuses the exact
   airship broadcast (when available), the boat radar (4 Hz, noisy) and the rocket's radar (10 Hz, cone-limited),
   with timestamps, and outputs an uncertainty for item 2. It must handle the 7–16 block disagreement between the
   radar sources and fall back cleanly when the broadcast is missing.
4. **Python Monte-Carlo test** (hundreds of runs) with the rocket model above. Airship 300–2,000 blocks away,
   0–76 blocks/s, straight / turning (R 150–400) / speeding up; data cases: (A) radar only as now, (B) exact
   broadcast with 0.05–0.25 s latency and occasional 0.5–1 s gaps. Report the first-pass dock rate (nose tip within
   5 blocks of the centre) for the current law vs your proposal.
5. Optional: improve on the CHASE law in section 2 if you find something better, especially for turning airships.

## 4. The cooperative link (planned)

My airship gets its own CC:Tweaked computer that reads its exact state from the game (position, velocity,
orientation, timestamp) and broadcasts it with an ender modem (long range, works across loaded chunks) up to
20 times per second. It can also send its intended path (e.g. "holding heading and speed for the next N s").
The rocket receives it alongside its radars.

## 5. Output rules

- Formulas with a short explanation of why they work.
- The Python test script (runnable, standard library or numpy only).
- Lua 5.1 pseudo-code: no libraries, vectors as `{x=, y=, z=}`, all tunables in one `C = { NAME = value }` table,
  ≤ ~60 upvalues per function, no `print`, no `os.getenv`.
- List every assumption not stated here.
