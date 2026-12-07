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
| ✅ | The game's scripts decompiled once and shared: each project copies them in seconds |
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
| ✅ | **Add > Character Spawn Here** copying a police officer: no crash, seen in the game |
| 🧪 | Copies of other characters (cultists): no crash; their start and event scripts now run on the copy too |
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
| ✅ | Adding props and items, with their textures |
| 🧪 | Removing props, items, room parts and pieces; copies of props and items |
| 🧪 | Moved and new save points |
| 🧪 | Moved, turned-off and added use points (added ones carried in packs) |
| ✅ | Adding collision shapes |
| 🧪 | Collision: edit as OBJ, cuts, move loose pieces; collision follows moved props |
| ✅ | Moving player teleports, walk-to points of characters, shot targets and existing character spawns (nearby) |
| 🧪 | Add menu: player look, walk-to, named and glance points |
| ✅ | Add menu: positional sounds no longer crash the game |
| 🧪 | Positional sounds heard in the game (volume now kept at the game's 0 to 1) |
| 🛠 | Copying room parts (walls, rocks, barriers) |
| 🛠 | Placing and animating cameras |
| 🛠 | Animations |
| ✅ | 3D view: orthographic and axis views (Numpad 5, 7, 1, 3), Overdraw, and draw counts in the FPS counter |
| 🛠 | 3D view tools from Godot: snap to floor, ruler, grid, marker kinds, local space. See [The 3D View Compared with Godot](studio/3d-view.md) |
| ❓ | New areas: needs geometry, navigation and packed data together |

## Media

| Status | Feature |
|---|---|
| ✅ | Sound browser: play, replace, restore, record over, and find the scripts that play a sound |
| ✅ | Text: edit any line, with links to its voice line and script lines |
| ✅ | Textures: view and replace any texture, written to the `mods` folder |
| ✅ | Textures: a thumbnail size slider, kept between runs |
| ✅ | Replaced textures (the main menu picture too) and edited text in the game |
| ✅ | Recording over a sound and replacing it in the game |
| 🧪 | Larger textures than the game's |
| 🧪 | Shaders: change built-in constants or replace a shader, carried in packs |
| ❓ | A new sound file with a new number |

## Tooling

| Status | Feature |
|---|---|
| ✅ | Mod packs applied through the `mods` folder by the launcher's Mods tab, with zip import |
| 🧪 | Mod pack logos: set in Project Settings, checked and copied on export, shown in the Studio and the launcher |
| ✅ | Packs carry script edits, new scripts, settings, sounds, textures, text, moved props, collision, use points, tuning tables and shaders, never game files |
| 🧪 | Logs screen: the live game log and crash reports, checked with sample logs |
| ✅ | The game hook kept current from the Studio, so modded bundles larger than the game's load |
| 🛠 | Finding what the developer debug menu opens |
| 🛠 | Loading a mod pack back into a project, to carry on from a clone of a mod's repository |

## Platforms

| Status | Platform |
|---|---|
| ✅ | Windows 10 and 11 (64-bit): the Studio and `dcotemod` |
| 🧪 | macOS (Apple silicon and Intel): `dcotemod` builds; the Studio exports from the same project |
| 🧪 | Linux (x86-64): `dcotemod` builds; the Studio exports from the same project |

The goal for macOS and Linux is a Studio that reads a copy of the game's files, lets you edit them, and exports mod
packs. The first versions may leave out what runs the game itself: **Install**, **Run**, the live game log and crash
reports. Players would still apply the packs on Windows with the Complete Launcher.

What is done: `dcotemod` targets `net9.0` and finds files whatever the case of their names, `build.ps1 -Platform`
builds for each system, and `tests/portable-cli.sh` runs the modding workflow without the game's files. **Run** and
**Stop** are turned off outside Windows. What is left: running the test and the Studio exports on macOS and Linux in
CI, and sound conversion from MP3, AAC and WMA, which uses Windows' decoders.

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

## Requested

Asked for and not built yet, roughly in the order they will be worked on.

- [ ] **Character spawns that work**: police copies work in the game. Cultist copies no longer crash; check that
  they show up now that their start and event scripts run on the copy.
- [ ] **Positional sounds**: they no longer crash; check they can be heard, and add an option to loop them.
- [ ] **Moved character spawns** that crash when moved far: find what else names the character's place (paths,
  triggers, other scripts) and offer to move it too.
- [ ] **Use points**: show and edit the radius; find why a moved use point (the police car) stopped working and
  disappeared from Levels.
- [ ] **Remove** script markers (use points and the like), and **Duplicate** for props such as barriers.
- [ ] **Script line links**: the Inspector opens the exact script line of a selected marker.
- [x] **Walk-to paths**: dotted lines between a character's walk-to points, with a toggle.
- [ ] **Unused labels**: markers named by a script (`police4finalposition`) say Unused when they are used.
- [x] **Map speed** in Levels: the map draws every footprint at once and shows small items only when zoomed in.
- [ ] **Facing arrows** on objects and characters, and optional vision cones from their settings.
- [ ] **Text**: tell subtitles apart from text only on screen. The Subtitle dialog's buttons say what they do.
- [ ] **Textures**: the Main Menu Picture group holds only what the main menu uses; the rest goes into groups that
  fit. Names for textures found by reading their words and what they show.
- [ ] **Lore** under World: facts about the people and places, gathered from the game's text and from what textures
  show (newspaper clippings), kept in the user's project.
- [ ] **Every character covered** on the Characters screen. The list is built from the character models in each
  level's archive: 53 classes and 69 named models, every class the scripts register. Still to cover:
  - [x] Story characters with no model of their own, who use another's (one uses the Inmate's, others a Marine's or
    the Sailor Captain's): the filter finds them by the names the scripts give them.
  - [ ] Rows of their own for those characters, with their spawns, voice lines and scripts.
  - [ ] Creatures built as level objects rather than characters (bosses and set pieces): find them among the
    skinned objects and list them.
  - [ ] `06_REFINERY_EXPLOSION.xbd` has no `.pc.xbd` beside it, so `model list` skips it: find where its resources
    are and read it.
  - [ ] Characters seen only in cutscenes, and the player's own body (other than the mirror image).
  - [ ] The unused older archives (`HOUSE.xbd`, `02_STREETS_ONE.xbd`, `05_STREETS_THREE.xbd`, `07_ESOTERIC_ORDER.xbd`)
    hold extra variants the game never loads: leave them out, or show them marked as unused.
- [ ] **Weapon textures**: the textures `common.pc.xbd` holds only as 4x4 stand-ins, found through the resource id
  tables that Trololp's exporter reads.
- [ ] **Help links**: each screen links to its page in the docs.
- [ ] **Explorer edition**: a smaller app with only Explore mode, built from the same project by its own script, with
  no audio conversion.
- [ ] **Script deep dive**: read through the game's scripts to document what each part does (characters, triggers,
  events, globals) and make the Levels screen's script editing complete and robust.
- [x] **Character viewer speed**: the scripts are read once and searched on a worker thread, so picking a
  character no longer freezes the screen.
- [x] **Character views**: Turntable (the default), Front, Face Close-Up, Three Quarter, Side, Back, Top and a
  free camera.
- [ ] **Collision colours**: collision shapes in a colour of their own, apart from the models' outlines.
- [ ] **Select and delete any collision shape**, including loose ones not attached to a prop.
- [ ] **Script search**: searching the Scripts screen also finds and highlights the matches inside the open script.
- [ ] **Shaders**: a simple view with sliders for each value, beside the code view.
- [ ] **Walk-to series**: add move-to points to a character's path in order, each with its timing, like the
  points already in that path.
- [ ] **Pathing**: find how characters find their way around a level, and show that layer in Levels.
- [ ] **Isolate in place**: show the whole level, but only the script points that belong to one character spawn (or
  one thing).
- [ ] **Character models at spawns**: optionally show the character's model at its spawn point, in the Studio only.
- [ ] **From other levels**: add props, items and characters from another level, loading the files they need the
  way the game's own levels do.
- [ ] **Save points**: add Elder Sign save points and remove existing ones.
- [ ] **Save files**: build a save that starts in any chosen level with the project's changes in it, to jump
  straight to the spot being tested. Sample saves are on hand to work out the format.
- [ ] **New files**: create new text, sounds and other files, offered by smart fill in scripts and by the pickers
  in Levels.
- [ ] **World view**: every level in one large space, for viewing only. Each level's end lined up with the next
  one's start (from the player spawn and the ending cutscenes); levels that share ground (the streets) layered
  without overlapping, and far-off ones (a ship at sea) set apart, with markers giving the order.

## Needs checking in the game

What is built but has not been checked by playing yet. Tick an item once it has been seen working.

- [x] Replacing a texture, including the main menu picture in `common.pc.xbd`
- [x] Editing text
- [x] Recording over a sound and replacing it
- [x] Moving props, and adding props and items with their textures
- [x] Moving use points (works for some, see Requested)
- [x] Adding collision
- [x] Moving shot targets, player teleports and characters' walk-to points
- [x] Moving existing character spawns a short way
- [ ] Removing props, items and room parts, and their collision
- [ ] Copies of props and items
- [ ] Collision cuts and moved loose pieces
- [ ] Moved, turned-off and added save points, and copied Elder Signs
- [ ] Turned-off and added use points
- [ ] Add menu: player look, named points, glance points
- [ ] Tuning tables and the Difficulty presets
- [ ] Shader changes
- [ ] Larger textures than the game's
- [ ] A modded bundle with a new script added (`build --add-to`)
- [ ] The macOS and Linux builds

## Related

- [Research notes](research.md)
- [CONTRIBUTING.md](../CONTRIBUTING.md)
