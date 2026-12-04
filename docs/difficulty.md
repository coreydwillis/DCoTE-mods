# Difficulty

The game has four difficulty levels. `D_GetDifficultyLevel()` returns 1 to 4:

| Value | Level |
|---|---|
| 1 | Easy |
| 2 | Normal |
| 3 | Hard |
| 4 | Mythos |

Difficulty is applied entirely by scripts. That makes it the easiest thing to mod.

## The three places difficulty is set

### 1. General pre-level setup (every level)

`src\scripts\general\generalprelevelsetup.hfs` runs as each level loads. It does three things:

- reads the difficulty
- stores it in the global int `DifficultyLevel`, which other scripts read
- calls `D_SetPlayerHealthLossMultiplier(x)` once for each difficulty

That multiplier scales all damage the player takes. Easy uses a small value and Mythos uses `1`.

**Mod idea: a harder "Mythos+" mode.** Raise the Mythos multiplier above 1, or raise every level's multiplier. This
is a one-line change.

### 2. Per-level difficulty settings

Some levels have a `difficultysettings.hfs` beside their setup scripts:

- `03_streets_two`
- `05_streets_three`
- `06_refinery`
- `08_boat`

`09_reef` has the same kind of file under the name `reefdifficultysettings.hfs`.

The pattern is to read `DifficultyLevel`, then use `if (level == n)` blocks to set level-specific globals. The globals
are named `DIFF_…`. Examples are timers the player must survive, time given to fetch ammo, damage from hazards, and
boss health. Gameplay scripts read the `DIFF_` globals later.

**Mod idea:** shorten the time windows or raise hazard damage for one level.

### 3. Enemy stat presets (shared)

`src\scripts\general\defaultstatussettings\` holds a preset script for each enemy class:

- hybrids, stages 1 to 4
- light, medium and dark Deep Ones
- FBI agents
- sorcerers

Each enemy's startup script runs its preset with
`RunScript("GENERAL/DefaultStatusSettings/<Class>.hfs", …)`, then often adjusts single values. Each preset sets the
character's stats through `SetStatus(Me, "<Key>", value)` and `SetExperience(Me, "<Key>", value)`.

Editing a preset changes every enemy of that class in every level. `dcotemod build` rebuilds every bundle that
contains the preset.

## Character stat keys

Some of these keys may be partly decided by the engine; the meanings below are inferred from the names and from how
the scripts use them.

| Key | Set with | Meaning |
|---|---|---|
| `Health` | SetStatus | Hit points |
| `LeftLegHealth`, `RightLegHealth` | SetStatus | Damage needed to cripple a leg |
| `PercentageHealthWounded` | SetStatus | The share of health below which the character counts as wounded |
| `Accuracy` | SetStatus | Base aim accuracy |
| `AccuracyRate`, `AccuracyDropRate` | SetStatus | How fast aim improves while firing, and how fast it falls off |
| `VisionRange` | SetStatus | How far the character sees. `0` makes it blind |
| `ViewConeDot` | SetStatus | Width of the view cone, as a dot-product threshold (lower is wider) |
| `SoundSensitivity` | SetStatus | How readily the character hears noise |
| `Courage` | SetStatus | How readily it holds ground instead of fleeing or taking cover |
| `DodgeTime` | SetStatus | Delay between dodges |
| `InvestigateTime`, `LosingTrackTime` | SetStatus | How long it searches, and how long before it loses the player |
| `Friendly` | SetStatus | Which side it is on |
| `Hittable` | SetStatus | Whether it can take damage |
| `Intelligence` | SetStatus | AI tier |
| `Active` | SetExperience | Whether the AI is running |
| `Attacking`, `HuntingPlayer` | SetExperience | AI state flags |
| `NumOfBullets` | SetExperience | Ammunition |
| `fInitialHealth`, `fVisionRangeDefault` | SetExperience | Values that behaviour scripts use as reference points |

Weapons come from `AddWeapon(character, "<weapon>", ammo)`.

## Making a difficulty mod

1. Run `dcotemod extract --work work`.
2. Edit the multiplier in `generalprelevelsetup.hfs`, and/or the presets in `defaultstatussettings\`, and/or
   individual `difficultysettings.hfs` files.
3. Run `dcotemod build --work work`. All 17 bundles contain the general scripts, so expect it to rebuild all of
   them.
4. Run `dcotemod install --work work`, then start a new game or load a level.

## Tuning without editing by hand

`dcotemod tune` and the Mod Studio **Difficulty** screen make the most common of these edits for you. They know 66
values in `generalprelevelsetup.hfs` and `aisetup.hfs`, show the game's value next to yours, and offer presets:

| Preset | What it does |
|---|---|
| `default` | The game's own values |
| `story` | Half the damage to the player; enemies have 25% less health and aim worse |
| `mythos-plus` | Twice the damage on Mythos, and twice the difficulty steps |
| `glass-cannon` | Three times the damage to the player, half the enemy health |
| `sharp-senses` | Enemies see and hear further, search longer and call more friends |

`aisetup.hfs` sets a base value for each stat of each enemy class: health, dodge time, accuracy, accuracy gain,
accuracy loss and courage. It then moves them by a step for each difficulty. Easy takes one step away, Normal uses the
base value, Hard adds one step and Mythos adds two. The **Difficulty steps** group holds those step sizes. Courage has
no step.

See [commands.md](commands.md#difficulty-and-enemies) for the commands.
