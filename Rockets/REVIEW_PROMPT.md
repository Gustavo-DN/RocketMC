Hi! I'd like a code and data review for a Minecraft modding project. Everything here runs only inside Minecraft (Create Aeronautics / Sable physics mod, ComputerCraft: Tweaked computers, Lua 5.1). Nothing relates to real hardware.

**What it is:** a small block-built "docking shuttle" in my Minecraft server. It flies up to one of my own airships and docks with it: it flies into the ship nose-first, and a magnetic docking block on its nose latches onto the hull, so the shuttle becomes part of the ship (like a lifeboat returning to its mothership). For testing I use a small 3×3 test drone that flies set patterns and logs its exact position, so I can score how close the shuttle gets. In test mode the magnet never switches on.

**What I'm sending:**
- `KP5_REVIEW_BRIEF.md`: summary of the current results and the latest changes (read this first)
- `SpaceMC2020v3_kp5.lua`: the shuttle program
- Test logs: `spacemc.log` / `.txt` (shuttle), `drone.log` (test drone truth), `score.log` (scorer)

**Current state:**
- Raising the attitude gains (KP 3 → 5, KD 2.6 → 3.5) made it much steadier. 4 of 6 docking passes came within 5 blocks of the drone's centre.
- Against a drone flying circles at 55–60 m/s it passes 5–10 blocks off. The logs show the radar positions arrive about 0.1 s late, so I added a 0.1 s look-ahead (`TGT_LAG`). Not tested in game yet.
- On most passes the shuttle makes a big steering correction in the last half second, and its throttle drops.

**What I'd like from you:**
1. Check the logs against the brief: do you agree with the 0.1 s delay finding?
2. Ideas to make the shuttle settle on its docking line earlier, so it doesn't need a big correction in the last half second (especially when the ship is turning).
3. Any bugs or risky spots you see in the Lua (CC:Tweaked limits: max 200 locals per function, and all peripheral calls are batched in one `parallel.waitForAll` per tick).
4. Anything in the logs I may have missed.

Please keep suggestions concrete: which constant or function to change, and why. Thanks!
