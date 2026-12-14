# SpaceMC handoff (2026-12-14)

Read this first in a new chat, then `CLAUDE.md` (the SpaceMC bullets near the end; every real flight is logged there) and `AGENTS.md` at the repo root.

## Project
- Minecraft only: Create Aeronautics / Sable craft flown by CC:Tweaked computers (Lua 5.1). Everything lives in `Rockets/`.
- Branch `claude/zen-thompson-co3k5t`. Commit and push after each change. No PR unless asked.
- The user copies the `.lua` into the game by hand (send files as attachments) and sends back `flight.log` / `flight.txt`. Keep the log format.
- Never store a password in plaintext (Transport.lua keeps only a salted SHA-256 hash).
- The user is short on usage: short replies, few questions.

## SpaceMC rocket (`SpaceMC.lua`)
- **Build:** 1 liquid vector thruster as the engine, 4-nozzle RCS on top for steering, turpentine in a Create tank plus 1 bucket inside the engine.
  - Mass 8.27, gravity 11, thrust ~80–96 m/s² at full throttle.
  - The computer is mounted sideways. The nose axis comes from inertia at launch, and steering works in a rocket frame (`rf`).
  - The RCS and gimbal are reached through the Create Propulsion globals `ship` / `thrusters` (`thrusters.list`, `setAll`, `release`, `ship.getGravity`).
  - The flight state comes from Sable `sublevel`. All calls are batched in one `parallel.waitForAll` per tick (`tick()`).
- **Usage:** `SpaceMC <x> <y> <z> SPLASH|DIVE|NET [COLD]`, `SpaceMC HOP`, `SpaceMC DOCK [id]`. `ARC` is an alias for DIVE.
- **Status: everything below works in real flights.**
  - **HOP:** lands 0.3–0.7 blocks off.
  - **NET:** full-throttle cruise, flip over the top, retro burn, TRANSFER, SINK upright. Lands about 0.6 off.
  - **SPLASH:** RUNIN at full throttle along the line of sight, engine off at the water (SKIM_T 0). The user called it "perfect".
  - **DIVE:** continuous back flip from the brake to nose-down, then a guided powered dive. Hits about 1 block off, nose down. Impact detection: speed drop > 15 m/s in one tick.
  - **COLD launch:** POP, then COAST with the engine off while aiming, then BURN at full throttle. Full throttle all the way to the target.
- **User's preferences:**
  - Full throttle always.
  - No live gravity re-reading.
  - The engine must not shut off after launch, except during the COLD coast.
- **Fuel:** full throttle burns ~31 mB/s. A 2,000-block DIVE used ~535 mB from the tank, plus 1000 mB inside the engine.
- **Gimbal and RCS:**
  - The gimbal is identified in flight during BOOST (skipped for COLD and DOCK).
  - Gimbal watchdog: `GIMBAL OFF` when it saturates.
  - The RCS gets the PD demand minus G_SHARE of the gimbal effect.

## Current work: DOCK (mid-air pickup by friend Xan's ship)
- **Hardware:**
  - `create_radar:plane_radar` on the computer's back. Range 256, no Network Controller needed, positions fresh at ~10 Hz.
  - Ships show as category "SABLE" with a stable UUID `id`. The radar `velocity` field is in blocks/tick and noisy, so velocity is computed from positions instead.
  - The magnetic latch turns on with redstone on the radar's side of the computer.
  - The latch grabs when the rocket is 1–3 blocks under the centre of Xan's ship. It then snaps the rocket to his speed instantly, whatever the closing speed.
  - Xan flies a levitite ship with no rotor, so an approach from above is fine.
- **User's design (latest):**
  - The rocket is launched from the user's transport boat, which may be moving or anchored.
  - The boat has a bigger radar running `BoatRadar.lua`. It locks onto Xan's ship and sends its UUID, position and velocity to the rocket through "modemless comms".
  - Modemless comms: computers with the SAME ID share a folder on the server, so the boat writes `net.dock.json`.
  - The rocket waits with the engine off, then COLD-launches when the boat link is fresh.
  - It follows the boat data until its own radar sees the same UUID, then switches to its own radar.
  - It rams at FULL speed (preferably max) at the point DOCK_DY under Xan's centre. The latch stops it. The user explicitly rejected any closing-speed cap.
- **State of the code (committed as WIP, NOT simulated yet):**
  - `BoatRadar.lua [idPrefix]`: finds the radar and locks the nearest other ship (> OWN_R 12 from the radar) or the given id prefix. It filters velocity from positions and writes `{seq, t=epoch ms, id, p, v (m/s)}` to `net.dock.tmp`, then moves it to `net.dock.json` every 0.05 s. Passes the syntax check.
  - `SpaceMC.lua` DOCK changes (syntax and C. checks OK):
    - **Pad wait:** reads the link (`readLink()`, fresh if younger than LINK_AGE 2 s) or falls back to its own radar. It finds its own ship on its radar.
    - **Launch:** DOCK forces COLD. The DOCK COAST aims at the guidance vector.
    - **CHASE guidance source:** own radar when it has the target, otherwise the boat link, otherwise "none". Each switch is logged with a `GUIDANCE:` note.
    - **CHASE ram guidance:** line of sight to the aim point. Perpendicular relative velocity is nulled with gain max(K_RUN, DOCK_N 4·vc/range), and gravity is compensated. The rest of the thrust goes along the LOS until closing speed reaches DOCK_VMAX 400. A height floor DOCK_FLOOR 10 stops descent near the ground.
    - **Latch:** on within LATCH_ON_R 7 + LATCH_T 0.4·closing speed.
    - **DOCKED:** mass up > 15%, then engine/RCS off and the latch stays on.
    - **Lost target:** hover, then land after 30 s.
  - `sim_fixture_dock.lua`: dock simulator fixture (fake radar, latch attaches when < 1.5 horizontal and 2–6 below). Partly extended. It does NOT yet write a simulated boat `net.dock.json` or start the rocket on a moving boat.
- **Next steps:**
  1. Extend the fixture: a boat writing `net.dock.json`, the rocket starting with the boat's velocity, and the target outside the rocket radar's range at first.
  2. Run `lua5.1 simrocket.lua SpaceMC.lua` with the dock fixture (see the env vars at the top of `simrocket.lua` and the fixture: DX0 DY0 DZ0 DVX DVY DVZ WOB DID APPEAR, plus SIDEWAYS=1 MASS=8.27 TACC=80–95 LAG KAERO).
  3. Check that a full-speed ram passes through the latch zone. Watch for a tick skipping past it at 100+ m/s; the user accepts re-attacks if it misses.
  4. Regression-check NET / DIVE / SPLASH / HOP in the simulator.
  5. Update CLAUDE.md, commit, and send `SpaceMC.lua` + `BoatRadar.lua`.
- **Tell the user:**
  - Both computers need the same ID, and same-ID computers share ALL files (startup, logs). The boat must not run SpaceMC.
  - Check that both radars report the same UUID for Xan's ship.
  - DOCK_DY (2) must match the real latch geometry.

## Checks after every edit (from `Rockets/`)
```bash
luac5.1 -p SpaceMC.lua
for k in $(grep -o "C\.[A-Z_0-9]*" SpaceMC.lua|sort -u|sed 's/C\.//'); do grep -q "^  $k = " SpaceMC.lua || echo MISSING $k; done
```
Hard rules: max 200 locals per function, all tunables in `C`, batched I/O per tick, and never cut the engine at altitude (ground-level safety cuts only).
