# Roadmap

> What the Studio and `dcotemod` can do, whether each part is confirmed working, and what comes next.

Everything is checked on the GOG build. For what is known about the game's data behind each item, see
[Research notes](research.md).
See [Known issues](known-issues.md) for reported bugs and their GitHub tickets.

| Status | Meaning |
|---|---|
| ✅ | Confirmed working |
| ⬜ | Built, not confirmed working yet |
| 🛠 | Not built yet |
| ❓ | Not known yet how |

## Home and onboarding

| Status | Feature |
|---|---|
| ✅ | Replace automatic setup steps with short instructions for Levels, Lore and the other main screens. Start the Levels instructions with selecting a level in the left panel. [#20](https://github.com/coreydwillis/DCoTE-mods/issues/20) |

## Scripts

| Status | Feature |
|---|---|
| ✅ | Split and rejoin every bundle byte-identical; decompile and recompile, about 98% byte-identical |
| ✅ | Extract, edit, build, install into the `mods` folder and restore; one shared extraction for every project |
| ✅ | A script checker for what the compiler accepts silently, and safety snippets ([safety.md](safety.md)) |
| ✅ | Removing a prop offers to turn off the script lines that act on it, and turns them back on when it returns |
| ⬜ | A modded bundle that changes the game, such as a new health-loss multiplier |
| ⬜ | New scripts added to a bundle (`build --add-to`), found by path from other scripts |
| ⬜ | A new global flag (the **Only Once** snippet) before its first use |
| ⬜ | Scripting onboarding: [Your first script changes](scripting-tutorial.md), a guided path from reading a script to writing one |
| ⬜ | Common events in a click (**Edit > Insert Common Event**): lower or restore sanity, hurt, heal or kill the player, damage off, give or take items and weapons, doors, camera shake, autosave, change level |
| ⬜ | Common events from Levels: **Add > Event Here...**, when the player comes near the point, the level starts or an event fires |
| ⬜ | Healing the player by script: `D_PlayerHealthSet(percent)`, found in the exe and added to the function table; **Heal the Player** in Common Events |
| ❓ | Script functions with an id and no name: 565 to 567 and 572 ([notes](research.md#functions-missing-from-the-table)) |
| 🛠 | A read-through of the game's scripts that documents each part (characters, triggers, events, globals) |
| ⬜ | Find in Files lights every match in a script opened from its results |
| ⬜ | Script line links: the Inspector opens the exact line of a selected marker |

## Settings, difficulty and enemies

| Status | Feature |
|---|---|
| ⬜ | The Settings screen's values in the game: **Run** and **Install** write them to `mods\Settings` |
| ⬜ | Group everyday options by purpose and organize Graphics, Engine and Developer Settings under explicit categories. [#24](https://github.com/coreydwillis/DCoTE-mods/issues/24) |
| ⬜ | Use checkboxes for verified true/false fields, such as God Mode, and write the game's `0` or `1` value. [#22](https://github.com/coreydwillis/DCoTE-mods/issues/22) |
| ⬜ | Populate **StartupLoading** dropdowns with the levels each field accepts. [#23](https://github.com/coreydwillis/DCoTE-mods/issues/23) |
| ⬜ | Add **Reset Settings** to Home so game settings overrides can be restored separately from scripts. [#18](https://github.com/coreydwillis/DCoTE-mods/issues/18) |
| ⬜ | `dcotemod tune` and the Difficulty screen: 78 named values (allies and the 1915 raid included), five presets |
| ⬜ | Tuning tables: the 148 curves in `common.xbd`, 21 named; scale, shift or redraw, carried in packs |
| ⬜ | More or faster enemies in levels that already spawn waves |
| ✅ | **Add > Character Spawn Here** copying a police officer |
| ✅ | Idle spawns that no script of the game's moves; a filtered character list; additions kept to the part of the level they were added to, and started on every state of the main script |
| ⬜ | Characters that hunt the player, and characters the player can't hurt: on spawns and on the game's own characters |
| 🛠 | Spawning a character from another level: copying its body, textures and animations between archives |
| ⬜ | Copies of other characters (cultists), with their start and event scripts |
| ⬜ | Moved character spawns far from where they were (paths, triggers and other scripts that name the place) |
| ✅ | Bodies after death in the GOG game. Follow the launcher or choose the original timing, 1, 5 or 15 minutes, or Never Fade in **Logic > Settings > Bodies After Death**. See [#15](https://github.com/coreydwillis/DCoTE-mods/issues/15) and the [research notes](research.md#bodies-after-death). |
| 🛠 | A most-bodies-in-a-level limit, removing the oldest |
| ❓ | Enemy types whose art is not in the level's archive |
| 🛠 | Names for the other 127 tuning tables, and the levels' own tables |

## Levels and models

| Status | Feature |
|---|---|
| ✅ | Every level, prop and character in 3D, lit as in the game, and exported to glTF |
| ✅ | Characters skinned in their bind pose, heads on bodies; animated props placed by their bones |
| ✅ | Move, turn and scale props, and add collision shapes |
| ⬜ | Add props and items. Verify that the editor shows and can select the new item after placement. [#10](https://github.com/coreydwillis/DCoTE-mods/issues/10) |
| ✅ | Moving player teleports, walk-to points, shot targets and character spawns (a short way) |
| ✅ | Save points and use points shown with their scripts; script markers for every `MakePoint` |
| ✅ | Each project has its own game overlays. Explore mode lets you look without editing. Texture preview isolation is tracked in [#13](https://github.com/coreydwillis/DCoTE-mods/issues/13) |
| ✅ | Positional sounds from the Add menu no longer crash the game |
| ✅ | **Loop** on an added positional sound repeats it (the script replays it; the game's own call has no loop flag) |
| ⬜ | Removing props, items, room parts and pieces, and their collision |
| ⬜ | Copies of props and items, and **Duplicate** for room parts (walls, rocks, barriers) |
| ⬜ | Contact shadows that follow moved props |
| ⬜ | Moved, turned-off and added save points and use points, and copied Elder Signs |
| ⬜ | Collision: edit as OBJ, cuts, moved loose pieces; collision follows moved props |
| ⬜ | Add menu: player look, walk-to, named and glance points |
| ⬜ | Positional sounds heard in the game: **Choose a Sound** lists only the sounds the level's sound bank and the common bank hold, and marks a silent one |
| ❓ | Any sound in any level: adding a sound to a level's sound bank (see [Sound banks](research.md#sound-banks)) |
| ✅ | 3D view: orthographic and axis views, **Normal View**, Overdraw, draw counts; the View menu in Level, Script Items, Display and Camera |
| 🛠 | Use point radius shown and edited; why a moved use point (the police car) stopped working |
| ⬜ | Removing script markers: the script line is turned off, and **Turn Back On** returns it |
| 🛠 | Facing arrows on objects and characters, and vision cones from their settings |
| 🛠 | Collision shapes in a colour of their own; select and delete any shape, loose ones too |
| 🛠 | Walk-to series: move-to points added to a path in order, each with its timing |
| 🛠 | Isolate in place: the whole level with only one spawn's script points |
| 🛠 | Show character models at their spawns and preview scale edits. Verify whether the scale applies in game. [#25](https://github.com/coreydwillis/DCoTE-mods/issues/25) |
| ⬜ | **Run from This Level** temporarily uses the selected level as `GameStartLevel` and restores the exact prior value on exit or launch failure. Regular **Run** uses the project's saved value. [#26](https://github.com/coreydwillis/DCoTE-mods/issues/26) |
| 🛠 | Props, items and characters from other levels, loading the files they need |
| 🛠 | Adding and removing Elder Sign save points |
| 🛠 | Cameras placed and animated; animations played in Models |
| ⬜ | **Props > Drop Selected to the Floor**, and character spawns placed on the floor under the view |
| 🛠 | 3D view tools from Godot: ruler, grid, local space ([The 3D View Compared with Godot](studio/3d-view.md)) |
| 🛠 | World view: every level in one space, end to end, for viewing |
| ❓ | Pathing: how characters find their way, shown as a layer |
| ❓ | New areas: geometry, navigation and packed data together |

## Characters and lore

| Status | Feature |
|---|---|
| ✅ | The Characters screen: every character class and named model, with views, textures, voice lines, scripts and spawns |
| ⬜ | Character colour textures for characters that share ids with props (Joe Sargent and others), kept as named for the Deep Ones, the Tainted Man and Charles Gilman ([Character textures](research.md#character-textures)) |
| ✅ | Lore > Wiki: characters, places, groups, creatures, events and levels, linked to each other, to Characters, Levels and the game's text |
| ⬜ | Lore > **Full Edition**: every page as one newspaper, with a front page, an index of pages, sections and notices |
| ⬜ | Lore portraits: heads seated on their bodies, and texture notes checked against their pictures |
| 🛠 | More wiki pages, and names the wiki gives to items, places and events used across the Studio (scripts, markers, textures) |
| 🛠 | Rows of their own for story characters who borrow another's model |
| 🛠 | Creatures built as level objects (bosses and set pieces), cutscene-only characters and the player's body |
| 🛠 | `06_REFINERY_EXPLOSION.xbd`, which has no `.pc.xbd` beside it |

## Assets

| Status | Feature |
|---|---|
| ✅ | Sounds: play, replace, restore, record over, and find the scripts that play a sound |
| ✅ | Text: edit any line, with links to its voice line and script lines; a changed line offers to re-record its voice |
| ✅ | Textures: view, replace and export; a folder shows all its textures; double click to view large |
| ✅ | Replaced textures (the main menu picture too) and edited text in the game |
| ⬜ | Larger textures than the game's (picked each time a picture's size differs) |
| ⬜ | Shaders: change built-in constants or replace a shader, carried in packs |
| ⬜ | Shaders: a **Strength** slider for each constant beside the numbers and the code view |
| 🛠 | Shaders from others, where their licence allows, credited, each explained and toggled, and open to change |
| 🛠 | Textures: names found from their words and pictures, and groups that fit them |
| 🛠 | Weapon textures that `common.pc.xbd` holds only as 4x4 stand-ins |
| ⬜ | Subtitles told apart from on-screen-only text (**Subtitles** and **Shown Only** on the Text screen) |
| ❓ | A new sound file with a new number |

## Tooling

| Status | Feature |
|---|---|
| ✅ | Mod packs applied through the `mods` folder by the launcher's Mods tab, with zip import |
| ✅ | Packs carry script edits, new scripts, settings, sounds, textures, text, moved props, collision, use points, tuning tables and shaders, never game files |
| ✅ | The game hook kept current from the Studio, so modded bundles larger than the game's load |
| ⬜ | Mod pack logos in the Studio and the launcher |
| ⬜ | Logs screen: the live game log and crash reports |
| 🛠 | Highlight crash details and link to the exact script line when the report can be mapped to source. [#21](https://github.com/coreydwillis/DCoTE-mods/issues/21) |
| ⬜ | Update checks: Help > Check for Updates, and once a day at startup |
| ⬜ | A music player for the game's own music in the status bar |
| ⬜ | Help links: **Help > Help for This Screen** (F1) opens the screen's page in the docs |
| ⬜ | Loading a mod pack back into a project: `dcotemod pack load` (scripts, settings, moved props, text, collision, use points, tuning tables) |
| 🛠 | Save files that start in any level with the project's changes, for testing: `dcotemod save info` reads a save's characters; statuses and moved props can likely be written into a save, new characters cannot ([notes](research.md#save-files)) |
| 🛠 | New files (text, sounds) offered by smart fill and the Levels pickers |
| ⬜ | [DCoTE World Explorer](world-explorer.md), a separate read-only build of Explore mode with no project launcher or mod authoring tools |
| 🛠 | Shared code and builds with the launcher kept in step: today `ModPacks.cs` and `MiniJson.cs` are copied by hand into the launcher, the launcher bundles `dcotemod` from a local build, and the Studio bundles the game hook from a local launcher build. Copies can fall behind (launcher 0.3.11 missed three mod pack security fixes). Options: one shared source (a package or a submodule), a CI check that fails when the copies differ, and builds that take each other's published release instead of a local folder |
| ❓ | The developer debug menu: `AllowDebugMenu` turns it on and 85 debug scripts are listed; which key opens it is not known yet ([notes](research.md#the-developer-debug-menu)) |

## Platforms

| Status | Platform |
|---|---|
| ✅ | Windows 10 and 11 (64-bit): the Studio and `dcotemod` |
| ⬜ | macOS (Apple silicon and Intel): `dcotemod` builds; the Studio exports from the same project |
| ⬜ | Linux (x86-64): `dcotemod` builds; the Studio exports from the same project |

The goal for macOS and Linux is a Studio that reads a copy of the game's files, lets you edit them, and exports mod
packs. **Install**, **Run**, the live game log and crash reports may come later; players would still apply the packs
on Windows with the Complete Launcher. `dcotemod` targets `net9.0` and finds files whatever the case of their names,
`build.ps1 -Platform` builds for each system, and `tests/portable-cli.sh` runs the modding workflow without the game's
files. Left to do: the test and the Studio exports in CI, and sound conversion from MP3, AAC and WMA, which uses
Windows' decoders.

## What to work on next

Start with the [crash and project-state reports](known-issues.md#crashes-and-project-state). Check one and two spawns in the game, then delete or reset them and run the same project again. Verify that a new project starts with the game's assets.

Next, make settings safer to edit and levels easier to test. Prioritize the StartupLoading level pickers, **Run from This Level**, and crash-to-script navigation. Improve Home onboarding alongside that work.

The existing research and verification backlog follows:

1. **Confirm the ⬜ items in the game**, starting with settings, removed and copied props, and room part copies.
2. **Scripting reference**: a read-through of the game's scripts that documents each part.
3. **Use points and save points**: moved, turned off and added ones.
4. **Tuning tables**: names for the other 127 tables and the levels' own, and a most-bodies-in-a-level limit.
5. **Shaders**: constants in the game, then an assembler for `vs_1_1` and `ps_1_x`, then shared shaders.
6. **Lighting**: point lights at the lamps' glows, fitted to the baked lighting.
7. **Animations and cameras**.
8. **AI navigation**: find the nav mesh the exe uses, then show where characters can walk.
9. **macOS and Linux**. See [Platforms](#platforms).

## Issue tracker status

Preview work is available in a local build. GitHub issues track remaining verification and release work.

| Area | Status | Item |
|---|---|---|
| Levels and projects | Preview ready | Reset outputs and level recovery [#6](https://github.com/coreydwillis/DCoTE-mods/issues/6) |
| Levels and projects | Preview ready | Project reset blocked by stale game ownership [#49](https://github.com/coreydwillis/DCoTE-mods/issues/49) |
| Levels and projects | Preview ready | Guard and clean up spawns using their own scripts [#8](https://github.com/coreydwillis/DCoTE-mods/issues/8) |
| Levels and projects | Fix released | Multiple-spawn crash [#9](https://github.com/coreydwillis/DCoTE-mods/issues/9) |
| Levels and projects | Preview ready | Placed object visibility and selection [#10](https://github.com/coreydwillis/DCoTE-mods/issues/10) |
| Levels and projects | Preview ready | Hunt toggle moves a spawn [#12](https://github.com/coreydwillis/DCoTE-mods/issues/12) |
| Levels and projects | Planned | Edit existing spawn behavior [#19](https://github.com/coreydwillis/DCoTE-mods/issues/19) |
| Levels and projects | Planned | Spawn model preview and scaling [#25](https://github.com/coreydwillis/DCoTE-mods/issues/25) |
| Levels and projects | Planned | Validate older projects [#37](https://github.com/coreydwillis/DCoTE-mods/issues/37) |
| Levels and projects | Planned | Spawn characters from other levels [#38](https://github.com/coreydwillis/DCoTE-mods/issues/38) |
| Settings | Needs in-game test | Movement speed validation [#7](https://github.com/coreydwillis/DCoTE-mods/issues/7) |
| Settings | Preview ready | Game Settings categories during script builds [#14](https://github.com/coreydwillis/DCoTE-mods/issues/14) |
| Settings | Fix released | Combat body fade and scripted House deaths [#15](https://github.com/coreydwillis/DCoTE-mods/issues/15) |
| Settings | Preview ready | Settings save feedback [#16](https://github.com/coreydwillis/DCoTE-mods/issues/16) |
| Settings | Preview ready | Startup level dropdowns [#23](https://github.com/coreydwillis/DCoTE-mods/issues/23) |
| Settings | Preview ready | All Settings search in installed builds [#39](https://github.com/coreydwillis/DCoTE-mods/issues/39) |
| Settings | Preview ready, in-game test pending | Block the reported City of Dreams direct-start crash [#42](https://github.com/coreydwillis/DCoTE-mods/issues/42) |
| Studio and World Explorer | Planned | Refine navigation and layouts with Godot 4.8 [#54](https://github.com/coreydwillis/DCoTE-mods/issues/54) |
| Settings | Preview ready | Reset Value for Bodies After Death [#55](https://github.com/coreydwillis/DCoTE-mods/issues/55) |
| Settings | Preview ready | Reset Group confirmation layout [#43](https://github.com/coreydwillis/DCoTE-mods/issues/43) |
| Settings | Fix released | Bodies After Death options missing [#44](https://github.com/coreydwillis/DCoTE-mods/issues/44) |
| Sounds and recording | Needs in-game test | Positional sound radius and gain [#11](https://github.com/coreydwillis/DCoTE-mods/issues/11) |
| Sounds and recording | Planned | Choose a Sound layout [#45](https://github.com/coreydwillis/DCoTE-mods/issues/45) |
| Sounds and recording | Planned | Subtitles for directional sounds [#46](https://github.com/coreydwillis/DCoTE-mods/issues/46) |
| Tooling and compatibility | Planned | Crash reports and source links [#21](https://github.com/coreydwillis/DCoTE-mods/issues/21) |
| Tooling and compatibility | Released | Godot 4.8 stable [#34](https://github.com/coreydwillis/DCoTE-mods/issues/34) |
| Tooling and compatibility | Needs in-game test | All Weapons across levels [#36](https://github.com/coreydwillis/DCoTE-mods/issues/36) |
| Tooling and compatibility | Preview ready | Shaders in Explore mode [#41](https://github.com/coreydwillis/DCoTE-mods/issues/41) |

## Related

- [Research notes](research.md)
- [Known issues](known-issues.md)
- [CONTRIBUTING.md](../CONTRIBUTING.md)
