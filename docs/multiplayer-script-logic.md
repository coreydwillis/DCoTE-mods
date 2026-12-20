# Script logic and multiplayer

> How a level's scripts start, what they change, and which of those changes reach every player in a DCoTE Launcher
> multiplayer session. For modders who change a level's logic, and for the launcher's multiplayer work.

## Each game runs the level's scripts

In a session every player runs the game, and every game runs the level's scripts on its own. The launcher keeps the
games in step with a table of shared facts. Anything the table doesn't hold happens only in the game that did it.

So the question for any event in a level is two questions:

1. **Which games run the script?** Every game, or only the game of the player who set it off.
2. **Is what it does shared?** If the script runs in one game only, the others see its effect only when the effect is
   a shared fact.

`dcotemod level logic <LEVEL>` answers both for every script of a level. See [Use the report](#use-the-report).

## What starts a script

| Start | Where it comes from | Which games run it |
|---|---|---|
| The level's start | The level's setup scripts, which nothing names | Every game |
| An object of the level | A script hook on the object in the level file (`DOBS`). A player uses it, walks into or out of it, sees it, opens a door, picks something up. See [Object hooks](#object-hooks) | Only the game of the player who set it off |
| Another script | `RunScript`, `RunScriptEx`, `RunGameScript`, `RunGameScriptEx`, `D_RunGameScript` | Wherever that script runs |
| A timer | `D_SetScriptTimer(name, script, seconds, repeat)` | Wherever the script that set it runs |
| A character | `AddCharacter(name, model, script)`, the character's own start script | Wherever `AddCharacter` runs |
| An event | `SetEventResponse(event, script, delay)` and `SetEventResponseEx(character, event, script, delay)` | The game that raised the event. See [Events](#events) |

### Object hooks

An object's hook has a number that says when it runs the script. The number means different things for different
kinds of object:

| Object kind | When the script runs |
|---|---|
| A trigger, use point or action node | 1 used, 2 comes into view, 3 walked into, 5 goes out of view, 6 walked out of, 9 the player is in its room, 10 the player left its room |
| `DOOR` | 5 tried, 7 opened, 9 closed |
| `FAKEDOOR` | 5 tried |
| `KFANIMDOOR` | 7 opened |
| `MAXPICKUP` | 1 picked up |
| `ANIMATEDREACHTARGET` | 2 reached |
| `ANIMATEDREACHTARGETMULTI` | 4 reached |
| `PLAYERARMSANDCAMERA` | 3 starts, 13 ends |
| `SAFEVIEW` (a safe's dial) | 3 solved, 7 disabled, 8 given a wrong combination, 12 used |

The report shows any other number as "event N". Every one of them is set off by a player, so the script runs only in
that player's game. Door hooks need care: once door opens are shared, a door's opened hook may run in the other games
too.

### Events

`D_GenerateEvent(event, ...)`, `D_GenerateAiEvent`, `D_GenerateAiEventInRange` and `SendEvent(character, event)` raise
an event. `SetEventResponse` and `SetEventResponseEx` name the script that answers it. The names match whatever their
case. The answer runs in the game that raised the event:

- A script only one player's game runs raises it: the answer runs only there.
- Scripts every game runs raise it: the answer runs in every game.
- No script raises it: the game itself does, such as when a character sees the player. Each game raises it on its own,
  when it happens there. The report shows these as raised by the game.

A chain carries the answer down. A button a player presses runs a script in that player's game. Every script it
starts, and every timer it sets, runs only there too.

## What the launcher shares

> Newer launchers share more than this table: since 0.6.12, 43 of the 74 world-state commands (barriers, triggers,
> use points, ladders, door bolts, lights and more) and whole-number globals other than a player's own (speech,
> sound, camera and the like); since 0.7.1, a first set of one player's triggered scripts played in every game. The launcher's
> [co-op level scripts page](https://github.com/coreydwillis/DCotE-Launcher/blob/main/docs/co-op-level-scripts.md)
> has the current list.

The DCoTE Launcher's shared world (protocol 7, from launcher 0.6.5) holds these facts:

| Fact | Shared | Script functions it covers |
|---|---|---|
| A character's death | Yes, by the name `AddCharacter` gave | `Kill` |
| A door opening, closing or locking | Yes, by the door's object name | `D_SetDoorOpen`, `D_ForceDoorOpen`, `D_SetDoorOpenPlayer`, `D_SetDoorLocked`, `D_BreakDoorOpen` |
| A pickup someone takes | Partly. It is gone for everyone, but only the player who took it gets the item | `D_DobPickUpShow`, `D_DobPickUpEnable`, `D_EnableBonusPickup` show pickups in each game. A taken one stays hidden |
| Script globals | Not yet. The table has room for them | `D_SetGlobalInt`, `D_SetGlobalFloat` and the rest |

Everything else a script does stays in the game that runs it. The report sorts every command of the game by kind,
from a survey of every level's scripts. The table below names the main ones:

| Kind | Functions |
|---|---|
| Doors, other than open, close and lock | `D_SetDoorAutoClose`, `D_SetDoorBoltLock`, `D_SetDoorBreakStage` and the other door settings |
| Inventory | `D_AddToInventory`, `D_RemoveAllOfItem`, `D_AddPlayerWeaponItem`, `D_RemovePlayerWeaponEx` |
| Characters | `AddCharacter`, `CreateModel`, `ActivateCharacter`, `DeactivateCharacter`, `DeleteCharacter`, `TeleportToPosition`, `AddWeapon`. Each game makes its own copy. Only a death by `Kill` is shared |
| The player | `D_PlayerKill`, `D_PlayerTeleport`, `D_PlayerLockMove`, `D_PlayerUnlock`, `D_PlayerHealthSet`, `D_SetInputMode` |
| Cutscenes | `D_PlayDobCutScene`, `D_SetNextCutScene`, `D_SkipDobCutScene`, `D_StopDobCutScene` |
| Triggers | `D_EnablePlanarTrigger`, `D_EnableCylinderTrigger`, `D_EnableVisibilityTrigger`, `D_EnableShootTrigger`, `D_EnableTriggers` |
| Events | `D_GenerateEvent`, `SendEvent`, `D_AddEvent`, `D_RemoveEvent`, `D_GenerateAiEvent` |
| Level changes | `D_LoadLevel`, `D_LoadSubLevel`, `D_SetLevelName` |
| Saves and the journal | `D_AutoSave`, `D_SaveMenu`, `D_JournalAddEntry` |
| Scenery and physics | `D_SceneryMorphEnable`, `D_AnimatedPhysicsPlay`, `D_AnimatedPhysicsEnableScript`, `D_EnablePhysics`, `D_LockRigidBody` |
| World state | `D_EnableActionNode`, `D_SetLadderEnable`, `D_CullGeometry`, `D_TaggedGeomCull`, `D_DOBCoronaEnable`, particles and the rest. Each sets the state of a named thing, so the last value is what counts |
| One-time world actions | Explosions, saves, events and the like. Each happens once |
| Sounds | `D_PlaySoundPositional`, `D_PlaySoundAmbient`, `D_StopSound` and the rest |

The player's own business, such as the camera, the input mode, the player's moves and locks, screen effects and what
the player says, is marked as that player's own. The other players don't need to see it, so it is never a gap.

A script that runs in every game and does one of these does the same in every game, so nothing needs sharing. The
gaps are the ones in a script that only one game runs.

## The gaps

A gap is something a script does in one player's game that the other players never see:

- **A global set in one game.** A counter of buttons pressed, a flag that a crystal was placed. Each game keeps its own
  value, so a later check in the other games still sees the old one.
- **An effect that isn't shared, in a one-player script.** A cutscene, a trigger turned on or off, an item given, a
  level change.

The report lists the gaps last. They are where multiplayer needs a new shared fact, or a shared one-time event like
the ones the launcher uses for 01 House's back door and hatch.

### A new shared fact

A shared fact is a state, not a change. It needs three things, as the launcher's own guide says:

1. A way to see it in the game.
2. A way to make it happen.
3. A key that is the same in every game, such as the level and an object's name, or a global's name.

Globals fit this well. The name is the key, the value is the state, and `D_GetGlobalInt` and `D_SetGlobalInt` are the
ways to see and make it. A shared global lets a script that ran in one game change what scripts in the other games
decide. Sharing every global is not safe, though. Some hold one player's own state, such as a fright already played
for that player. The report shows who sets and reads each one, so each can be chosen on its own.

### A shared one-time event

A cutscene, a level change or a scene with animated physics is not a state. The launcher shares those as one-time
events: the game that ran the script tells the others, and each runs the matching stock script itself. The report
names the script and the line for each, which is what such an event needs.

## The launcher's open issues

These DCotE Launcher issues come from scripts that run in one game. What to look for in the report of each level:

| Issue | What to look for |
|---|---|
| [#200](https://github.com/coreydwillis/DCotE-Launcher/issues/200): the last 01 House events aren't shared (buttons, the crystal, a door, the end cutscene) | The use points and volumes of the end of 01 House, the scripts they start, and the globals those scripts count with. Buttons and the crystal are likely use point hooks (event 1), with counters in globals that only that game sets. The end cutscene would follow from those |
| [#201](https://github.com/coreydwillis/DCotE-Launcher/issues/201): load the next level together | The **Level changes** list. Each `D_LoadLevel` and `D_LoadSubLevel`, the script it is in and which games run it |
| [#199](https://github.com/coreydwillis/DCotE-Launcher/issues/199): players lost after the stairs collapse | The scripts after the hatch: `D_PlayerTeleport`, `D_PlayerLockMove`, scenery and physics calls, and the cutscene, with the games that run each |
| [#203](https://github.com/coreydwillis/DCotE-Launcher/issues/203): co-op with twice the enemies | The **Characters** list. Every `AddCharacter` and `CreateModel`, and the start script that arms each enemy. See also [Characters and spawning](characters-and-spawning.md) |

## Use the report

```powershell
dcotemod level logic 01_HOUSE                # a report to read
dcotemod level logic 01_HOUSE --json         # the same as JSON, for tools
dcotemod level logic 01_HOUSE --scripts DIR --dobs FILE   # other scripts, or a level file's raw DOBS chunk
```

It reads the project's scripts of the level, so a change you make shows in the next report. It reads the level file
from the game folder for the object hooks. Without the game folder, the hooks are left out and the report says so.

The report has seven parts:

1. **What starts each script, and who runs it in multiplayer.** Each script with every game, one player's game, each
   game where its event happens, or not known, and why.
2. **Globals.** Each global with its type, where it is set and read, and whether it is kept between levels: the
   `...Persistent` forms and names that start `P02_` to `P10_` or `PERSIS_`. `nGamePart` is marked as how far the
   player got.
3. **Events.** Each event with the scripts that raise it, the scripts that answer it, and where the answers run.
4. **Characters and models the scripts add.** Each `AddCharacter` and `CreateModel`, with the model, the start
   script and who runs it.
5. **What the scripts do, by kind.** Each call with its file and line, whether it is shared, and who runs it.
6. **Level changes.** The sub-levels the scripts name (`D_SetLevelName`, `D_LoadSubLevel`), where the level ends and
   what it loads.
7. **Gaps.** The globals and the effects only one player's game has.

The report is read from the script text. A script name or object name made at run time, such as one joined from two
strings, can't be followed, and the report says "not known" where that matters.

## Related

- [Level scripts](level-scripts/README.md): every level's scripts, who runs them and what they change, level by level.
- [The script language](scripting.md): how scripts run.
- [Characters and spawning](characters-and-spawning.md): how levels make enemies.
- [Levels and objects](formats/levels-and-objects.md): the level file and its objects.
- [The launcher's multiplayer guide](https://github.com/coreydwillis/DCotE-Launcher/blob/main/docs/multiplayer.md): the shared world and how to add to it.
