# Difficulty

> Difficulty is applied entirely by scripts, which makes it one of the easiest things to mod.

The game has four difficulty levels. `D_GetDifficultyLevel()` returns 1 (Easy), 2 (Normal), 3 (Hard) or 4 (Mythos).

## Tune without editing scripts

The Studio's **Logic > Difficulty** screen and `dcotemod tune` change 78 named values, show the game's value beside
yours, and offer presets. Most live in `generalprelevelsetup.hfs` and `aisetup.hfs`. The FBI agents, the Urania's
sailors and the fighters of the 1915 raid have their stats in their own setup scripts (see
[Who reads the tuned values](#who-reads-the-tuned-values)).

| Preset | What it does |
|---|---|
| `default` | The game's own values |
| `story` | Half the damage to the player; enemies have 25% less health and aim worse (allies are left alone) |
| `mythos-plus` | Twice the damage on Mythos, and twice the difficulty steps |
| `glass-cannon` | Three times the damage to the player, half the enemy health |
| `sharp-senses` | Enemies see and hear further, search longer and alert more friends |

These are script edits: build and install them, or export a mod pack. See [Settings, difficulty and
logs](studio/logic.md#difficulty) and [`dcotemod tune`](commands.md#difficulty-and-enemies).

**Difficulty steps.** `aisetup.hfs` sets a base value for each stat of each enemy class (health, dodge time,
accuracy, accuracy gain and loss, courage), then moves it by a step per difficulty: Easy takes one step away, Normal
uses the base, Hard adds one step and Mythos adds two. Courage has no step.

### Who reads the tuned values

Each fighter's startup script runs a stat script with `RunScript`. Counted over every level's scripts:

| Stat script | Runs | Reads |
|---|---|---|
| `general/defaultstatussettings/stage1hybrids.hfs`, `stage2hybrids.hfs`, `stage3hybrids.hfs` | 117, 100, 61 | The tuned globals of their class |
| `lightdeepones.hfs`, `mediumdeepones.hfs`, `darkdeepones.hfs`, `sorcerers.hfs` | 2 each | The tuned globals of their class |
| `general/defaultstatussettings/fbiagents.hfs` | 12 | Its own numbers: the FBI Agents (Allies) group |
| `08_boat/sailors/defaultsailorsetup.hfs` | 12 | Its own numbers: the Urania Sailors (Allies) group |
| `01_house/stage1hybrids.hfs` | 7 | Its own numbers, for the 1915 raid's cultists and police: the 1915 Raid group |
| `10_air_filled_tunnels/enemystatussettings.hfs` | 5 | No stats of its own |
| `stage4hybrids.hfs` | 0 | Never run; it would read the stage 3 globals |

The difficulty steps reach only the classes that read the tuned globals. A few named fighters set fixed stats in
their own startup scripts and are not on the screen: the two Deep One sorcerers of the Order hall, Lucas Mackey,
the marines, Robert Marsh and Sebastian Marsh. Edit those scripts to change them.

## Where difficulty is decided

### 1. General pre-level setup

`src\scripts\general\generalprelevelsetup.hfs` runs as each level loads. It reads the difficulty, stores it in the
global int `DifficultyLevel`, and calls `D_SetPlayerHealthLossMultiplier(x)` for it. The multiplier scales all damage
the player takes; Mythos uses `1`.

### 2. Per-level settings

Some levels have a `difficultysettings.hfs`: `03_streets_two`, `05_streets_three`, `06_refinery` and `08_boat`
(`09_reef` has `reefdifficultysettings.hfs`). Each reads `DifficultyLevel` and sets `DIFF_` globals that gameplay
scripts read later: survival timers, time to fetch ammo, hazard damage and boss health.

### 3. Enemy stat presets

`src\scripts\general\defaultstatussettings\` holds a preset script per enemy class: hybrids (stages 1 to 4), light,
medium and dark Deep Ones, FBI agents and sorcerers. Each enemy's startup script runs its preset with
`RunScript("GENERAL/DefaultStatusSettings/<Class>.hfs", ...)`, then often adjusts single values. Editing a preset
changes every enemy of that class in every level.

## Character stat keys

Meanings are inferred from the names and from how the scripts use them.

| Key | Set with | Meaning |
|---|---|---|
| `Health` | `SetStatus` | Hit points |
| `LeftLegHealth`, `RightLegHealth` | `SetStatus` | Damage needed to cripple a leg |
| `PercentageHealthWounded` | `SetStatus` | The share of health below which the character counts as wounded |
| `Accuracy` | `SetStatus` | Base aim accuracy |
| `AccuracyRate`, `AccuracyDropRate` | `SetStatus` | How fast aim improves while firing, and how fast it falls off |
| `VisionRange` | `SetStatus` | How far the character sees. `0` is blind |
| `ViewConeDot` | `SetStatus` | Width of the view cone (lower is wider) |
| `SoundSensitivity` | `SetStatus` | How readily the character hears noise |
| `Courage` | `SetStatus` | How readily it holds its ground |
| `DodgeTime` | `SetStatus` | Delay between dodges |
| `InvestigateTime`, `LosingTrackTime` | `SetStatus` | How long it searches, and how long before it loses the player |
| `Friendly` | `SetStatus` | Which side it is on |
| `Hittable` | `SetStatus` | Whether it can take damage |
| `Intelligence` | `SetStatus` | AI tier |
| `Active` | `SetExperience` | Whether the AI is running |
| `Attacking`, `HuntingPlayer` | `SetExperience` | AI state flags |
| `NumOfBullets` | `SetExperience` | Ammunition |
| `fInitialHealth`, `fVisionRangeDefault` | `SetExperience` | Reference values for behaviour scripts |

Weapons come from `AddWeapon(character, "<weapon>", ammo)`.

## Edit difficulty by hand

1. Extract the scripts: `dcotemod extract --work work`.
2. Edit the multiplier in `generalprelevelsetup.hfs`, the presets in `defaultstatussettings\`, or a level's
   `difficultysettings.hfs`.
3. Build: `dcotemod build --work work`. The general scripts are in all 17 bundles, so all of them are rebuilt.
4. Install: `dcotemod install --work work`, then start a new game.

## Related

- [Tuning tables](formats/io-tables.md): fall damage, recoil and aiming curves
- [Characters and spawning](characters-and-spawning.md)
- [Settings XMLs](studio/logic.md#settings): weapon damage and other values inside the exe
