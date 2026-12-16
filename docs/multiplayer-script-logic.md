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
| An object of the level is **used** | A script hook on the object in the level file (`DOBS`, event 1). Use points, buttons, notes, pictures | Only the game of the player who used it |
| A player **walks into** or **out of** a volume | A script hook on a trigger object (`DOBS`, events 3 and 6) | Only the game of that player |
| Another script | `RunScript`, `RunScriptEx`, `RunGameScript`, `RunGameScriptEx`, `D_RunGameScript` | Wherever that script runs |
| A timer | `D_SetScriptTimer(name, script, seconds, repeat)` | Wherever the script that set it runs |
| A character | `AddCharacter(name, model, script)`, the character's own start script | Wherever `AddCharacter` runs |
| An event | `SetEventResponse(event, script, delay)` and `SetEventResponseEx` | The game where the event happens. Not known in general |

The level file's other hook events (2, 4, 5, 7 and up) are not known yet. The report shows them as "event N".

A chain carries the answer down. A button a player presses runs a script in that player's game. Every script it
starts, and every timer it sets, runs only there too.

## What the launcher shares

The DCoTE Launcher's shared world (protocol 7, from launcher 0.6.5) holds these facts:

| Fact | Shared | Script functions it covers |
|---|---|---|
| A character's death | Yes, by the name `AddCharacter` gave | `Kill` |
| A door opening, closing or locking | Yes, by the door's object name | `D_SetDoorOpen`, `D_ForceDoorOpen`, `D_SetDoorOpenPlayer`, `D_SetDoorLocked`, `D_BreakDoorOpen` |
| A pickup someone takes | Partly. It is gone for everyone, but only the player who took it gets the item | `D_DobPickUpShow`, `D_DobPickUpEnable`, `D_EnableBonusPickup` show pickups in each game. A taken one stays hidden |
| Script globals | Not yet. The table has room for them | `D_SetGlobalInt`, `D_SetGlobalFloat` and the rest |

Everything else a script does stays in the game that runs it:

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

The report has five parts:

1. **What starts each script, and who runs it in multiplayer.** Each script with every game, one player's game, or
   not known, and why.
2. **Globals.** Each global with its type, whether it is kept between levels, and where it is set and read.
3. **What the scripts do, by kind.** Each call with its file and line, whether it is shared, and who runs it.
4. **Level changes.** Where the level ends and what it loads.
5. **Gaps.** The globals and the effects only one player's game has.

The report is read from the script text. A script name or object name made at run time, such as one joined from two
strings, can't be followed, and the report says "not known" where that matters.

## Related

- [The script language](scripting.md): how scripts run.
- [Characters and spawning](characters-and-spawning.md): how levels make enemies.
- [Levels and objects](formats/levels-and-objects.md): the level file and its objects.
- [The launcher's multiplayer guide](https://github.com/coreydwillis/DCotE-Launcher/blob/main/docs/multiplayer.md): the shared world and how to add to it.
