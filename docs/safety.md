# Making scripts safe to change

The game's scripts were written for one way through each level: every character arrives, every door is where it
was built, every scene plays once. A mod changes that. A character the player can now kill, a door that was taken
out, a spawn that runs twice: the script carries on as if nothing happened, and the result is a dead body that
talks, a scene that waits forever, or two copies of a character.

This page is about how to guard against that: the checks the game's own functions allow, the ready-made snippets
in the Mod Studio, what the Studio does when you remove an object, and what its script checker catches.

## What goes wrong

| Change | What a script can do then |
|---|---|
| A character can be killed (or a spawn is removed) | Talk, animate or move a character who is dead or gone; wait forever for them to arrive or finish |
| A door or prop is removed | Wait for the player to open a door that is not there; open or lock a door that should not matter any more |
| An item is removed | Wait for it to be picked up; take for granted the player has it |
| A scene can run again (a trigger fires twice) | Spawn a second copy of a character, play a line twice, give an item twice |
| A typing mistake | The compiler takes most mistakes without a word (see [The script checker](#the-script-checker)) |

A removed object is not gone from the game's point of view: the Studio removes it by shrinking it to nothing where
it is, with its collision. Calls on it still work, so a removed door can still be opened and locked by a script.
What breaks is what the script expected the player to do with it.

## The game's own tests

The game has functions that tell a script what state things are in. All return an `int`; the game's scripts always
put the result in a variable and test the variable, never a call inside an `if`, so the snippets do the same.

| Test | Function | Result |
|---|---|---|
| Is a character there and alive? | `IsCharacterAliveAndActive("NAME")` | 1 alive and active, else 0 |
| Does a character exist? | `DoesCharacterExist("NAME")` | 1 or 0 (dead bodies count) |
| Does a character exist, even inactive? | `DoesCharacterExistIncInactiveEx("NAME")` | 1 or 0: the one to test before a spawn |
| Is a character dead? | `IsCharacterDead(c)` | 1 or 0; takes a `Character` from `GetCharacterByName("NAME")`, which needs the character to exist |
| Is a door open, locked, jammed? | `D_GetDoorOpen("DOOR")`, `D_GetDoorLocked("DOOR")`, `D_GetDoorJammed("DOOR")` | 1 or 0 |
| Does the player have an item? | `D_GetInventoryItem("ITEM")` | more than 0 when they have it |
| Has something happened? | `D_GetGlobalInt("FLAG")` | the number a script stored with `D_SetGlobalInt` |

There is no function that tells whether a prop or other object exists. For objects, the state functions above (doors)
and global flags are what a script can test.

Names are the game's names, with `_` and in capitals: a character's name as `AddCharacter` gave it, and an
object's name as the level's DOBS chunk has it (the Levels screen's Inspector shows it, and `dcotemod level names
<level>` lists them all).

## Snippets in the Mod Studio

**Scripts > Edit > Insert Safety Check** puts a check around the selected lines, or around the caret's line when
nothing is selected. It:

- wraps the lines in the check, one indent step in, in the game's own style (braces on their own lines, four
  spaces);
- declares the variable it uses (`int nGuard;`, and `int nGuardWait;` for the waits) at the top of the script, after
  the script's own declarations, unless the script has it already; an undeclared name stops the compiler;
- selects the words to replace (`NAME`, `DOOR`, `ITEM` or `FLAG`) with one caret on each, so typing the name once
  fills in every place. Esc goes back to one caret.

It is one step to undo (Ctrl+Z).

| Snippet | Use it for |
|---|---|
| Only If a Character Is Alive | Anything a dead body can't do: talking, moving, animating, aiming |
| Only If a Character Is Dead or Gone | What happens after a fight: a door that opens, a line the player says |
| Only If a Character Exists | Lines that look a character up by name (`GetCharacterByName`) |
| Spawn Only If Not There Yet | Around a spawn (`CreateModel`, `AddCharacter`), so a second run doesn't make a double |
| Say Only If the Speaker Is Alive | A line of dialog, so a killed speaker stays quiet |
| Only If a Door Is Open, Closed, Unlocked | Lines that only make sense with the door in that state |
| Only If the Player Has an Item | Lines that give or use something only when the player carries it |
| Only Once (a Global Flag) | A scene or a reward that must not run twice. Pick a flag name of your own; whether a new global name needs creating before its first use is not known yet, so test it |
| Wait Until a Character Is Dead (at Most 60 s) | Instead of a loop that waits forever: it gives up after 120 checks half a second apart |
| Wait Until a Door Is Open (at Most 60 s) | The same for a door, for when the door was removed or can't be opened |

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

Every snippet was compiled with `dcotemod compile` and decompiled again, and comes back the same.

### The wait with a time limit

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

The language has no `break`, so the loop ends by setting its own test variable. Change 120 for another limit (it
counts half seconds).

## `dcotemod safety`: guards for a whole game

`dcotemod safety` adds character checks to every extracted level script at once: each statement that acts on a named
character runs only when that character exists, and only when they are alive for anything a body can't do. A check
that fails inside a loop ends the loop, so a scene waiting on that character moves on. It is for a stability pack,
where any character may be missing; see [commands.md](commands.md#a-stability-pack). The snippets are for one place
at a time, where you know what should happen.

The two use different variables (`nSafe` for the command, `nGuard` for the snippets), so they don't get in each
other's way, and a script with snippets is still guarded by the command.

## Removing an object from a level

When a door, prop or item is removed on the Levels screen (**Remove**, Delete, or the Props menu), the Studio looks
through that level's scripts (`src\scripts\<level>` and `src\gamescripts\<level>`) for lines that name it, and lists
them:

- **Lines that only act on it** (`D_SetDoorOpen("DOOR", 1);` on a line of its own) can be **turned off**: they are
  commented out with a mark, `// [dcotemod: removed DOOR] ` in front of the line.
- **Lines that set a variable from it** (`nVar1 = D_GetDoorOpen("DOOR");`) can be turned off too, and the Output
  names the variable: where it is used needs a look, since nothing sets it any more.
- **Lines that test it or do more** (inside an `if` or `while`, several statements on one line, or the only line
  under an `if` without braces) are listed for you to look at, never changed. **Show in Scripts** finds them all.

Nothing changes without **Turn Off**; **Leave Them** keeps the scripts as they are. When the object comes back
(**Bring Back**, Ctrl+Z, or **Put Back Everything**), the lines turned off for it are turned on again, exactly as they
were. **Editor Settings > Levels > Check Scripts When Removing** turns the check off.

What the check can't see: a script in another level's folder that names the object, a name built from pieces, and
what the scene expected the player to do with the object. For those, read the listed scripts and add a snippet (a
**Wait Until a Door Is Open** with a time limit, or **Only If a Door Is Open**).

## The script checker

The compiler takes most mistakes without a word and builds a script that misbehaves in the game: a missing `;`, the
wrong number of arguments, unbalanced braces, a string where a number goes. It stops only at a function that does
not exist or a name that was never declared, and even then without a line number. So the Scripts screen checks as you
type, and underlines what is out of the language's rules: red for an error, amber for a warning, with a dot beside
the line number and the message when the mouse is over it. **Go To > Next Problem** (F8) and **Previous Problem**
(Shift+F8) step through them, and the count is in the bar under the code.

| Checked | Kind |
|---|---|
| A function that is not in the function table (`Print` is built in) | error |
| A name used but never declared | error |
| A name declared twice | error |
| A string not closed on its line | error |
| `(` `)` or `{` `}` that don't pair up | error |
| A statement without its `;` | error |
| A word the language doesn't have: `for`, `switch`, `return`, `do`, `break`, `continue`, `void`, `var`, `float`, `string`, `bool`, `true`, `false`, `null`, `new` | error |
| An operator it doesn't have: `++`, `--`, `+=`, `-=`, `*=`, `/=`, `?`, `[ ]`, `%` | error |
| A decimal number without `F` (`2.5` instead of `2.5F`) | error |
| `=` in an `if` or `while` test, where `==` was meant | error |
| A value put in a variable of another kind (a string in an `int`); an `int` into a `Float` is fine | error |
| A call with a number of arguments the game's scripts never use (for functions the game calls at least 3 times) | error |
| An argument of a kind the game's scripts never pass there | warning |

The argument rules come from the game's own scripts: `dcotemod functions --signatures` reads every extracted script
and lists, for each function, the argument counts used, the kind of value passed at each place and the kind its
result is put in. The Studio keeps that in the work folder's `.dcotemod\signatures.json`. Run on all 5,285 of the
game's scripts, the checker flags 11 lines, all mistakes in the game's own scripts (eight `if (x = 0)`, two `Float`
values put in an `int`, one `--0F`). **Editor Settings > Scripts and Media > Check for Mistakes** turns it off.
