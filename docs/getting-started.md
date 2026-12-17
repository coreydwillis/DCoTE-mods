# Getting started

> Set up the tools, make your first mod, and see it in the game.

DCoTE Mod Studio comes as two programs. **The Studio** (`DCoTEModStudio.exe`) is the app most people use. **`dcotemod`**
(`dcotemod.exe`) is the command-line tool that does the work; the Studio runs it for every action, and you can also
use it on its own. Both work on the copy of the game you own.

This page is for Windows. The steps in the Studio are the same on a Mac or a Linux PC. See [macOS and Linux](macos-linux.md) to
install it there.

## Before you begin

You need:

- Windows 10 or 11 (64-bit).
- Call of Cthulhu: Dark Corners of the Earth for PC (GOG, Steam or retail).
- The [Dark Corners of the Earth Launcher](https://github.com/coreydwillis/DCotE-Launcher), installed into the game. Most
  changes reach the game through the `mods` folder, which the launcher's game hook makes the game read. See
  [How mods reach the game](#how-mods-reach-the-game).
- DCoTE Mod Studio, installed with `DCoTE_Mod_Studio_<version>_Windows_Setup.exe` from the latest
  [release](https://github.com/coreydwillis/DCoTE-mods/releases/latest). Setup installs Studio and its command-line tool together.
  To use it without installing, extract the portable ZIP. To build from source, see [Development](development.md#build-from-source).

> [!NOTE]
> If the game is under `Program Files`, Windows may refuse writes to its folder. Start the Studio (or your terminal)
> as administrator for installing scripts, replacing sounds and exporting mod packs.

## Update or uninstall Studio

Select **Help > Check for Updates** to find new releases. Close Studio, run the new
`DCoTE_Mod_Studio_<version>_Windows_Setup.exe`, and select **Update**. Setup finds the registered installation.
To update a copy you previously extracted from a ZIP, browse to its folder on your first run of setup.

Setup installs for your Windows account and can add Start menu and desktop shortcuts. To remove Studio,
choose **Uninstall** in setup or use **Settings > Apps > Installed apps**. Your projects and Studio settings
are kept on update and uninstall.

## Make your first mod in the Studio

**1. Create a project**

Open the Studio and select **File > New Project**. Name your mod and describe it. The project folder is created in
`Documents\DCoTE-mods\projects`. If the game folder was not found, set it in **Project > Project Settings**.

**2. Wait for the scripts**

The first time the Studio finds the game, the project list extracts the game's scripts once, with a progress bar
under **Game Scripts**. This takes a minute or two, and projects can't be created or opened until it is done. After
that, each new project copies the scripts in the background in a few seconds, with nothing to select.

**3. Make a change**

Pick a screen from the title bar. For a quick first change, open **Logic > Difficulty**, choose the **Story** preset
and select **Apply**. Other screens let you move props, replace sounds and textures, edit text and edit scripts.

**4. Run the game**

Select **Run** (F5). The Studio builds the changed scripts, installs them and starts the game.

**5. Start a new game**

Script changes, and moved or added props, show only in a new game. A saved game keeps the scripts and props it was
saved with.

**6. Share it**

Select **Project > Export Mod Pack**. The pack appears on the DCoTE Launcher's **Mods** page. See
[Mod packs](mod-packs.md).

To put the game back as it shipped, select **Restore Originals** on **Home**. Your project keeps its changes, and
**Put My Changes Back** returns them.

## Make your first mod from the command line

Run these from the folder that holds `dcotemod.exe`. Each command finds the game by itself; add
`--game "<folder>"` if yours is somewhere else.

**1. Check the game folder**

```powershell
dcotemod game
```

**2. Extract the scripts into a work folder**

```powershell
dcotemod extract --work work
```

**3. Make a change**

```powershell
dcotemod tune preset story --work work
```

Or edit any `.hfs` file under `work\src` in a text editor. See [The script language](scripting.md).

**4. Build and install**

```powershell
dcotemod build --work work
dcotemod install --work work
```

**5. Undo it**

```powershell
dcotemod restore
```

See the [Command reference](commands.md) for every command.

## What extract writes

| Folder | Contents |
|---|---|
| `src\scripts\<level>\` | Level setup: the main level script, character setup, difficulty settings and character behaviour |
| `src\gamescripts\<level>\` | Event scripts: triggers, spawns, cutscenes and puzzles |
| `bin\` | Compiled scripts. `build` replaces the ones you change |
| `lists\<bundle>.lst` | Which scripts go into each bundle, in order |
| `isolated\<bundle>\` | Bundles whose copy of a shared script differs. Only `06_refinery_explosion`, built with an older compiler |
| `bat\` | The rebuilt bundles that `build` writes |
| `.dcotemod\` | Bookkeeping: hashes, the failure list and scratch files |

About 5,400 scripts are extracted. About 30 can't be decompiled; they are listed in `.dcotemod\failures.txt` and
kept as the game compiled them.

## How mods reach the game

The game's own files are never changed, with one exception (sounds, below). Changes go into `<game>\mods`, a folder
the DCoTE Launcher's `CoCHD.asi` makes the game read instead of its own files: when `<game>\mods\Scripts\01_house.bat`
exists, the game loads it in place of `<game>\Scripts\01_house.bat`. sucklead's DCoTEHook works the same way, and
the Vortex mod manager installs into the same folder.

| Change | Where it goes |
|---|---|
| Scripts and difficulty values | `mods\Scripts`: the rebuilt bundles, written by **Install** |
| Moved, copied and removed props, collision, use points, text | `mods\Resources\Xbox` and `mods\Backgrounds`: edited copies of the level files, written at once |
| Textures | `mods\<the game file's path>`, written at once |
| Tuning tables and shaders | `mods\Resources\Xbox\common.xbd` and `mods\Resources\PC\SHADERS`, written at once |
| Sounds | `Pc Sound` itself, with the originals kept in `Pc Sound\_dcotemod_original` |
| Settings | `mods\Settings`, written by **Run** and **Install**. For a mod pack, the launcher writes them when you select **Play** |

> [!IMPORTANT]
> A save holds the state of the scripts that were running and where the props were. Loading a save shows the old
> scripts and props. Start a new game, or reach the level from the previous one.

Without the DCoTE Launcher or DCoTEHook, `dcotemod install` falls back to copying the bundles into `Scripts\`, after
backing up the originals to `Scripts\_dcotemod_original`. The other kinds of change need the hook.

## Check the tool chain

```powershell
dcotemod verify
```

`verify` works on a temporary copy. It splits and rejoins every bundle and checks each is byte-identical to the
original, then decompiles and recompiles every script. On the GOG build, all 17 bundles rejoin byte-identical and
5,285 of 5,382 scripts recompile byte-identical. 96 more were compiled for the game's older function table, and they
recompile for today's game. One calls a function that today's game doesn't have, so it doesn't recompile. `verify` lists
each script that doesn't recompile the same, and why. A script you don't edit is never recompiled, so these numbers
matter only for scripts you change.

## Related

- [Mod Studio overview](mod-studio.md)
- [Command reference](commands.md)
- [Mod packs](mod-packs.md)
- [Dark Corners of the Earth Launcher](https://github.com/coreydwillis/DCotE-Launcher)
