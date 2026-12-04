# Roadmap

## Status key

| Mark | Meaning |
|---|---|
| ✅ | Works and has been tested |
| 🧪 | Tooling exists, but the result hasn't been checked in the game |
| ❓ | Not known yet |
| 🛠 | No tool yet |

## Scripts

| | Item |
|---|---|
| ✅ | Take apart and rebuild every bundle, byte-identical (`dcotemod verify`) |
| ✅ | Decompile and recompile scripts. About 98% recompile byte-identical |
| ✅ | Extract / edit / build / install / restore workflow, with automatic backup. Tested on a copy of the game folder |
| 🧪 | A modded bundle running in the game. The first in-game check is to change a value whose effect is easy to see, for example the health-loss multiplier |
| 🧪 | New scripts added to a bundle (`build --add-to`) being found by path from other scripts |
| ❓ | Saves store the state of running scripts (their constants included), so loading a save seems to keep the old scripts. Damage was unchanged after loading a save. Being checked with a new game |

## Difficulty

| | Item |
|---|---|
| 🧪 | Edit the health-loss multiplier, the enemy stat presets and per-level `DIFF_` globals (see [difficulty.md](difficulty.md)) |
| 🛠 | `dcotemod difficulty <preset>`: apply a ready-made set of edits, such as "Mythos+" or "glass cannon" |

## Enemies

| | Item |
|---|---|
| 🧪 | More or faster enemies in levels that already spawn waves |
| 🧪 | More enemies of a type the level already registers |
| ❓ | Enemy types whose art is not packed into the level |
| 🛠 | A "spawn here" debug script you can bind to a key or trigger |

## Sounds

| | Item |
|---|---|
| 🧪 | Replacing a `.ogg` with one of the same name |
| 🧪 | Playing any existing sound from a script |
| ❓ | A new sound file with a new number |
| ✅ | Sound browser: play any sound, replace or restore it, and list the scripts that play it (`dcotemod sound`, Sounds section) |

## Levels and art

| | Item |
|---|---|
| 🧪 | Viewing levels. Trololp's [COC_DCoTE_export](https://github.com/Trololp/COC_DCoTE_export) converts a level's `.naf` to glTF, and works on the GOG build (tried on chapter 1). It has no license, so it is not included here; our own exporter is planned |
| ❓ | New areas. These need geometry (`.naf`), navigation (`.AI*`) and packed data (`.xbd`); a long way off |
| 🛠 | Taking apart and rebuilding `.xbd`. sucklead's xbdsplit has no license, so this would be a new implementation from the format notes, or would need sucklead's permission |
| 🛠 | Textures. The same applies to sucklead's DCoTETex |

## Tooling

| | Item |
|---|---|
| ✅ | Mod packs applied through a `mods\` folder (DCoTEHook's layout) instead of overwriting `Scripts\`; the HD Patch's CoCHD.asi reads it, and the launcher has a Mods tab |
| ✅ | DCoTE Mod Studio (Godot app). Game section (paths, extract/build/install/restore/verify), Scripts section (tree, search, editor with completion, build + install), Sounds section (browse, play, replace, restore, find uses) |
| ✅ | Mod Studio: a Settings screen for the 25 XMLs built into the exe, and Export Mod Pack |
| ✅ | A mod pack format: script find/replace edits, settings values and replacement files, applied on the player's own copy, so packs hold no game content ([mod-packs.md](mod-packs.md)) |
| 🛠 | Mod Studio: Difficulty presets, Enemies, a Levels 3D viewer (glTF) |
| 🛠 | Mod packs: new scripts (not only edits), zip import on the launcher's Mods tab, and finding what AllowDebugMenu opens |
