# Mod packs

A mod pack is a folder that describes changes to the game. Players turn packs on and off on the **Mods** tab of the
[HD Patch launcher](https://github.com/coreydwillis/CoC-DCotE-HD-Patch), or with `dcotemod mods`. DCoTE Mod Studio
makes packs from your work with **Project > Export Mod Pack**.

A pack never contains the game's own files. Script changes are stored as small find/replace edits. Settings changes
are stored as single values. Both are applied to the player's own copy of the game when the pack is turned on.

To share a pack, zip its folder. Players add it with **Import...** on the launcher's Mods tab, or
`dcotemod mods import <zip>`, then tick it.

## Where packs live

```
<game>\
  mods\                      the mods folder: the game reads files here instead of its own (see below)
    ModPacks\
      modpacks.json          which packs are on, and their order
      all-weapons\
        modpack.json         the pack
      my-sounds\
        modpack.json
        files\               files that replace the game's, laid out like the game folder
          Pc Sound\SFX\05016.ogg
      .cache\                scripts unpacked from the game and bundles built for packs (made on the player's PC)
    Scripts\, Settings\, ... what applying the packs, or Mod Studio's Install, writes
    .modpacks.txt            the files applying wrote, so only those are removed again
    Backgrounds\, Resources\, MainMenu\   edited copies from the Textures screen or `dcotemod texture`
    .dcotemod-textures.txt   the textures replaced that way
```

The `mods` folder is the one other tools use too. The HD Patch's hook (CoCHD.asi) and sucklead's DCoTEHook both make
the game read `<game>\mods\X` in place of `<game>\X`, and the Vortex mod manager installs this game's mods there. So
the packs, and the files they write when applied, sit where any of these setups will find them.

Studio exports a pack straight into `<game>\mods\ModPacks\<id>`, so the launcher finds it without any copying. To share
a pack, zip its folder; the player unzips it into their own `mods\ModPacks` folder. Packs in the older
`<game>\ModPacks` folder are moved into `mods\ModPacks` the first time the launcher or dcotemod reads them.

## modpack.json

```json
{
  "format": 1,
  "id": "all-weapons",
  "name": "All Weapons",
  "version": "1.0",
  "author": "DCoTE-mods",
  "description": "Every level starts with all the weapons and ammo.",
  "new_game": false,
  "tags": ["cheat", "weapons"],
  "scripts": [
    {
      "file": "scripts/general/generalprelevelsetup.hfs",
      "edits": [
        { "op": "replace", "find": "nVar787 = 0;", "text": "nVar787 = 1;" }
      ]
    }
  ],
  "settings": [
    { "xml": "settings", "values": { "Player/GodMode": "1" } }
  ]
}
```

| Field | Meaning |
|---|---|
| `format` | 1, or 2 when the pack adds scripts, moves props, changes text or collision, or replaces textures inside packed files, or 3 when it adds use points or changes tuning tables or shader constants. A pack with a higher number is refused by older tools. |
| `id` | The folder name. Lower case letters, digits and dashes. |
| `name`, `version`, `author`, `description` | Shown on the launcher's Mods tab. `description` can be a string or an array of lines. |
| `attribution` | Credits: whose work the mod uses or builds on, and their licenses. Written by the mod's author (Project Settings in Studio). Shown on the Mods tab. |
| `changes` | What the pack changes, one line each, such as `Script 01_house/x.hfs: 2 edits` or `Sound replaced: SFX\05016.ogg`. Made by Studio on export, not written by hand. Shown on the Mods tab. |
| `made_with`, `updated` | The tool that made the pack and the date (yyyy-MM-dd). |
| `new_game` | `true` if the changes only show in a new game (the launcher says so). |
| `tags` | Free words, such as `cheat`, `balance`, `sounds` or `experimental`. |
| `scripts` | Edits to level scripts. See below. |
| `settings` | Values in the settings XMLs built into the exe. See below. |

### Script edits

`file` is the script's path under the decompiled `src` folder, the same path `dcotemod extract` gives it. The edits
are applied in order to the decompiled source:

| `op` | What it does |
|---|---|
| `replace` | replaces `find` with `text` |
| `insert_after` | puts `text` right after `find` |
| `insert_before` | puts `text` right before `find` |
| `append` | adds `text` at the end of the script (no `find`) |

`find` must occur exactly `count` times (default 1). With `"count": 0` it must occur at least once, and every
occurrence is changed. If the text is not found, the pack is left out with an error. This happens when another pack
changed the same lines first. `find` and `text` can be strings or arrays of lines. Line ends do not matter.

A script can be part of several bundles. `generalprelevelsetup.hfs` is in all of them. Every bundle that holds the
script is rebuilt. One bundle, `06_refinery_explosion`, carries an older copy of some shared scripts, made by an
older script compiler. Its copy cannot be decompiled, so that level keeps the original, and a note says so.

Applying script edits needs `dcotemod.exe`. It is the only tool that can decompile and compile scripts.
`dcotemod mods apply` does the following:

1. The first time, it unpacks the game's original bundles into `mods\ModPacks\.cache\base`. It uses the backup of the
   originals if `dcotemod install` made one.
2. It decompiles only the scripts that packs edit, and applies the edits.
3. It compiles the edited scripts and rebuilds the bundles that hold them.
4. It writes them to `mods\Scripts\`.

The bundles built for a set of edits are cached. Applying the same packs again takes well under a second. The
launcher runs `dcotemod.exe` for packs that edit or add scripts, move props, change text or collision, or replace packed textures. It uses the path that `dcotemod` records in
`modpacks.json` each time it runs, or a `dcotemod.exe` placed in `Engine\` or `mods\ModPacks\`.

A script the game doesn't have (one the Mod Studio's Add menu made, for example) is written whole, as one `append`
edit, with `"new": true`. It is compiled and added to the bundle whose scripts share the most of its folder, for that
build only:

```json
{ "file": "scripts/01_house/dcote/GuardSpawn.hfs", "new": true, "edits": [ { "op": "append", "text": ["..."] } ] }
```

### Moved props and text

```json
"levels": { "01_HOUSE": { "3.1231": [0, 0, 100, 90], "C4-1": [200, 0, 0, 0, 1, 0, 0] } },
"text": { "76": "A new line of text" }
```

`levels` holds the moves of `dcotemod model move`, by level and prop id (`n`, `n.k`, `R3.12`, `4.62/1` or a copy
`C4-1`): X, Y, Z in game units (centimetres), the turn in degrees, then optionally the scale, and the tilt and roll.
`text` holds changed on-screen lines by id. Applying them needs `dcotemod.exe`: it writes the level archives from the
player's own copy of the game, so no game file is ever in a pack. A later pack's move of the same prop, or change of
the same line, wins. The player's own moves and text (the lists in `mods\`) are not touched.

### Collision

```json
"collision": { "01_HOUSE": { "removed": [6, 13, 20], "added": [ [0, 0, 0, 100, 0, 0, 100, 100, 0, 6] ] } }
```

A level's changed collision (`dcotemod level collision --import`, the Levels screen's Collision menu): the numbers of
the game's triangles that go (in the order `dcotemod level collision <LEVEL> --obj` lists them, from 0) and the
triangles the pack adds, each three corners (X, Y, Z in centimetres, Z up) and a surface type. A triangle whose
corners moved is one removed and one added. The player's dcotemod builds the level's new collision from their own
copy. When two packs change the same level's collision, both changes are used, with a warning.

### Use points

```json
"uses": { "01_HOUSE": [ { "name": "MOD_USE_1", "at": [120, 340, 150], "script": "gamescripts\\01_house\\dcote\\UseMod.hfs" } ] }
```

Spots the player can use that the level doesn't have (`dcotemod level uses --add`, Levels > Add > Use Point Here):
each a name (capital letters, digits and `_`, unique in the level), where it is (X, Y, Z in centimetres, Z up) and the
script it runs, as the game names its scripts. The script itself goes in the pack as a new script. The player's
dcotemod copies one of the level's own use points with the new place and script, so no game data is in the pack. When
two packs add a use point of the same name to a level, the later pack's is used, with a warning. A pack with use points
is format 3.

### Tuning tables

```json
"tables": { "44": { "name": "Player/PlayerImpactDamage", "count": 24, "scale": 0.5 } }
```

Changed tuning tables of `common.xbd` (`dcotemod table set`, the Difficulty screen's Tuning Tables tab), by number:
`scale` and `add` change every output; `points` (`[[input, output], ...]`) replace the curve with the pack's own before
that. `count` is the table's size, so a table that doesn't match is left alone. The pack holds only the change, never
the game's numbers. When two packs change the same table, the later pack's change is used, with a warning. A pack with
tables is format 3. See [io-tables.md](formats/io-tables.md).

### Shaders

```json
"shaders": { "BlackNWhite.pso": { "c0": [0.45, 0.45, 0.1, 1] } }
```

Changed built-in shader constants (`dcotemod shader def`), by shader file and register: the player's dcotemod writes a
copy of their own shader with these numbers into the mods folder. A shader the author replaced with their own compiled
one (`dcotemod shader replace`) is a file in `files\Resources\PC\SHADERS`, like any other file the pack brings. A pack
with shader constants is format 3. See [shaders.md](formats/shaders.md).

### Textures inside packed files

```json
"textures": [ { "file": "Resources/Xbox/01_HOUSE.pc.xbd", "id": 1, "image": "textures/Resources/Xbox/01_HOUSE.pc.xbd/1.png" } ]
```

Most textures sit inside the game's packed files (`Resources\Xbox\<LEVEL>.pc.xbd`, `common.pc.xbd`,
`Backgrounds\<LEVEL>\NifExport.pc.naf`), which a pack can't ship. A pack carries the picture instead (`.png` or `.tga`,
in the pack's own folder), and `dcotemod mods apply` encodes it into the player's copy of the file, at the texture's
size and format, as `dcotemod texture replace` does. Textures are applied before moved pieces and room parts, which keep
them. A later pack's picture for the same texture wins, with a warning. Export Mod Pack takes the picture kept in the
project, or reads the texture back from the mods folder as a PNG.

### Settings

The game keeps 25 settings files as XML text inside `CoCMainWin32.exe`, not as files on disk. Among them are weapon
damage, ammo capacity, AI senses and speeds, and the player's god mode. `dcotemod xml list` names them all.
`dcotemod xml values <name>` lists every value with its path.

```json
"settings": [
  { "xml": "Inventory", "values": { "tommygunammo/Max_Quantity": "400" } },
  { "xml": "Weapons", "values": { "Weapons/Shotgun/Damage": "30.0" } }
]
```

A path is the element names below the root element, separated by `/`. When the same name appears more than once
under one parent, `Name[2]` picks the second one. A plain `Name` is the same as `Name[1]`. A single entry can also be
written as `{ "xml": "settings", "path": "Player/GodMode", "value": "1" }`.

When packs are applied, each changed XML is read from the player's exe, the values are set, and the result is written
to `mods\Settings\<name>.xml`. If a pack ships its own `files\Settings\<name>.xml`, the values are set in that copy
instead.

The game stores each XML's length in the 4 bytes after it, so a changed XML can be no longer than the original. A
shorter one is padded with spaces. If a change makes it too long, comments are removed first. If it is still too long,
the pack is left out with an error. Changing values never makes it much longer.

### Files

Everything under the pack's `files\` folder replaces the game file at the same path. For example,
`files\Pc Sound\SFX\05016.ogg` replaces `<game>\Pc Sound\SFX\05016.ogg`. Studio puts your replaced sounds here. If two
packs bring the same file, the one lower in the list wins, and a warning says so.

A pack carries game data only. Programs (`.exe`, `.dll`, `.asi`, scripts for Windows and the like), anything under
`files\Engine\` (where the game and the hook that reads the mods folder live) and names starting with a dot (the lists
dcotemod keeps) are left out when packs are applied, with a warning. Paths a pack names (scripts, levels, textures,
pictures) must stay inside the pack or the game folder: a pack whose `modpack.json` names one with `..`, a drive or
a full path is refused when it is imported or loaded.

## Turning packs on and off

`mods\ModPacks\modpacks.json` holds which packs are on and their order:

```json
{ "format": 1, "enabled": ["god-mode", "all-weapons"], "order": ["all-weapons", "god-mode", "more-ammo"], "tool": "C:\\...\\dcotemod.exe" }
```

The launcher's Mods tab and `dcotemod mods enable|disable|move` both edit this file. When two packs change the same
thing, the later one in the order wins.

Applying the packs is what the launcher does when you press Play, and what `dcotemod mods apply` does. It works in
this order:

1. It removes the files the last apply wrote to `mods\`, as listed in `.modpacks.txt`. Other files in `mods\` are left
   alone. These are files you put there by hand or with another mod manager.
2. It writes the enabled packs into `mods\`.

A pack with an error is left out, and the others are still applied. The launcher shows the errors and asks whether to
play anyway. With no pack enabled, `mods\` is cleaned up.

## How the game reads `mods\`

The game opens its files with paths relative to `Engine\`, such as `..\Scripts\01_house.bat`. The HD Patch's
`CoCHD.asi` hooks the exe's `CreateFileA` and `GetFileAttributesA`, and FMOD's sound loading. When
`<game>\mods\Scripts\01_house.bat` exists, the game gets that file instead. Before the game starts, the ASI also
writes each `mods\Settings\<name>.xml` over the matching XML in the exe's memory. The file on disk is never changed.

This is the same layout as sucklead's [DCoTEHook](https://github.com/sucklead/DCoTEHook), so packs applied with
`dcotemod mods apply` also work with DCoTEHook. The one exception is `LanguageRemap.xml`: DCoTEHook's range for it is
one byte shorter than the text. The settings addresses are DCoTEHook's. They are for the
`CoCMainWin32.exe` of the GOG and Steam releases. On another exe the settings are skipped, and the log says so.

## Built-in packs

These ship with the HD Patch and live in [packs/](../packs). They contain only the edits shown here:

| Pack | What it changes |
|---|---|
| All Weapons | `generalprelevelsetup.hfs`: the developers' switch `nVar787` that gives every weapon at level start |
| Unlock Difficulties and Cinematics | the same script's switches `nVar785` and `nVar786` |
| God Mode | `settings`: `Player/GodMode` = 1 |
| Double Ammo Capacity | `Inventory`: `Max_Quantity` of the five ammo types, doubled |
| Developer Debug Menu (experimental) | `settings`: `Application/AllowDebugMenu` = 1; what it opens is not known yet |

## Commands

```powershell
dcotemod mods                                  # list: [x] = on
dcotemod mods import my-mod.zip                # a pack someone shared (the launcher's Import... button)
dcotemod mods enable all-weapons god-mode
dcotemod mods move god-mode up
dcotemod mods apply                            # what the launcher does on Play
dcotemod mods clear
dcotemod pack new my-mod --name "My Mod"       # an empty pack to write by hand
dcotemod pack export --name "My Mod" --work work   # a pack from your work (what Studio's Export does)
dcotemod xml values Weapons                    # every weapon value
dcotemod xml set Weapons Weapons/Shotgun/Damage 30.0 --work work   # a settings change to export
```
