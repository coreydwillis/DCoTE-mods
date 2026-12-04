# dcotemod command reference

The following options work with every command:

- `--game <folder>` selects the game folder: the one that holds `Engine\` and `Scripts\`. If you don't give it, the
  tool looks the folder up in the registry and the usual install folders.
- `--work <folder>` selects the work folder. The default is `.\work`.
- `--verbose` also prints the output of sucklead's tools.

## Workflow

| Command | What it does |
|---|---|
| `dcotemod game` | Prints the game folder found and whether an install backup exists |
| `dcotemod extract [--force]` | Splits and decompiles every bundle into the work folder. `--force` replaces an existing work folder |
| `dcotemod status` | Lists changed and new `.hfs` files and the bundles that hold them |
| `dcotemod build [--add-to <bundle>]` | Compiles changed sources and rebuilds all bundles into `work\bat`. `--add-to` adds new sources to the end of that bundle's list |
| `dcotemod install` | Backs up the original bundles once to `Scripts\_dcotemod_original`, then copies `work\bat\*.bat` into `Scripts\` |
| `dcotemod restore` | Copies the backed-up originals back into `Scripts\` |
| `dcotemod verify` | Splits and rejoins every bundle, and decompiles and recompiles every script, in a temporary folder. The game is not touched |

## Sounds

Each command works on files under the game's `Pc Sound` folder. Originals are kept in `Pc Sound\_dcotemod_original`.
A `<sound>` is an SFX number (`01234`), a script-style name (`Sound/SFX/01234.wav`), or a path under `Pc Sound`
(`Voice\04_JAIL_BREAK\000123.ogg`).

| Command | What it does |
|---|---|
| `dcotemod sound replace <sound> <file.ogg>` | Replaces a sound. The file must be Ogg Vorbis, and the original is backed up first |
| `dcotemod sound restore <sound>` / `--all` | Puts originals back |
| `dcotemod sound list` | Lists the sounds that are currently replaced |
| `dcotemod sound find <sound> [--work W]` | Lists the extracted scripts that play the sound, with line numbers |

## Mod packs

See [mod-packs.md](mod-packs.md) for the format. `--game <dir>` picks the game folder where the commands need one.

| Command | What it does |
|---|---|
| `dcotemod mods [list]` | Lists the packs in `<game>\ModPacks`; `[x]` marks the ones that are on |
| `dcotemod mods enable\|disable <id>...` | Turns packs on or off |
| `dcotemod mods move <id> up\|down\|<position>` | Changes the order; a later pack wins when two change the same thing |
| `dcotemod mods apply` | Writes the enabled packs into `<game>\mods`, rebuilding the scripts they edit. The launcher runs this on Play |
| `dcotemod mods clear` | Removes what the last apply wrote to `mods\` |
| `dcotemod pack new <id> [--name N]` | Makes an empty pack to write by hand |
| `dcotemod pack export --name N [--work W] [--id I] [--version V] [--author A] [--description D] [--tags a,b] [--new-game] [--no-scripts] [--no-settings] [--no-sounds] [--out DIR]` | Makes a pack from your work: changed scripts as find/replace edits, settings changes, and replaced sounds. It goes to `<game>\ModPacks\<id>` unless `--out` is given |

## Settings XMLs

The 25 settings XMLs built into `CoCMainWin32.exe`.

| Command | What it does |
|---|---|
| `dcotemod xml list` | Names the XMLs, with their sizes |
| `dcotemod xml dump <name> \| --all [--out DIR]` | Prints an XML, or saves them all to a folder for your own reading (don't share them: they are game content) |
| `dcotemod xml values <name> \| --all [--original]` | Lists every value with its path; `--original` adds the game's value next to your change |
| `dcotemod xml get <name> <path>` | Prints one value |
| `dcotemod xml set <name> <path> <value> [--work W]` / `--reset` | Records a change in the work folder's `settings.json`, for `pack export` |

## Low level

These commands wrap sucklead's DCoTETools programs.

| Command | What it does |
|---|---|
| `dcotemod unbatch <bat or dir> <bin dir> [--lists <dir>]` | Splits bundles into `.bin` files, plus a `.lst` per bundle |
| `dcotemod batch <bin dir> <lst or dir> <out dir>` | Joins `.bin` files into bundles, following `.lst` files |
| `dcotemod decompile <bin dir> <src dir> [files...]` | Turns `.bin` files into `.hfs` source |
| `dcotemod compile <src dir> <bin dir> [files...]` | Turns `.hfs` source into `.bin` files |

## Inspection

| Command | What it does |
|---|---|
| `dcotemod disasm <file.bin>` | Prints a compiled script's header, value table and opcodes, with function names |
| `dcotemod functions [filter]` | Lists the script function table (number and name), optionally filtered by a substring |
| `dcotemod version` | Prints the version |

## Exit codes

| Code | Meaning |
|---|---|
| 0 | Success |
| 1 | Unknown command, or some files failed: a script that did not compile or decompile, or a bundle that differs in `verify` |
| 2 | Error. The message starts with `ERROR:` |
| 3 | Access denied, usually because the game is under Program Files. Run from an administrator terminal |
