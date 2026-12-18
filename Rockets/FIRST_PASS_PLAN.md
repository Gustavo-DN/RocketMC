# Plan: first-pass docking ("one shot, one dock")

Goal: the rocket docks on the **first pass**, with Create Radar only (no beacon), still fast.
Target numbers before anything ships: **≥ 95% first pass in the simulator** over the full scenario set
(hundreds of randomized runs, not 10–12), then **≥ 9 of 10 real flights**.

---

## 1. What actually decides the first pass

The rocket can only change its path by turning its nose (no wings, no side thrusters). So it has a
limited **reach**: how far sideways it can still move before contact.

| Time left before contact | Sideways reach (measured rocket: 83 m/s² thrust, ~100–150°/s turns) |
|---|---|
| 1.0 s | ~10 blocks |
| 1.5 s | ~25 blocks |
| 2.0 s | ~50 blocks |
| 3.0 s | ~120 blocks |

**Rule:** a pass hits if, at the moment the rocket learns where you *really* are, the remaining error is
smaller than its reach. Every miss in the logs breaks this rule:

- The rocket's own radar (accurate, < 1 block) usually locks on only **150–250 blocks** out
  (best case 254, worst 28). At 236 m/s closing (head-on, you at 76 m/s) that is **~1 s** = ~10 blocks of reach.
- Until then it flies on boat data, measured **7–16 blocks off** at the handover.
- 10–16 blocks of error with 10 blocks of reach = miss.

Three ways out, and the plan uses all three:
1. **Smaller error:** better boat data (measure it, fix timing, fuse sources properly).
2. **More time:** lock the rocket's own radar earlier, and cap the closing speed *only in the last few
   hundred blocks* when the error is bigger than the reach.
3. **Errors that don't matter:** an error **along** the line of approach only changes *when* it hits, not
   *whether* it hits. Only sideways error causes misses (see 4.3).

**Cost of the speed cap:** limiting closing speed from 236 to ~170 m/s over the last ~500 blocks costs
**about 1 second** in total, and turns a ~10-block reach into a ~30-block reach. A missed first pass costs
**8–15 seconds** (turn around and come back). So the cap pays for itself many times over.

---

## 2. Phase A: measure what we are guessing today (small test programs, no risk)

The simulator uses guesses for the things that matter most. These tests replace guesses with numbers.

| Test | What it measures | How |
|---|---|---|
| **A1 RadarCompare** | Boat radar error vs the plane radar: timing delay, bias, noise, at different speeds and distances | Rocket parked on the pad (same computer ID as the boat), its plane radar and BoatRadar both tracking your ship while you fly past at 20, 50, 75 m/s. Thousands of matched samples. Output: `along` delay (s), `across` error (blocks), noise σ. |
| **A2 RadarCone** | The plane radar's real field of view and range | Same setup; logs the angle between the radar's facing and your ship each time it sees / loses you. Fly a wide circle around the pad. |
| **A3 TurnTest** | How fast the rocket really turns at speed (10°, 30°, 90° steps), with sails | Short flight: full-throttle straight run, then commanded heading steps, logging the response. |
| **A4 MagnetWindow** | How long the Magnetic Dock keeps grabbing after it switches on (it fades) | Static test with a slow ship: switch on at different times before contact (0, 0.1, 0.25, 0.5, 1 s). Decides how early the trigger may fire at high closing speed. |
| A5 (from every flight) | Boat error at handover | The new `FILTER RESET along/across` line, already shipped. |

What I need from you: fly A1/A2 once (about 5 minutes), A3 once, A4 once. Send the files.

---

## 3. Phase B: one estimator instead of switching sources (rewrite of the target tracking)

Today the rocket **switches** between boat data and its own radar, which causes the late "jump" and a
late hard turn. Replace this with one **Kalman filter** for your ship's state:

- **State:** position, velocity (and a turn-rate option for circling: IMM of constant-velocity and
  coordinated-turn models).
- **Measurements, each with its real timestamp:**
  - boat radar (4 Hz): noise and **delay from test A1**, corrected before use;
  - own radar (10 Hz, < 1 block): only when you are inside the cone.
- **Bias learning:** when both sources see you, the filter learns the boat's offset continuously, not just
  once per switch (today's `BOAT OFFSET`).
- **Output:** best estimate **plus an uncertainty** (σ in blocks). The guidance uses this σ (sections 4.2
  and 4.4). No more jumps: the own radar *tightens* the estimate smoothly.
- **Lag spikes:** predictions use real time (`os.epoch`), so a server freeze doesn't corrupt the filter.

BoatRadar side: apply the measured delay correction (or scan-time stamping, already built and switched off)
once A1 says which one is right.

---

## 4. Phase C: guidance, rebuilt in four stages ("DOCK v4")

Launch (pop, coast, burn) stays as it is: it works.

### 4.1 MIDCOURSE (far away, boat data)
- **Drag-aware intercept** (today's law, keep it): one fixed thrust direction to the predicted meeting point.
- **Match your height early.** Height errors near the end are the most expensive (gravity, the nose has to
  pitch). The climb or descent finishes during midcourse.
- **Full speed** while the time to go is long.

### 4.2 HANDOVER (≈ 600 → 250 blocks): get your ship into the rocket's radar cone, early
- Keep the angle between the nose and the line of sight to you **inside the measured cone** (A2), so the
  own radar locks at max range (~250) every time instead of 28–150.
- **Closing-speed governor (only if needed):** from the filter's σ and the reach table, compute the
  highest closing speed that still leaves reach ≥ 3σ when the radar locks:
  `t_needed ≈ t_turn + sqrt(2·3σ / a_side)`, `v_close_max = 250 / t_needed`.
  If the closing speed is higher, **ease the throttle** (no flip needed: drag 0.5/s slows the rocket by
  ~50–80 m/s² on its own). With good boat data (small σ) the cap is above your top closing speed and
  nothing changes. With bad data it slows only as much as needed.

### 4.3 Geometry choice: approach along your flight line when the boat error is mostly timing
If A1 shows the boat error is mostly **along your direction of travel** (a delay), an approach from **head-on
or from behind** turns that error into a harmless "earlier or later" instead of a sideways miss. In
midcourse, the intercept point is chosen with a small preference for these approach angles, only when it
costs little time. (Crossing approaches stay allowed; they just get a slightly lower speed cap from 4.2.)

### 4.4 TERMINAL (last ~2 s, own radar locked)
- Same intercept law, now on radar-quality data. **Commit check:** predicted miss vs reach.
  - Miss < reach: full throttle, small corrections, nose on the collision line.
  - Miss > reach (rare after 4.2): decide **early** to pass close and re-attack, instead of a late
    swing that wastes speed (the old "180").
- **Dock trigger** set from the measured magnet window (A4) and the real tick timing: at 200 m/s one
  tick is 10 blocks, so it must switch on at the right *time before contact*, not at a fixed distance.

---

## 5. Phase D: steering check

- From A3, confirm small corrections (5–20°) settle in ~0.3 s at speed with sails, and set the
  turn model used by the reach table and the planner from measured numbers.
- If the real rocket turns slower than assumed, the reach table and the speed cap update automatically
  (they read the same constants).

---

## 6. Phase E: simulator upgrade and proof

1. **Calibrate** with A1–A4: boat error model (delay + bias + noise), radar cone, turn response, magnet window.
2. **Replay real flights:** log the target estimate in every flight row; the simulator can then replay
   *your real flight paths and real boat errors*.
3. **Randomized Monte Carlo:** 100+ runs per scenario with random seeds (today: one fixed run per case, ±1–2 noise).
   Scenarios: long range straight, head-on fast (76 m/s), crossing, from behind, climbing/descending,
   wide circle, tight circle, sails, lag spikes.
4. **Acceptance gate:** ≥ 95% first pass overall, no scenario below 85%, HOP/NET/DIVE/SPLASH unchanged.
   Nothing ships before it passes.

---

## 7. Phase F: real flight protocol

- **Pilot procedure (allowed, just flying style):** when you launch the rocket, fly straight at constant
  speed and height for the last ~15 s. Turning or speeding up in the last seconds is the one thing no
  guidance can fully cover.
- **Scoring:** every launch gets a row: first pass joined / missed / unknown (ChatGPT's `join_counts.py`
  does the math). 10 flights per version.
- Logs: `spacemc.log` from every flight (the `.txt` is optional).

---

## 8. Order of work

| Step | What | Who | Depends on |
|---|---|---|---|
| 1 | Write A1/A2 (RadarCompare + cone), A3 (TurnTest), A4 (MagnetWindow) test programs | me | — |
| 2 | Fly the tests, send files | you | 1 |
| 3 | Calibrate the simulator, randomized Monte Carlo harness, baseline of today's v3 | me | 2 |
| 4 | Kalman estimator (Phase B) + BoatRadar delay fix | me | 2, 3 |
| 5 | DOCK v4 guidance: handover, speed governor, geometry preference, commit check, trigger | me | 3, 4 |
| 6 | Gate: ≥ 95% simulated first pass | me | 5 |
| 7 | 10 real flights with the pilot procedure, scored | you | 6 |
| 8 | Fix whatever the real flights show, repeat 6–7 | both | 7 |

Steps 1 and 3 can start now. The biggest single gains are expected from **4.2 (earlier radar lock +
speed cap)** and **Phase B (no jumps)**, because the simulator already showed that with accurate data
every straight case docks on the first pass.

---

## 9. What this plan does not promise

- A sudden turn by your ship in the last ~1 s cannot be followed by any rocket that turns by thrust.
- Server lag spikes near contact can still cost a pass.
- 100% is not a realistic claim; ≥ 95% first pass with steady flying is the target, and the measurements
  in Phase A will show whether it is reachable with the boat radar as it is.
