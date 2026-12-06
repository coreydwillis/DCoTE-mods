# The script language

The game's scripts were written in a small C-like language and compiled to the VM described in
[formats/script-bin.md](formats/script-bin.md). sucklead's decompiler turns them back into source files with the
`.hfs` extension. Their compiler builds source back into `.bin`, using a C# parser (Roslyn) for the front end. In
practice this means **the source must be valid C# syntax**, restricted to the subset below.

## A minimal script

The following is a made-up example, not from the game:

```c
Print("MyScript.hfs");          // debug output
int nCount;
Float fDelay;
Character cGuard;
Point ptSpot;

nCount = D_GetGlobalInt("nMyCounter");
nCount = nCount + 1;
D_SetGlobalInt("nMyCounter", nCount);

if (nCount > 3)
{
    Exit();
}

fDelay = 2.5F;
ptSpot = MakePoint(10F, 0F, -4F);
while (nCount > 0)
{
    Wait(fDelay);
    nCount = nCount - 1;
}
```

## Rules

- **Types:**
  - `int`
  - `Float` (literals need an `F`, e.g. `1F` or `0.25F`)
  - `String`
  - `Character`
  - `Point`, built with `MakePoint(x, y, z)`
  - `Quaternion`
- **Declarations:** declare variables before you use them. The decompiler puts every declaration at the top and
  names them by type: `nVar…`, `fVar…`, `szVar…`, `cVar…`, `ptVar…`. You can rename them, because names are not stored
  in the `.bin`.
- **Built-in characters:** `Me` is the character the script runs on, and `Player` is the player.
- **Statements:** assignment, function calls, `if` / `else`, `while`, and `Exit()` to stop the script. There is no
  `for`, `switch`, user-defined function, array literal or `#include`.
- **Operators:** `+ - * /`, the comparisons, `&& || !`, and unary `-`. `+` also joins strings.
- **Function calls** must name a function from the function table. To list it:

  ```powershell
  dcotemod functions                  # all 584
  dcotemod functions PlaySound        # filter
  ```

  The compiler rejects any other name ("Missing function"), because the engine dispatches calls by number.
- **Script paths** in calls are written relative to the script roots. Examples:
  - `"04_JAIL_BREAK/Police/....hfs"` for a game script
  - `"GENERAL/DefaultStatusSettings/....hfs"` for a shared one
  - `"GameScripts\\...\\....hfs"` in a few places

  The engine appears to accept either kind of slash and any letter case.

## How scripts run

Scripts are not one program. Many small scripts run side by side as cooperative tasks.

- **Level setup.** When a level loads, its setup scripts (under `src\scripts\<level>\`) run. They create models,
  register characters and set global values. A shared general setup script runs first on every level. It reads the
  difficulty and sets values used everywhere.
- **Character scripts.** `AddCharacter(name, model, startupScript)` attaches a startup script to a new character.
  That script sets the character's stats (often by running a shared preset with `RunScript`), its weapons and its
  behaviour.
- **Game scripts** (under `src\gamescripts\<level>\`) run in these ways:
  - from triggers placed in the level data
  - from other scripts, with `D_RunGameScript` or `RunGameScriptEx`
  - on timers, with `D_SetScriptTimer(name, script, seconds, repeat)`
- **Waiting.** `Wait(seconds)` and the various `...Wait` functions suspend only the current script.
  `BeginSafeBlock()` and `EndSafeBlock()` mark a section that must not be interrupted.
- **Globals.** Scripts share state through named globals: `D_SetGlobalInt`, `D_GetGlobalFloat`, `D_SetGlobalPoint`,
  and the array forms (`D_CreateGlobalIntArray` and the others).
  - The `...Persistent` variants keep a value across level loads.
  - The globals' names are the main way to see what a level's scripts do.
- **Checks.** The game's scripts never call a function inside an `if`: they put the result in a variable and test
  that. Checks for a character being alive, a door's state or a step run once are in [safety.md](safety.md), with
  ready-made snippets and what to do when a mod makes characters killable or removes objects.

## Useful functions

This is a starting list. The function table has all 584.

| Area | Functions |
|---|---|
| Debug | `Print` |
| Flow | `Wait`, `Exit`, `RunScript`, `D_RunGameScript`, `RunGameScriptEx`, `D_SetScriptTimer`, `D_KillScriptTimer` |
| Globals | `D_Get/SetGlobalInt`, `…Float`, `…Point`, the array variants, `…Persistent` |
| Characters | `CreateModel`, `AddCharacter`, `ActivateCharacter`, `DeactivateCharacter`, `Kill`, `SetStatus`, `SetExperience`, `AddWeapon`, `TeleportToPosition`, `GetPositionOfCharacter` |
| Player | `D_PlayerHealthGet`, `D_PlayerApplyDamage(part, type, amount)`, `D_PlayerKill`, `D_PlayerTeleport`, `D_AddPlayerWeaponItem`, `D_SetPlayerHealthLossMultiplier` |
| Sanity | `D_SmReduceSanity`, `D_SmSetSanity`, `D_SmGetSanity`, `D_SetSanityLossScale`, `D_EnableSanityLoss` |
| Sound | `D_PlaySoundAmbient`, `D_PlaySoundPositional`, `D_PlaySoundObject`, and their `…Wait` and `…Fade` forms, `D_MusicPlayBase`, `D_MusicPlayOverlayIndex`, `D_MusicChangeBank` |
| Levels | `D_LoadLevel`, `D_GetDifficultyLevel` |
| Maths | `Random`, `RandomInt`, `MakePoint`, `D_ToStringInt`, `D_AppendToString` |

Argument lists are not documented anywhere. The best reference is how the game's own scripts call each function,
which you can see in your extracted `work\src`. Search it:

```powershell
Get-ChildItem work\src -Recurse -Filter *.hfs | Select-String "D_PlaySoundPositional\(" | Select-Object -First 5
```

## Cameras and cutscenes

The game has no free camera a script can place. What scripts can do:

| What | How the game's scripts do it |
|---|---|
| Play one of the level's cutscenes | `D_PlayDobCutScene("name")` (324 calls). The cutscene, its camera and its characters' moves are an animation stored in the level's `.xbd`, found by name; `D_WaitUntilCutSceneFrame("name", frame)` waits for a frame of it, `D_SetSkipCutScene(1, "name")` lets the player skip it and `D_SetNextCutScene` chains two. They can be started from any script, but not changed: the stored animation is not decoded yet |
| A scripted moment in the player's own view | `D_SetInputMode(1, 2F, 1)` takes control away, `D_PlayerLookAtPoint(point, seconds)` turns the view to a point, `D_SetFovOverride(1, from, to, seconds)` zooms (55 is the normal view; `D_SetFovOverride(0, ...)` puts it back), and `D_SetInputMode(0, 2F, 1)` gives control back. `D_PlayerTeleport(point, 0F, 0F, 0F, 0F)` moves the player first if needed |
| The player's arms and camera in a canned move | `D_PlayerArmsAndCameraPlay("name")` (49 calls), with `D_SetNextPlayerArmsAndCamera` and `D_PlayerArmsAndCameraSkip`. The moves are files under `Development\ArmAnims` and `Development\PlayerCamera` (`.anm`, small key lists) |
| Shake the view | `D_PlayCameraShake("name")` and `D_StopCameraShake("name")`, with `D_SetCameraShakeOrigin` for a shake that fades with distance |
| Keep the view pointed one way | `D_RestrictViewAngle(rotation, degrees)` and `D_ReleaseViewRestriction()` |

So a scene "in first person" is made from the second row: take control, turn and zoom the view, play the lines and
sounds, and give control back. The Script editor writes these for you: **Edit > Insert Camera Shot** puts a
first-person shot, a zoom, or a plain "no player control" around the selected lines, and selects the point to type
over (the Levels screen shows the point as a marker you can move). A level's own cutscenes can't be turned into
first-person ones yet, since their camera is part of the stored animation; a mod can leave one out and stage the
moment this way instead.

## Debug scripts

Several levels ship with `$debug` folders of developer test scripts. Some of them spawn creatures, skip to sections
or trigger events. They are useful as working examples of what the engine allows, and as places to hook test code.
