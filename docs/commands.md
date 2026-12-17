# Command reference

> Every `dcotemod` command and option.

Run `dcotemod help` for a summary in the terminal.

## Common options

| Option | What it does |
|---|---|
| `--game "<folder>"` | The game folder: the one that holds `Engine\` and `Scripts\`. Found from the GOG and Steam registry entries and the usual install folders when not given. Separate the value with a space, not `=` |
| `--work "<folder>"` | The work (project) folder. The default is `.\work` |
| `--verbose` | Also prints the output of sucklead's tools |

## Contents

- [Workflow](#workflow)
- [Sounds](#sounds)
- [Mod packs](#mod-packs)
- [Settings XMLs](#settings-xmls)
- [Difficulty and enemies](#difficulty-and-enemies)
- [Tuning tables](#tuning-tables)
- [Shaders](#shaders)
- [Levels and models](#levels-and-models)
- [Save files](#save-files)
- [Collision](#collision)
- [Textures](#textures)
- [Game text](#game-text)
- [Low level](#low-level)
- [Inspection](#inspection)
- [Exit codes](#exit-codes)

## Workflow

| Command | What it does |
|---|---|
| `dcotemod game` | Prints the game folder found |
| `dcotemod extract [--force] [--cache C]` | Splits and decompiles every bundle into the work folder. `--force` replaces an existing work folder, and the edits in it. `--cache C` decompiles once into folder C, read-only and kept per game version, and copies from there; the next extract, for any work folder, only copies. `--rebuild-cache` decompiles into C again first |
| `dcotemod shared --cache C [--make \| --rebuild] [--json]` | Says whether the shared extraction in C is there for this game, with its script count and date. `--make` makes it if it is missing, `--rebuild` makes it again. No work folder needed |
| `dcotemod status` | Lists the changed and new scripts, and the bundles that hold them |
| `dcotemod originals --out DIR` | Writes the game's own text of each script you changed to DIR |
| `dcotemod build [--add-to <bundle>]` | Compiles changed scripts and rebuilds all bundles into `work\bat`. `--add-to` adds new scripts to that bundle |
| `dcotemod install` | Copies the rebuilt bundles that differ from the game's into `<game>\mods\Scripts`. Without the DCoTE Launcher or DCoTEHook, backs up the originals to `Scripts\_dcotemod_original` and copies into `Scripts\` |
| `dcotemod restore` | Removes the installed bundles, or copies the backed-up originals back |
| `dcotemod run [--start-level BACKGROUND] [--recomp PROGRAM]` | Starts the game the way the DCoTE Launcher's **Play** does. An older game hook is updated first (see `dcotemod hook`). On Windows it then checks that the launcher's fixes (CoCHD.asi) run in the game, and starts the game once more, through Explorer, if they don't. When the program that started Mod Studio prefers Windows' own DLLs, which keeps the fixes out, Explorer starts the game instead. What it saw is in `Engine\launcher-start.log`, as for the launcher's own starts. A multiplayer session left from **Host** or **Join** is deleted first, and a compatibility layer passed down in `__COMPAT_LAYER` is not passed on to the game. `--start-level` starts **New Game** at that level until the game closes. On macOS and Linux, it uses DCoTE Recomp from the installed launcher, or the program that `--recomp` names |
| `dcotemod hook [--install]` | Says how the game hook (`Engine\scripts\CoCHD.asi`, which makes the game read the mods folder) compares with the one dcotemod carries in `hook\`. `--install` updates an older one, or puts it in, with the ASI loader, when the game has none. A newer one is kept |
| `dcotemod verify [--bundles B]` | Round-trip test of the tool chain on a temporary copy of the scripts. Lists each script that doesn't recompile to the same bytes, and why. `--bundles` checks one `.bat` file, or the bundles in a folder, instead of the game's. Scripts of the [older function table](research.md#the-older-function-table) recompile with today's numbers, so they are counted on their own |
| `dcotemod safety [--levels L,M] [--skip a.hfs,b.hfs] [--dry-run]` | Adds character checks to every extracted script. See [A stability pack](#a-stability-pack) |

### Game state

The game's changes belong to one project at a time. The Studio runs these when a project opens.

| Command | What it does |
|---|---|
| `dcotemod state` | Shows what is changed in the game now, and which project it belongs to |
| `dcotemod state reset` | Puts the game back as it shipped. Mod packs' files and other mods are left alone |
| `dcotemod state save DIR`, `state load DIR` | Copies the game's changes into DIR, or resets the game and puts DIR's changes back |
| `dcotemod state switch DIR [--from DIR] [--fresh]` | Gives the game to the project whose `game-state` folder is DIR, keeping the current changes with the project they belong to. `--fresh` is for a new project |
| `dcotemod state unknown` | Lists files in the `mods` folder that no project or pack made |

### A stability pack

Killing a character the story expects to live can crash a script that later talks to them, or leave it waiting
forever. `dcotemod safety` makes each statement that acts on a named character run only when that character exists
(and, for anything a body can't do, only when they are alive), and ends loops that wait on them.

```powershell
dcotemod extract --work stab
dcotemod safety --work stab --skip mackey_monitors_room.hfs,streets1.hfs,police4finalposition.hfs
dcotemod build --work stab
dcotemod pack export --work stab --name "Stability Fixes" --id stability-fixes
```

The three skipped scripts can't take the checks: two grow past the compiler's jump limit, and one uses its
characters before declaring them. See [Making scripts safe to change](safety.md).

## Sounds

These work on the game's `Pc Sound` folder; originals are kept in `Pc Sound\_dcotemod_original`. A `<sound>` is an SFX
number (`01234`), a script-style name (`Sound/SFX/01234.wav`) or a path under `Pc Sound`
(`Voice\04_JAIL_BREAK\000123.ogg`).

| Command | What it does |
|---|---|
| `dcotemod sound replace <sound> <file> [--match-volume] [--gain dB] [--quality Q]` | Replaces a sound with an `.ogg`, `.wav`, `.mp3`, `.flac`, `.m4a`, `.aac`, `.wma` or `.aiff` file, converted to the original's channels and rate |
| `dcotemod sound convert <in> <out.ogg> [--like <sound>] [--channels N] [--rate Hz] [--quality Q] [--gain dB] [--match-volume]` | Converts an audio file to Ogg Vorbis |
| `dcotemod sound restore <sound>`, `sound restore --all` | Puts originals back |
| `dcotemod sound list` | Lists the replaced sounds |
| `dcotemod sound find <sound>` | Lists the scripts that play it, with line numbers |
| `dcotemod sound info [<sound>] [--out F]` | Describes a sound: subtitle, speaker, sound banks, scripts and your note. Without `<sound>`, all of them as JSON |
| `dcotemod sound note <sound> [text]` | Saves your note for a sound, or clears it |
| `dcotemod sound bank list` | Lists the sound banks you changed |
| `dcotemod sound bank add <sound> --level L [--from L]` | Adds a sound effect to a level's sound bank, copied from a level that has it. `--from` picks that level |
| `dcotemod sound bank restore --level L`, `sound bank restore --all` | Puts a level's sound bank back, or every one |
| `dcotemod sound catalog [--out DIR]` | Writes the public [sound catalog](sound-catalog/README.md), with no game text |

See [Sounds](sounds.md#converting-audio) for conversion details.

## Mod packs

See [Mod packs](mod-packs.md) for the format.

| Command | What it does |
|---|---|
| `dcotemod mods [list]` | Lists the packs in `<game>\mods\ModPacks`; `[x]` marks the ones that are on |
| `dcotemod mods enable <id>...`, `mods disable <id>...` | Turns packs on or off |
| `dcotemod mods move <id> up\|down` | Changes the order. A later pack wins when two change the same thing |
| `dcotemod mods import <zip>` | Adds a shared pack, replacing one with the same id. It starts off |
| `dcotemod mods apply` | Writes the enabled packs into `<game>\mods`. The launcher runs this on **Play** |
| `dcotemod mods clear` | Removes what the last apply wrote |
| `dcotemod pack new <id> [--name N]` | Makes an empty pack to write by hand |
| `dcotemod pack export --name N [options]` | Makes a pack from your work. See below |
| `dcotemod pack load <folder or .zip> --work W [--dry-run]` | Puts a pack's changes back into a project. See [Load a Pack into a Project](mod-packs.md#load-a-pack-into-a-project) |
| `dcotemod pack logo <picture>` | Checks whether a picture can be a pack's logo, and prints its kind and size |

`pack export` options:

| Option | What it does |
|---|---|
| `--id I`, `--version V`, `--author A`, `--description D` | The pack's details |
| `--attribution C` | Credits: whose work the mod uses, and their licenses |
| `--ai-art yes\|no`, `--ai-note T` | Whether AI was used to make the mod's art, and for what. The author's own answer, shown on the launcher's Mods page. Kept from the last export when left out |
| `--made-with T`, `--tags a,b` | The tool that made it, and free tags |
| `--logo PICTURE`, `--no-logo` | Checks the picture and copies it into the pack as its logo, or removes the logo. Kept from the last export when left out. See [Logo](mod-packs.md#logo) |
| `--new-game` | Marks the pack as needing a new game |
| `--no-scripts`, `--no-settings`, `--no-sounds`, `--no-levels`, `--no-textures` | Leaves that kind of change out |
| `--out DIR` | Writes the pack to DIR instead of `<game>\mods\ModPacks\<id>` |

## Settings XMLs

The 25 settings XMLs built into `CoCMainWin32.exe`.

| Command | What it does |
|---|---|
| `dcotemod xml list` | Names the XMLs, with their sizes |
| `dcotemod xml dump <name>\|--all [--out DIR]` | Prints an XML, or saves them for your own reading. Don't share them |
| `dcotemod xml values <name>\|--all [--original]` | Lists every value with its path; `--original` adds the game's value |
| `dcotemod xml get <name> <path>` | Prints one value, such as `xml get Inventory tommygunammo/Max_Quantity` |
| `dcotemod xml apply` | Writes the work folder's `settings.json` to `mods\Settings\<name>.xml`, which the game hook reads (`install` and the Studio's **Run** do this) |
| `dcotemod xml set <name> <path> <value>`, `xml set <name> <path> --reset` | Records a change in the work folder's `settings.json`, for `pack export` |

## Difficulty and enemies

Named values in the shared scripts of the work folder. The commands edit the extracted scripts, so `build`, `install`
and `pack export` pick them up. See [Difficulty](difficulty.md).

| Command | What it does |
|---|---|
| `dcotemod tune [list] [--json]` | Lists every value, with the game's value where yours differs |
| `dcotemod tune set <id> <value> [<id> <value>...]` | Changes values. Values out of range are refused |
| `dcotemod tune reset <id>...`, `tune reset --all` | Puts values back to the game's |
| `dcotemod tune presets` | Lists the presets: `default`, `story`, `mythos-plus`, `glass-cannon`, `sharp-senses` |
| `dcotemod tune preset <name>` | Applies a preset, starting from the game's values |

```powershell
dcotemod tune preset mythos-plus
dcotemod tune set ai.visionrange 7000 ai.losingtracktime 20
dcotemod build
dcotemod install
```

## Tuning tables

The curves in `common.xbd` the game reads numbers through. Changes are written to the `mods` folder at once, and
`pack export` carries them. See [Tuning tables](formats/io-tables.md).

| Command | What it does |
|---|---|
| `dcotemod table list [--all] [--json]` | The 21 named tables (`--all`: all 148), with sizes and ranges. `*` marks a changed one |
| `dcotemod table get <table> [--csv\|--json]` | Its inputs and outputs, with the game's beside yours. `<table>` is a number or a name, such as `PlayerImpactDamage` |
| `dcotemod table set <table> [--scale K] [--add A] [--points X:Y,...]` | Multiplies the outputs by K and adds A, or uses your own curve. `--points game` returns to the game's curve |
| `dcotemod table reset <table>`, `table reset --all` | The game's table again |

```powershell
dcotemod table set PlayerImpactDamage --scale 0.5
dcotemod table set Weapons/Recoil --scale 0.6
```

## Shaders

The 119 shaders in `Resources\PC\SHADERS`. Changes are written to `<game>\mods\Resources\PC\SHADERS`, and
`pack export` carries them. Not yet checked in the game. See [Shaders](formats/shaders.md).

| Command | What it does |
|---|---|
| `dcotemod shader list [--json]` | Each shader: model, instruction count and built-in constants. `*` marks a changed one |
| `dcotemod shader show <name>` | Its instructions, disassembled. For reading on your own computer |
| `dcotemod shader def <name> c<N> X,Y,Z,W` | Changes a built-in constant |
| `dcotemod shader replace <name> <file>` | Uses your own compiled shader of the same kind |
| `dcotemod shader compile <name> <source> [--profile ps_2_0] [--entry main]` | Builds Direct3D 9 assembly or HLSL on Windows. Assembly uses the model declared in the source |
| `dcotemod shader export <zip> --name "<label>"` | Exports current shader edits in a shader-only mod pack |
| `dcotemod shader export-file <name> <out>` | Saves a custom compiled replacement as a loose file |
| `dcotemod shader example <variant>` | Builds an optional pack in the Mods library: `xbox-lightmaps`, `xbox-lighting`, or `xbox-soft` |
| `dcotemod shader reset <name>`, `shader reset --all` | The game's shader again |

`<name>` is the file name, with or without `.vso` or `.pso` (needed when both exist, as for `Fresnel`).

```powershell
dcotemod shader def BlackNWhite c0 0.45,0.45,0.1,1
```

## Save files

Reads a saved game, `Documents\Bethesda\Call of Cthulhu\<save>\Progress.Data`, without changing it. See
[Save files](research.md#save-files) for what is known of the format.

| Command | What it does |
|---|---|
| `dcotemod save info <file or folder> [--json] [--all] [--globals]` | The models and characters in a save: each character's script statuses, event responses and `PreferredWeapon`. `--all` lists every built-in status, `--globals` the scripts' global floats, ints and points |

## Levels and models

These read the level geometry, props and textures, and write moves into the edited copy of the level in the `mods`
folder. Exports hold the game's art: keep them on your own computer. See
[Levels and objects](formats/levels-and-objects.md).

**Ids.** A prop is `n`, its item `n.k`, a room `R<r>` and a room part `R<r>.<p>`, an item's piece `n.k/p`, a use
point `U<n>`, a copy of a prop `C<n>-<k>` and a copy of an item `C<n>.<i>-<k>`. Positions are metres (Z up) for
`model move`, and centimetres for `level uses`.

### Levels

| Command | What it does |
|---|---|
| `dcotemod level list` | Lists the levels that have geometry |
| `dcotemod level info <level>` | Prints the rooms, shapes and textures |
| `dcotemod level export <level> [--out F] [--rooms 1,2] [--no-objects] [--no-textures] [--unmoved] [--scale S]` | Writes the rooms and props to one `.glb`. `--unmoved` ignores your moves. `--scale` defaults to 0.01 (metres) |
| `dcotemod level textures <level> --out DIR` | Saves the level's textures as PNG files |
| `dcotemod level names <level> [--all]` | The game's names for doors, pickups, save points and other named objects, by prop id |
| `dcotemod level uses <level> [--moved]` | The spots the player can use: place, script, id, name, what it stands on, and `off` when turned off |
| `dcotemod level uses <level> --add X,Y,Z --script PATH [--name N]` | Adds a use point that runs PATH (experimental) |
| `dcotemod level uses <level> --set N [--at X,Y,Z] [--script P]`, `--drop N\|all` | Changes or removes added use points |
| `dcotemod level logic <level> [--json]` | What starts each script, who runs it in multiplayer, the globals, the events and who answers them, the characters the scripts add, the sub-levels, what the scripts do and what multiplayer shares of it. See [Script logic and multiplayer](multiplayer-script-logic.md) |

### Models

| Command | What it does |
|---|---|
| `dcotemod model list [<archive>] [--all]` | Lists the object archives, or the objects in one. A character line ends with its class and variant. `common` is the shared archive |
| `dcotemod model items <archive> [<n>]` | The items of an object that piles several things in one place (the weapons of `common`) |
| `dcotemod model export <archive> <n,n\|all> [--out F] [--no-textures] [--scale S] [--pose P]` | Writes objects to a `.glb`. `<n>.<node>` exports one item; `--spread` lays the items side by side; `--pose` stands characters in a pose (`attention`, `clasped`, `behind`, `akimbo`) instead of arms out |
| `dcotemod model places <level> [--moved] [--rooms] [--pieces]` | Where each prop and item is, with its size and meshes |
| `dcotemod model tree <level> <n>[.k]` | The nodes of a prop or item |
| `dcotemod model moves [--json]` | Lists what is moved |

### Character bodies

| Command | What it does |
|---|---|
| `dcotemod character bodies [--json]` | Every character body (class and variant) and the levels whose archive holds it. A script's `CreateModel` works only for a body its level holds |
| `dcotemod character study <level> <class>:<variant> [--json]` | What the level's archive holds for one body, with the fields not understood yet: for bringing bodies into other levels. See [Characters from other levels](cross-level-characters.md) |
| `dcotemod character compare <level> <class>:<variant> <level> <class>:<variant> [--json]` | Two bodies' skeletons, unknown fields and animation pairs side by side |
| `dcotemod character donors <level> <class>:<variant> [<level>...] [--json]` | The bodies of other levels that can lend this one their animations: which of its actions each has, and whether its bones match |
| `dcotemod character copy <from level> <class>:<variant> <to level>\|all --donor <class>:<variant>\|auto [--as <class>:<variant>]` | Put a body into another level's `mods` copies (or every level's), with the animations of a body of that level (`auto`: the one with its bones and most of its actions) (see [Copying a body](cross-level-characters.md#copying-a-body)) |
| `dcotemod character copies [--json]` | The bodies copied into other levels |
| `dcotemod character uncopy <level> <class>:<variant>` or `all`, or `uncopy all [<class>:<variant>]` | Take copied bodies out again; the `mods` copies go when nothing is left in them |

### Moving

| Command | What it does |
|---|---|
| `dcotemod model move <level> <id> --by X,Y,Z [--turn DEG] [--scale F]` | Moves, turns and scales, adding to earlier moves |
| `dcotemod model move <level> <id> --set X,Y,Z,DEG[,F[,TILT,ROLL[,REMOVED]]]` | Sets the whole move at once |
| `dcotemod model move <level> <id> --remove`, `--restore` | Takes a thing out of the level (with its collision), or brings it back |
| `dcotemod model move <level> <id> --reset`, `model move <level> --all` | Puts one thing back, or everything in the level. Resetting a copy deletes it |

Every move also updates the baked shading of the floor: the old shadow is lifted and a soft contact shadow is drawn
at the new place.

## Collision

The level's collision mesh (the `PHYS` chunk). Changes are written into the level's copy in the `mods` folder. See
[Collision](formats/levels-and-objects.md#collision-phys).

| Command | What it does |
|---|---|
| `dcotemod level collision <LEVEL> [--points]` | What the chunk holds; `--points` prints every vertex in metres |
| `dcotemod level collision <LEVEL> --obj F [--game-only]` | Writes the triangles as an OBJ in metres, Z up. `--obj -` prints it |
| `dcotemod level collision <LEVEL> --import F` | Uses your edited OBJ as the level's collision |
| `dcotemod level collision <LEVEL> --reset` | The game's collision again, with no shapes or moved pieces |
| `dcotemod level collision <LEVEL> --shapes` | Lists the shapes you added |
| `dcotemod level collision <LEVEL> --shape-add KIND,X,Y,Z,SX,SY,SZ[,YAW[,SURFACE]]` | Adds a `box`, `cylinder`, `ramp`, `panel` or `cut` (an opening in the game's collision), in centimetres |
| `dcotemod level collision <LEVEL> --shape-set N,KIND,...`, `--shape-remove N\|all` | Changes or removes shapes |
| `dcotemod level collision <LEVEL> --pieces [--tris]` | Lists the loose pieces of the game's collision |
| `dcotemod level collision <LEVEL> --piece-set ID,DX,DY,DZ[,YAW]`, `--piece-remove ID`, `--piece-reset ID\|all` | Moves, removes or puts back a loose piece |
| `dcotemod level collision <LEVEL> --check` | Checks that the collision writes back byte-identical, directly and through an OBJ |

Without your own collision, the collision on moved props, items, pieces and room parts moves with them.

## Textures

`<file>` is a path in the game folder, such as `Resources\Xbox\01_HOUSE.pc.xbd`. Edited copies go to
`<game>\mods\<file>`; the game's own files are not changed.

| Command | What it does |
|---|---|
| `dcotemod texture list` | Lists the files that hold textures, by kind |
| `dcotemod texture info <file>` | Lists a file's textures: id, size, format, mip levels, and whether replaced |
| `dcotemod texture users <file>` | Lists the props and characters that use each texture |
| `dcotemod texture export <file> --out DIR [--ids 1,2]` | Saves textures as PNG files |
| `dcotemod texture replace <file> <id> <picture> [--size keep\|picture]` | Replaces a texture with a `.png` or `.tga`. `--size picture` keeps the picture's size (a power of 2, up to 4096) |
| `dcotemod texture restore <file> [<id>]`, `texture restore --all` | Puts textures back |
| `dcotemod texture changed` | Lists the replaced textures |
| `dcotemod texture scan --out FILE [--files A,B] [--rescan] [--no-ocr]` | Writes what each texture looks like to `FILE` (JSON): size, format, alpha, average colour, kind, a fingerprint, and on Windows the writing read on it. Files whose size and date have not changed are not read again |

A replacement keeps the original's format (DXT1, DXT3, DXT5 or 32-bit) and mip levels. With `--work`, the picture is
also kept in the work folder, for `pack export`.

## Game text

Subtitles, item descriptions and other on-screen lines, in the text tables of `Resources\Xbox\*.xbd`. A voice line's
text id is its sound's number. Edited archives go to `<game>\mods\Resources\Xbox`. See
[Text tables](formats/language-tables.md).

| Command | What it does |
|---|---|
| `dcotemod text list [--filter F] [--spoken] [--changed] [--json]` | Every line: id, spoken, changed, archives and text |
| `dcotemod text get <id>` | One line's text |
| `dcotemod text set <id> <text>` | Changes a line. Only Windows-1252 characters can be shown |
| `dcotemod text reset <id>`, `text reset --all` | Puts the game's text back |

## Low level

These run sucklead's DCoTETools programs.

| Command | What it does |
|---|---|
| `dcotemod unbatch <bat or dir> <bin dir> [--lists <dir>]` | Splits bundles into `.bin` files, with a `.lst` per bundle |
| `dcotemod batch <bin dir> <lst or dir> <out dir>` | Joins `.bin` files into bundles |
| `dcotemod decompile <bin dir> <src dir> [files...]` | Turns `.bin` files into `.hfs` source |
| `dcotemod compile <src dir> <bin dir> [files...]` | Turns `.hfs` source into `.bin` files |

## Inspection

| Command | What it does |
|---|---|
| `dcotemod disasm <file.bin>` | Prints a compiled script's header, values and opcodes |
| `dcotemod functions [filter]` | Lists the script function table: sucklead's, plus the functions this project found in the game's exe |
| `dcotemod functions --signatures` | Prints, as JSON, how the extracted scripts call each function. The script checker uses it |
| `dcotemod version` | Prints the version |

## Exit codes

| Code | Meaning |
|---|---|
| 0 | Success |
| 1 | Unknown command, or some files failed (a script that did not compile, or a bundle that differs in `verify`) |
| 2 | Error. The message starts with `ERROR:` |
| 3 | Access denied, usually because the game is under `Program Files`. Run as administrator |

## Related

- [Getting started](getting-started.md)
- [Mod packs](mod-packs.md)
- [Mod Studio overview](mod-studio.md)
