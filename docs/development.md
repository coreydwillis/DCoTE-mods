# Development

> Build DCoTE Mod Studio and `dcotemod` from source, find your way around the repository, and test the Studio.

To contribute, see [CONTRIBUTING.md](../CONTRIBUTING.md).

## Build from source

**Before you begin**, install:

- the [.NET 9 SDK](https://dotnet.microsoft.com/download);
- for the Studio, [Godot 4.8](https://godotengine.org/download) (standard or .NET; the app uses only GDScript) and
  the export templates for your system (**Editor > Manage Export Templates**).

Run the build from the repository root. All build outputs go under `dist/`. Linux and macOS builds use `dist/linux/` and `dist/macos/`.

```powershell
.\build.ps1 -Godot "C:\path\to\Godot_v4.8-stable_win64.exe"
```

| Output | What it is |
|---|---|
| `dist\dcotemod.exe` | The command-line tool, a single file that runs without .NET installed |
| `dist\DCoTEModStudio.exe` | The Studio |
| `dist\DCoTEModStudio_Setup.exe` | Windows setup for Studio, its CLI and bundled files. Produced by a self-contained Windows GUI build |
| `dist\world-explorer\DCoTEWorldExplorer.exe` | The separate World Explorer app and its bundled reader |
| `dist\CREDITS.md`, license files | The notices that must ship with the tools, including `LICENSE-Godot.txt` |

Without `-Godot`, the script looks for a Godot editor in Program Files, Downloads and the `Godot 4.8` folder
on the desktop. It prefers an editor with matching Windows export templates. For a manually extracted editor,
point `-Godot` to the main executable inside the extracted folder. `-NoGui` builds only the command-line tool.

The [DCoTE Launcher](https://github.com/coreydwillis/DCotE-Launcher) build bundles this `dist` folder, so its setup
installs `dcotemod.exe` for the launcher's Mods page.

## Releases

One release has the files for Windows, macOS, and Linux. All of them are built on GitHub:

1. Change the version in `gui/project.godot`, `gui/export_presets.cfg`, and `src/DCoTEMod/DCoTEMod.csproj`, and merge to `main`.
2. Open [**Actions > Release**](https://github.com/coreydwillis/DCoTE-mods/actions/workflows/release.yml) and select
   **Run workflow**. It builds and tests every system, and makes a draft release with the files and their SHA-256.
3. Write the notes in the draft, then publish it.

`LAUNCHER_COMMIT` in [studio.yml](../.github/workflows/studio.yml) names the commit of the DCoTE Launcher that the Windows game
hook is built from. Change it to the newest launcher release first.

The files on your own computer come from `build.ps1`, and `packaging/package.ps1 -Out <folder>` collects them. Use those for
tests, not for releases.

| Part | Pattern |
|---|---|
| Title | `v<version> · DCoTE Mod Studio` |
| Windows setup | `DCoTE_Mod_Studio_<version>_Windows_Setup.exe` |
| Windows portable ZIP | `DCoTE_Mod_Studio_<version>_Windows_Portable.zip`, with the Studio and CLI files |
| World Explorer for Windows | `DCoTE_World_Explorer_<version>_Windows_Portable.zip` |
| macOS | `DCoTE_Mod_Studio_<version>_macOS.dmg` and `DCoTE_World_Explorer_<version>_macOS.dmg` |
| Linux | `DCoTE_Mod_Studio_<version>_Linux.tar.xz` and `DCoTE_World_Explorer_<version>_Linux.tar.xz` |
| SteamOS and Bazzite | `DCoTE_Mod_Studio_<version>_SteamOS_Bazzite.flatpak`. Add the version to `packaging/flatpak/*.metainfo.xml`. `packaging/flatpak/recomp.json` names the DCoTE Recomp in it |

Every file is named `<app>_<version>_<system>`, and has a `.sha256` file. Keep the names: **Check for Updates** looks for them. In the notes, link to [macOS and Linux](macos-linux.md).

Run `./tests/windows-setup.ps1 -Build .\dist` on Windows to exercise install, update, rollback, portable
migration, and uninstall in a temporary folder.
Run `./tests/world-explorer.ps1 -Explorer .\dist\world-explorer -GameCopy "<game copy>"` to verify the
Explorer build opens its viewers, rejects editing commands and leaves the game copy byte-identical.

## Repository layout

| Path | Contents |
|---|---|
| `src/DCoTEMod/` | The `dcotemod` command-line tool (C#, .NET 9) |
| `src/setup/` | Per-user Windows setup and installer packaging |
| `src/shared/` | Mod pack code shared with the DCoTE Launcher (`ModPacks.cs`, kept to C# 7.3) |
| `src/sucklead/` | Project files that build sucklead's tool chain on .NET 9 |
| `gui/` | DCoTE Mod Studio (Godot 4.8, GDScript) |
| `packs/` | The built-in mod packs, written as edits so they hold no game content |
| `data/` | Project data: the sound descriptions for the catalog, and the script functions sucklead's table lacks (`functiontable-extra.csv`, added to it at build time) |
| `docs/` | This documentation |
| `packaging/` | Puts the built apps into the files of a release, for each system |
| `tests/` | Tests for the setup, `dcotemod`, project files, and starting the apps |
| `third_party/sucklead/` | sucklead's MIT-licensed repositories, copied unchanged |

> [!NOTE]
> `src/shared/ModPacks.cs` is also compiled into the launcher, which builds with C# 7.3 on .NET Framework. After
> changing it, copy it to the launcher's `src/common/ModPacks.cs` and build the launcher.

When a launcher change affects the game at runtime, build the launcher first (`build.ps1 -HookOnly` is enough) and pass its checkout to Studio's
`build.ps1 -Hook`. Studio packages that same `CoCHD.asi` and the required notices. Controller, graphics and
diagnostics options belong to the launcher's settings file and do not need to be stored in a Studio project.

## Mod Studio

Open `gui/project.godot` in Godot 4.8. The layout follows Pixelorama's:

| Path | Contents |
|---|---|
| `src/Main.tscn` | The window |
| `src/Autoload/` | `Global` (settings, paths, signals, the dcotemod runner) and `Workflow` (extract, build, install, run) |
| `src/UI/` | One scene per part: `TopMenuContainer`, `Docks`, `MainScreens`, `BottomPanel`, `Dialogs` |
| `src/Classes/` | `DcoteRunner`, which runs `dcotemod.exe` on a background thread |
| `assets/`, `addons/`, `tools/` | The theme, icons and helpers |

Keyboard shortcuts are input actions in **Project Settings > Input Map**.

**To add a screen:** add its node under `MainScreen` in `Main.tscn`, add its name to the area in
`TopMenuContainer.gd` (`AREAS`) and `HomeScreen.gd`, and add any command that writes to the game to
`Workflow.writes_game`.

### Theme

The Studio uses the Godot editor's own theme. `gui/assets/themes/editor_theme.tres` is a saved copy of the theme
Godot 4.8 builds for itself. After a Godot update, regenerate it:

```powershell
.\gui\tools\export_editor_theme.ps1 -Godot "C:\...\Godot_v4.8-stable_win64.exe"
```

The script runs a separate copy of the editor at 100% scale, so your editor settings are untouched. The plugin in
`gui/addons/editor_theme_export` saves the theme and maps the app's own style names to the matching editor styles.
The icons in `gui/assets/graphics/icons/godot/` are copied from Godot's source (MIT).

### Godot updates

`.godot-version` holds the Godot version the Studio is built with. The **Godot watch** workflow
(`.github/workflows/godot-watch.yml`) runs every day and opens an issue:

- labelled `godot-update` when Godot publishes a newer stable release, with a checklist for moving to it;
- labelled `security` when Godot publishes a security advisory.

To run it now, open **Actions > Godot watch > Run workflow**. After moving to a new Godot version, update
`.godot-version` so the workflow stops reporting it.

> [!NOTE]
> GitHub pauses scheduled workflows after 60 days without a commit to the repository, and emails a warning first.
> Turn it back on from the **Actions** tab.

### Testing switches

The Studio takes switches after `--` for automated checks:

```powershell
DCoTEModStudio.exe -- --section=Settings
Godot_v4.8-stable_win64.exe --path gui -- --section=Settings
```

**General**

| Switch | Effect |
|---|---|
| `--set=game=...`, `--set=work=...`, `--set=dcotemod=...` | Store a setting |
| `--tool=C:/path/dcotemod.exe` | Use another `dcotemod.exe` for this run only |
| `--project=C:/path/folder` | Open a project for this run only |
| `--project-list=1` | Show the project list over the open project |
| `--section=Sounds` | Open a screen (Home, Scripts, Sounds, Text, Settings, Difficulty, Logs, Levels, Textures, Models, Characters, Lore) |
| `--game-dir=C:/path/folder` | Use a copy of the game for this run only, never saved |
| `--keep-game=1` | Open the project without putting its changes into the game |
| `--shared-dir=C:/path/folder` | Use another folder for the shared extraction, so a test run never replaces the real one |
| `--texture-scan=C:/path/scan.json` | Use a test texture scan, so a test run keeps the real one |
| `--no-auto-extract=1` | On the project list, do not start extracting the game's scripts by itself |
| `--explore=1\|workspace` | Turn Explore mode on, or open the workspace in it |
| `--filter-all=<words>` | Type the words in every screen's search and tick **Changed Only** (links should clear them) |
| `--new-project-after=C:/path/folder` | Make a new project in the folder after 35 seconds, then open the level again |
| `--task=verify` | Start a long task, to check the progress bar |
| `--record=1` | Open the recorder too |
| `--music-longest=1` | Show the longest music title in the player, to check it fits |
| `--logo=picture.png` | With `--dialog=ProjectSettings`, choose the picture as the logo |
| `--export-pack=1` | With `--dialog=ExportPack`, export after 3 seconds |
| `--bottom=0` | Start with the bottom panel closed |
| `--window-size=1500x1000` | Start with a smaller window |
| `--layout-check=1` | Print how wide each screen needs the window to be |
| `--scale=1.5` | Use this interface scale |
| `--menu=0` | Open a top menu (0 File, 1 View, 2 Project, 3 Editor, 4 Help) and print where it opens |
| `--dialog=ProjectSettings` | Open a dialog (ProjectSettings, About, ExportPack, EditorSettings) or the `Editor` menu |
| `--settings-tab=1` | With `--dialog=EditorSettings`, show a page (0 General, 1 Levels, 2 Scripts, 3 Assets) |
| `--lore=<id or name>` | Open Lore > Wiki on a page |
| `--update-check=1` | Check for updates at once and print the result |
| `--screenshot=out.png [--wait=6]` | Save a picture of the window (or of the dialog or menu) after loading, then quit |

**Screens**

| Switch | Effect |
|---|---|
| `--open=src/scripts/.../x.hfs:120` | Open a script at a line |
| `--search=text` | Search all scripts |
| `--sound=05016 [--uses=1]` | Select a sound, and list the scripts that play it |
| `--sound-speaker="Player (Jack)"`, `--sound-level=01_HOUSE` | Filter the Sounds screen |
| `--text=77 [--text-edit=words]` | Select a line on the Text screen, and save new words into it |
| `--link=<n>` | With `--open`: press the n-th link on the bar under the code |
| `--sound-sort=order` | Sort the Sounds screen by number |
| `--sound-picker=<level>\|1` | Open **Choose a Sound** for a level (1: any level) |
| `--picker-filter=<words> [--picker-all=1]` | Type in **Choose a Sound**'s filter, and tick **All Sounds** |
| `--texture-file=Resources/Xbox/01_HOUSE.pc.xbd` | Open a file on the Textures screen |
| `--texture-pick=<id>`, `--texture-category=<id>`, `--texture-user=<name>` | Pick a texture, a category, or a user filter on the Textures screen |
| `--texture-search=<text>` | Type in the Textures screen's search after 8 seconds |
| `--texture-all=1`, `--texture-details=1`, `--texture-thumb=<size>` | Tick **All Places** or **Details**, or start at a thumbnail size |
| `--menu-picture=1` | Open the Main Menu Picture on the Textures screen |
| `--model-character=<name>` | Show one character's models on the Models screen |
| `--model-shots=C:/path/folder` | Save a picture of each item in `common` |
| `--character-filter=<text>` | Type in the Characters screen's filter |
| `--model=01_HOUSE:5` | Open an object on the Models screen (`common:1` is the weapons) |
| `--character=Policeman [--char-tab=4]` | Open a character on one of its tabs (0 Textures to 4 Spawns) |
| `--logs=on\|windows\|copy` | Turn the game's log on, print Windows' reports, or print the crash report |
| `--scroll=600` | Scroll the Home screen |

**Levels**

| Switch | Effect |
|---|---|
| `--level=01_house [--room=MORGUE]` | Open a level, and select the first room whose name contains the text |
| `--prop=3.1231`, `--props=R31.0,R31.1` | Select a prop, item, room part or copy, or several |
| `--textures=0`, `--lighting=1`, `--lightmaps=1`, `--objects=0`, `--wireframe=1`, `--markers=0`, `--collision=1` | Set the View options |
| `--marker-move=X,Y,Z` | Move the selected marker by metres |
| `--marker-back=1` | After a marker test move, put the marker back and print its state |
| `--prop-move=X,Y,Z,TURN,SCALE` | With `--prop`: move, turn and scale the picked prop |
| `--prop-drag=x\|ring\|scale` | With `--prop`: drag a handle with the mouse |
| `--piece=first\|<id> [--piece-move=X,Y,Z,TURN] [--piece-remove=1] [--piece-back=1]` | Pick a loose collision piece, then move, remove or restore it |
| `--view-axis=top\|front\|right\|ortho` | Switch to an axis view or the orthographic view |
| `--keep=1` | With `--test-add=shape`: keep the added shape instead of removing it at the end |
| `--then-group=<text>` | With `--then`: act on the added group whose main script contains the text |
| `--bookmark-test=1` | Keep a camera bookmark, look elsewhere, return and print whether the view matches |
| `--menu-button=Add` | Open a toolbar menu and save its picture (`long-list`: a 300-item dropdown) |
| `--test-add=dup\|spawn\|sound:<rel>\|player\|look\|path\|stored\|glance` | Run an Add menu item and confirm it |
| `--test-add=shape:box` | Add a collision shape (box, cylinder, ramp, panel) and select it |
| `--test-add=pick:4.62` | Add a copy of an object or item where the view looks |
| `--test-add=bodies:<s>` | Bodies After Death on the open level only (0 never fade, -1 the game's way), and print the names it watches |
| `--bodies=<s>` | With `--section=Settings`, set Bodies After Death for every level and print each level's script |
| `--test-add=spawn-open [--open-list=2]` | Open the Character Spawn dialog (or `sound-open`) and save its picture |
| `--add-filter=<words> [--add-others=1]` | With `--test-add=spawn` or `spawn-open`: filter the character list, with the other levels' characters |
| `--add-pick=<row>` | With `--add-filter`: click that row of the character list |
| `--add-hunt=1` | With `--add-filter`: tick **Hunts the Player** and **Can't Be Hurt** |
| `--add-like=<row>` | With `--add-filter`: choose that **Behaves like** row, 0 for nobody |
| `--drop=1\|list` | With `--prop`: **Drop Selected to the Floor** on the picked prop and print its move before and after; `list` prints furniture-sized ids instead |
| `--floor-at=x,y,z;x,y,z` | With `--prop`: print the floor under each point, in centimetres |
| `--add-weapon=<name>` | With `--add-filter`: choose that weapon, such as `shotgundouble` |
| `--add-wait=<s>` | With `--test-add`: how long the dialog stays open before OK (default 4) |
| `--test-add=tweak:<name>[:off]` | Turn hunting and can't be hurt on (or off) for one of the level's characters |
| `--then=change\|dup\|remove\|removeall` | After `--test-add`, change, duplicate or remove the added item, or remove everything added |
| `--refs-test=1\|undo` | Remove the selected prop, turning off the script lines that name it, then optionally undo |
| `--map-strip=1`, `--map-test=1`, `--map-drag=DX,DY` | Test the map's controls, presets and resizing |
| `--narrow-toolbar=1` | Show the toolbar as on a small screen |

**Lore**

| Switch | Effect |
|---|---|
| `--lore-follow=<link>` | With `--lore`: follow one of the page's links once the screens are up |
| `--lore-plain=1`, `--lore-edition=1` | Turn **Newspaper** off, or turn **Full Edition** on |
| `--lore-scroll=<0 to 1>` | Scroll down the page or the paper, 1 being the end |
| `--lore-dump=out.txt` | Save the page's BBCode |
| `--lore-pose=<name>`, `--lore-turn=<radians>`, `--lore-statue=<n>` | Show the portrait in another pose, held at one turn, or another statue |

**Script editor**

| Switch | Effect |
|---|---|
| `--diff-test=1\|revert` | With `--open`, change lines, print the changes from the game's script, and optionally put them back |
| `--lint-test=1` | With `--open`, add one line per kind of mistake and print what the checker finds |
| `--snippet-test=<i>,<line>` | With `--open`, insert safety snippet i around a line and print the result |

## Related

- [CONTRIBUTING.md](../CONTRIBUTING.md)
- [Mod Studio overview](mod-studio.md)
- [Credits](../CREDITS.md)
