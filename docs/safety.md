# Making scripts safe to change

> Guard the game's scripts against what a mod changes: characters that can now die, objects that were removed, and
> scenes that run twice.

The game's scripts were written for one way through each level. When a mod changes that, a script carries on as if
nothing happened: a dead body talks, a scene waits forever, or a character appears twice.

## What goes wrong

| Change | What a script can do then |
|---|---|
| A character can be killed, or a spawn is removed | Talk to, animate or move someone who is dead or gone; wait forever for them |
| A door or prop is removed | Wait for the player to open a door that is not there |
| An item is removed | Wait for it to be picked up; assume the player has it |
| A scene can run again | Spawn a second copy of a character, or give an item twice |
| A typing mistake | The compiler accepts most mistakes silently. See [The script checker](#the-script-checker) |

A removed object is shrunk to nothing where it stands, so script calls on it still work. What breaks is what the
script expected the player to do with it.

## The game's own tests

These functions tell a script what state things are in. Each returns an `int`. The game's scripts always put the
result in a variable and test the variable, and the snippets do the same.

| Test | Function | Result |
|---|---|---|
| Is a character there and alive? | `IsCharacterAliveAndActive("NAME")` | 1 or 0 |
| Does a character exist? | `DoesCharacterExist("NAME")` | 1 or 0 (dead bodies count) |
| Does a character exist, even inactive? | `DoesCharacterExistIncInactiveEx("NAME")` | 1 or 0. Use it before a spawn |
| Is a character dead? | `IsCharacterDead(c)` | 1 or 0. Takes a `Character` from `GetCharacterByName("NAME")` |
| Is a door open, locked, jammed? | `D_GetDoorOpen("DOOR")`, `D_GetDoorLocked("DOOR")`, `D_GetDoorJammed("DOOR")` | 1 or 0 |
| Does the player have an item? | `D_GetInventoryItem("ITEM")` | More than 0 when they have it |
| Has something happened? | `D_GetGlobalInt("FLAG")` | The number stored with `D_SetGlobalInt` |

No function tells whether a prop exists. Names are the game's names in capitals: a character's name as `AddCharacter`
gave it, and an object's name as the Levels Inspector shows it (or `dcotemod level names <level>`).

## Snippets in the Mod Studio

**Edit > Insert Safety Check** on the Scripts screen puts a check around the selected lines (or the caret's line). It:

- wraps the lines in the check, in the game's own style;
- declares the variable it uses at the top of the script, if needed;
- selects every `NAME`, `DOOR`, `ITEM` or `FLAG`, so you type the name once. Press Esc for a single caret again.

| Snippet | Use it for |
|---|---|
| **Only If a Character Is Alive** | Anything a dead body can't do: talking, moving, animating, aiming |
| **Only If a Character Is Dead or Gone** | What happens after a fight |
| **Only If a Character Exists** | Lines that look a character up by name |
| **Spawn Only If Not There Yet** | Around a spawn, so a second run doesn't make a double |
| **Say Only If the Speaker Is Alive** | A line of dialog |
| **Only If a Door Is Open**, **Closed** or **Unlocked** | Lines that need the door in that state |
| **Only If the Player Has an Item** | Lines that give or use something the player carries |
| **Only Once (a Global Flag)** | A scene or reward that must not run twice. Pick your own flag name and test it in the game |
| **Wait Until a Character Is Dead (at Most 60 s)** | Instead of a loop that waits forever |
| **Wait Until a Door Is Open (at Most 60 s)** | The same, for a door |

For example, **Only If a Character Is Alive** around a line of dialog gives:

```c
int nGuard;
...
nGuard = IsCharacterAliveAndActive("NAME");
if (nGuard == 1)
{
    Say(cVar1, 1234, 0);
}
```

The waits give up after 120 checks half a second apart. The language has no `break`, so the loop ends by setting its
own test variable:

```c
nGuardWait = 0;
nGuard = IsCharacterAliveAndActive("NAME");
while (nGuard == 1)
{
    Wait(0.5F);
    nGuardWait = nGuardWait + 1;
    nGuard = IsCharacterAliveAndActive("NAME");
    if (nGuardWait > 120)
    {
        nGuard = 0;
    }
}
```

Every snippet compiles and decompiles back unchanged.

## Guarding a whole game

`dcotemod safety` adds character checks to every extracted script at once, for a stability pack where any character
may be missing. See [A stability pack](commands.md#a-stability-pack). It uses `nSafe` variables and the snippets use
`nGuard`, so the two don't interfere.

## Removing an object from a level

When you remove a door, prop or item on the Levels screen, the Studio searches that level's scripts for lines that
name it:

| Kind of line | What the Studio offers |
|---|---|
| Acts only on it, such as `D_SetDoorOpen("DOOR", 1);` | **Turn Off**: comments it out with a `// [dcotemod: removed DOOR]` mark |
| Sets a variable from it | **Turn Off** too; Output names the variable to check |
| Tests it or does more (inside an `if`, several statements on one line) | Listed for you to look at, never changed |

**Leave Them** keeps the scripts as they are. When the object comes back, the lines turned off for it are turned on
again exactly as they were. **Editor Settings > Levels > Check Scripts When Removing** turns this off.

The check can't see scripts in another level's folder, names built from pieces, or what the scene expected the player
to do. For those, read the listed scripts and add a snippet.

## The script checker

The compiler stops only at a function that does not exist or a name that was never declared, and even then without
a line number. The Scripts screen checks as you type: red underlines are errors, amber are warnings. **Go To > Next
Problem** (F8) steps through them.

| Checked | Kind |
|---|---|
| A function not in the function table | Error |
| A name used but never declared, or declared twice | Error |
| A string not closed on its line; unpaired `( )` or `{ }`; a missing `;` | Error |
| A word the language doesn't have: `for`, `switch`, `return`, `break`, `true`, `null` and others | Error |
| An operator it doesn't have: `++`, `--`, `+=`, `?`, `[ ]`, `%` and others | Error |
| A decimal number without `F` (`2.5` instead of `2.5F`) | Error |
| `=` in an `if` or `while` test | Error |
| A value put in a variable of another kind (an `int` into a `Float` is fine) | Error |
| A number of arguments the game's scripts never use | Error |
| An argument of a kind the game's scripts never pass there | Warning |

The argument rules come from the game's own scripts (`dcotemod functions --signatures`). Run on all 5,285 game
scripts, the checker flags 11 lines, all real mistakes in the game's scripts. Turn it off in **Editor Settings >
Scripts and Media > Check for Mistakes**.

## Related

- [The script language](scripting.md)
- [Scripts screen](studio/scripts.md)
- [Levels screen](studio/levels.md)
