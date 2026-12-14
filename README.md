<p align="center">
  <img src="gui/assets/graphics/icon.svg" alt="DCoTE Mod Studio logo" width="128" height="128">
</p>

<h1 align="center">DCoTE Mod Studio</h1>

<p align="center">
  Modding tools and documentation for Call of Cthulhu: Dark Corners of the Earth (2005, PC).
</p>

<p align="center">
  <a href="https://github.com/coreydwillis/DCoTE-mods/releases/latest"><img src="https://img.shields.io/github/v/release/coreydwillis/DCoTE-mods?label=release" alt="Latest release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="License: MIT"></a>
  <img src="https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux-0078d4" alt="Platforms: Windows, macOS, and Linux">
  <img src="https://img.shields.io/badge/.NET-9-512bd4" alt=".NET 9">
  <img src="https://img.shields.io/badge/Godot-4.8-478cbf" alt="Godot 4.8">
</p>

<img width="3087" height="1847" alt="DCoTEModStudio_VBlZQ6QFFB" src="https://github.com/user-attachments/assets/df1efc2d-49e6-4392-949b-d32be23f0c22" />

DCoTE Mod Studio lets you change how the game plays, looks and sounds, and share your changes as mod packs. The tools work
on the copy of the game you own. This repository contains none of the game's files; the screenshots in the docs show
the game only to explain the tools.

Mods made with DCoTE Mod Studio are played with the [Dark Corners of the Earth Launcher](https://github.com/coreydwillis/DCotE-Launcher),
which lists mod packs on its **Mods** page and applies them when you select **Play**.

## Feature Spotlight: Bodies After Death

Give the aftermath of a fight time to stay on screen. In **Logic > Settings > Game Settings > Bodies After Death**,
keep bodies visible for **1, 5, or 15 minutes**, keep them until the level unloads with **Never Fade**, or restore
the original timing. The GOG hook handles both ordinary combat deaths and scripted death fades. Pick a policy for
your project and share it in a mod pack, or follow your launcher’s setting.

[Bodies After Death guide](docs/studio/logic.md#bodies-after-death) · [How the fix works](docs/research.md#bodies-after-death)

## Features

**Mod Studio** is the editor for creating mods, for Windows, macOS, and Linux.
**World Explorer** is a separate portable app for browsing levels, characters, and other game assets.
**`dcotemod`** is the command-line tool used by the Studio, and you can run it on its own.

| Area | What you can do |
|---|---|
| **Scripts** | Unpack every level script into editable source, edit it with completion and a checker for mistakes the compiler accepts silently, and rebuild only what changed |
| **Levels** | Fly through every level in 3D, lit as in the game. Move, copy and remove props; add characters, sounds, use points and collision; see where the scripts place things. Export to glTF |
| **Models and characters** | Every prop and character in 3D, with their textures, voice lines, scripts and spawns |
| **Textures** | View and replace any texture, at the game's size or larger |
| **Sounds** | Play, replace or record over any sound, voice line or music track, from any common audio format |
| **Text** | Edit any subtitle, note, item name or menu line |
| **Shaders** | Read the game's shaders and change their built-in colours and numbers |
| **Difficulty** | Tune player damage, enemy health, aim and senses, or apply a preset; reshape fall damage, recoil and aiming curves |
| **Settings** | Change any of about 5,000 values in the settings built into the game's exe |
| **Logs** | Read the game's log live, inspect crash reports, and see which mod files the game opened |
| **Projects** | Keep each mod's changes separate; switching projects swaps them in the game |
| **Mod packs** | Bundle your changes into a pack that holds no game content, for the launcher's Mods page |

## Get started

**Before you begin**, install the game and the [launcher](https://github.com/coreydwillis/DCotE-Launcher). Its
setup also installs `dcotemod.exe` for the launcher. These steps are for Windows.

1. Download and run `DCoTE_Mod_Studio_<version>_Windows_Setup.exe` from the [latest release](https://github.com/coreydwillis/DCoTE-mods/releases/latest).
   To use it without installing, extract the portable ZIP and run `DCoTEModStudio.exe`. On a Mac or a Linux PC, see [macOS and Linux](docs/macos-linux.md). To build from source, see [Development](docs/development.md#build-from-source).
2. Open DCoTE Mod Studio and select **File > New Project**.
3. Wait a few seconds while the project copies the game's scripts. The first start also extracts them once (a minute or two).
4. Make a change, then select **Run** (F5) and start a new game.
5. Select **Project > Export Mod Pack** to share it.

See [Getting started](docs/getting-started.md) for the full walkthrough, including the command line.

## Documentation

The full documentation is in [docs/](docs/README.md).

| Start here | |
|---|---|
| [Getting started](docs/getting-started.md) | Set up, make a first mod, and how mods reach the game |
| [Mod Studio overview](docs/mod-studio.md) | The window, screens, projects and settings |
| [Command reference](docs/commands.md) | Every `dcotemod` command |
| [Mod packs](docs/mod-packs.md) | Sharing mods, and the pack format |
| [Roadmap](docs/roadmap.md) | What works and what comes next |
| [macOS and Linux](docs/macos-linux.md) | Install and play there, and what's different from Windows |
| [Known issues](docs/known-issues.md) | Reported bugs and links to their GitHub issues |

## Contributing

Issues and pull requests are welcome. Every change to `main` goes through a reviewed pull request. See
[CONTRIBUTING.md](CONTRIBUTING.md) for how to report a bug, submit a change, and the two rules that apply to
everything here: **no game content**, and **respect licenses**.

## About AI

The tools in this repository were written with the help of AI coding assistants, under the maintainer's direction and
review. The tools are for people making their own mods: the scripts, sounds, recordings, textures and
text you put into a mod are meant to be your own work. If you used AI to make any of your mod's content, please say so
in its description.

## Credits

The script tool chain (unbatcher, batcher, decompiler, compiler and function table) is the work of
**[sucklead](https://github.com/sucklead)**, used under the MIT License. Much of what is documented here was first
worked out by sucklead and published at [dcotetools.sucklead.com](https://dcotetools.sucklead.com/).
**[Trololp](https://github.com/Trololp)**'s [COC_DCoTE_export](https://github.com/Trololp/COC_DCoTE_export) first
described the level and object formats. The Studio is built with the [Godot Engine](https://godotengine.org) (MIT)
and uses the Godot editor's theme, icons and fonts. See [CREDITS.md](CREDITS.md) for full attribution and license
notices.

## License

The code and documentation written for this project are under the [MIT License](LICENSE). The files in `templates/`
are under [MIT No Attribution](templates/LICENSE), so mods can use them without credit. Third-party code keeps its
own license; see [CREDITS.md](CREDITS.md).

Call of Cthulhu: Dark Corners of the Earth is a trademark of its owners. This project is not affiliated with or
endorsed by them.
