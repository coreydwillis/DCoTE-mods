# DCoTE Mod Studio (the GUI)

`DCoTEModStudio.exe` is a Windows app for the whole modding workflow. It is built with the
[Godot Engine](https://godotengine.org) 4.7 (MIT), and its source is in `gui/`.

The app does no conversion work itself. Every action runs `dcotemod.exe`, the command-line tool documented in
[commands.md](commands.md). The app shows the tool's output in the **Output** panel. Keep the two exes in the same
folder; `build.ps1` puts both in `dist\`.

## Getting started

**Help > Getting Started** opens this section.

1. **Project > New Project**: name your mod and say what it does. Its folder is made for you in
   `Documents\DCoTE-mods\projects`. Pick the game folder in **Project > Project Settings** if it was not found.
2. **Extract Scripts** (on Home, in the Project menu, or offered when the project is made) unpacks and decompiles the level
   scripts into the project folder. It takes about half a minute and is needed once per project.
3. Make your changes: edit scripts on the **Scripts** screen, or use the **Sounds**, **Settings** and
   **Difficulty** screens.
4. **Run** (F5) builds the changed scripts, installs them into the game and starts it. **Build** (Alt+B) and
   **Install into Game** do the first two steps on their own.
5. Start a **New Game** to see script changes. A saved game keeps the scripts it was saved with.

Sound replacements apply at once, without a build. Settings changes reach the game through a mod pack (see
[Mod packs](#mod-packs)). **Restore Originals** puts the game's own scripts back. Hover over any button for what it
does.

## Layout

The window is laid out like the Godot editor. If you know Godot, things are where you expect them, and the look is
Godot's own (see [Look and feel](#look-and-feel)).

| Where | Godot editor | DCoTE Mod Studio |
|---|---|---|
| Title bar, left | Scene / Project / Debug / Editor / Help menus | **Project** (settings, extract, build, install, restore, export mod pack), **Editor**, **Help** |
| Title bar, middle | 2D / 3D / Script / Game / AssetLib | **Home** (the house, Ctrl+F1) and three areas: **World**, **Media** and **Logic**. The screens of the open area are the sub-tabs under the title bar: World has **Levels** (Ctrl+F2), **Models** (Ctrl+F3) and **Characters** (Ctrl+F4); Media has **Textures** (Ctrl+F5), **Sounds** (Ctrl+F6) and **Text** (Ctrl+F7); Logic has **Scripts** (Ctrl+F8), **Settings** (Ctrl+F9) and **Difficulty** (Ctrl+F10). An area opens on the screen it showed last |
| Title bar, right | Run (F5), Stop (F8), Build (Alt+B, C#) | **Build** (Alt+B) rebuilds changed scripts. **Run** (F5) builds, installs and starts the game. **Stop** (F8) |
| Left dock | Scene, FileSystem | **FileSystem**: the extracted scripts and the game's sounds; (*) marks changed scripts. It shows on the Scripts and Sounds screens, which use its files |
| Right dock | Inspector | **Inspector**: the properties and actions of what is selected. Every screen but Home has it |

Each piece of information has one place. The state of the mod (the game folder, the scripts, what you changed) is on
**Home**, with the project's commands; the Project menu has them too, as menus do.
| Bottom panel | Output, Debugger, ... (Ctrl+J) | **Output** and **Search Results** (Ctrl+J). While a task runs, a progress bar on the right shows its current step and how far along it is |

### Main screens

| Screen | What it does |
|---|---|
| **Scripts** | Opens several scripts at once, like Godot's script editor. It has highlighting and line numbers, and completes function names from the function table (Ctrl+Space). Find and Replace (Ctrl+F, Ctrl+R), Find in Files (Ctrl+Shift+F), Go to Line (Ctrl+L), toggle comment (Ctrl+K), and search for a script function and its uses |
| **Sounds** | Lists SFX, Voice or Music with a **Description** of each, and for voice lines the **Speaker** (see [sounds.md](sounds.md#speakers)). The description is your note, else the project's description from the [sound catalog](sound-catalog/README.md), else the words of a voice line, else the scripts and sound banks that use it. The search box also searches descriptions, so "hide from me" finds the line. The drop-downs below it narrow the list by **Speaker** (voice lines only: "Player (Jack)" lists only the lines Jack says, not lines that mention him), by **Level** (the level folder of a voice line or music track, or the sound banks of a sound effect) and by **Source** (played by scripts, or only by the engine). Each drop-down shows how many sounds match. The Inspector shows the subtitle (**Edit Subtitle** opens it on the Text screen), the scripts that play it (click one to open it at that line) and a note you can edit. Play a sound, replace it with any common audio file (`.ogg`, `.wav`, `.mp3`, `.flac`, `.m4a`, `.wma`, `.aiff`), play the original or restore it. A replacement is converted to the original's channels and sample rate, and to its volume when "Match the original's volume" is ticked; the original is backed up. See [sounds.md](sounds.md#converting-audio) |
| **Text** | Every line of text the game shows, about 4,500 in all: the subtitles of the voice lines and the text shown without a voice (item descriptions, hints, menus). Search the text, ids and speakers, and narrow the list to **Subtitles** or **Shown Only**, to one archive (**Shared** is `common.xbd`, read in every level) or to the lines you changed. Pick a line to edit it in the box under the list: **Save** (Ctrl+Enter) writes it, **Use the Game's Text** puts the original back, and **Play Voice Line** plays the recorded line. The Inspector links the line to its voice line (**Show in Sounds**), its speaker's model, and the script lines that show it (the `Say` calls that use its id). Saved lines go into an edited copy of the archives in the game's mods folder, as [`dcotemod text set`](commands.md#game-text) does; only Windows-1252 characters can be shown |
| **Settings** | The 25 settings XMLs built into the game's exe, about 5,000 values in all: weapon damage and magazines, ammo capacity, pickups, AI health, senses and speeds, god mode, and more. Edit a value in the **Value** column; **Game Value** shows the original. Changes are kept in the work folder's `settings.json`, and Export Mod Pack puts them in a pack |
| **Difficulty** | The values in the shared scripts that decide how hard the game is: the player's damage on each difficulty, the steps each difficulty adds to enemies, the health, aim, dodging and courage of each enemy class, and the AI's senses. Pick a **Preset** and press **Apply**, or edit values one by one; **Game Value** shows the original. These are script edits, so Build and Install them, or export a mod pack. See [difficulty.md](difficulty.md) |
| **Levels** | A 3D view of every level, with the props placed in it, where you also move them. Pick a level and it is converted on first use (about ten seconds) and cached in the work folder. Fly with the right mouse button held and W A S D Q E, orbit with the middle button, pan with Shift + middle, zoom with the wheel, and press F to frame the selection. The tree lists the rooms and the objects with their items (chairs, doors, lamps: several hundred in 01_HOUSE): tick them to show or hide them, select one and press **Isolate** to see it alone, tick **Moved** to list only what you moved. **View** turns textures, baked lighting, lightmaps, untextured surfaces and wireframe on or off. **Script Markers** (on by default, in View) shows where the level's scripts put things; see [Script markers](#script-markers). **Map** shows the level from above in a corner, with the camera on it: click an item to pick it, double-click to go there. **Export glTF** saves the level as a `.glb` for Blender. See [Moving props](#moving-props) |
| **Textures** | The game's textures, grouped as level textures, level objects, shared objects, menus and fonts. Pick a file to see its textures as thumbnails, and one to see it larger with its size and format. **Replace...** takes any common picture (`.png`, `.jpg`, `.webp`, `.tga`, ...), scales it to the original's size and encodes it in the original's format; **Restore Original** puts the game's texture back; **Export PNG...** saves it. Replaced textures are marked with `*`. The game's files are not changed: the edited copy goes in `<game>\mods`, which needs the HD Patch (or DCoTEHook) to take effect. Fonts are view only, and mod packs can't carry textures yet. See [commands.md](commands.md#textures) |
| **Home** | The start page: the project with **Install into Game**, **Export Mod Pack** and **Project Settings**, the next step to take, the state of the game folder and the scripts, what you changed (each count opens the screen that changes it), the project's commands (Extract Scripts, Build, Restore Originals, Verify Tool Chain), and the three areas with their screens |
| **Characters** | Pick a character to see everything about it: its model turning in 3D, every level and variant it appears in, its textures (double-click to replace one in Textures), its voice lines in the order the game plays them (double-click to play) and the scripts that name it (double-click to open). The Inspector links to Models, Sounds and Textures, and the Models screen links back |
| **Models** | The objects in each level's archive (props, doors, machinery, creatures), one at a time in 3D, with the same camera controls as Levels. View only; **Export glTF...** saves the object as a `.glb`. A skinned body shows up misshapen, because the bones are not read yet |

### Moving props

The props of a level (furniture, doors, lamps, crates) can be moved, turned and scaled in the **Levels** screen, as
in the Godot editor:

- Pick a prop by clicking it in the view, on the map or in the list. An object in the list moves all its items at
  once.
- **Q** select, **W** move, **E** turn, **R** scale, or the buttons at the left of the toolbar. Drag an arrow to move
  along it, the yellow square to slide over the floor, the ring to turn about the vertical, a cube to scale.
- Hold **Ctrl** while dragging, or turn on **Snap**, for steps of 10 cm, 15 degrees and 0.1.
- Or type the numbers in the bar under the view: how far it moved along the game's X, Y and Z (up) in metres, its
  turn in degrees and its scale.
- **Ctrl+Z** undoes, **Ctrl+Shift+Z** redoes, **Put Back** puts one prop where the game has it, and **Props > Put
  Back All** the whole level.

Each change is saved at once: the moved copy of the level goes to the game's mods folder (`dcotemod model move`),
where the HD Patch or DCoTEHook makes the game read it. The game's own files are not changed. Moved props show in
amber in the list and on the map. Start a New Game to see them. Whether the game moves or scales what a prop
collides with is not known yet.

### Script markers

The Levels screen reads the project's scripts of the open level and puts a see-through marker at every point they
make with `MakePoint(x, y, z)`, coloured by what the script does with it next:

| Marker | Colour | The point is used to |
|---|---|---|
| **Player** | green, standing | put the player there, move or glide them (`D_PlayerTeleport`, `D_PsSetStartPosition`, ...) |
| **Characters placed** | red, standing | put a character there: their spawn points (`TeleportToPosition`) |
| **Characters walk to** | orange | send a character there (`MoveToPosition`) |
| **Sounds** | blue | play a sound or a spoken line there |
| **Looked at** | yellow | turn a character or the camera to face it |
| **Named points** | purple | store it under a name for other scripts (`D_SetGlobalPoint`) |
| **Other points** | grey | anything else |

People markers are labelled with the character's name when the script names it. They are listed under **Markers** in
the tree (tick to hide a kind) and can be clicked in the view: the Inspector shows the point in metres and as the
script has it, and a button per script and line that uses it, which opens the script there. Points outside the
level's rooms (another part of the level, or offsets) are left out. Edit the numbers in the script to move a point;
the marker follows when the level is opened again.

### Projects

A project is one mod. It is a folder with a `project.dcotemod` file holding the mod's name, author, version and
description, and the project's own extracted scripts, sound notes, settings edits and difficulty tuning.

| Command | What it does |
|---|---|
| **Project > New Project** | Names a new mod and makes its folder |
| **Project > Open Project** / **Open Recent** | Opens another project. Unsaved scripts are offered for saving first |
| **Project > Save Project** | Saves the open scripts and the project file |
| **Project > Close Project** | Goes back to the project list, where you can make, open or remove projects |
| **Project > Project Settings** | The mod's name, version, author, description and attribution (credits), the game folder and the project folder |

Like Godot, the app starts at the project list, where you make, open or remove projects. A work folder from before
projects is put on the list as a project named after your last mod pack export (or "My Mod"); rename it in Project
Settings. Replaced sounds are written into the game
folder, so they are shared by every project. The mod pack export takes the mod's name, description and attribution from the project, and adds a list of the
changes it holds (scripts edited, settings changed, sounds replaced), which the launcher's Mods tab shows.

### Mod packs

**Project > Export Mod Pack** makes a [mod pack](mod-packs.md) from your work. A pack can hold:

- your changed scripts, saved as small find/replace edits rather than whole scripts
- your changed settings
- your replaced sounds

The pack is saved to `<game>\mods\ModPacks\<id>` (the game's mods folder, which other tools use too), where the HD Patch launcher's **Mods** tab lists it. Tick **Turn it on**
and the pack is enabled right away. **Project > Open Mod Packs Folder** opens that folder.

### Interface scale

The app follows Windows' display scaling (Settings > System > Display > Scale), as the Godot editor does: at 150% the
whole interface, its menus and dialogs are drawn half as large again, and the window opens at a size to match.
**Editor > Interface Scale** overrides it with a fixed size from 75% to 300%, or goes back to **Auto**. The choice is
saved with the other settings.

Settings are kept in `%APPDATA%\DCoTE Mod Studio\settings.cfg`. Version 0.1 kept them under `Godot\app_userdata`;
the app copies them over once.

## Things to know

- **Script changes need a new game.** A saved game holds the scripts that were running when it was saved, so loading a
  save does not show your edits. Start a New Game, or reach the level from the previous one.
- **Sound replacements apply at once.** They change files in `Pc Sound\` directly and don't need a build. Close the game
  first.
- **Settings changes reach the game through a mod pack.** The XMLs are inside the exe. Export a pack, tick it in the
  launcher, and press Play. `CoCHD.asi` loads it into the game.
- **Scripts are Windows-1252 text.** The editor reads and writes that encoding, so curly quotes and `£` signs in a few
  scripts survive editing.
- **Write access.** If the game is under `Program Files` and Windows refuses to let you write there, start the app as
  administrator for Install, Restore, sound replacement and Export Mod Pack.

## Look and feel

The app uses the Godot editor's own theme. Its styles, colours, icons and fonts are generated by the engine's
editor theme code, not drawn to look alike. `gui/assets/themes/editor_theme.tres` is a saved copy of the theme that
Godot 4.7.2 builds for itself. Regenerate it after a Godot update:

```powershell
.\gui\tools\export_editor_theme.ps1 -Godot "C:\...\Godot_v4.7.2-stable_mono_win64.exe"
```

The script works as follows:

1. It runs a self-contained copy of the editor at 100% scale, so your own editor settings are not touched.
2. The editor plugin in `gui/addons/editor_theme_export` saves the theme.
3. The plugin maps the app's few own style names (`EditorBackground`, `DockPanel`, `OutputLog` and so on) to the
   editor styles that play the same part.

The editor icons in `gui/assets/graphics/icons/godot/` are copied from Godot's source (MIT).

## Building

```powershell
.\build.ps1 -Godot "C:\...\Godot_v4.7.2-stable_mono_win64.exe"
```

The build needs:

- Godot 4.7, the standard or .NET editor (the app uses only GDScript). Use the main exe, not `_console.exe`.
- the matching Windows export templates (Editor → Manage Export Templates)

The build also writes `LICENSE-Godot.txt`, the engine's license and third-party notices, which must ship with the app.

To work on the app, open `gui/project.godot` in Godot 4.7. The layout follows Pixelorama's (a large Godot app):

| Folder | What is in it |
|---|---|
| `src/Main.tscn` | the window |
| `src/Autoload/` | `Global` (settings, paths, signals, the dcotemod runner) and `Workflow` (extract, build, install, run) |
| `src/UI/` | one scene per part: `TopMenuContainer`, `Docks`, `MainScreens`, `BottomPanel`, `Dialogs` |
| `src/Classes/` | `DcoteRunner`, which runs `dcotemod.exe` on a background thread |
| `assets/`, `addons/`, `tools/` | the theme, icons and helpers |

Keyboard shortcuts are input actions in Project Settings → Input Map.

### Command-line switches for testing

| Switch | Effect |
|---|---|
| `--set=game=…`, `--set=work=…`, `--set=dcotemod=…` | Store a setting |
| `--section=Sounds` | Open a main screen (Scripts, Sounds, Text, Settings, Difficulty, Levels, Textures, Models, Characters) |
| `--text=77 [--text-edit=words]` | Select a line on the Text screen (with `--section=Text`), and save new words into it |
| `--texture-file=Resources/Xbox/01_HOUSE.pc.xbd` | Open a file in the Textures screen (with `--section=Textures`) |
| `--model=01_HOUSE:5` | Open an archive's object in the Models screen (with `--section=Models`) |
| `--menu=0` | Click a top menu (0 Project, 1 Editor, 2 Help), to see where it opens; with `--screenshot` the picture is of the whole screen |
| `--level=01_house [--room=MORGUE]` | Open a level in the Levels screen, and select the first room whose name contains the text |
| `--textures=0`, `--lighting=1`, `--lightmaps=1`, `--objects=0`, `--wireframe=1` | Set the Levels screen's View options |
| `--open=src/scripts/…/x.hfs:120` | Open a script at a line |
| `--search=text` | Search all scripts |
| `--sound=05016` | Select a sound |
| `--sound=05016 --uses=1` | Select a sound and list the scripts that play it |
| `--sound-speaker="Player (Jack)"` | Show the voice lines a character says |
| `--sound-level=01_HOUSE` | Show the sounds of a level |
| `--task=verify` | Start Verify Tool Chain, to see the progress bar; with `--screenshot` the task is stopped when the app quits |
| `--tool=C:/path/dcotemod.exe` | Use another dcotemod.exe for this run only (the setting is not changed) |
| `--project=C:/path/folder` | Open this project for this run only (it is not remembered) |
| `--project-list=1` | Show the project list over the open project |
| `--bottom=0` | Start with the bottom panel closed |
| `--window-size=1500x1000` | Start with a smaller window (in pixels), to check that no screen is cut off |
| `--layout-check=1` | Print how wide each screen needs the window to be, and the widest controls on it |
| `--scale=1.5` | Use this interface scale instead of the saved or automatic one |
| `--dialog=ProjectSettings` | Open a dialog (ProjectSettings, About, ExportPack) or the Editor menu (`Editor`) |
| `--screenshot=out.png [--wait=6]` | Save a picture of the window after loading, then quit. With `--dialog`, the picture is of the whole screen, because dialogs and menus are separate windows |

Pass them after `--`, for example:

```powershell
DCoTEModStudio.exe -- --section=Settings
Godot_v4.7.2-stable_mono_win64.exe --path gui -- --section=Settings
```
