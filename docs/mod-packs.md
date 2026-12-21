# Mod packs

> A mod pack is a folder that describes changes to the game. It never holds the game's own files, so it is safe to
> share.

Players turn packs on and off on the **Mods** page of the
[DCoTE Launcher](https://github.com/coreydwillis/DCotE-Launcher). When they select **Play**, the launcher
applies the packs to their own copy of the game.

## Share a mod

**1. Export the pack**

In the Studio, select **Project > Export Mod Pack**. The pack takes its name, description and attribution from
**Project Settings**, and lists the changes it holds. Tick **Turn it on in the launcher's Mods list** to enable it at once.

Tick **AI was used to make art in this mod** if any of the mod's pictures, textures, models, sounds, voices, music or
writing were made or changed with generative AI. You can say what it was used for in **Project Settings**. The
launcher shows your answer with the pack.

> [!IMPORTANT]
> The AI usage answer is on the honor system. Nothing checks it, so please be honest: players rely on it to choose
> what they install.

From the command line:

```powershell
dcotemod pack export --name "My Mod" --work work
```

The pack is written to `<game>\mods\ModPacks\<id>`.

**2. Zip it**

Select **File > Open Mod Packs Folder** and zip the pack's folder.

**3. Share the zip**

Players select **Import...** on the launcher's **Mods** page (or run `dcotemod mods import <zip>`), then tick the pack.
The launcher's **KISS** view hides **Mods**. Turn it off at the top right to see the page.

For hosting on GitHub or a mod site, with templates for the pages, see [Share your mod](sharing.md).

## What a pack can hold

| Change | Stored as | Format |
|---|---|---|
| Script edits | Find and replace edits to the decompiled scripts | 1 |
| Settings | Single values in the settings XMLs | 1 |
| Files (sounds, loose pictures) | Your own files under `files\` | 1 |
| New scripts | The whole script, which is your own | 2 |
| Moved, copied and removed props | Numbers | 2 |
| Text | Your lines, by id | 2 |
| Collision | The game's triangles removed, and yours added | 2 |
| Textures inside packed files | Your pictures | 2 |
| Use points | Name, place and script | 3 |
| Tuning tables | Scale, add and your own points | 3 |
| Shader constants | Four numbers per constant | 3 |

The player's `dcotemod` applies changes of format 2 and 3 to their own copy of the game. The DCoTE Launcher setup
installs it with the launcher.

## Where packs live

```
<game>\
  mods\                    the mods folder: the game reads files here instead of its own
    ModPacks\
      modpacks.json        which packs are on, and their order
      all-weapons\
        modpack.json       the pack
      my-sounds\
        modpack.json
        files\             files that replace the game's, laid out like the game folder
          Pc Sound\SFX\05016.ogg
      .cache\              scripts and bundles built for packs, on the player's computer
    Scripts\, Settings\, ...   what applying the packs writes
    .modpacks.txt          the files applying wrote, so only those are removed again
```

The `mods` folder is shared with other tools. The DCoTE Launcher's `CoCHD.asi` and sucklead's DCoTEHook both make the game
read `<game>\mods\X` in place of `<game>\X`, and the Vortex mod manager installs this game's mods there. Packs in the
older `<game>\ModPacks` folder are moved into `mods\ModPacks` the first time they are read.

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
      "edits": [ { "op": "replace", "find": "nVar787 = 0;", "text": "nVar787 = 1;" } ]
    }
  ],
  "settings": [ { "xml": "settings", "values": { "Player/GodMode": "1" } } ]
}
```

| Field | Meaning |
|---|---|
| `format` | 1, 2 or 3, from [What a pack can hold](#what-a-pack-can-hold). Older tools refuse a higher number |
| `id` | The folder name: lower-case letters, digits and hyphens |
| `name`, `version`, `author`, `description` | Shown on the Mods page. `description` can be a string or an array of lines |
| `attribution` | Credits: whose work the mod uses, and their licenses. Shown on the Mods page |
| `changes` | What the pack changes, one line each. Written on export |
| `made_with`, `updated` | The tool that made the pack, and the date (yyyy-MM-dd) |
| `new_game` | `true` if the changes show only in a new game. The launcher says so |
| `tags` | Free words, such as `cheat`, `balance` or `sounds`. Shown on the Mods page |
| `ai_art` | `"yes"` if the author says AI was used to make the mod's art, `"no"` if not. Left out when the author did not say. Shown on the Mods page |
| `ai_note` | What AI was used for, in the author's words. Only with `"ai_art": "yes"` |
| `logo` | The pack's logo: a picture in the pack folder, such as `"logo.png"`. Shown in the Mod Studio and on the Mods page. See [Logo](#logo) |

The other fields hold the changes, described below.

## Logo

A pack can carry a logo. The Mod Studio and the launcher show it next to the pack's name, and show their own icon
when a pack has none or its logo fails a check.

| Rule | Limit |
|---|---|
| **Kind** | PNG or JPEG, known by the file's first bytes, not only its name |
| **File size** | 512 KB at most |
| **Picture size** | 64 x 64 to 512 x 512 pixels |
| **Shape** | Square or near square: the long side at most 1.25 times the short one |
| **Place** | A file in the pack folder: no `..`, no drive or absolute path, and no link out of the pack |

The size is read from the file's header before the picture is decoded, and a picture whose decoded size differs is
refused. Set the logo in **Project > Project Settings**; **Export Mod Pack** checks it and copies it into the pack as
`logo.png` or `logo.jpg`. From the command line, `pack export --logo <picture>` does the same and
`dcotemod pack logo <picture>` checks a picture.

## Script edits

`file` is the script's path under the extracted `src` folder. The edits are applied in order:

| `op` | What it does |
|---|---|
| `replace` | Replaces `find` with `text` |
| `insert_after` | Puts `text` right after `find` |
| `insert_before` | Puts `text` right before `find` |
| `append` | Adds `text` at the end of the script (no `find`) |

- `find` must occur exactly `count` times (default 1). With `"count": 0` it must occur at least once, and every
  occurrence is changed.
- `find` and `text` can be strings or arrays of lines. Line endings don't matter.
- If `find` is not found, usually because another pack changed the same lines, the pack is left out with an error.

A script that the game doesn't have is written whole, as one `append` edit with `"new": true`. It is added to the
bundle whose scripts share the most of its folder:

```json
{ "file": "scripts/01_house/dcote/GuardSpawn.hfs", "new": true, "edits": [ { "op": "append", "text": ["..."] } ] }
```

Every bundle that holds an edited script is rebuilt. The `06_refinery_explosion` bundle carries an older, undecompilable
copy of some shared scripts, so that level keeps the original, and a note says so.

## Level changes

```json
"levels": { "01_HOUSE": { "3.1231": [0, 0, 100, 90], "C4-1": [200, 0, 0, 0, 1, 0, 0] } },
"text": { "76": "A new line of text" },
"collision": { "01_HOUSE": { "removed": [6, 13, 20], "added": [ [0, 0, 0, 100, 0, 0, 100, 100, 0, 6] ] } },
"uses": { "01_HOUSE": [ { "name": "MOD_USE_1", "at": [120, 340, 150], "script": "gamescripts\\01_house\\dcote\\UseMod.hfs" } ] }
```

| Field | What it holds |
|---|---|
| `levels` | Moves by level and [id](commands.md#levels-and-models): X, Y, Z in centimetres, the turn in degrees, then optionally the scale, tilt and roll |
| `text` | Changed on-screen lines, by id |
| `collision` | Per level, the numbers of the game's triangles that go (in `level collision --obj` order) and the added triangles: three corners in centimetres and a surface type |
| `uses` | Per level, added use points: a unique name (capitals, digits and `_`), a place in centimetres and the script it runs. The script goes in the pack as a new script |

When two packs move the same prop, change the same line or add a use point with the same name, the later pack wins,
with a warning. Collision changes from several packs are all used.

## Tuning tables and shaders

```json
"tables": { "44": { "name": "Player/PlayerImpactDamage", "count": 24, "scale": 0.5 } },
"shaders": { "BlackNWhite.pso": { "c0": [0.45, 0.45, 0.1, 1] } }
```

- **`tables`**, by table number: `scale` and `add` change every output; `points` (`[[input, output], ...]`) replace the
  curve first. A table whose size doesn't match `count` is left alone. See [Tuning tables](formats/io-tables.md).
- **`shaders`**, by file and register: the player's dcotemod writes a copy of their shader with these numbers. A
  shader you replaced whole goes under `files\Resources\PC\SHADERS`. See [Shaders](formats/shaders.md).
  A later whole shader replacement supersedes earlier constant edits. Constant edits after a replacement
  rebuild the stock shader with those edits, since a custom shader can use its registers differently.

## Textures inside packed files

```json
"textures": [ { "file": "Resources/Xbox/01_HOUSE.pc.xbd", "id": 1, "image": "textures/Resources/Xbox/01_HOUSE.pc.xbd/1.png" } ]
```

Most textures sit inside the game's packed files, which a pack can't ship. The pack carries your picture instead, and
the player's dcotemod encodes it into their copy at the texture's size and format.

## Settings

```json
"settings": [
  { "xml": "Inventory", "values": { "tommygunammo/Max_Quantity": "400" } },
  { "xml": "Weapons", "values": { "Weapons/Shotgun/Damage": "30.0" } }
]
```

The game keeps 25 settings XMLs inside `CoCMainWin32.exe`. `dcotemod xml values <name>` lists every value with its
path.

- A path is the element names below the root, separated by `/`. `Name[2]` picks the second of several elements with
  the same name.
- A single value can also be written as `{ "xml": "settings", "path": "Player/GodMode", "value": "1" }`.
- When the packs are applied, each changed XML is read from the player's exe, changed, and written to
  `mods\Settings\<name>.xml`. The DCoTE Launcher loads it into the game's memory before the game starts.
- A changed XML can't be longer than the original. Comments are removed if needed; a pack that still doesn't fit is
  left out with an error.

## Files

Everything under the pack's `files\` folder replaces the game file at the same path. For example,
`files\Pc Sound\SFX\05016.ogg` replaces `<game>\Pc Sound\SFX\05016.ogg`. If two packs bring the same file, the later
pack wins, with a warning.

> [!IMPORTANT]
> A pack carries game data only. Programs (`.exe`, `.dll`, `.asi` and the like), anything under `files\Engine\`, and
> names starting with a dot are left out when packs are applied. A pack that names a path outside itself or the game
> folder (with `..`, a drive or a full path) is refused.

## Applying packs

`mods\ModPacks\modpacks.json` holds which packs are on and their order:

```json
{ "format": 1, "enabled": ["god-mode", "all-weapons"], "order": ["all-weapons", "god-mode", "more-ammo"], "tool": "C:\\...\\dcotemod.exe" }
```

The launcher's Mods page and `dcotemod mods` both edit it. When two packs change the same thing, the later one wins.

When you select **Play** (or run `dcotemod mods apply`):

1. The files the last apply wrote, listed in `.modpacks.txt`, are removed. Other files in `mods` are left alone.
2. The first time, the game's original bundles are unpacked into `mods\ModPacks\.cache\base`.
3. Only the edited scripts are decompiled, edited, compiled and rebuilt into their bundles, which are cached.
4. The enabled packs are written into `mods`.

A pack with an error is left out and the others are still applied. The launcher shows the errors and asks whether to
play anyway.

The launcher finds `dcotemod.exe` from the path in `modpacks.json`, its own `_DCoTELauncher\DCoTE-mods` folder, or a copy in
`Engine\` or `mods\ModPacks\`.

**DCoTEHook.** Packs applied with `dcotemod mods apply` also work with sucklead's
[DCoTEHook](https://github.com/sucklead/DCoTEHook), except `LanguageRemap.xml`. Settings work only on the GOG and
Steam `CoCMainWin32.exe`.

## Built-in packs

These ship with the DCoTE Launcher and live in [packs/](../packs). They contain only the edits shown.

| Pack | What it changes |
|---|---|
| All Weapons | `generalprelevelsetup.hfs`: the developers' switch `nVar787`, which gives every weapon at level start |
| Unlock Difficulties and Cinematics | The same script's switches `nVar785` and `nVar786` |
| God Mode | `settings`: `Player/GodMode` = 1 |
| Double Ammo Capacity | `Inventory`: `Max_Quantity` of the five ammo types, doubled |
| Developer Debug Menu (experimental) | `settings`: `Application/AllowDebugMenu` = 1. What it opens is not known yet |

## Commands

```powershell
dcotemod mods                                  # list packs; [x] = on
dcotemod mods import my-mod.zip                # add a shared pack
dcotemod mods enable all-weapons god-mode
dcotemod mods move god-mode up
dcotemod mods apply                            # what the launcher does on Play
dcotemod mods clear
dcotemod pack new my-mod --name "My Mod"       # an empty pack to write by hand
dcotemod pack export --name "My Mod" --work work
dcotemod pack load my-mod.zip --work work     # a pack's changes back into a project
```

## Load a Pack into a Project

`dcotemod pack load <pack folder or .zip> --work <project>` puts a pack's changes back into a project, so you can
keep working on a mod you or someone else shared. Add `--dry-run` to see what would change first.

| Part of the pack | Where it goes |
|---|---|
| Script edits | The project's extracted scripts. Each script takes all of its edits or none, and a script whose lines differ is left out with a note |
| New scripts | Written into the project, unless it already has a different script at that path |
| Settings | The project's `settings.json`, each value checked against the game's XML |
| Moved props, text, collision, use points, tuning tables | The project's own lists in the game folder, which are written again. Where the project and the pack change the same thing, the pack wins |
| Shader constants and compiled shader replacements | Loaded into the project's shader edits |
| Other replaced files, sounds, pictures | Not loaded: listed, so you can put them back from the Studio |

The game folder must hold this project's changes (the project open in the Studio last). The command ends with exit
code 1 when it left anything out.

See the [Command reference](commands.md#mod-packs) for every option.

## Related

- [Dark Corners of the Earth Launcher](https://github.com/coreydwillis/DCotE-Launcher)
- [Getting started](getting-started.md#how-mods-reach-the-game)
- [Command reference](commands.md#mod-packs)
