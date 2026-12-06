# Tuning tables (IO tables, `.iot`)

> The layout of the tuning tables, the curves the game reads numbers such as fall damage and recoil through.

The game looks many numbers up in small tables: a number goes in (how fast the player hit the ground, how long the
gun has been firing, how tired the player is) and another comes out (damage, kick, steadiness). The engine calls them
IO tables (`CoCIoTableManager`, `HfeIoTableResource`). `dcotemod table` and the Difficulty screen's **Tuning Tables**
tab edit the ones every level shares.

## One table

| Field | Type | Meaning |
|---|---|---|
| count | u32 | Number of outputs, n (8 to 1024 in the game) |
| low | float | Input at the first output |
| high | float | Input at the last output |
| outputs | float × n | Output i is the value at input `low + (high - low) × i / (n - 1)` |

So a table is `12 + 4 × n` bytes. How the game reads between two outputs (nearest or straight line) is not known yet;
the tools assume a straight line when they show a value.

## Where they are

- **`common.xbd`**, in its `RESC` chunk: a u32 count (148) and the tables back to back, nothing between them. These are
  the shared ones: the player, weapons, turrets, camera shakes, gamma, the health screen, stamina. `dcotemod table`
  finds the run by looking in `RESC` for a count followed by that many well formed tables, and takes the longest.
- **Each level's `.xbd`**, in `RESL`: the level's own tables the same way (from 8 to 183 of them), such as the shakes
  of a door being charged in `03_STREETS_TWO_PT1` and the insanity effects' fades. Objects in `DOBS` name them by their
  source path (`iofiles\03_streets_two\hybridchargedoormag.iot`, kind 75 is a camera shake with pitch, yaw, strength
  and distance tables). How a name becomes a table (the engine's "IOT alias in lookup DOB") is not decoded yet, so
  these are not editable yet.
- **`<game>\IoTables\`**: 54 loose `.iot` files. 21 of them are byte for byte the same as a table in `common.xbd`, which
  is how those got their names; the others (stamina, bleeding, health recovery) differ from every table in the game's
  archives, so they look like older copies. The exe names `IoTables\` and `Camera\Watch.iot`, so some may be read
  loose; `dcotemod table set` writes a loose copy of each named table it changes as well, to be safe.

## Named tables in `common.xbd`

| Number | Name | Input | What it likely is |
|---|---|---|---|
| 44 | `Player/PlayerImpactDamage` | 700 to 1000 | Damage from a fall or impact, by speed (0 below 700, about 0.9 at 1000) |
| 59 | `Weapons/Recoil` | 0 to 1 | How far the view kicks while firing |
| 58 | `Weapons/AimingSensitivity` | 0 to 255 | Aiming speed by stick or mouse amount |
| 38 to 41 | `Player/ArmWaver...` | | How much the arms sway when aiming and firing (pitch and yaw) |
| 10 | `Environment/ShiverPitch`, `Player/WaverPitch`, `Player/WaverYaw` | 0 to 1 | View sway (one table, three names) |
| 9 | `Environment/ShiverMagnitude` | 0 to 30 | How strong shivering is |
| 4 | `Camera/CannonShake` | 0 to 1 | The cannon's camera shake over time |
| 5, 6, 8 | `Turrets/depression`, `elevation`, `rotation` | 0 to 10 | How mounted guns turn |
| 11 to 14 | `GammaChange`, `GammaRamp...` | | Brightness curves |
| 26, 45 to 47 | `Interface/InterfaceLeftStick`, `Player/Stick...` | 0 to 32768 | Gamepad stick response |

The other 127 are listed by number (`dcotemod table list --all`); their size and ranges are the clue to what they do.

## Changing one

A change is kept as what you asked for, never the game's numbers: a scale and an amount added to every output, or your
own curve as input:output points (straight lines between them, flat beyond the ends), then the scale and add. It is
written into the mods folder's copy of `common.xbd` in place, so the archive keeps its size. Mod packs carry the
change the same way (`tables` in [mod-packs.md](../mod-packs.md)). Nothing here has been checked in the game yet.

## Related

- [Tuning Tables tab](../studio/logic.md#tuning-tables)
- [Difficulty](../difficulty.md)
- [Command reference: tuning tables](../commands.md#tuning-tables)
