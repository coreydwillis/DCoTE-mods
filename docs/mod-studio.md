# Mod Studio overview

> DCoTE Mod Studio is an app for the whole modding workflow on Windows, macOS, and Linux, laid out like the Godot editor.

The Studio does no conversion work itself. Every action runs `dcotemod`, and the tool's output appears in the
**Output** panel. On Windows, keep `DCoTEModStudio.exe` and `dcotemod.exe` in the same folder. A dcotemod chosen in
**Project > Project Settings** is used only while it is no older than the Studio: after an update, the Studio goes back
to the dcotemod that came with it and says so in **Output**.

## Getting started

1. Select **File > New Project**, then name and describe your mod.
2. Wait a few seconds while the project copies the game's scripts. The game's scripts are extracted only once, by the project list: when the Studio finds the game and they aren't extracted yet, it starts by itself and shows a progress bar under **Game Scripts**. Projects can't be created or opened until it is done. The extracted copy is kept read-only in `shared-scripts` in the [Studio's data folder](#editor-settings). Every project gets its own copy as it opens, in the background, and changes only its copy. **Extract Again** on the project list extracts them again if they seem wrong. **Project > Reset Scripts to the Game's** copies them into a project fresh, and loses that project's script changes.
3. Make your changes on any screen.
4. Select **Run** (F5) to build, install and start the game.
5. Start a **New Game** to see script and prop changes.

For the full walkthrough, see [Getting started](getting-started.md).

## The window

![The Home screen of a project, with its next step and status](images/home.png)

| Area | What it holds |
|---|---|
| Menus (title bar, left) | **File**, **View**, **Project**, **Editor** and **Help**. See [Menus](#menus) |
| Areas (title bar, middle) | **Home** and the four areas, **World**, **Lore**, **Assets** and **Logic**. The open area's screens are the tabs under the title bar |
| Run bar (title bar, right) | **Explore** turns [Explore mode](#explore-mode) on and off. **Build** (Alt+B), **Run** (F5) and **Stop** (F8) |
| FileSystem dock (left) | The extracted scripts and the game's sounds. Shown on the Scripts and Sounds screens. `*` marks a changed script |
| Inspector dock (right) | The properties and actions of what is selected |
| Bottom panel | **Output** and **Search Results** (Ctrl+J). A progress bar shows the running task's step |

Anything you changed looks the same on every screen: amber text on a faint amber band. Most lists have a
**Changed Only** or **Replaced Only** box to show just those.

A link to another screen, such as a texture on a Lore page or a character's voice lines, clears that screen's
search and filters first, so what it opens is never hidden by a filter you set earlier.

## Screens

| Area | Screen | Shortcut | Use it to | Guide |
|---|---|---|---|---|
| | **Home** | Ctrl+F1 | See the project's state and changes, follow the step-by-step guide, run project commands | |
| World | **Levels** | Ctrl+F2 | View a level in 3D, move props, add things, edit collision | [Levels](studio/levels.md) |
| World | **Models** | Ctrl+F3 | View and export any object in 3D | [Models and characters](studio/models-and-characters.md) |
| Lore | **Wiki** | Ctrl+F11 | Read about the game's people, places and events, linked to the rest of the Studio | [Lore](studio/lore.md) |
| Lore | **Characters** | Ctrl+F4 | See a character's model, levels, textures, voice lines and spawns | [Models and characters](studio/models-and-characters.md#characters) |
| Assets | **Textures** | Ctrl+F5 | View and replace textures | [Assets](studio/assets.md#textures) |
| Assets | **Sounds** | Ctrl+F6 | Play, replace and record sounds | [Assets](studio/assets.md#sounds) |
| Assets | **Text** | Ctrl+F7 | Edit subtitles and on-screen text | [Assets](studio/assets.md#text) |
| Assets | **Shaders** | | Read shaders and change their constants | [Assets](studio/assets.md#shaders) |
| Logic | **Scripts** | Ctrl+F8 | Edit the level scripts | [Scripts](studio/scripts.md) |
| Logic | **Settings** | Ctrl+F9 | Change values in the game's settings XMLs | [Logic](studio/logic.md#settings) |
| Logic | **Difficulty** | Ctrl+F10 | Tune difficulty values and tuning tables | [Logic](studio/logic.md#difficulty) |
| Logic | **Logs** | | Read the game's log and crash reports | [Logic](studio/logic.md#logs) |

An area opens on the screen it showed last.

## Menus

| Menu | Commands |
|---|---|
| **File** | New, open and recent projects; **Explore the Game**; save and close the project; import and export mod packs; open the game, project and mod packs folders; quit |
| **View** | Explore mode, the bottom panel, a screenshot, full screen, interface scale |
| **Project** | Project settings; extract, build, install, run and stop; restore originals and reset the game; verify the tool chain |
| **Editor** | Editor Settings, the editor's data folder |
| **Help** | **Help for This Screen** (F1), **Getting Started**, **Online Documentation**, **Script Language Reference**, **Report a Bug**, **Check for Updates...**, **About DCoTE Mod Studio** |

## Projects

A project is one mod: a folder with a `project.dcotemod` file (name, author, version, description, attribution, AI usage) and
the project's extracted scripts, sound notes, settings edits and difficulty tuning.

**Logo.** Choose a logo in **Project > Project Settings**: a PNG or JPEG picture, square or near square, 64 x 64 to
512 x 512 pixels and at most 512 KB. It is copied into the project folder, shown in the project list and on **Home**,
and goes into the mod pack on export. See [Logo](mod-packs.md#logo).

| Command | What it does |
|---|---|
| **File > New Project** | Creates a mod and its folder |
| **File > Open Project**, **Open Recent** | Opens another project, offering to save open scripts first |
| **File > Save Project** | Saves the open scripts and the project file |
| **File > Close Project** | Returns to the project list |
| **Project > Project Settings** | The mod's name, version, author, description, attribution, logo and AI usage, the game folder and the project folder |
| **Project > Reset Game to Original** | Undoes everything the project changed in the game. The project's own files are kept |

**Each project has its own game.** A new project starts from the game as it shipped. When you open another project,
the Studio keeps the current project's changes in its `game-state` folder, resets the game, and puts the opened
project's changes back (`dcotemod state switch`). Only files dcotemod wrote are touched; mod packs, Vortex installs
and DCoTEHook stay.

> [!NOTE]
> The `game-state` folder holds edited copies of the game's files. Keep it on your computer and share your work as a
> [mod pack](mod-packs.md) instead.

## Restore originals

**Restore Originals** on **Home** sets the project's changes aside and puts the game back as it shipped. **Put My
Changes Back**, or **Install**, returns them. Files in the `mods` folder that no project or pack made (an older
Studio, another tool) are listed on **Home** separately, where you can show them or move them to the Recycle Bin (the Trash on macOS and Linux).

## Explore mode

Explore mode is for looking at the game with nothing to edit and nothing changed.

- **File > Explore the Game** (or **Explore the Game** on the project list) opens it without a project. Its scripts
  are extracted once into a workspace of its own.
- In a project, **Explore** in the title bar (or **View > Explore Mode**) turns it on and off.

In Explore mode the Logic screens, the run bar and the Project menu are hidden, every screen is view only, and
Levels opens lit as in the game. View options and Editor Settings still work.

## The game hook

The game reads your changes from its `mods` folder only through a hook: the DCoTE Launcher's
`Engine\scripts\CoCHD.asi`, loaded by the ASI loader (`Engine\dinput8.dll`). The Studio carries its own copy of
the hook, so a fix to the hook comes with the Studio. This is only for Windows. On macOS and Linux, the game reads the folder by itself.

- **Run** updates an older hook in the game before it starts the game, and says so in **Output**. The old one is
  kept as `CoCHD.asi.bak`.
- **Home** shows the hook's state. When the game has none, or a different one, click it to install the Studio's.
- A hook newer than the Studio's is kept.

> [!NOTE]
> Without the hook (or sucklead's DCoTEHook), the game runs its own scripts and ignores the mods folder.

## Editor Settings

![Editor Settings, General page](images/editor-settings.png)

**Editor > Editor Settings** holds the app's choices for every project. They are saved in
`settings.cfg` in the Studio's data folder, which **Editor > Open Editor Data Folder** opens:

| System | Data folder |
|---|---|
| Windows | `%APPDATA%\DCoTE Mod Studio` |
| macOS | `~/Library/Application Support/DCoTE Mod Studio` |
| Linux | `~/.local/share/DCoTE Mod Studio` |

| Page | Settings |
|---|---|
| **General** | Startup (project list or last project), reopen the last screen, update checks, interface scale, the music player, confirmation before putting everything back |
| **Levels** | What **View** shows when a level opens, the FPS counter, quality, the map's corner and size, remembering the camera, fly and look speeds, the script check when removing, snap and its steps |
| **Scripts** | Font size, indent, minimap, wrapping, closing brackets, visible whitespace, mistake checking, change marks |
| **Assets** | The default replacement texture size, playing a sound when picked |

**Music player.** The status bar plays the game's own music in a random order, straight from the game folder. Use
**Back** (the start of the track, or the track before), **Play/Pause**, **Stop** and **Next**. The music pauses
while the game runs or a sound plays. Turn the player off in **Editor Settings > General**.

**Interface scale.** The app follows your system's display scaling. **View > Interface Scale** sets a fixed scale from
75% to 300%, or **Auto**.

## Tips

- Hover over any button for what it does.
- When the game crashes, open **Logs**. See [Logs](studio/logic.md#logs).
- Scripts are Windows-1252 text. The editor keeps that encoding, so special characters in a few scripts survive.
- **Run** and **Install** write your settings changes to `mods\Settings`, which the game reads in place of the XMLs inside its exe.

## Related

- [Getting started](getting-started.md)
- [Command reference](commands.md)
- [Development](development.md#mod-studio): building the Studio, its source layout and its testing switches
