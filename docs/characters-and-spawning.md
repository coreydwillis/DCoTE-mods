# Characters and spawning

> Every enemy and NPC in a level is created by a script. This page explains how, and how to add more.

The quickest way to add a character is the Levels screen's **Add > Character Spawn Here...**, which writes the
scripts for you. See [Add to a level](studio/levels.md#add-to-a-level). The rest of this page explains what those
scripts do.

## How a character is created

**1. Register a model: `CreateModel(modelName, typeId, variant)`**

A level's character setup script (such as `src\scripts\<level>\setupcharacters.hfs`) registers each kind of body the
level uses. `modelName` is a label later calls refer to, `typeId` picks the character type (skeleton, animations,
base AI and art), and `variant` picks one of its looks.

**2. Add a character: `c = AddCharacter(name, modelName, startupScript)`**

This creates a character with a unique `name` and attaches a startup script, which runs on it (`Me`). The startup
script usually:

1. runs a stat preset, such as `RunScript("GENERAL/DefaultStatusSettings/Stage1Hybrids.hfs", ...)` (see
   [Difficulty](difficulty.md));
2. adjusts single stats with `SetStatus` and `SetExperience`;
3. gives weapons with `AddWeapon`;
4. moves the character into place with `TeleportToPosition(pt)`, after `pt = MakePoint(x, y, z)`;
5. starts its behaviour scripts.

**3. Activate it: `ActivateCharacter(c)`**

A character takes no part in the world until it is activated. Levels often add characters early with
`SetExperience(c, "Active", 0F)` and activate them when a trigger fires. `DeactivateCharacter` and `Kill` remove them.

## Character types

Type ids seen in the game's scripts for enemy types:

| Type | Character | Levels that register it |
|---|---|---|
| 5 | Hybrid, stage 1 | Most levels from 02 to 07 |
| 6 | Hybrid, stage 2 | 03, 05, 06, 07 |
| 7 | Hybrid, stage 3 | 05 |
| 29 | Crawling hybrid | 07 |
| 4 | Deep One (light and medium are variants) | 08, 10 |
| 42 | Deep One, dark | 08, 10 |
| 43 | Sorcerer | 07, 10 |
| 44 | Lab mutant | 10 |
| 18 | Police (human). The Innsmouth police in 04 are type 5 hybrids | 01 |
| 30, 31 | FBI agent (lead, regular) | 05, 06 |
| 10, 37 | Cultists | 01 |

Most other ids, up to 45, are named story characters. `dcotemod model list <archive>` shows each character's class
and variant.

## Waves of enemies

Waves, such as the hybrid police during the jail escape, come from a spawner script that:

1. leaves with `Exit()` if a "currently spawning" global is set or a cap is reached;
2. picks a model from a rotating list in a global array;
3. builds a unique name, such as `D_AppendToString("Police", D_ToStringInt(count))`;
4. adds and activates the character;
5. lowers a "free slots" global and re-arms itself with `D_SetScriptTimer(..., seconds, 1)`.

To get more or faster enemies, raise the cap or free slots, shorten the timer, or point the startup script at a
tougher preset.

## New enemies where there were none

The scripts allow `CreateModel`, `AddCharacter` and `ActivateCharacter` in any level. The limit is the **art**: each
level's models, textures and animations are packed into its own `.xbd` files, with a few shared ones in `common.xbd`.

| Case | What to expect |
|---|---|
| A type the level already registers | Should work. Only scripts change |
| A type whose art is in the level's `.xbd` or in `common.xbd` | May work |
| A type whose art is only in other levels | Probably fails. The art would need adding to the level's archive, which no tool does yet |

The `08_boat` level ships a developer script in its `$debug` folder that spawns Deep Ones: a good model for spawning
on demand.

## Levels in parts

Some levels are split into parts, each with its own archive: `02_STREETS_ONE_PT1`, `_PT2` and `_PT3`. The game
loads one part at a time (`D_LoadSubLevel`), and each part runs the level's main script again from the top. The
script tells them apart with `D_GetCurrentLevel()`. Each part's archive holds only the bodies used there: Ramona
Waites is in `02_STREETS_ONE_PT2` only, while Rebecca Lawrence is in all three.

## Characters from other levels

`dcotemod model list --all` lists the bodies in every archive with their class and variant. A body that only
another level's archive holds can be copied into a level first:

```
dcotemod character copy 01_HOUSE 50:1 02_STREETS_ONE_PT1 --donor 34:1
```

The copy goes into that level's `mods` copies, with the animations of a body the level already has (the donor:
`dcotemod character donors 01_HOUSE 50:1` lists good ones). After that, `dcotemod model list` and the Levels screen
list it among the level's own characters, and it is spawned like them. The Levels screen can do both: in Add >
Character Spawn Here..., tick Other Levels and pick a dimmed character. Whether the game draws and animates a copy
has not been tested in game yet. [Characters from other levels](cross-level-characters.md) has how it works.

## Hunting the Player

The game's own chasers turn on the player with a few statuses and an attack order, run from a script on the
character:

```
SetStatus(Player, "CanBeAITarget", 1F);
SetStatus(Me, "Friendly", 0F);
SetStatus(Me, "TurnOnPlayer", 1F);
SetEventResponse("LostTrackOfPlayer", self);
Attack(Player, 0.9F);
```

`VisionRange` and `LosingTrackTime` make it see further and give up later, and the `LostTrackOfPlayer` answer sends
it back after the player. `SetStatus(Me, "Hittable", 0F)` makes the player's attacks miss it. The Studio's **Hunts
the Player** and **Can't Be Hurt** checkboxes put these in two small scripts in the level's `dcotelib` folder, run on
a spawn when it starts, or on one of the game's characters once it is alive (`IsCharacterAliveAndActive`,
`GetCharacterByName`, `RunScriptEx`).

A character that fights looks for combat positions, such as cover. They are in the level's `Development\<LEVEL>.AI3` file.
`01_HOUSE`, `02_STREETS_ONE` and its parts, `06_REFINERY_EXPLOSION`, `06_REFINERY_PT5`, and `09_REEF` have no such file. The
game can crash there when a character starts to fight in Mod Studio 0.7.2, DCoTE Launcher 0.5.5, and earlier. See
[Known issues](known-issues.md#levels).

## Placement

Positions are world coordinates, `MakePoint(x, y, z)`. To find a spot, use the Levels screen (the view's point is
where **Add** places things), read a point from a nearby script, use `GetPositionOfCharacter(Player)`, or use one of
the level's stored global points (`D_GetGlobalPoint("...")`).

## Facing

A character placed with `TeleportToPosition` faces the game's default way until a script turns it. To turn it,
follow the placement with `PointAtLocation(c, point, 0.5F, 2)`, which turns it toward a point, or
`PointAtCharacter(c, other, 0F, 0)`, which turns it toward a character. Each takes four values: the character to
turn (`Me` in its own script), what to face, a time in seconds, and a mode (2 turns it at once, as the game's start
scripts do). The game crashes with "Function arguments incorrect" when one is given any other number, and Build stops
on such a line. The Levels screen draws an arrow for each, and spawns from **Add** have a **Faces**
setting that writes the `PointAtLocation` line for you. See [Levels](studio/levels.md#facing-arrows). Check the
facing in the game: these lines are not fully tested yet.

## Related

- [Levels](studio/levels.md#add-to-a-level)
- [Models and characters](studio/models-and-characters.md)
- [Making scripts safe to change](safety.md)
- [Difficulty](difficulty.md)
