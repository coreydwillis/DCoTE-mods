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
| ✅ | A script checker for what the compiler takes silently (missing `;`, wrong argument counts, undeclared names), checked against all of the game's scripts; safety snippets (alive, door state, once only, waits with a time limit) that compile and decompile unchanged. See [safety.md](safety.md) |
| ✅ | Removing a door, prop or item offers to turn off the script lines that act on it, and turns them on again when it comes back |
| 🧪 | Safety snippets in the game: whether a new global flag (Only Once) needs creating before its first use |
| 🧪 | A modded bundle running in the game. The first in-game check is to change a value whose effect is easy to see, for example the health-loss multiplier |
| 🧪 | New scripts added to a bundle (`build --add-to`) being found by path from other scripts |
| ❓ | Saves store the state of running scripts (their constants included), so loading a save seems to keep the old scripts. Damage was unchanged after loading a save. Being checked with a new game |

## Difficulty

| | Item |
|---|---|
| 🧪 | Edit the health-loss multiplier, the enemy stat presets and per-level `DIFF_` globals (see [difficulty.md](difficulty.md)) |
| ✅ | `dcotemod tune` and the Difficulty screen: 66 named values with the game's value beside each, reset, and five presets. The edits compile into every bundle; the in-game effect still needs a play test |
| 🧪 | Tuning tables (`dcotemod table`, the Difficulty screen's Tuning Tables tab): the 148 curves in `common.xbd` the game reads numbers through, 21 of them named (fall damage, recoil, aiming, arm sway, gamma, camera shakes). Scale, shift or redraw one; mod packs carry the change. Not yet seen in the game. See [io-tables.md](formats/io-tables.md) |
| 🛠 | Names for the other 127 tables, and the levels' own tables (door charge shakes, insanity fades): follow the "IOT alias" lookup from a `DOBS` name to its table in `RESL` |

## Enemies

| | Item |
|---|---|
| 🧪 | More or faster enemies in levels that already spawn waves |
| 🧪 | More enemies of a type the level already registers |
| ❓ | Enemy types whose art is not packed into the level |
| 🧪 | A "spawn here": the Levels screen's Add > Character Spawn Here writes the spawn script and its `RunScript` line, when the level starts or when an event fires |

## Sounds

| | Item |
|---|---|
| 🧪 | Replacing a `.ogg` with one of the same name |
| 🧪 | Playing any existing sound from a script |
| ❓ | A new sound file with a new number |
| ✅ | Sound browser: play any sound, replace or restore it, and list the scripts that play it (`dcotemod sound`, Sounds section) |

## Levels, models and art

| | Item |
|---|---|
| ✅ | Viewing levels: `dcotemod level export` and the Levels screen convert every level's rooms, props and textures to glTF (all 27 levels convert; checked visually on chapter 1). Animated props are hidden by default (View menu) |
| ✅ | Models screen: every prop and character of every level, filtered by level, kind and character, in 3D with stats; export to glTF |
| ✅ | The weapons, items and ammunition of `common.xbd` one at a time, or laid out side by side (`model items`, `model export n.node`, `--spread`) |
| ✅ | Characters (skinned meshes in `CHAR`) shown in their rest pose |
| ✅ | Animated props (skinned meshes in `DYNL`) placed by their bones: each vertex goes through its bones' inverse bind matrices and node matrices, blended by its weights (4 bone bytes at 12, 4 weight bytes at 16; a missing last weight is the rest of 255). The car in 02_STREETS_ONE_PT1 (object 13) is right |
| ✅ | Animated props whose texture set names a normal map as the colour (02_STREETS_ONE_PT1 object 14) get the object's other colour texture; normal maps are told apart by their colours (olive: red and green near the middle, little blue) |
| ✅ | Animated props' triangles: a skinned shape in `DYNL` stores its index list twice, and only the second matches the order of its vertex buffer (the first draws shards). Using the second fixed 02_STREETS_ONE_PT1 objects 13, 14 and 16. Checked and ruled out on the way: the vertex buffer matching (by order, exact counts), bone palettes (one, listing every bone) and bone matrices |
| ✅ | Moving, turning and scaling props and their single items: `dcotemod model move <LEVEL> <n>[.k] --by X,Y,Z --turn DEG --scale F` (metres, Z up), and in the Mod Studio's Levels screen with move, turn and scale handles like the Godot editor's. Every node matrix of the prop is changed in a copy of the level's `.xbd` in the mods folder (the same copy text edits use; both are applied together). Seen working in the game. A move is written a moment after the last one, so dragging a prop several times in a row doesn't wait on each write |
| ✅ | Links between screens: a character to its voice lines, its textures and the same character in other levels; a sound's speaker to their model; a texture to the models that use it |
| ✅ | Textures: view every texture of a `.pc.xbd`, `.pc.naf` or `.bmp`, see which models use it, replace it or restore it, written to the mods folder |
| ✅ | The main menu background and the other screens (inventory, journal, item icons, font, blood on the screen) are textures in `common.pc.xbd`; the Textures screen names them and lists them under Show: Menus and Screens. The loose `MainMenu` files are not read by the game |
| 🧪 | Replaced level textures in the game |
| 🧪 | Larger textures than the game's (`texture replace --size picture`, Editor Settings > Replacement Size): the file reads back with the new size and moved pieces keep it. High resolution texture packs for the game replace these files the same way. Not yet seen in the game |
| 🧪 | Removing props, items, room parts and pieces (shrunk to nothing, with their collision), and copies of single items |
| ✅ | Each project has its own game state (`dcotemod state`): a new project starts from the game as it shipped, and switching projects swaps their changes. Project > Reset Game to Original |
| 🧪 | Add > Object from This Level Here: a copy of any object or item of the level, from a searchable list |
| ✅ | Studio: File, View, Project, Editor and Help menus laid out as in other editors, Editor Settings (startup, view defaults, snap steps, script editor, textures), the camera kept per level, camera bookmarks, and Put Back for moved script markers |
| ✅ | Explore mode: every screen view only, levels lit as in the game, nothing installed; from the project list with no project, or turned on in a project |
| ✅ | A new project starts from the game as it shipped, on every screen (the Levels screen forgets the last project's level, moves and removals) |
| ✅ | Save points: the 58 Elder Signs are named in Levels (Save Point), and moving one moves its save logic with it (the node above the symbol). See [Save points](#save-points) |
| 🧪 | Moved save points in the game: that the player saves where the symbol now is |
| 🧪 | New save points: a copied Elder Sign gets its own `ELDERSIGN` record (`<NAME>_C<k>`) on the copy's node. Not yet seen in the game; a use point whose script calls `D_SaveMenu()` also opens the save menu |
| ✅ | Use points: the 1,706 spots the player can use (comments on a statue or a wardrobe, buttons, notes) shown in Levels with their scripts (`dcotemod level uses`) |
| 🧪 | Moving use points: each moves with the item or room part it stands on (a removed one's are turned off), and can be dragged on its own or turned off (`dcotemod model move <LEVEL> U<n>`). Not yet seen in the game |
| 🧪 | Adding use points (Add > Use Point Here, `dcotemod level uses <LEVEL> --add`): a copy of one of the level's own use point records with a new name, place and script, so a new prop can have its own comment or action. Written and read back; carried in mod packs (`uses`, format 3); not yet seen in the game. See [Use points](#use-points-and-comments) |
| 🛠 | Copying room parts (a wall, a barrier, a rock) as props are copied. Room parts live in `NifExport.naf`, whose geometry dcotemod reads but can't add to yet |
| 🛠 | Placing and animating cameras: cutscene shots and level fly-bys, set in Levels and written as script calls. See [Cameras](#camera-placement-and-animation) |
| ✅ | Levels on slower PCs: View > Quality (render scale, smoothing, draw distance) and an FPS counter |
| ❓ | New areas. These need geometry (`.naf`), navigation (`.AI*`) and packed data (`.xbd`); a long way off |

## Text

| | Item |
|---|---|
| ✅ | `dcotemod text list/get/set/reset`: edit any line of the text tables (subtitles, item names, prompts). The edited archive goes to the mods folder |
| ✅ | Editing a voice line's subtitle in the Inspector, and the offer to after replacing or recording a line |
| 🧪 | Edited text showing in the game |
| ✅ | A Text screen listing every line with its archive and the script lines that show it |
| ✅ | Field-based script editing: the script editor shows the words of a line that takes a text id, and Edit Words changes them through the text tables |
| ✅ | Mod packs carrying text and texture edits (pictures for textures inside packed files, encoded on the player's copy) |

## Recording

| | Item |
|---|---|
| ✅ | Record a voice line over the original: microphone choice, the script line shown large, waveform, trim, trim silence, and Play Original for reference |

## Feature feasibility

What is known about features that are not built yet: what was checked, what is a guess, and how hard each looks.
Update this as more is learned. Everything was looked at in the GOG build.

### Where things are

A level's `.xbd` in `Resources\Xbox` is a chunk archive (see [levels-and-objects.md](formats/levels-and-objects.md)).
`01_HOUSE.xbd` holds, in order:

| Chunk | Size in 01_HOUSE | What it is | Status |
|---|---|---|---|
| `RESL` | 12.9 MB | Resource list. Its size and the names in it (an animation name such as `CULTIST2_FIRE_EXD`) suggest the animations | Not read yet |
| `DYNL` | 1.0 MB | The props: node trees and meshes | Read (Models screen) |
| `LNGL` | 57 KB | The level's text | Read and written (`dcotemod text`) |
| `CHAR` | 444 KB | The characters: skeleton, skinned meshes | Read (Models screen) |
| `DOBS` | 346 KB | Dynamic objects by name: doors, triggers, physics props, spawn and sound points | Kinds, names and their `DYNL` node read (`dcotemod level names`); the other properties not yet |
| `PHYS` | 141 KB | The level's collision mesh | Read and written: vertices, triangles with surface types, and the box tree (`dcotemod level collision`, the Levels screen's Collision menu); the tags, pairs and physics object shapes not yet |

The level geometry itself (rooms, walls, floors) is in `Backgrounds\<LEVEL>\NifExport.naf` and `.pc.naf`, with
`PVS.txt` and `PLS.txt` (which rooms see and light which), `rooms.txt` and `banks.inf`.

### Summary

| Feature | Status | Feasibility | Next step |
|---|---|---|---|
| Animations (play them in the Models screen, export them) | ❓ | Hard: the keys are not found yet | Follow the pairs at the end of each `CHAR` character into `RESL` |
| Moving props in a level | ✅ | Built and seen in the game: `dcotemod model move`, and the Levels screen's handles (move, turn, scale) | Check that a prop moved into another room is drawn there |
| Save points | ✅ | Found (`ELDERSIGN` in `DOBS`) and moved with their symbol | A copied symbol gets its own `ELDERSIGN` record (🧪, to check in the game) |
| Use points (things the player can use) | 🧪 | Read, shown, moved (with what they stand on, or on their own), turned off and added | Check in game |
| Copying room parts | 🛠 | Needs geometry written into `NifExport.naf` | Write a copied shape and its vertex bank |
| Cameras: placing and animating | 🛠 | Possible with scripts today | A camera marker and a path editor in Levels that write the script calls |
| Rebuilding a level's baked lighting after moving props | 🛠 | Possible in stages: the lighting is plain data that can be rewritten in place, and the lamps' places are known from their glows (`CORONA`) | A contact shadow under a moved prop first, then lights at the glows, fitted to the existing bake |
| Markers for where scripts place things | 🧪 | Built: the Levels screen reads `MakePoint` positions from the level's scripts | Check in game that a marker stands where the character appears |
| Moving doors, triggers, spawn points | 🧪 | Doors and other named objects are props or items (their `DOBS` node is known), so they move like any prop; spawn and sound points move by dragging their script markers, which rewrites the `MakePoint` | Check in game that a moved door still opens where it is drawn |
| Adding characters, sounds and prop copies | 🧪 | Built: the Levels screen's Add menu writes the spawn or sound scripts and the `RunScript` line; prop copies are appended to `DYNL` | Check in game; copies have no collision |
| Editing collision | 🧪 | Built: export the collision as an OBJ, edit it in Blender, import it (the game's tree refitted, or a new tree); mod packs carry it as removed and added triangles | Check in game: walk on a moved corner, through a removed wall, on an added ledge; whether a new tree needs the tags |
| Moving and removing loose collision | 🧪 | Built: with View > Collision on, the Levels tree lists the game's loose pieces (invisible walls, blockers, steps on nothing drawn) to pick, move, turn or remove, with the shapes you added (`dcotemod level collision --pieces`) | Check in game: walk where a removed invisible wall stood, and against a moved one |
| Placing things with scripts | ✅ | Possible today | Scripts spawn characters at named points, open doors, move cameras |
| Hit boxes and collision | ❓ | Possibly, by editing values in place | Grow one bone record in `CHAR` and test shots |
| Editing walls and floors | 🛠 | Not realistic in place | Would need a level compiler |
| New areas | 🛠 | Very hard | Geometry, navigation and packed data together |
| Text in pictures | ✅ | Possible today | Replace the texture |
| Tuning tables (`IoTables`) | 🧪 | Built for `common.xbd`'s 148 tables (see [io-tables.md](formats/io-tables.md)) | Check in game; then the levels' own tables |
| Shaders (sepia, black and white, water, heat haze, new looks) | 🧪 | Built: `dcotemod shader` lists and disassembles the 119 shaders, changes their built-in constants and puts your own compiled one in place, in the mods folder (see [shaders.md](formats/shaders.md)) | Check in game that the mods folder's copy is used; then mod packs, a Studio screen, and an assembler |
| AI navigation (where characters can walk) | ❓ | Unknown: `Development\*.AI1` is navigation data (`IAVN`), but the archives hold no copy, so the game may build it from elsewhere | Find the nav mesh the exe uses (`m_pNavMesh`, nav cells, waypoints) in the level data |
| Resource lists (`RESL`, `RESC`) | ❓ | Partly: they hold the tuning tables and probably the animations, as typed sections after a header of counts | Decode the header's counts into the sections' places |
| `Settings` folder | ❓ | Not looked at | Read it |

### Animations

**Not readable yet.** Characters show in their rest pose. Each character in `CHAR` ends with a list of pairs of u32
that most likely point at its animations, and `RESL` is large enough and has animation-like names in it. Playing
animations needs `RESL` decoded: likely per bone, keys of rotation (quaternions, maybe compressed) and position.
This is the biggest remaining piece of work on the formats. Animated props in `DYNL` (skinned, such as object 9 in
01_HOUSE, a pair of arms) are correct in their rest pose, which places them oddly; the Levels screen hides them.
Trololp's COC_DCoTE_export (no license, so only read for reference) may describe more of it.

What is known now:

- **Skeletons** are read: each character in `CHAR` has its bones (a parent, a bind matrix) and 24-byte records per
  bone that look like hit capsules.
- **Skinning** is right for every character and animated prop. A skinned shape is drawn in ranges (the
  `D3DXBONECOMBINATION` records: attribute, first face, face count, first vertex, vertex count, then a palette of bone
  ids, -1 for unused). A vertex's bone byte is a slot in its range's palette, not a bone id. Characters with more
  than 25 bones use several ranges, and reading the byte as a bone id is what drew them as exploded pink triangles.
- **`RESL`** starts with u32 5, 64, 50 and 897, and is mostly unnamed data. Its few names are particle and effect
  setups (`RS_STEAM`, `RS_SMOKE`, `RS_BLOOD`, `RS_WATER_SPLASH`) and rare animation names (`CULTIST2_FIRE_EXD`), so
  the animations are reached by number, most likely through the pairs of u32 at the end of each character.
- **Other animation data:** `Development\*.anm` (the player's arms), `KFANIMDOOR` and `SCENERYMORPH` objects in
  `DOBS` (keyframed doors and scenery), and `DOBS` paths to `.nif` files of the artists' scenes
  (`backgrounds\01_house\01_house_intro_anim.nif`), which the game does not ship.

How to build it, in steps:

1. Follow a character's pairs into `RESL` and dump what they point at; a block whose size is a multiple of a bone
   count, with values in -1 to 1 in fours, is quaternion keys.
2. Find the time base (keys per second, or a time per key) by matching one animation's length to the game (a
   cultist's fire animation).
3. Play it in the Models screen: Godot's `Skeleton3D` takes the bones as they are read now, and an `Animation` with
   one track per bone takes the keys.
4. Export it with the model to glTF (Blender then plays and edits it). Writing animations back is a later step.

### Moving objects (level editing)

**Built, not yet tried in the game.** `dcotemod model move` rewrites the prop's node matrices (the root's local and
every node's world matrix) in the mods copy; `model moves` lists them and `--reset` / `--all` put them back. The open
questions below are what a test in the game answers.

**Likely possible for props, with care.** A prop's place is the world matrix of its root node in `DYNL`, a plain 4x4
float matrix that the reader already finds. Changing those 64 bytes keeps the file the same size, so an edited
`.xbd` can go in the mods folder like a texture or text edit. Not known yet:

- whether the game also keeps the prop's position somewhere else (`DOBS` names many of the same objects, and has
  data after its name table that is not decoded);
- whether the collision dcotemod moves along with a prop is enough in game (see hit boxes below);
- which room a prop belongs to for drawing: a prop moved into another room may not be drawn there (the rooms and
  their visibility are in `NifExport.naf` and `PVS.txt`).

Scripts already place many things at run time, so a lot of "level editing" is possible today through scripts: the
Scripts screen and the function list show which calls take positions.

`DOBS` starts with a u32 (2) and a u32 count (626 in 01_HOUSE), then a 260-byte record per object that begins with
its name (such as `BEDROOM_DOOR_01`, `CYLINDER_TRIG_EXTERNAL01`, `PLANAR_TRIG_INTERNAL_01`). The records are mostly
zero after the name; the rest of the chunk (about 190 KB) follows the table and is likely where shapes and positions
are. Decoding it is the next step for both object placement and triggers.

The level geometry (walls and floors) is harder: rooms are packed with portals, visibility lists and lightmaps that
all depend on each other. Editing it in place is not realistic; adding rooms would need a level compiler.

### Baked lighting (rebuilding it after moving props)

**Checked on 01_HOUSE.** The level's light and shadow are baked, the way the artists' tools left them, in two places:

- every level vertex has a colour (RGBA at half brightness, the game doubles it), so all 1,116 shapes of the house
  are lit by their vertices;
- 223 of its 322 texture sets have a lightmap as well, 21 lightmap textures in all, used by 359 shapes. The
  lightmaps are DXT textures in `NifExport.pc.naf`, beside the other level textures.

Props carry their own vertex colours and lightmaps too (in `DYNL` and the level's `.pc.xbd`), so a moved prop keeps
its own shading. What goes wrong is the room around it: the shadow it cast stays on the floor where it was, and its
new place has none. The level files hold no light positions or colours (`PLS.txt` only says which rooms are lit by
which vertex banks), so the lights must be worked out or placed by hand.

Both kinds of data can be rewritten in place, as textures already are: a vertex colour is 4 bytes at a known offset in
`NifExport.pc.naf`, and a lightmap is a DDS of fixed size and format. The plan, in stages:

1. **Contact shadows. Done** (`ContactShadows.cs`, written with the other level edits by `RoomParts.Write`). Each moved
   item (one of a prop's single things, as `model places` lists them), copied prop and moved room part has a
   footprint: the outline of its vertices seen from above, at the height of its lowest one. Where it stood, the floor
   is lifted to the light of a ring of floor around the outline; where it now stands, the floor is darkened to half
   its light inside the outline, fading out over a soft edge (12 to 45 cm, a fifth of its size). Only surfaces that
   face up and lie within 40 cm of the item's bottom are touched, so a hanging lamp casts nothing and walls are left
   alone; footprints under 8 cm (a removed item) or over 6 m (a whole room) are skipped. A shape with a lightmap is
   shaded in its lightmap only, its faces drawn in lightmap space so each texel is shaded at the place it lights
   (the light is vertex colour times lightmap, so doing both would darken it twice); other shapes are shaded in
   their vertex colours (byte 8 of each vertex). Only the 4x4 blocks of a lightmap that change are encoded again,
   at every mip level, so the rest keeps the game's own bytes. Every write starts from the game's vertex colours and
   lightmaps, so resetting the moves takes it all away. A lightmap the player replaced, or made larger, is left as
   it is and its shapes are shaded by vertex. Checked on 01_HOUSE in the fake game: moving the bed (3.133) lifts
   its hard-edged old shadow and moving a small table (3.1035) gives a soft round shadow, 1,753 texels in two
   lightmaps. Not done yet: pieces (`n.k/p`) cast nothing new, a lightmap texel that two faces share takes the
   first face's shading, and it is not yet checked in the game itself.
2. **Lights fitted from the bake.** Find the bright spots and their fall-off in the vertex colours and lightmaps (or
   take the lamps and windows the props and room names show) and fit point lights to them. Show them in the Levels
   screen as editable markers.
3. **Rebaking.** Trace those lights against the rooms and the props where they now stand, with the room visibility
   from `PVS.txt`, and write new vertex colours and lightmaps into the mods copy of `NifExport.pc.naf` (and the
   props' own lighting into the `.pc.xbd`). In the Mod Studio: a **Rebuild Lighting** button in Levels, with a before
   and after view (the viewer's Baked Lighting and Lightmaps views already show the bake).

**Where the lamps are.** The level file has no light list for the bake, but every lamp has a glow: a `CORONA` object
in `DOBS` (2,243 in the game, such as `LIGHT_08` or `TUNNEL_LIGHT_02`) on a `DYNL` node, with its size, brightness
and how far it shows (see [levels-and-objects.md](formats/levels-and-objects.md#dobs-dynamic-objects)). So stage 2
can start from real places: a point light at each glow, its colour taken from the baked vertex colours around it,
its strength and fall-off fitted so a trace of the room comes close to the bake. Windows and the moon have no glow
and need fitting from the bake alone (a bright area with no lamp near it). The name table also lists real-time
lights (`RT_LIGHT_HOUSE_01`, 36 in 01_HOUSE) whose data has not been found yet; when it is, those are lights the
engine places itself.

A simpler first step that needs no lights at all: since a lamp's glow follows its prop, moving a lamp could carry a
patch of its light with it, by moving the brightest vertex colours around it the same way.

Open questions: whether the game reads a `NifExport.pc.naf` from the mods folder (textures replaced in it already are
read, so it should), and how the game's dynamic lights (the lantern, muzzle flashes) mix with the bake.

### Save points

**Found.** The save symbols are `ELDERSIGN` objects in `DOBS`: 58 in the game, one to seven per level. Each names its
`DYNL` node (the node above the symbol's see-through shape), how near the player must be (80 to 200 cm) and the text
id of the place name the save list shows. The save logic is the object, not a script: only two save points run a
script (`D_SaveMenu()`), from a use point. So:

- **Moving a save point** is moving its symbol: Levels lists each as a Save Point, and the move takes the node
  above the symbol along (done; to check in the game).
- **A new save point** is a copied symbol (Add > Object from This Level Here, or `model move C<n>.<i>-<k>`): the
  level's copy gets a new `ELDERSIGN` record, `<NAME>_C<k>`, with the original's properties and the copy's node, and
  a name in the table (`DOBS` grows; nothing else points into it). `level names` lists it. Written; to check in the
  game that it saves there and the save list names it.
- **Today**, a use point (or an added script with a trigger) that calls `D_SaveMenu()` opens the save menu anywhere.

### Use points and comments

**Found and moved.** A use point is an object of its own in `DOBS` (kind 22): a name (`STORE_ROOM_SHELVES_02`), a
place (three floats) and the script to run when the player presses use there (event 1). 1,890 event 1 hooks in the
game, 401 of them the player's spoken comments (`GENERAL\PlayerSpeech`: on a statue, a wardrobe, a locked door), the
rest buttons, notes, pickups and the two save menus. Trigger volumes run their scripts the same way (events 3 and 6:
entering and leaving). Many props that look unused are these: the statues and the buttons on their backs in 01_HOUSE
are use points.

A use point has no `DYNL` node, so nothing in the file ties it to the thing it describes. dcotemod links it by place:
the smallest item or room part up to 5 m across whose box holds it (give or take 30 cm). 117 of the 141 in 01_HOUSE
stand on one; the rest are on large room parts or in the open. When that thing moves, turns or is removed, the use
point goes with it (or is turned off). It can also be moved on its own or turned off, written as the 12 bytes of its
place in the level's copy.

**Adding.** A new use point is a new name in the table and a copy of one of the level's own use point records, with
the new id, place and script (`dcotemod level uses <LEVEL> --add`, Levels > Add > Use Point Here). `DOBS` grows by
the name (260 bytes) and the record; its counts and size and the chunk's size are updated, and nothing else in the
archive points into it. The Studio's script for one can have the player say a line (`PlayerSay`).

Next steps: check in game that a moved use point's comment is heard where it now is, and that an added one works
(and that saves made before it still load). Mod packs carry added use points. Decoding the other events (2, 4, 5,
7 to 18) and the trigger volumes' shapes comes with it, and then new trigger volumes the same way.

### Tuning tables

**Built (not yet seen in the game).** The loose `IoTables\*.iot` files are simple: a u32 count, the input range as two
floats, then the outputs. The game's own tables are in the archives: 148 back to back after a count in `common.xbd`'s
`RESC`, and each level's in its `RESL`. 21 of `common.xbd`'s are byte for byte the same as a loose file, which names
them; `dcotemod table` edits those in place (scale, shift, or a curve through your own points), and mod packs carry the
change, never the game's numbers. Next: check fall damage and recoil in the game; name more of the 127 unnamed
tables from their sizes and ranges and from the exe's uses (`m_pDamageTable`, the arm stamina tables, the
`m_pProportionalTable`); then the levels' tables, whose names are in `DOBS` objects (kind 75 is a camera shake with
four tables), once the "IOT alias" lookup from a name to a table is found.

### Shaders

**Built (not yet seen in the game).** `Resources\PC\SHADERS` has 119 `.vso` and `.pso` files: Direct3D 9 shader
bytecode (`vs_1_1`, `ps_1_1`, one `ps_1_4`) with debug info. The exe loads them by file name from
`Resources\Pc\Shaders\` (`CoCChunkLoaderShaders`); `common.xbd`'s `SHDR` chunk holds none of their code. `dcotemod
shader` reads the bytecode itself (its disassembly matches D3DX's), changes the 102 built-in constants in a copy in the
mods folder, and puts a user's own compiled shader in place. Next: check in the game that a changed `BlackNWhite`
shows; carry shader changes in mod packs (constants as numbers, replaced shaders as the author's own files); a Shaders
list in the Studio's Media area with the disassembly and the constants as colour and number fields; then an assembler
for `vs_1_1` and `ps_1_x`, so a shader can be edited as text and written back without old SDK tools. Effects that take
their strength from constants the game sets while running (the sepia blend's `c7`) need the exe's values found.

### AI navigation

**Looked at.** `Development\<LEVEL>.AI1` starts with `IAVN` (NAVI) and holds float points; `.AI2` is a list of
named entries, mostly `none`; `.AI3` exists for some levels. The exe has a nav mesh with cells and tactical waypoints
that each name a nav mesh index, and asserts when a character stands outside it. None of the archives contains
`IAVN`, so the game's copy is elsewhere or in another form. Finding it would let the Levels screen show where
characters can walk, and is the first step to letting characters walk around added props.

### Camera placement and animation

**Checked.** No script function places a free camera. Cutscenes are animations stored in the level's `.xbd` and
played by name (`D_PlayDobCutScene`, 324 calls in the game's scripts over 84 names; every name is found in its level's
`.xbd`). Scripted moments in the player's own view use `D_SetInputMode`, `D_PlayerLookAtPoint` and `D_SetFovOverride`,
which the Script editor now writes (Edit > Insert Camera Shot, see
[scripting.md](scripting.md#cameras-and-cutscenes)). The player's camera moves (walk, run, hit, landing) are
`Development\PlayerCamera\*.anm`, small files of keys at thirds of a second; the arm moves are under
`Development\ArmAnims`. Decoding those and the cutscene animations in the `.xbd` is what placing and animating
cameras needs. The plan once they are read: a camera marker in Levels showing what it sees (a small view of its own), a
path of keys between them with times, and a preview that flies the path; written as the script calls a cutscene
uses. The cutscene scripts of the game are the model for which calls and in what order.

### Copying room parts

Props are copied by adding a record to `DYNL` that draws the same shapes elsewhere. Room parts (walls, rocks,
barriers) are not props: they are shapes of a room in `NifExport.naf`, with their own vertex banks and lightmaps,
and the rooms see each other through `PVS.txt`. A copy means writing a new shape (and its vertices) into the room
it lands in. dcotemod reads all of it and moves and removes parts in place, but doesn't add to it yet. Until then,
a similar prop of the level (Add > Object from This Level Here) is the way.

### Markers from the scripts

The Levels screen shows where the level's scripts place things: each `MakePoint(x, y, z)` in a script of that level
is a see-through marker, coloured by what the script does with it (the player, a character, a camera, a sound, other).
Click one for its point and the scripts and lines that use it, each a button that opens the script there. Not known yet: whether every point is in the level's
world space (a few may be offsets), and the named points (`D_GetGlobalPoint`) and the `DOBS` spawn points, which are
not decoded, are not shown.

### Hit boxes and collision

**Level collision is `PHYS`, now read and written** (see [levels-and-objects.md](formats/levels-and-objects.md#collision-phys)):
the level's triangles, each with a surface type, under a tree of boxes. A moved prop or room part takes the collision
triangles on it along (those whose corners lie on its drawn corners); others can be moved with Collision > Save as OBJ,
Blender and Import. The named
trigger volumes are in `DOBS`. Characters have 24-byte records per bone in
`CHAR` (a node id and five floats) that look like hit capsules or ragdoll sizes; these are read but not used.
Changing a value there keeps the size, so it could be tried once a record is understood: making a bone's capsule
larger and seeing whether shots hit more easily would confirm it.

### How the game loads modded files

The HD Patch hook redirects files the game opens as `..\X` to `<game>\mods\X`, by hooking the exe's own
`CreateFileA` and `GetFileAttributesA`. Pictures loaded through `D3DXCreateTextureFromFile(Ex)A` are opened by
`d3dx9_28.dll` itself, so they missed the redirect until PR #9 hooked those calls too. Any other file type that
does not change in game may be loaded by another DLL the same way: check its imports first.

### Other projects to learn from

- **sucklead's DCoTETools** (MIT, used here): the script tool chain; its site documents the script functions.
- **sucklead's xbdsplit, DCoTEPatch, DCoTETex, DCoTEIDE** (no license: link only): an archive splitter, a patch,
  a texture tool and a script IDE. Their behaviour can be described here but no code copied.
- **Trololp's COC_DCoTE_export** (no license: reference only): level and object export, the start of the format notes.

## Tooling

| | Item |
|---|---|
| ✅ | Mod packs applied through a `mods\` folder (DCoTEHook's layout) instead of overwriting `Scripts\`; the HD Patch's CoCHD.asi reads it, and the launcher has a Mods tab |
| ✅ | DCoTE Mod Studio (Godot app): Scripts, Sounds, Settings, Difficulty, Levels, Textures and Models screens, a project manager, and an Inspector |
| ✅ | A mod pack format: script find/replace edits, settings values and replacement files, applied on the player's own copy, so packs hold no game content ([mod-packs.md](mod-packs.md)) |
| ✅ | Mod packs: new scripts (not only edits), moved props, changed text, textures and collision, and zip import on the launcher's Mods tab (Import...) and with `dcotemod mods import` |
| 🧪 | Logs screen: the HD Patch's game log read live, a copy of each run kept (listed for the project it was run from, All Runs for the rest), and a crash report naming the scripts that ran last and the ones the project changed; Windows' own error reports for the game. Checked with sample logs, not yet with a real crash log. The script trace stays empty when the game prints nothing: the GOG build prints no script names, so the report falls back to the files read and where the crash happened |
| 🧪 | Levels Add for every point kind (spawn, sound, player teleport and look, walk-to, named and glance points), changed, duplicated and removed from the Inspector; collision shapes. Spawns use unique names and the level's own models, not yet checked in game |
| ❓ | Door and deadbolt reach: where the numbers live in `DOBS` is partly known ([levels-and-objects.md](formats/levels-and-objects.md#dobs-dynamic-objects)), not edited yet |
| 🛠 | Finding what AllowDebugMenu opens |

## What to work on next

In order of what it unlocks for mods:

1. **Check in the game** what is built but not seen there yet: moved save points, removed props and their collision,
   prop copies (the crash some copies caused should be gone now that each copy gets its own node ids), collision
   shapes and cut openings, text and texture edits.
2. **Use points in the game**: moved, turned off and added ones (built), so new props can be used, commented on or used to save (with `D_SaveMenu()`).
3. **New save points in the game**: that a copied Elder Sign saves there (built).
4. **Tuning tables in the game**: that fall damage and recoil change (built), then names for more tables.
5. **Shaders in the game**: that a changed constant shows (built), then packs, a Studio screen and an assembler.
6. **Lighting stage 1 and 2**: contact shadows for moved props, then point lights at the lamps' glows fitted to the bake.
7. **Animations**: follow the `CHAR` pairs into `RESL`, then play them in Models.
8. **Cameras**: camera markers and paths in Levels, written as script calls.
9. **Room part copies**: writing shapes into `NifExport.naf`.
