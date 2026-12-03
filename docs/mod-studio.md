# DCoTE Mod Studio (the GUI)

`DCoTEModStudio.exe` is a Windows app for the whole modding workflow. It is built with the
[Godot Engine](https://godotengine.org) (MIT), and its source is in `gui/`.

The app does no conversion work itself. Every action runs `dcotemod.exe`, the same command-line tool documented in
[commands.md](commands.md), and the app shows its output in the **Output** panel. Keep the two exes in the same
folder; `build.ps1` puts both in `dist\`.

## Sections

| Section | What it does |
|---|---|
| **Game** | Sets the game folder (Detect finds GOG and Steam installs), the work folder, and where `dcotemod.exe` is. Has buttons for Extract, Build, Install, Restore and Verify, and shows whether a backup exists and how many scripts you changed |
| **Scripts** | A file tree of every extracted script, with a name filter and a "changed only" view, and a search across all scripts. Opens a script in an editor with highlighting and line numbers. Ctrl+Space completes function names from the function table. Has Save, Build, and Build + Install |
| **Sounds** | Lists SFX, Voice or Music sounds, with a filter. You can play a sound, replace it with your own `.ogg` (the original is backed up), play the original or restore it, and find the scripts that play it (click one to open it) |
| Difficulty, Enemies, Levels, Settings XML | Planned; see [roadmap.md](roadmap.md) |

Settings are kept in `%APPDATA%\Godot\app_userdata\DCoTE Mod Studio\settings.cfg`.

## Things to know

- **Script changes need a new game.** A saved game holds the scripts that were running when it was saved, so
  loading a save does not show your edits. Start a New Game, or reach the level from the previous one.
- **Sound replacements apply at once.** They change files in `Pc Sound\` directly and don't need a build. Close
  the game first.
- **Scripts are Windows-1252 text.** The editor reads and writes that encoding, so curly quotes and `£` signs in a
  few scripts survive editing.
- **Write access.** If the game is under `Program Files` and Windows refuses to let you write there, start the app
  as administrator for Install, Restore and sound replacement.

## Building

```powershell
.\build.ps1                                     # finds Godot 4.4 under C:\Program Files\Godot*
.\build.ps1 -Godot "D:\Godot\Godot_v4.4.1-stable_win64_console.exe"
```

The build needs:

- the standard (non-.NET) Godot 4.4 editor
- its Windows export templates (Editor → Manage Export Templates)

The build also writes `LICENSE-Godot.txt`, the engine's license and third-party notices, which must ship with the
app.

To work on the app, open `gui/project.godot` in Godot 4.4. Each section is one script in `gui/sections/`, and the UI
is built in code. `runner.gd` runs `dcotemod.exe` on a background thread.

### Command-line switches for testing

| Switch | Effect |
|---|---|
| `--set=game=…`, `--set=work=…`, `--set=dcotemod=…` | Store a setting |
| `--section=Sounds` | Open a section |
| `--open=src/scripts/…/x.hfs:120` | Open a script at a line |
| `--search=text` | Search all scripts |
| `--sound=05016` | Select a sound |
| `--sound=05016 --uses=1` | Select a sound and list the scripts that play it |
| `--screenshot=out.png [--wait=6]` | Save a picture of the window after loading, then quit |

Pass them after `--`, for example:

```powershell
DCoTEModStudio.exe -- --section=Sounds
godot --path gui -- --section=Sounds
```
