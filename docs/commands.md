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
