# Getting started

## What you need

- An installed copy of Call of Cthulhu: Dark Corners of the Earth for PC. GOG, Steam and retail copies all work.
  The GOG and Steam builds have the same script files.
- `dcotemod.exe`. To build it you need the [.NET 9 SDK](https://dotnet.microsoft.com/download). In the repository
  root, run:

  ```powershell
  .\build.ps1
  ```

  The build writes `dist\dcotemod.exe`, a self-contained single-file exe, plus the license notices. Copy the `dist`
  folder anywhere you like.

## The workflow

```
 game\Scripts\*.bat ──extract──▶ work\src\**\*.hfs ──(you edit)──▶ build ──▶ work\bat\*.bat ──install──▶ game\Scripts
                                                                                               ▲
                                                               game\Scripts\_dcotemod_original ┘ restore
```

### 1. Find the game

```powershell
dcotemod game
```

This prints the game folder that `dcotemod` will use. It looks in these places:

1. the GOG registry entry
2. the Steam libraries
3. the usual install folders

If it finds nothing, or finds the wrong copy, add `--game "D:\Games\Call of Cthulhu"` to any command.

### 2. Extract

```powershell
dcotemod extract --work work
```

This command does the following:

1. Splits each `Scripts\*.bat` bundle into its compiled scripts.
2. Decompiles the scripts to source under `work\src\`.
3. Records a hash of every source file, so `build` can later tell which files you changed.

It takes a minute or two and writes about 5,400 source files. About 30 of them can't be decompiled. Those are
listed in `work\.dcotemod\failures.txt`, and the game's own compiled versions of them are kept as they are.

If `install` has already been run, extract reads the backed-up originals, not your modded bundles. Running extract
again on a work folder that already exists needs `--force`, and `--force` throws away the edits in that folder.

The work folder looks like this:

| Folder | Contents |
|---|---|
| `src\scripts\<level>\...` | Level setup: the main level script, character setup, difficulty settings, and character behaviour scripts. |
| `src\gamescripts\<level>\...` | Event scripts: triggers, spawns, cutscenes and puzzles. |
| `bin\` | Compiled scripts. `build` overwrites the ones you change. |
| `lists\<bundle>.lst` | Which scripts go into each bundle, in order. |
| `isolated\<bundle>\` | Bundles whose copy of a shared script differs from the others. These get a separate `bin` and `src`. In the GOG and Steam builds this is only `06_refinery_explosion`, which was built with an older script compiler. |
| `bat\` | The rebuilt bundles that `build` writes. |
| `.dcotemod\` | Bookkeeping: hashes, the failure list and scratch files. |

### 3. Edit

Open any `.hfs` file under `work\src` in a text editor. The syntax is close to C; see [scripting.md](scripting.md).
To find a script, search the source tree. Script file names say what they do, for example `spawn...`,
`...startup.hfs` and `difficultysettings.hfs`.

```powershell
dcotemod status --work work
```

This lists the scripts you have changed or added, and the bundle each one belongs to.

### 4. Build

```powershell
dcotemod build --work work
```

This command does the following:

1. Recompiles each changed source file, and lists the bundles that contain it.
2. Rebuilds every bundle into `work\bat\`.

If a script doesn't compile, `build` prints the compiler's message and does not rebuild any bundle. The last good
`.bin` of that script is kept.

New `.hfs` files need to be added to a bundle: `--add-to 04_jail_break`. A script in a level folder is loaded only when
that level's bundle holds it.

### 5. Install, play, restore

```powershell
dcotemod install --work work     # first run: copies the original bundles to Scripts\_dcotemod_original
dcotemod restore                 # copies the originals back
```

Run these from an administrator terminal if the game is under `C:\Program Files (x86)`.

`install` copies all the bundles from `work\bat` into the game. Bundles you didn't change are identical to the
originals, so copying them is harmless.

Close the game before you install or restore. The engine reads a level's bundle when it loads that level, so a
change shows up the next time the level loads, **but not when you load a save**.

A save (`Documents\Bethesda\Call of Cthulhu\<save>\Progress.Data`) holds the state of the scripts that were
running, including their constants. So does the autosave at the start of a level, which is taken while the level
setup scripts are still running. Loading such a save probably runs the saved copy, not your modded one. To test a
change, start a new game, or reach the level from the previous one.

## Checking the tool chain

```powershell
dcotemod verify
```

This runs on a temporary copy of the scripts. It splits and rejoins every bundle, then checks that each result is
byte-identical to the original. It also decompiles and recompiles every script and counts how many come out
identical.

On the GOG build, the results are:

- **Bundles:** 17 of 17 rejoin byte-identical.
- **Scripts:** of about 5,380, about 5,260 recompile byte-identical. About 100 more come out the same size but not
  identical (usually because constants are ordered differently), and a handful differ. 19 don't decompile.

A script you don't edit is never recompiled, so these numbers matter only for scripts you edit.

## Low-level commands

You can also run the sucklead tools one at a time:

- `unbatch`
- `batch`
- `decompile`
- `compile`
- `disasm`
- `functions`

See [commands.md](commands.md).
