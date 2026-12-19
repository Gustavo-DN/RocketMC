# SpaceMC2020v3 KP5: results and changes, for review

Minecraft only: a CC:Tweaked computer flies a Create Aeronautics / Sable rocket that rams a target ship nose-first at full speed (the magnetic dock on the nose grabs it). Test range: an autonomous 3×3 drone that logs its true position (`drone.log`, server epoch ms). The rocket never reads that log. It flies only on Create Radar data: a boat-mounted bearing radar that locks onto the target and sends it over a shared file, plus the rocket's own plane radar (range 256, ±60° cone). `Score.lua` merges the rocket and drone logs and computes the true closest approach.

Program: `SpaceMC2020v3.lua` / `experiments/SpaceMC2020v3_kp5.lua` (Lua 5.1). Simulator: `simrocket.lua` + a dock fixture (gimbal lag 0.08, boat noise 1.5 blocks / 5 m/s, radar jitter 0.4, cone 60).

## 1. KP5: what changed
Only the attitude gains used in fast stages (CHASE etc.):
- `KP_FAST` 3.0 → **5.0**
- `KD_FAST` 2.6 → **3.5**

Attitude control: α-space PD (+ small integral) on the nose-direction error, allocated to the vector-thruster gimbal (slow part) and 4 RCS nozzles (fast part).

Simulator, first-pass hits:

| Gains | Straight /12 | Circling /8 | Long range /10 | With sails /12 |
|---|---|---|---|---|
| KP 3 / KD 2.6 (old) | 10 | 4 | 7 | 6 |
| **KP 5 / KD 3.5** | **11** | **8** | **9** | **10** |
| KP 8 / KD 4.5 | 12 | 4 | 7 | 11 |

## 2. Real result (drone test 5, KP5, drone ~100 blocks out)
- True closest approaches (centre to centre): **2.7 (first pass), 2.0, 5.2 (hull impact at 135 m/s), 12.7, 1.0 (impact at 110 m/s), 2.7**. That's 4 of 6 within 5 blocks, median 2.7.
- The one real miss (12.7) came when the drone made a sudden 90° turn.
- Mean CHASE attitude error: **15.4°** with KP5, against 18.5° / 28° / 42° in the three KP3 drone tests. The nose now follows the command much more tightly.
- Boat data: rms 2.9 blocks, lag 0.10 s.

## 3. Circling drone, tests 6 and 7 (KP5 before the fix below)
Drone circling at ~55–60 m/s. 0 hits in 12 trials, true misses 5–10 blocks.

| Test 7 trial | Rocket's own estimate | True (drone log) |
|---|---|---|
| 1 | 1.2 | 7.0 |
| 2 | 4.5 | 10.4 |
| 3 | 1.2 | 5.2 |
| 4 | 3.5 | 8.9 |

Test 6: rocket 0.8 / 4.4 / 4.4, true 9.2 / 8.5 / 9.2.

**Diagnosis: the rocket's picture of the target is about 0.10 s old.** The rocket logs `rng`, the distance from its nose tip to where it believes the target is. Comparing that with the drone's true position, delayed by L, gives:

| Delay L | rms, test 6 | rms, test 7 |
|---|---|---|
| 0 | 4.05 | 3.55 |
| **0.10 s** | **2.48** | **1.48** |
| 0.20 s | 4.47 | 4.72 |

Score also measures the boat data as 0.10 s late in every test. Boat and own radar agree with each other (the jump when guidance switches from one to the other is ≈ 0 s along the track), so both radars report positions ~2 game ticks old. At 55–60 m/s that is 5–6 blocks behind the drone.

Symptom on every pass: the attitude error stays at 9–23° until ~40 blocks out. In the last ~0.5 s it swings to 45–90°, the throttle drops to its 0.45 floor (ALIGN rule), and speed bleeds from 132 to 112 m/s. The rocket only sees how far off it is when it is too late to fix.

## 4. Fix (new KP5, not flown yet)
`C.TGT_LAG = 0.1`: the target is extrapolated 0.1 s further ahead.
```lua
local age = math.min(T - tgtT + C.TGT_LAG, C.APN_T)
local pp  = tgtP + tgtV * (T - tgtT + C.TGT_LAG) + 0.5 * aT * age^2
```
Simulator with a modelled 0.1 s radar delay, first-pass hits: straight 11 → 11, circling 6 → 7, long range 7 → 8. HOP/NET/DIVE modes unchanged.

## 5. Earlier changes in the same build (Gemini review)
- Crash handler zeroes RCS/gimbal but keeps the engine at 0.05–0.3 (it never cuts in the air).
- TEST mode skips the countdown.
- Dock switch-on by time-to-go also needs the predicted closest approach ≤ dock radius + 3.
- Boat bias learning off.
- BoatRadar: the jump filter keeps velocity; the lock is kept for 5 s.

## 6. Open questions where suggestions are welcome
1. **Last-second swing:** the guidance is a drag-aware intercept solve with a PN fallback. With a circling or turning target, can it be made to commit earlier, so the nose isn't asked to turn 60° in the last 0.5 s?
2. **Circling targets:** the target acceleration is estimated with an α-β(-γ) filter (γ off in this build). Is a turn-rate (constant-turn) model worth it?
3. **Early dock switch-on:** `WOULD DOCK ON` fires 9–20 blocks out at 85–130 m/s closing (0.2 s look-ahead). The magnet is strongest right at switch-on.
4. **Is 0.1 s right everywhere?** Could the delay depend on server TPS? We could also measure it live from the boat → own-radar jumps.

## Files to attach
- `logs/2026-12-18_pack_dronetest5_kp5_4of6hits.txt`: KP5 success
- `logs/2026-12-19_dronetest6_circle_kp5_0of8_lag01.*`: circling, delay found
- `logs/2026-12-19_dronetest7_circle_oldkp5_0of4.*`: circling, delay confirmed
- `experiments/SpaceMC2020v3_kp5.lua`: current program
