# DCoTE-mods

Modding tools and documentation for **Call of Cthulhu: Dark Corners of the Earth** (2005, PC).

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Platform: Windows](https://img.shields.io/badge/platform-Windows-lightgrey.svg)
![.NET 9](https://img.shields.io/badge/.NET-9-512bd4.svg)
![Godot 4.7](https://img.shields.io/badge/Godot-4.7-478cbf.svg)

DCoTE-mods lets you change how the game plays and sounds. You can edit the level scripts, tune difficulty and enemy
behaviour, change weapons and items, replace sounds, view the levels in 3D, and share your changes as mod packs. The
tools work on the copy of the game you own, and this repository contains none of the game's content.

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Getting started](#getting-started)
- [Documentation](#documentation)
- [Project layout](#project-layout)
- [Contributing](#contributing)
- [About AI](#about-ai)
- [Credits](#credits)
- [License](#license)

## Features

The project has two programs. **DCoTE Mod Studio** is a Windows app laid out like the Godot editor. **`dcotemod`** is
the command-line tool that does the work. The app runs it for every action, and you can also use it on its own.

| Area | What you can do |
|---|---|
| **Scripts** | Unpack every level script into editable source, edit it with completion, search and a checker for mistakes the compiler takes silently, recompile only what changed, and install the result with an automatic backup of the originals |
| **Levels** | Fly through every level in 3D, lit as in the game. Move, turn, scale, remove and copy props, with the game's names on doors, pickups and save points; add characters, sounds and teleports; see where the scripts place things and the spots the player can use; add collision boxes and cut openings in the collision. Export levels and objects to glTF for Blender |
| **Models and characters** | Every prop and character of every level in 3D, with their textures, voice lines and the levels they appear in |
| **Textures** | View and replace any texture of the levels, objects, menus and fonts, at the game's size or larger |
| **Sounds** | Browse, play and replace any sound effect, voice line or music track, or record a voice line over the original. Replace with a WAV, MP3, FLAC, M4A, WMA, AIFF or Ogg file: it is converted to the game's format for you. The [sound catalog](docs/sound-catalog/README.md) lists every sound |
| **Text** | Edit any subtitle, note, item name or menu text |
| **Difficulty** | Tune the player's damage on each difficulty, the health, aim, dodging and courage of each enemy class, and the AI's senses, or apply a preset such as Mythos+ or Story |
| **Settings** | Change any of about 5,000 values in the 25 settings XMLs built into the game's exe: weapon damage, magazine sizes, ammo capacity, pickups, AI speeds, god mode and more |
| **Logs** | Read the game's log live while it runs, keep each run, and get a crash report that names the scripts and files involved |
| **Explore mode** | Look at everything the game has, with nothing to edit and nothing changed, no project needed |
| **Projects** | Each mod is a project with its own copy of the game's changes: switching projects swaps them, and a new project starts from the game as it shipped |
| **Mod packs** | Bundle script edits, settings, sounds, textures, text, moved props and collision into a pack that holds no game content. The [HD Patch launcher](https://github.com/coreydwillis/CoC-DCotE-HD-Patch) lists packs on its Mods tab and applies them when you press Play |

## Requirements

- Windows 10 or 11.
- Call of Cthulhu: Dark Corners of the Earth (GOG, Steam or retail). The game folder is found from the GOG and Steam
  registry entries; pass `--game "<folder>"` if yours is somewhere else.
- To build from source: the [.NET 9 SDK](https://dotnet.microsoft.com/download), and for the app,
  [Godot 4.7 .NET](https://godotengine.org/download) with its export templates installed.
- To play mod packs: the [CoC DCoTE HD Patch](https://github.com/coreydwillis/CoC-DCotE-HD-Patch).

## Getting started

### Build

```powershell
.\build.ps1 -Godot "C:\path\to\Godot_v4.7.2-stable_mono_win64.exe"
```

This writes `dist\dcotemod.exe`, a single file that runs without .NET installed, and `dist\DCoTEModStudio.exe`.
Without `-Godot`, the script looks for Godot in the usual places; `-NoGui` builds only the command-line tool.

### Use the app

1. Start `DCoTEModStudio.exe` and set the game folder in **Project > Project Settings**.
2. Press **Extract Scripts**. This takes about a minute and a half.
3. Edit scripts, tune the difficulty, change settings or replace sounds.
4. Press **Run** (F5) to build, install and start the game, or use **Project > Export Mod Pack** to share your work.

See [docs/mod-studio.md](docs/mod-studio.md) for a tour of the app.

### Use the command line

```powershell
dist\dcotemod.exe extract --work work                   # unpack and decompile the scripts
dist\dcotemod.exe tune preset mythos-plus --work work   # or edit work\src\**\*.hfs by hand
dist\dcotemod.exe build --work work                     # recompile what changed
dist\dcotemod.exe install --work work                   # back up the originals and install
dist\dcotemod.exe restore                               # put the originals back
```

If the game is under `Program Files`, run `install` and `restore` from an administrator terminal. Script changes need
a new game, because a saved game keeps the scripts that were running when it was saved.

See [docs/getting-started.md](docs/getting-started.md) for the full workflow and
[docs/commands.md](docs/commands.md) for every command.

## Documentation

| Guide | |
|---|---|
| [Getting started](docs/getting-started.md) | Install, extract, edit, build, install and restore |
| [DCoTE Mod Studio](docs/mod-studio.md) | The app: layout, screens, building it, testing switches |
| [Command reference](docs/commands.md) | Every `dcotemod` command and option |
| [Mod packs](docs/mod-packs.md) | The pack format, and how the launcher and the game use packs |

| Reference | |
|---|---|
| [Game files](docs/game-files.md) | What is in the game folder and what each part is for |
| [The script language](docs/scripting.md) | The syntax of the decompiled `.hfs` source and how scripts run |
| [Making scripts safe to change](docs/safety.md) | Checks for killable characters and removed objects, the Studio's safety snippets and script checker |
| [Difficulty](docs/difficulty.md) | Where difficulty is decided, the enemy stat keys, and the tuning presets |
| [Characters and spawning](docs/characters-and-spawning.md) | How levels create enemies and NPCs, and how to add more |
| [Sounds](docs/sounds.md) | How scripts refer to sound effects and music, and converting audio to replace them |
| [Sound catalog](docs/sound-catalog/README.md) | Every sound file with its length, format, sound banks, the scripts that play it and its description |
| [Script bundles (.bat)](docs/formats/script-bundle.md) | The container the game loads scripts from |
| [Compiled scripts (.bin)](docs/formats/script-bin.md) | The header, value table and opcodes of the script VM |
| [Levels and objects (.naf, .xbd)](docs/formats/levels-and-objects.md) | Level geometry, props, vertex layouts and textures |
| [Text tables (LNGC, LNGL)](docs/formats/language-tables.md) | Subtitles and on-screen text, and how voice lines are named |
| [Roadmap](docs/roadmap.md) | What is known to work and what is still to be tried |

## Project layout

| Path | Contents |
|---|---|
| `src/DCoTEMod/` | The `dcotemod` command-line tool (C#, .NET 9) |
| `src/shared/` | Mod pack code shared with the HD Patch launcher |
| `src/sucklead/` | Project files that build sucklead's tool chain on .NET 9 |
| `gui/` | DCoTE Mod Studio (Godot 4.7, GDScript) |
| `packs/` | Example mod packs, written as edits so they contain no game content |
| `third_party/sucklead/` | sucklead's MIT-licensed repositories, copied unchanged |
| `docs/` | Guides and file format references |

## Contributing

Issues and pull requests are welcome. Two rules apply to everything in this repository:

- **No game content.** Don't commit files from the game, decompiled game scripts, converted models or textures, or
  long extracts from any of them. Writing about how the game works is fine, and so are short identifiers such as
  function names, global names, file names and numbers.
- **Respect licenses.** Code from other projects comes in only under a license that allows it, with its notice kept.
  Projects without a license are linked and credited, not copied.

See [docs/README.md](docs/README.md) for more.

## About AI

The tools in this repository (the command-line tool, the Mod Studio and the format notes) were written with the help
of an AI coding assistant, Claude, working under the maintainer's direction and review. The tools are for people
making their own mods: the scripts, sounds, recordings, textures and text you put into a mod are meant to be your own
human-made work. Please say so in your mod's description if you used AI to make any of its content.

## Credits

The script tool chain (unbatcher, batcher, decompiler, compiler and function table) is the work of
**[sucklead](https://github.com/sucklead)**, used under the MIT License. Much of what is documented here was first
worked out by sucklead and published at [dcotetools.sucklead.com](https://dcotetools.sucklead.com/).
**[Trololp](https://github.com/Trololp)**'s [COC_DCoTE_export](https://github.com/Trololp/COC_DCoTE_export) first
described the level and object formats. The app is built with the [Godot Engine](https://godotengine.org) (MIT) and
uses the Godot editor's theme, icons and fonts. See [CREDITS.md](CREDITS.md) for full attribution and license notices.

## License

The code and documentation written for this project are under the [MIT License](LICENSE). Third-party code keeps its
own license; see [CREDITS.md](CREDITS.md).

Call of Cthulhu: Dark Corners of the Earth is a trademark of its owners. This project is not affiliated with or
endorsed by them.
