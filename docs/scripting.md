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

## Debug scripts

Several levels ship with `$debug` folders of developer test scripts. Some of them spawn creatures, skip to sections
or trigger events. They are useful as working examples of what the engine allows, and as places to hook test code.
