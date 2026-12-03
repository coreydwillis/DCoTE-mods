# DCoTE-mods

Documentation and Windows tools for modding **Call of Cthulhu: Dark Corners of the Earth** (2005, PC).

There are two tools:

- **DCoTE Mod Studio** (`DCoTEModStudio.exe`), a Windows app with sections for the game, scripts and sounds. See
  [docs/mod-studio.md](docs/mod-studio.md).
- **`dcotemod.exe`**, the command-line tool that does the work. The app runs it for every action, and you can also
  use it on its own. It does the following:
  - unpacks the game's level scripts into editable source
  - recompiles the scripts you change
  - rebuilds the script bundles
  - installs your changes, with a backup of the originals
  - puts the originals back when you want
  - replaces sounds, with a backup of the originals

With them you can change enemy behaviour, health and difficulty. You can also change level events, change which
sounds play, and replace sounds.

> **No game content is in this repository.** You need your own copy of the game (GOG, Steam or retail). The tools read
> your installed files on your machine; nothing from the game is committed here.

## Quick start

1. Build the tool. This needs the .NET 9 SDK.

   ```powershell
   .\build.ps1
   ```

   The result is `dist\dcotemod.exe`, a single file that runs without .NET installed. If Godot 4.4 is installed,
   the build also produces `dist\DCoTEModStudio.exe`. From there you can use the app, or follow the command-line
   steps below.

2. Unpack the scripts. This step takes about a minute and a half.

   ```powershell
   dist\dcotemod.exe extract --work work
   ```

3. Edit any `.hfs` file under `work\src\` in a text editor.
4. Rebuild the scripts you changed.

   ```powershell
   dist\dcotemod.exe build --work work
   ```

5. Install the rebuilt bundles. The originals are backed up first.

   ```powershell
   dist\dcotemod.exe install --work work
   ```

6. Play. To undo everything later:

   ```powershell
   dist\dcotemod.exe restore
   ```

If the game is under `Program Files`, run `install` and `restore` from an administrator terminal. The game folder is
found from the GOG and Steam registry entries; pass `--game "<folder>"` if it is somewhere else.

See [docs/getting-started.md](docs/getting-started.md) for the full workflow.

## Documentation

| Topic | |
|---|---|
| [Getting started](docs/getting-started.md) | install, extract, edit, build, install, restore |
| [DCoTE Mod Studio](docs/mod-studio.md) | the Windows app: sections, building it, testing switches |
| [Command reference](docs/commands.md) | every `dcotemod` command and option |
| [Game files](docs/game-files.md) | what is in the game folder and what each part is for |
| [Script bundles (.bat)](docs/formats/script-bundle.md) | the container format the game loads scripts from |
| [Compiled scripts (.bin)](docs/formats/script-bin.md) | header, value table, opcodes of the script VM |
| [The script language](docs/scripting.md) | syntax of the decompiled `.hfs` source, how scripts run |
| [Characters and spawning](docs/characters-and-spawning.md) | how levels create enemies and NPCs, and how to add more |
| [Difficulty](docs/difficulty.md) | difficulty settings scripts and per-character stats |
| [Sounds](docs/sounds.md) | how scripts refer to sound effects and music |
| [Roadmap](docs/roadmap.md) | what is known to work, what is still to be tried |

## Credits

The script tool chain (unbatcher, batcher, decompiler, compiler and the function table) is the work of
**[sucklead](https://github.com/sucklead)**, used under the MIT License. Much of what is documented here was first
worked out by sucklead and published at [dcotetools.sucklead.com](https://dcotetools.sucklead.com/). See
[CREDITS.md](CREDITS.md) for full attribution and the license notices. The app is built with the
[Godot Engine](https://godotengine.org) (MIT).

## License

The code and documentation written for this project are under the [MIT License](LICENSE). Third-party code under
`third_party/` keeps its own license; see [CREDITS.md](CREDITS.md).

Call of Cthulhu: Dark Corners of the Earth is a trademark of its owners. This project is not affiliated with or
endorsed by them.
