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
| `dcotemod install` | Copies the bundles in `work\bat` that differ from the game's into `<game>\mods\Scripts`, which the game reads through the HD Patch hook or DCoTEHook; the game's own files are not changed. Without either hook it backs up the originals once to `Scripts\_dcotemod_original` and copies into `Scripts\` |
| `dcotemod restore` | Removes the installed bundles (or copies the backed-up originals back into `Scripts\`) |
| `dcotemod state` | What is changed in the game now (the files dcotemod wrote in `mods`, and replaced sounds), and which project it belongs to |
| `dcotemod state reset` | The game as it shipped: installed scripts, replaced sounds and textures, edited text, moved props and collision undone. Mod packs' files (listed in `mods\.modpacks.txt`) and other mods are left alone |
| `dcotemod state save <dir>` / `state load <dir>` | Copies the game's changes into a folder, or resets the game and puts a folder's changes back |
| `dcotemod state switch <dir> [--from <dir>] [--fresh]` | Gives the game to the project whose `game-state` folder is `<dir>`: the changes in the game now go to the project they belong to (recorded in `mods\.dcotemod-project.txt`, else `--from`), the game is reset, and `<dir>`'s changes are put back. With nothing recorded, an existing project takes the changes as its own; `--fresh` (a new project) keeps them aside in `mods\.dcotemod-unowned-state` instead. Mod Studio runs it when a project opens |
| `dcotemod run` | Starts the game the way the HD Patch launcher does: from its `Engine` folder, with the foreground. Mod Studio's Run button uses it |
| `dcotemod verify` | Splits and rejoins every bundle, and decompiles and recompiles every script, in a temporary folder. The game is not touched |
| `dcotemod safety [--levels L,M] [--skip a.hfs,b.hfs] [--dry-run]` | Adds character checks to the extracted scripts. A statement that acts on a named character runs only when that character exists, and, for anything a body can't do (talking, moving, animations, aiming, events), only when they are alive. When a check fails inside a loop, the loop is ended, so a scene waiting on that character moves on. Scripts that already have the checks are left as they are. Build and `pack export` as usual; see "A stability pack" below |

### A stability pack

Killing a character the story expects to live (with a gun from a mod, say) can crash a script that later talks to them or wait forever on them. To make a pack that skips those steps instead:

```
dcotemod extract --work stab
dcotemod safety --work stab --skip mackey_monitors_room.hfs,streets1.hfs,police4finalposition.hfs
dcotemod build --work stab
dcotemod pack export --work stab --name "Stability Fixes" --id stability-fixes
```

The three skipped scripts can't take the checks: two grow past the compiler's jump limit, and one uses its characters before declaring them. Loops that run forever (`while (1)`) can't be ended this way; the steps in them are still skipped. The pack is made on your own computer because its edits quote the game's scripts, which this repository doesn't hold.



Each command works on files under the game's `Pc Sound` folder. Originals are kept in `Pc Sound\_dcotemod_original`.
A `<sound>` is an SFX number (`01234`), a script-style name (`Sound/SFX/01234.wav`), or a path under `Pc Sound`
(`Voice\04_JAIL_BREAK\000123.ogg`).

| Command | What it does |
|---|---|
| `dcotemod sound replace <sound> <file> [--match-volume] [--gain dB] [--quality Q]` | Replaces a sound, backing up the original first. The file can be `.ogg`, `.wav`, `.mp3`, `.flac`, `.m4a`, `.aac`, `.wma` or `.aiff`; it is converted to the original's channels and sample rate. See [sounds.md](sounds.md#converting-audio) |
| `dcotemod sound convert <in> <out.ogg> [--like <sound>] [--channels N] [--rate R] [--quality Q] [--gain dB] [--match-volume]` | Converts an audio file to Ogg Vorbis, in the format of a game sound (`--like`) or the one given |
| `dcotemod sound restore <sound>` / `--all` | Puts originals back |
| `dcotemod sound list` | Lists the sounds that are currently replaced |
| `dcotemod sound find <sound> [--work W]` | Lists the extracted scripts that play the sound, with line numbers |
| `dcotemod sound info <sound> [--work W]` | Describes a sound: the subtitle and speaker of a voice line, the levels whose sound bank holds it, your note, and the scripts that play it |
| `dcotemod sound info --out F [--work W]` | Writes the same for every sound as JSON, for DCoTE Mod Studio's Sounds section |
| `dcotemod sound note <sound> [text] [--work W]` | Saves your note for a sound in the work folder's `sound-notes.json`. Without text, clears it |
| `dcotemod sound catalog [--work W] [--out DIR]` | Writes the public [sound catalog](sound-catalog/README.md) (default `docs\sound-catalog`): facts about every sound and the project's descriptions, with no game text |

## Mod packs

See [mod-packs.md](mod-packs.md) for the format. `--game <dir>` picks the game folder where the commands need one.

| Command | What it does |
|---|---|
| `dcotemod mods [list]` | Lists the packs in `<game>\mods\ModPacks`; `[x]` marks the ones that are on |
| `dcotemod mods enable\|disable <id>...` | Turns packs on or off |
| `dcotemod mods move <id> up\|down\|<position>` | Changes the order; a later pack wins when two change the same thing |
| `dcotemod mods apply` | Writes the enabled packs into `<game>\mods`, rebuilding the scripts they edit or add and the levels whose props they move or whose text they change. The launcher runs this on Play |
| `dcotemod mods clear` | Removes what the last apply wrote to `mods\` |
| `dcotemod mods import <zip>` | Adds the pack in a shared `.zip` (its `modpack.json` at the top or in one folder), replacing a pack with the same id. It is left off |
| `dcotemod pack new <id> [--name N]` | Makes an empty pack to write by hand |
| `dcotemod pack export --name N [--work W] [--id I] [--version V] [--author A] [--description D] [--attribution C] [--made-with T] [--tags a,b] [--new-game] [--no-scripts] [--no-settings] [--no-sounds] [--no-levels] [--no-textures] [--out DIR]` | Makes a pack from your work: changed scripts as find/replace edits, new scripts whole, settings changes, replaced sounds and loose pictures, your pictures for textures inside packed files (unless `--no-textures`), and (unless `--no-levels`) moved and copied props and changed text. `--attribution` is the credits text. The pack also gets a `changes` list made from what it holds, the tool (`--made-with`) and the date. It goes to `<game>\mods\ModPacks\<id>` unless `--out` is given |

## Settings XMLs

The 25 settings XMLs built into `CoCMainWin32.exe`.

| Command | What it does |
|---|---|
| `dcotemod xml list` | Names the XMLs, with their sizes |
| `dcotemod xml dump <name> \| --all [--out DIR]` | Prints an XML, or saves them all to a folder for your own reading (don't share them: they are game content) |
| `dcotemod xml values <name> \| --all [--original]` | Lists every value with its path; `--original` adds the game's value next to your change |
| `dcotemod xml get <name> <path>` | Prints one value |
| `dcotemod xml set <name> <path> <value> [--work W]` / `--reset` | Records a change in the work folder's `settings.json`, for `pack export` |

## Difficulty and enemies

Named numbers in the shared scripts of the work folder: the player's damage multiplier for each difficulty, the steps
each difficulty adds to enemies, each enemy class's base stats, and the AI's senses. See [difficulty.md](difficulty.md)
for what they mean. The commands edit the extracted `.hfs` files like a hand edit would, so `build`, `install` and
`pack export` pick the changes up.

| Command | What it does |
|---|---|
| `dcotemod tune [list] [--json]` | Lists every value with its id, and the game's value where yours differs. `--json` adds the ranges, descriptions and presets, for tools |
| `dcotemod tune set <id> <value> [<id> <value>...]` | Changes one or more values. Values outside the allowed range are refused |
| `dcotemod tune reset <id>... \| --all` | Puts values back to the game's. Needs the game folder, to read the originals |
| `dcotemod tune presets` | Lists the ready-made sets: `default`, `story`, `mythos-plus`, `glass-cannon` and `sharp-senses` |
| `dcotemod tune preset <name>` | Applies a set. It starts from the game's values, so it replaces earlier tuning |

For example, to make Mythos harder and enemies sharper:

```powershell
dcotemod tune preset mythos-plus
dcotemod tune set ai.visionrange 7000 ai.losingtracktime 20
dcotemod build
dcotemod install
```

## Tuning tables

The curves in `common.xbd` the game reads numbers through: fall damage, recoil, aiming, arm sway, stamina, gamma,
camera shakes. See [io-tables.md](formats/io-tables.md). Changes go into the mods folder's copy of `common.xbd` at once
(and a loose copy in `mods\IoTables`); `pack export` carries them.

| Command | What it does |
|---|---|
| `dcotemod table list [--all] [--json]` | The named tables (21; `--all` lists all 148): number, name, size, input range and output range. A `*` marks a changed one |
| `dcotemod table get <table> [--csv\|--json]` | Its values, input and output, with the game's beside yours when changed. `<table>` is a number or a name (`Player/PlayerImpactDamage`, or just `PlayerImpactDamage`) |
| `dcotemod table set <table> [--scale K] [--add A] [--points X:Y,X:Y,...] [--work W]` | Multiplies its outputs by K and adds A, or replaces it with a curve through your points (then scales and adds). `--points game` goes back to the game's curve. `--work` keeps the change in the work folder too |
| `dcotemod table reset <table> \| --all` | The game's table again |

For example, half the fall damage, and a gentler kick:

```powershell
dcotemod table set PlayerImpactDamage --scale 0.5
dcotemod table set Weapons/Recoil --scale 0.6
```

## Shaders

The game's 119 shaders in `Resources\PC\SHADERS` (see [shaders.md](formats/shaders.md)). A changed or replaced one is
written to `<game>\mods\Resources\PC\SHADERS`, which the game should read instead (not yet checked in the game). `pack
export` carries them: changed constants as numbers, replaced shaders as your own files.

| Command | What it does |
|---|---|
| `dcotemod shader list [--json]` | Each shader: name, model (`vs_1_1`, `ps_1_1`, `ps_1_4`), instruction count and built-in constants. `*` marks a changed one |
| `dcotemod shader show <name>` | Its instructions, disassembled (the changed copy when there is one). For reading on your own PC: it is the game's code |
| `dcotemod shader def <name> c<N> X,Y,Z,W [--work W]` | Changes a built-in constant (`def cN`) in a copy of the shader |
| `dcotemod shader replace <name> <file> [--work W]` | Puts your own compiled shader (same kind) in its place |
| `dcotemod shader reset <name> \| --all` | The game's shader again |

`<name>` is the file name, with or without `.vso`/`.pso` (add it when both exist, as for `Fresnel`). For example, a
warmer black and white:

```powershell
dcotemod shader def BlackNWhite c0 0.45,0.45,0.1,1
```

## Levels and models

These convert the game's level geometry, props and textures to glTF binary (`.glb`) files that Blender and other 3D
tools open. The formats are described in [formats/levels-and-objects.md](formats/levels-and-objects.md). The output
holds the game's art: keep it on your own PC and don't share it.

| Command | What it does |
|---|---|
| `dcotemod level list` | Lists the levels that have geometry (the folders under `Backgrounds\`) |
| `dcotemod level info <level>` | Prints the rooms with their shape and triangle counts, and the number of textures |
| `dcotemod level export <level> [--out F] [--rooms 1,2] [--no-objects] [--no-textures] [--unmoved] [--scale S]` | Writes the level's rooms, and the props placed in it, to one `.glb`. `--rooms` keeps only the rooms with those numbers. `--unmoved` places the props where the game has them, not where `model move` put them. `--scale` defaults to 0.01, which gives metres |
| `dcotemod level textures <level> --out DIR` | Saves the level's textures as PNG files |
| `dcotemod level collision <LEVEL> [--points]` | What the level's collision chunk (`PHYS`) holds: counts, bounds and surfaces; `--points` prints every collision vertex, X,Y,Z in metres |
| `dcotemod level collision <LEVEL> --obj <file> [--game-only]` | The collision triangles as a Wavefront OBJ, in metres, Z up, one material per surface (`surface_19`). Yours when you imported some, unless `--game-only`. `--obj -` prints it |
| `dcotemod level collision <LEVEL> --import <file>` | Your collision for the level from an OBJ (edited in Blender, say), written into the level's copy in the mods folder with its moved props and text. Moving corners keeps the game's tree; adding or removing triangles builds a new one (experimental) |
| `dcotemod level collision <LEVEL> --reset` | The game's own collision again (no shapes, no moved pieces) |
| `dcotemod level collision <LEVEL> --pieces [--tris]` | The loose pieces of the game's collision (on no prop, item or room part): `ID`, triangles, box in cm (min x,y,z, max x,y,z), state (`game`, `removed` or `DX,DY,DZ,YAW`) and surface, tab separated. `--tris` adds a line of each piece's corners (cm) |
| `dcotemod level collision <LEVEL> --piece-set ID,DX,DY,DZ[,YAW]` / `--piece-remove ID` / `--piece-reset ID\|all` | Move and turn a loose piece (cm, degrees about the middle of its bottom), take it out, or put it back |

Without collision of your own, a level's collision follows its moved props, items, pieces and room parts: the
triangles whose corners lie on a moved thing's drawn corners move with it. `dcotemod level collision <LEVEL>` says how
many moved, and with what; `--obj` writes it as it is then. Importing your own collision turns this off.
| `dcotemod level names <LEVEL> [--all]` | The game's names for the level's doors, pickups, save points (`ELDERSIGN`) and other dynamic objects (the `DOBS` chunk): the prop or item id, the kind and the name, tab separated. `--all` also lists the ones on nodes the Studio can't pick (glows, helpers) as `prop:node` |
| `dcotemod level uses <LEVEL> [--moved]` | The spots the player can use (look at, press, read), tab separated: `x,y,z` in centimetres (Z up), the script the game runs when they do, the use point's id (`U0`, `U1`, ...), its name in the level file, the item or room part it stands on and moves with (`n.k` or `Rr.k`; empty for none), and `off` when turned off. `--moved` gives where each is after the project's moves. The Levels screen shows them as Use point markers |
| `dcotemod level uses <LEVEL> --add X,Y,Z --script PATH [--name NAME]` | Adds a use point at X,Y,Z (centimetres) that runs PATH, spelled as the level file spells scripts (`gamescripts\01_house\...\x.hfs`, or `scripts\01_house\dcote\x.hfs` for one of yours). It is a copy of one of the level's own use point records with the new place and script, written into the level's copy; `level uses` lists it after the game's, with its name as its id and `added` in a seventh column (experimental) |
| `dcotemod level uses <LEVEL> --set NAME [--at X,Y,Z] [--script PATH]` / `--drop NAME` / `--drop all` | Changes or takes away added use points |
| `dcotemod model move <level> U<n> --by X,Y,Z` / `--remove` / `--restore` / `--reset` | Moves use point n by X,Y,Z metres on its own, turns it off (the player can no longer use it) or on again, or puts it back. A use point also moves with the item or room part it stands on |
| `dcotemod model list [<archive>] [--all]` | Lists the object archives (`Resources\Xbox\*.xbd`), or the objects in one; a character line ends with its class and variant, which `CreateModel` asks for. `common` is the archive every level shares (weapons, the player's arm); `--all` lists it too |
| `dcotemod model export <archive> <n,n\|all> [--out F] [--no-textures] [--scale S]` | Writes some or all of an archive's objects to a `.glb` |
| `dcotemod model items <archive> [<n>]` | The items of an object that keeps several things in one place (the weapons, pickups and ammunition of `common`, piled on top of each other): one line each, `<n>.<node>`, triangles, size in metres and node id, with `<n>.rest` for what is left (hands, holders). Without `<n>`, every object's |
| `dcotemod model export <archive> <n>.<node>` | One item alone, at the middle (`<n>.rest`: the rest) |
| `dcotemod model export <archive> <n> --spread` | The object with its items laid out side by side in rows, instead of in a pile |
| `dcotemod model move <level> <n>[.k] [--by X,Y,Z] [--turn DEG] [--scale F]` | Moves prop n (or its item k) by X,Y,Z metres (Z up), turns it about its middle and scales it, adding to earlier moves; written to the level's copy in the mods folder. An item of a moved prop moves with the prop |
| `dcotemod model move <level> <n>[.k] --set X,Y,Z,DEG[,F[,TILT,ROLL[,REMOVED]]]` | Sets the whole move at once, replacing an earlier one (what the Levels screen uses). TILT and ROLL turn it about the game's X and Y; REMOVED is 1 for a removed thing |
| `dcotemod model move <level> <id> --remove` / `--restore` | Takes a prop, item, room part or piece out of the level (shrunk to nothing where it is, with its collision), or brings it back. Its other move is kept |
| `dcotemod model move <level> R<r>[.p] ...` / `<n>.<k>/<p> ...` | Moves a whole room or one part of it (see `places --rooms`), or one piece of an item (see `places --pieces`). Room parts are written into copies of the level geometry, pieces into the level's `.pc.xbd` copy |
| (every move) | The baked light of the floor is shaded again in the level geometry copy: the old shadow of a moved item, copy or room part is lifted and a soft contact shadow is put under its new place, in the lightmaps and vertex colours (see the roadmap's Baked lighting). Resetting the moves takes it away. The move prints how many vertex colours and lightmap texels changed |
| `dcotemod model move <level> C<n>-<k> --set ...` | Copy k of prop n: a second copy of the whole prop, placed by its move from where prop n is. A zero move keeps it, on top of the original; `--reset` deletes it. The copy has no collision of its own |
| `dcotemod model move <level> C<n>.<i>-<k> --set ...` | Copy k of item i of prop n: the prop's record again, with everything but the item (and the items under it) shrunk to nothing, placed by its move from where the item is |
| `dcotemod model move <level> <n> --reset` / `--all` | Puts one prop, or every prop of the level, back |
| `dcotemod model moves [--json]` | Lists the moved props |
| `dcotemod model places <LEVEL> [--moved] [--rooms] [--pieces]` | Where each group and each placed item of a level is: its number (`2` for a group, `2.546` for an item of it), middle X,Y,Z and size W,D,H in metres, as the game has it (`--moved`: in the mods folder's copy), its parts, and the meshes it draws (as `level export` names them). `--rooms` adds each room (`R3`) and room part (`R3.12`), `--pieces` the separate pieces of items that draw several things (`4.62/1`) |
| `dcotemod model tree <LEVEL> <n>[.k]` | The nodes of a prop or item, indented under their parents, with what each draws |

Objects with a skinned body (characters and creatures) export with that body misshapen at the origin, because the
bones are not read yet; their rigid parts come out where they belong.

The exporter writes one node per room under a `Rooms` group and one node per object under an `Objects` group. Each
material keeps the game's blend mode and its lightmap in its glTF `extras`, and the baked lighting goes into the vertex
colours.

## Textures

These view and replace the game's textures: the level textures in `Backgrounds\<level>\NifExport.pc.naf`, the object
textures in `Resources\Xbox\<archive>.pc.xbd` and `common.pc.xbd`, and the menu pictures in `MainMenu` (`.dds`,
`.tga`). Fonts are listed for viewing only. `<file>` is a path in the game folder, such as
`Resources\Xbox\01_HOUSE.pc.xbd`.

| Command | What it does |
|---|---|
| `dcotemod texture list` | Lists the files that hold textures, with their kind (level, objects, common, menu, font) |
| `dcotemod texture info <file>` | Lists the textures in a file: id, size, format, mip levels, and whether you replaced it |
| `dcotemod texture export <file> --out DIR [--ids 1,2]` | Saves the textures as PNG files named by id |
| `dcotemod texture replace <file> <id> <picture> [--size keep\|picture] [--work W]` | Replaces one texture with a `.png` or `.tga` picture (see below). `--size picture` keeps the picture's own size |
| `dcotemod texture restore <file> [<id>] [--work W]`, `dcotemod texture restore --all` | Puts back one texture, all of a file's, or every one |
| `dcotemod texture changed` | Lists the textures you replaced |

A replacement is scaled to the original's size and encoded in its format (DXT1, DXT3, DXT5 or 32-bit), with the same
number of mip levels, so the file keeps its exact size and layout.

**Larger textures.** With `--size picture` the picture keeps its own size, rounded to the nearest power of 2 from 4
to 4096 (a 300x300 picture becomes 256x256), with a full mip chain: a 256x256 picture over a 128x128 texture gives a
sharper texture, as high resolution texture packs do. The game reads each texture's size from its own DDS header, and
texture coordinates run from 0 to 1, so a larger texture covers the same surface. A loose picture is simply larger. In
a `.pc.xbd` or `.pc.naf` the entry grows, so the copy in the mods folder is no longer the same size as the game's file:
dcotemod keeps a same-layout work copy in `<game>\mods\.dcotemod-textures\<file>` (what moved pieces and room parts
are written into) with the larger textures beside it in `<file>.bigger\<id>.dds`, and writes the game's copy from
the two. `texture info` shows the new size, and `texture restore` puts the game's size back. The game's own file is never changed: the edited
copy is written to `<game>\mods\<file>`, which the HD Patch's hook (or DCoTEHook) makes the game read instead. Without
one of those hooks a replacement has no effect, and dcotemod says so. The replaced ids are listed in
`<game>\mods\.dcotemod-textures.txt`. With `--work`, the picture is also kept in the work folder under `textures\`.
Mod packs carry replaced textures: a loose picture as a file, and a texture inside a `.pc.xbd` or `.pc.naf` as your picture, which the player's dcotemod encodes into their own copy.

`dcotemod texture users <file>` lists, for each texture of a level's object file or level geometry, the props and
characters that use it (`common.pc.xbd` reads every level).

## Game text

Subtitles, item descriptions and the other on-screen lines are in text tables inside `Resources\Xbox\*.xbd` (see
[language-tables.md](formats/language-tables.md)). A voice line's text id is its sound's number.

| Command | What it does |
|---|---|
| `dcotemod text list [--filter F] [--spoken] [--changed] [--json]` | Every line: id, whether it is spoken, whether you changed it, the archives that hold it, and its text |
| `dcotemod text get <id>` | One line's text (yours if you changed it) |
| `dcotemod text set <id> <text> [--work W]` | Changes a line |
| `dcotemod text reset <id>`, `dcotemod text reset --all` | Puts the game's text back |

An edit rewrites the English table of every archive that has the line, and writes those archives to
`<game>\mods\Resources\Xbox`; the game's own files are not changed. The changed lines are listed in
`<game>\mods\.dcotemod-text.json` (and, with `--work`, in the work folder's `text.json`). Only Windows-1252
characters can be shown by the game. Mod packs carry changed text (`"text"` in [mod-packs.md](mod-packs.md)).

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
| `dcotemod functions --signatures [--work W]` | Reads every extracted script and prints JSON: for each function called, how often, the argument counts used, the kinds of value passed at each place (`i` int, `f` Float, `s` String, `c` Character, `p` Point, `q` Quaternion) and the kind its result is put in. The Mod Studio's script checker uses it; see [safety.md](safety.md#the-script-checker) |
| `dcotemod version` | Prints the version |

## Exit codes

| Code | Meaning |
|---|---|
| 0 | Success |
| 1 | Unknown command, or some files failed: a script that did not compile or decompile, or a bundle that differs in `verify` |
| 2 | Error. The message starts with `ERROR:` |
| 3 | Access denied, usually because the game is under Program Files. Run from an administrator terminal |
