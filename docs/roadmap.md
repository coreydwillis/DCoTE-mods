# Roadmap

> What works, what is built but not yet checked in the game, and what comes next.

Everything was checked on the GOG build. For what is known about the game's data behind each item, see
[Research notes](research.md).

| Status | Meaning |
|---|---|
| ✅ | Works and has been tested |
| 🧪 | Built, but the result has not been checked in the game |
| ❓ | Not known yet |
| 🛠 | No tool yet |

## Scripts

| Status | Feature |
|---|---|
| ✅ | Split and rejoin every bundle byte-identical (`dcotemod verify`) |
| ✅ | Decompile and recompile scripts; about 98% recompile byte-identical |
| ✅ | Extract, edit, build, install into the `mods` folder, and restore |
| ✅ | A script checker for what the compiler accepts silently, checked against every game script |
| ✅ | Safety snippets that compile and decompile unchanged; [safety.md](safety.md) |
| ✅ | Removing a prop offers to turn off the script lines that act on it, and turns them on again when it returns |
| 🧪 | A modded bundle changing the game, such as a new health-loss multiplier |
| 🧪 | New scripts added to a bundle (`build --add-to`) found by path from other scripts |
| 🧪 | Whether a new global flag (the **Only Once** snippet) needs creating before its first use |

## Difficulty and enemies

| Status | Feature |
|---|---|
| 🧪 | `dcotemod tune` and the Difficulty screen: 66 named values, five presets |
| 🧪 | Tuning tables: the 148 curves in `common.xbd`, 21 named; scale, shift or redraw, carried in packs |
| 🧪 | More or faster enemies in levels that already spawn waves |
| 🧪 | **Add > Character Spawn Here**: new characters of a type the level already uses |
| ❓ | Enemy types whose art is not in the level's archive |
| 🛠 | Names for the other 127 tuning tables, and the levels' own tables |

## Levels and models

| Status | Feature |
|---|---|
| ✅ | Every level, prop and character in 3D, lit as in the game, and exported to glTF |
| ✅ | Animated props placed by their bones; characters in their rest pose |
| ✅ | Move, turn and scale props, seen working in the game |
| ✅ | Save points named in Levels, with the node that holds their save logic |
| ✅ | Use points shown with their scripts |
| ✅ | Script markers for every `MakePoint`, movable, with unique names |
| 🧪 | Contact shadows: a moved prop's old shadow is lifted and a soft one is drawn at its new place |
| ✅ | Each project has its own game state; Explore mode for looking without changing |
| 🧪 | Removing props, items, room parts and pieces; copies of props and items |
| 🧪 | Moved and new save points |
| 🧪 | Moved, turned-off and added use points (added ones carried in packs) |
| 🧪 | Collision: edit as OBJ, add shapes and cuts, move loose pieces; collision follows moved props |
| 🧪 | Add menu: spawns, sounds, player teleport and look, walk-to, named and glance points |
| 🛠 | Copying room parts (walls, rocks, barriers) |
| 🛠 | Placing and animating cameras |
| 🛠 | Animations |
| ❓ | New areas: needs geometry, navigation and packed data together |

## Media

| Status | Feature |
|---|---|
| ✅ | Sound browser: play, replace, restore, record over, and find the scripts that play a sound |
| ✅ | Text: edit any line, with links to its voice line and script lines |
| ✅ | Textures: view and replace any texture, written to the `mods` folder |
| 🧪 | Replaced textures and edited text in the game |
| 🧪 | Larger textures than the game's |
| 🧪 | Shaders: change built-in constants or replace a shader, carried in packs |
| ❓ | A new sound file with a new number |

## Tooling

| Status | Feature |
|---|---|
| ✅ | Mod packs applied through the `mods` folder by the launcher's Mods tab, with zip import |
| ✅ | Packs carry script edits, new scripts, settings, sounds, textures, text, moved props, collision, use points, tuning tables and shaders, never game files |
| 🧪 | Logs screen: the live game log and crash reports, checked with sample logs |
| 🛠 | Finding what the developer debug menu opens |
| 🛠 | Loading a mod pack back into a project, to carry on from a clone of a mod's repository |

## Platforms

| Status | Platform |
|---|---|
| ✅ | Windows 10 and 11 (64-bit): the Studio and `dcotemod` |
| 🛠 | macOS |
| 🛠 | Linux |

The goal for macOS and Linux is a Studio that reads a copy of the game's files, lets you edit them, and exports mod
packs. The first versions may leave out what runs the game itself: **Install**, **Run**, the live game log and crash
reports. Players would still apply the packs on Windows with the HD Patch launcher.

What stands in the way today:

- `dcotemod` targets `net9.0-windows` and plays sounds with NAudio's Windows audio output. Sound playback needs a
  replacement that works on every platform, or can move into the Studio.
- The Studio looks for the tool as `dcotemod.exe`, and starts the game as `CoCMainWin32.exe`, which runs only on
  Windows.
- Builds and releases are made on Windows only. `build.ps1` would need macOS and Linux export presets and a
  `dcotemod` build for each platform.

## What to work on next

In order of what it unlocks for mods:

1. **Check in the game** what is built but not seen there yet: removed props and their collision, prop copies,
   collision shapes and cuts, text and texture edits.
2. **Use points and save points in the game**: moved, turned off and added ones, and copied Elder Signs.
3. **Tuning tables in the game**: fall damage and recoil, then names for more tables.
4. **Shaders in the game**: a changed constant showing, then an assembler for `vs_1_1` and `ps_1_x`.
5. **Lighting**: point lights at the lamps' glows, fitted to the baked lighting.
6. **Animations**: follow the `CHAR` pairs into `RESL`, then play them in Models.
7. **Cameras**: camera markers and paths in Levels, written as script calls.
8. **Room part copies**: writing shapes into `NifExport.naf`.
9. **AI navigation**: find the nav mesh the exe uses, then show where characters can walk.
10. **macOS and Linux**: a Studio that pulls in the game's content, edits it and exports mod packs. See
    [Platforms](#platforms).

## Related

- [Research notes](research.md)
- [CONTRIBUTING.md](../CONTRIBUTING.md)
