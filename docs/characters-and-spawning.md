# Characters and spawning

Every enemy and NPC in a level is created by script. There are three steps, usually spread across different scripts.

## 1. Register a model: `CreateModel(modelName, typeId, variant)`

A level's character setup script (`src\scripts\<level>\setupcharacters.hfs` or similar) runs once at load. It
registers each kind of body the level will use:

- `modelName` is a label of the script's choosing. Later calls refer to it.
- `typeId` picks the character type in the engine: which skeleton, animation set, base AI and art.
- `variant` picks one of that type's looks, such as a different head, clothing or skin.

Type IDs seen in the game's scripts, for the enemy types:

| Type | Character type | Levels that register it |
|---|---|---|
| 5 | Hybrid, stage 1 | Most levels from 02 to 07 |
| 6 | Hybrid, stage 2 | 03, 05, 06, 07 |
| 7 | Hybrid, stage 3 | 05 |
| 29 | Crawling hybrid | 07 |
| 4 | Deep One (light and medium are variants) | 08, 10 |
| 42 | Deep One, dark | 08, 10 |
| 43 | Sorcerer | 07, 10 |
| 44 | Lab mutant | 10 |
| 18 | Police (human) | 01. The Innsmouth police in 04 are type 5 hybrids |
| 30, 31 | FBI agent (lead, regular) | 05, 06 |
| 10, 37 | Cultists | 01 |

Most other IDs, up to 45, are named story characters.

Some setup scripts pass the type in a variable instead of a literal number. Search your extracted
`setupcharacters.hfs` files for the full picture.

## 2. Add a character: `c = AddCharacter(name, modelName, startupScript)`

This creates a character instance with a unique `name`, using a registered model. It attaches a startup script, which
runs on that character (`Me` inside it). The startup script usually does the following:

1. runs a stat preset, e.g. `RunScript("GENERAL/DefaultStatusSettings/Stage1Hybrids.hfs", …)` (see
   [difficulty.md](difficulty.md))
2. adjusts single stats with `SetStatus` and `SetExperience`
3. gives weapons with `AddWeapon`
4. moves the character into place with `TeleportToPosition(MakePoint(x, y, z))` or a stored global point
5. starts its behaviour scripts

Characters can be added at level load, or later during play.

## 3. Activate: `ActivateCharacter(c)`

A character takes no part in the world until it is activated. Levels often add characters early with
`SetExperience(c, "Active", 0F)` and activate them later, when a trigger fires. `DeactivateCharacter` and `Kill`
remove them.

## Spawning during play: how the game does it

Waves of enemies (for example the hybrid police during the jail escape) use a spawner game script that follows
this pattern:

1. Check a "currently spawning" global and a cap on how many have spawned, and leave with `Exit()` if the cap is
   reached.
2. Pick a model from a rotating list kept in a global array.
3. Build a unique name, e.g. `D_AppendToString("Police", D_ToStringInt(count))`.
4. Run `AddCharacter(name, model, startup)`, then activate the character through a helper script.
5. Lower a "free slots" global, and re-arm the spawner with `D_SetScriptTimer(..., seconds, 1)`.

**Easy mods:**

- Raise the cap or the free-slot count to get more enemies.
- Shorten the timer to get faster waves.
- Point `startup` at a tougher preset.

## Spawning new enemies where there were none

The scripts allow `CreateModel` + `AddCharacter` + `ActivateCharacter` in any level. The open question is the
**art**:

- Each level's models, textures and animations are packed into that level's `.xbd` files
  (`Resources\Xbox\<LEVEL>.xbd` and `.pc.xbd`).
- A few things are in `common.xbd`.

| Case | What to expect |
|---|---|
| A type that the level already registers (e.g. more stage-1 hybrids in 03) | Should work. Only scripts change |
| A type that the level doesn't register, but whose art is in that level's `.xbd` or in `common.xbd` | May work |
| A type whose art is only in other levels (e.g. Deep Ones in an early level) | Probably fails or crashes. It would need the art added to the level's `.xbd`, which sucklead's (unlicensed) xbdsplit work shows is possible but which this project has no tool for yet |

The 08_boat level ships a developer script in its `$debug` folder that spawns Deep Ones. It is a good model for a
"spawn on demand" script.

To try it:

1. Copy the pattern into a script of the same level.
2. Run that script from somewhere that already runs, e.g. a timer started from the level setup.
3. Build with `--add-to <bundle>`.

See [roadmap.md](roadmap.md) for the planned experiments.

## Placement

Positions are world coordinates: `MakePoint(x, y, z)`. Ways to find a spot:

- read a point from an existing script near where you want the enemy
- use `GetPositionOfCharacter(Player)` to spawn relative to the player, e.g. a few units behind them
- use one of the level's stored global points (`D_GetGlobalPoint("…")`)
