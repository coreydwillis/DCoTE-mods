# The script language

> The game's level scripts are written in a small C-like language. This page covers its syntax, how scripts run, and
> the functions you will use most. New to scripting? Start with [Your first script changes](scripting-tutorial.md).

sucklead's decompiler turns the compiled scripts ([`.bin`](formats/script-bin.md)) into `.hfs` source, and their
compiler builds it back. The compiler's front end is a C# parser, so **the source must be valid C# syntax**, limited to
the subset below.

## A minimal script

This is a made-up example, not from the game:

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

| Topic | Rule |
|---|---|
| Types | `int`, `Float` (literals need `F`: `1F`, `0.25F`), `String`, `Character`, `Point` (from `MakePoint(x, y, z)`), `Quaternion` |
| Declarations | Declare variables before use. The decompiler puts them all at the top and names them by type (`nVar`, `fVar`, `szVar`, `cVar`, `ptVar`). You can rename them; names are not stored |
| Built-in characters | `Me` is the character the script runs on; `Player` is the player |
| Statements | Assignment, function calls, `if` and `else`, `while`, and `Exit()` to stop the script. No `for`, `switch`, `break`, user functions, arrays or `#include` |
| Operators | `+ - * /`, the comparisons, `&& || !` and unary `-`. `+` also joins strings |
| Calls inside calls | Don't pass one call's result straight into another, as in `PointAtLocation(MakePoint(1F, 2F, 3F))`. The script built loses the inner result, and the game can crash. Put it in a variable first: `Point pt; pt = MakePoint(1F, 2F, 3F); PointAtLocation(Me, pt, 0.5F, 2);`. Build stops on such a line and names it |
| Turning a character | `PointAtLocation`, `PointAtAngle` and `PointAtCharacter` take four values: the character to turn (`Me` in its own script), what to face, a time in seconds and a mode, as in `PointAtLocation(Me, pt, 0.5F, 2);`. Mode 2 turns it at once. The game crashes with "Function arguments incorrect" on any other number of values. Build stops on such a line and names it |
| Functions | Only functions from the function table. The engine calls them by number, so any other name fails with "Missing function" |
| Script paths | Relative to the script roots, such as `"04_JAIL_BREAK/Police/x.hfs"` or `"GENERAL/DefaultStatusSettings/x.hfs"`. Either slash and any letter case appear to work |

List the function table with:

```powershell
dcotemod functions                  # all 584
dcotemod functions PlaySound        # filter
```

> [!TIP]
> The Studio's Scripts screen checks these rules as you type. See [The script checker](safety.md#the-script-checker).

## How scripts run

Scripts are not one program. Many small scripts run side by side as cooperative tasks.

- **Level setup.** When a level loads, its setup scripts (`src\scripts\<level>\`) create models, register characters
  and set globals. A shared general setup runs first on every level and reads the difficulty.
- **Character scripts.** `AddCharacter(name, model, startupScript)` attaches a startup script to a new character. It
  sets the character's stats, weapons and behaviour.
- **Game scripts** (`src\gamescripts\<level>\`) run from triggers in the level data, from other scripts
  (`D_RunGameScript`, `RunGameScriptEx`), or on timers (`D_SetScriptTimer(name, script, seconds, repeat)`).
- **Waiting.** `Wait(seconds)` and the `...Wait` functions suspend only the current script. `BeginSafeBlock()` and
  `EndSafeBlock()` mark a section that must not be interrupted.
- **Globals.** Scripts share state through named globals (`D_SetGlobalInt`, `D_GetGlobalFloat`, `D_SetGlobalPoint`
  and the array forms). The `...Persistent` variants keep a value across level loads.
- **Checks.** The game's scripts never call a function inside an `if`: they store the result and test the variable.
  See [Making scripts safe to change](safety.md).

## Useful functions

| Area | Functions |
|---|---|
| Debug | `Print` |
| Flow | `Wait`, `Exit`, `RunScript`, `D_RunGameScript`, `RunGameScriptEx`, `D_SetScriptTimer`, `D_KillScriptTimer` |
| Globals | `D_GetGlobalInt`, `D_SetGlobalInt` and the `Float`, `Point`, array and `Persistent` forms |
| Characters | `CreateModel`, `AddCharacter`, `ActivateCharacter`, `DeactivateCharacter`, `Kill`, `SetStatus`, `SetExperience`, `AddWeapon`, `TeleportToPosition`, `GetPositionOfCharacter` |
| Player | `D_PlayerHealthGet`, `D_PlayerHealthSet(percent)`, `D_PlayerApplyDamage(part, type, amount)`, `D_PlayerKill`, `D_PlayerTeleport`, `D_AddPlayerWeaponItem`, `D_SetPlayerHealthLossMultiplier` |
| Sanity | `D_SmReduceSanity`, `D_SmSetSanity`, `D_SmGetSanity`, `D_SetSanityLossScale`, `D_EnableSanityLoss` |
| Sound | `D_PlaySoundAmbient`, `D_PlaySoundPositional`, `D_PlaySoundObject` and their `Wait` and `Fade` forms, `D_MusicPlayBase`, `D_MusicPlayOverlayIndex`, `D_MusicChangeBank` |
| Levels | `D_LoadLevel`, `D_GetDifficultyLevel` |
| Maths | `Random`, `RandomInt`, `MakePoint`, `D_ToStringInt`, `D_AppendToString` |

Argument lists are not documented anywhere. The best reference is how the game's own scripts call each function:

```powershell
Get-ChildItem work\src -Recurse -Filter *.hfs | Select-String "D_PlaySoundPositional\(" | Select-Object -First 5
```

## Cameras and cutscenes

The game has no free camera a script can place. What scripts can do:

| Goal | How |
|---|---|
| Play one of the level's cutscenes | `D_PlayDobCutScene("name")`. The cutscene is an animation stored in the level's `.xbd`. `D_WaitUntilCutSceneFrame`, `D_SetSkipCutScene` and `D_SetNextCutScene` control it. It can be started from any script, but not changed |
| A scripted moment in the player's view | `D_SetInputMode(1, 2F, 1)` takes control away, `D_PlayerLookAtPoint(point, seconds)` turns the view, `D_SetFovOverride(1, from, to, seconds)` zooms (55 is normal), and `D_SetInputMode(0, 2F, 1)` gives control back |
| A canned arms and camera move | `D_PlayerArmsAndCameraPlay("name")`, from files under `Development\ArmAnims` and `Development\PlayerCamera` |
| Shake the view | `D_PlayCameraShake("name")`, `D_StopCameraShake("name")`, `D_SetCameraShakeOrigin` |
| Hold the view one way | `D_RestrictViewAngle(rotation, degrees)`, `D_ReleaseViewRestriction()` |

The Scripts screen's **Edit > Insert Camera Shot** writes the second row for you, and the Levels screen shows its
point as a marker you can move.

## Debug scripts

Several levels ship `$debug` folders of developer test scripts that spawn creatures, skip sections or trigger events.
They are useful examples of what the engine allows.

## Related

- [Your first script changes](scripting-tutorial.md)
- [Making scripts safe to change](safety.md)
- [Scripts screen](studio/scripts.md)
- [Compiled scripts (.bin)](formats/script-bin.md)
- [sucklead's DCoTETools site](https://dcotetools.sucklead.com/): the script functions
