# My new Minecraft rocket for interplanetary transport

**14 December 2026 · ExportNImport · New World (3) · Computer 2**

I built this rocket to travel between planets in Minecraft. I want to enter the coordinates of a landing site on another planet and choose a landing mode that matches what I built there. The three choices I want in my new version of Claude’s `Rockets/Rocket.lua` are **SPLASH**, **ARC** and **NET**.

## What each landing should look like

| Mode | Landing site | Intended arrival |
| --- | --- | --- |
| **SPLASH** | Water pool | Land flat on the water at the selected coordinates, with the rocket’s body horizontal. |
| **ARC** | Tank of slime | Arrive from above and enter the slime nose first, with the nose pointing down. |
| **NET** | Net made of ropes | Settle onto the ropes tail first, with the nose pointing up. |

The difference is easiest to picture from the side. In SPLASH the rocket lies across the water. In ARC and NET the rocket is vertical, but opposite ends touch the landing site first.

These are the landing modes I want for the new build. The earlier `Rocket.lua` handoff described WATER and SHUTTLE. I’m carrying forward the idea of choosing a destination and a mode in ComputerCraft. The earlier handoff and the current reports don’t establish that all three new modes are implemented or have flown.

## How the new rocket is built

I built this assembly sideways relative to the computer’s axes. The RCS unit sits at the top of the rocket. In the saved reports the rocket stands upright in the world, even though the ship API reports **90° of roll**.

The key is to ask whose “up” we mean. Minecraft uses positive Y for world-up. On this assembly, the computer’s **right** side points almost exactly along positive Y. The computer’s **up** direction points nearly horizontally. The roll reading describes the orientation of that coordinate frame. It doesn’t mean the rocket was lying on its side.

The earlier single-vector build had its engine peripheral on the computer’s bottom side. Computer 2 sees the vector thruster on its **right** and the Create fluid tank on its **left**. This is a separate assembly from the earlier examples.

## What Computer 2 recorded

Both reports are snapshots taken while the assembly was effectively stationary. The values below belong to **ExportNImport / New World (3) / computer 2**.

| Reading | Recorded value |
| --- | --- |
| Assembled | Yes |
| Mass reported by the ship API | 8.265625 |
| Center of mass in world X, Y, Z | 1296.2762, −57.5851, 2436.0039 |
| Computer block center in world X, Y, Z | 1296.2612, −58.5000, 2436.0055 |
| Heading / pitch / roll | 353.87° / 0.00° / 90.00° |
| Linear and angular motion | Both near zero |
| Gravity in this dimension | (0, −11, 0) blocks/s² |
| Fluid in the left tank | 8,000 mB of `createpropulsion:turpentine` (8 buckets) |

The computer sits about **0.915 blocks below the center of mass**. That explains the two different Y readings. Both positions describe the parked rocket. Neither is a destination on another planet.

### Why two peripherals show up as five ship entries

CraftOS saw two directly attached peripherals, the tank and the liquid vector thruster. The ship-wide inventory listed **one liquid vector thruster and four RCS nozzles**. The four nozzle IDs share the same block coordinates and end in `#1` through `#4`. That matches the single RCS unit at the top of the build.

The tank reported eight buckets at the time of the check. Its maximum capacity remains unknown. The right peripheral returned an empty Lua table, `{}`, when asked for fluid contents. The call succeeded and listed no fluid records. Neither check moved fluid.

## What the libraries add

| Reference | What it helps me understand |
| --- | --- |
| [Create Propulsion ship API](https://github.com/Propulsion-Team/create-propulsion-simulated/blob/main/wiki/ComputerCraft-Ship-API.md) | Which readings describe the whole assembly, which describe the computer, and how the API labels local and world coordinates. |
| [CC: Sable](https://techtastic.github.io/CC-Sable/) | The sublevel module describes an assembly’s physical state. The aero module exposes information about the dimension, which matters when comparing different planets. |
| [Advanced Math](https://techtastic.github.io/Advanced-Math/) | Quaternion and matrix tools help interpret rotation data. The statistics module can summarize repeated observations. |

A quaternion records one rotation using four numbers. The heading, pitch and roll in the report express that orientation as angles. Create Propulsion labels its angular velocity in world coordinates and degrees per second. When comparing reports from different APIs, keep the API name, units and coordinate frame with each reading.

The original study found Create Propulsion 2.1, CC: Sable 1.3.4 and Sable 2.0.6 in the instance’s mods folder. It also found CC: Tweaked filenames for both 1.121.0 and 1.113.1. The filenames alone don’t establish which version loaded. The two snapshots also don’t confirm which Advanced Math modules are available to Computer 2 at runtime.

## What remains untested

Computer 2 has no recorded powered hop or landing in either report. The previous hover results and the reported speed of about 74 m/s came from other builds or programs. I don’t yet have a measured flight speed or a confirmed landing for this rocket.

For future trip records, I want to keep the planet, destination coordinates, landing mode and observed outcome together. A useful record should say where the rocket came to rest, which end touched first and whether it stayed in the pool, slime tank or rope net. A program’s “arrived” message alone can’t answer those questions.

## Source files

The original [Minecraft ship study](Minecraft-Ship-Study.md) covers the earlier builds and diagnostic history. The three landing descriptions and the placement of the RCS unit come from my description of the new build.

Computer 2’s reports are stored in this folder on my Mac.

```text
/Users/henriquejunior/My Games/CurseForge/Instances/ExportNImport/saves/New World (3)/computercraft/computer/2/
```

- `ShipCheck.lua` produced `shipcheck.txt`, the detailed record of the assembly, computer axes and ship-wide entries.
- `StatusCheck.lua` produced `statuscheck.txt`, the shorter record of fluid contents, position, orientation and motion.
