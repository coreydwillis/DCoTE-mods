# Your first script changes

> A guided path from reading one of the game's scripts to writing your own, in the Mod Studio. Each step builds on
> the one before, and each ends with something to try in the game.

You need a project with its scripts extracted. See [Getting started](getting-started.md). The examples here are made
up for this page; the game's own scripts look the same.

## 1. Find the script behind something

Every event in a level is a script: a door that locks, a line Jack says, an enemy that appears.

1. Open **World > Levels** and pick a level.
2. Turn on **View > Script Items** to show the script markers. Each is a point a script uses.
3. Select a marker. The Inspector names the script and the line that uses the point.
4. Select the script's name to open it on **Logic > Scripts** at that line.

You can also start from the other end: **Logic > Scripts**, then **Find in Files** (Ctrl+Shift+F) for a word you know,
such as a door's name or a sound's number. Open a result to see every match lit in the script.

> [!TIP]
> **Lore > Wiki** names the characters, places and events, and links to the levels they are in.

## 2. Read it

A script runs from the top. Declarations come first, then the lines that do things:

```c
Print("MyDoorScript.hfs");
int nOpen;

nOpen = D_GetDoorOpen("CELLAR_DOOR");
if (nOpen == 0)
{
    D_SetDoorLocked("CELLAR_DOOR", 1);
}
```

| Line | What it does |
|---|---|
| `Print(...)` | Writes the script's name to the game's log (**Logic > Logs**) |
| `int nOpen;` | A whole number to keep a result in |
| `nOpen = D_GetDoorOpen(...)` | Asks the game whether the door is open |
| `if (nOpen == 0) { ... }` | Runs the lines in braces only when it is shut |

**Search Functions** (above the code) finds a game function by name and shows how the game's scripts call it. The bar
under the code links what the caret's line refers to: a point, a sound, a character, a line of text.

## 3. Change a number

The safest first change is a number the game already uses.

1. Find a `Wait(2F);` and make it `Wait(6F);`. Something now happens four seconds later.
2. Or find a `D_SmReduceSanity(10F);` and make it `D_SmReduceSanity(30F);`.
3. Select **Build** (Alt+B). A green mark beside the line shows what you changed.
4. Select **Run** (F5) and start a **New Game**. A saved game keeps the scripts it was saved with.

To undo it, select the mark and **Put Back the Game's Lines**.

## 4. Add a line

Put the caret on a line, then **Edit > Insert Common Event** and pick one. The new line goes after the caret, with its
numbers or names selected to type over.

```c
D_PlayCameraShake("SHELL_HITS");
D_SmReduceSanity(10F);
```

Build and run again to see it.

## 5. Make it safe

A script you change may run when things are not as the game expects: the character you talk to was killed, the door
is gone. Select the lines and **Edit > Insert Safety Check**:

```c
nGuard = IsCharacterAliveAndActive("Guard1");
if (nGuard == 1)
{
    // your lines here
}
```

The checker underlines mistakes as you type: a missing `;`, a name that is not declared, a function the game does not
have. Build stops on errors and shows the compiler's message in **Output**. See
[Making scripts safe to change](safety.md).

## 6. Make something new happen at a place

You don't need to open a script for this. In **World > Levels**, look at a spot and use **Add > Event Here...**:

1. Pick the event, such as **Lower Sanity**.
2. Set **Player within** to 3 m: it happens when the player comes that close.
3. Select **Add to Level**. The Studio writes a new script and one line that starts it.

Its marker shows where it is. Drag it to move it, or select it to change the event under **Added by You**.

## 7. Write a script of your own

Put the pieces together. This one waits until the player is near a point, shakes the view, and takes sanity once:

```c
Print("CellarFright.hfs");
int nDone;
Point ptSpot;
Point ptPlayer;
Point ptGap;
Float fGap;

nDone = D_GetGlobalInt("bCellarFright");
if (nDone == 0)
{
    ptSpot = MakePoint(120F, 0F, -340F);
    fGap = 1000000F;
    while (fGap > 300F)
    {
        Wait(0.2F);
        ptPlayer = GetPositionOfCharacter(Player);
        ptGap = D_PointSubtract(ptPlayer, ptSpot);
        fGap = PointLength(ptGap);
    }
    D_SetGlobalInt("bCellarFright", 1);
    D_PlayCameraShake("SHELL_HITS");
    D_SmReduceSanity(15F);
}
```

Points are in centimetres. Get one from a marker: select it, and the Inspector shows its `MakePoint`.

A new script has to be started by another. Save it in the level's script folder, then add a `RunScript` line with its
path from the scripts folder, such as `RunScript("01_HOUSE/CellarFright.hfs", 1F, 3);`, to the level's main script.
Or let **Add > Event Here...** write both for you.

## Where to go next

| To | Read |
|---|---|
| Learn the language's rules | [The script language](scripting.md) |
| Spawn and copy characters | [Characters and spawning](characters-and-spawning.md) |
| Change difficulty without scripts | [Difficulty](difficulty.md) |
| Share what you made | [Mod packs](mod-packs.md) |

## Related

- [Scripts screen](studio/scripts.md)
- [Levels](studio/levels.md)
- [Making scripts safe to change](safety.md)
