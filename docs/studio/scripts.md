# Scripts

> Edit the level scripts in a code editor that knows the game's functions, marks your changes and catches the
> mistakes the compiler misses.

Open **Logic > Scripts**. The **FileSystem** dock lists the extracted scripts; `*` marks a changed one. Several
scripts can be open at once, as in Godot's script editor.

## Edit

![The script editor with the FileSystem dock and the Inspector](../images/scripts.png)

| Action | Shortcut |
|---|---|
| Complete a function name | Ctrl+Space |
| Find, Replace | Ctrl+F, Ctrl+R |
| Find in Files | Ctrl+Shift+F. A script opened from the results shows every match, with the count in the find bar |
| Go to Line | Ctrl+L |
| Toggle comment | Ctrl+K |
| Next Problem, Previous Problem | F8, Shift+F8 |
| Next Change, Previous Change | Alt+F5, Shift+Alt+F5 |

**The bar under the code** knows what the caret's line refers to and links to it: a point (show it in its level), a
sound (play it, open it in Sounds, or pick another from a searchable list), a character, a script, or a line of text
(**Edit Words** changes the text through the text tables).

## Your changes

Lines that differ from the game's script are marked beside the line numbers: green for added lines, blue for changed
lines and a red wedge where lines were removed. Click a mark to see the game's lines there, with **Put Back the Game's
Lines**. The count of changes is in the bar under the code.

## The checker

The compiler accepts most mistakes without a word and builds a script that misbehaves in the game. The editor checks
as you type and underlines problems: red for errors, amber for warnings, with a dot beside the line number. It
catches a missing `;`, undeclared names, unknown functions, wrong argument counts, `=` in an `if` and more.

See [The script checker](../safety.md#the-script-checker) for the full list. Turn it off in **Editor Settings >
Scripts > Check for Mistakes**.

## Snippets

| Command | What it adds |
|---|---|
| **Edit > Insert Safety Check** | A check around the selected lines: only if a character is alive, only if a door is open, once only, a wait with a time limit. See [Snippets](../safety.md#snippets-in-the-mod-studio) |
| **Edit > Insert Camera Shot** | A first-person shot: control taken away, the view turned to a point and zoomed, then given back, around the selected lines. See [Cameras and cutscenes](../scripting.md#cameras-and-cutscenes) |
| **Edit > Insert Common Event** | One line after the caret: lower or restore sanity, hurt, heal or kill the player, turn damage off, give or take an item or weapon, lock or open a door, shake the camera, wait, set a global number, autosave, or go to another level |

Each insert is one undo step. The numbers and names to change are selected, so you can type over them. The common events are written the way the game's own scripts call them; items are the names in **Logic > Settings > Inventory**.

## Build and install

Select **Build** (Alt+B) to compile the changed scripts, or **Run** (F5) to build, install and start the game. A
script that does not compile stops the build, and the compiler's message appears in **Output**.

On Windows, **Run** starts the game the way the DCoTE Launcher's **Play** does. If the launcher's fixes don't load in it,
Studio starts it once more, and says so in **Output** if they still don't. Details are in `Engine\launcher-start.log`.

> [!IMPORTANT]
> Script changes show only in a new game. A saved game keeps the scripts it was saved with.

## Related

- [The script language](../scripting.md)
- [Making scripts safe to change](../safety.md)
- [Script bundles](../formats/script-bundle.md)
