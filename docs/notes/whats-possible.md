# What could be modded next

Notes on parts of the game the tools can't change yet, what is known about each, and how hard it looks. They are
working notes: each section says what was checked and what is a guess. Everything was looked at in the GOG build.

## Where things are

A level's `.xbd` in `Resources\Xbox` is a chunk archive (see [levels-and-objects.md](../formats/levels-and-objects.md)).
`01_HOUSE.xbd` holds, in order:

| Chunk | Size in 01_HOUSE | What it is | Status |
|---|---|---|---|
| `RESL` | 12.9 MB | Resource list: by its size and the names in it (an animation name such as `CULTIST2_FIRE_EXD`), most likely the animations | Not read yet |
| `DYNL` | 1.0 MB | The props: node trees and meshes | Read (Models screen) |
| `LNGL` | 57 KB | The level's text | Read and written (`dcotemod text`) |
| `CHAR` | 444 KB | The characters: skeleton, skinned meshes | Read (Models screen) |
| `DOBS` | 346 KB | Dynamic objects by name: doors, triggers, physics props, spawn and sound points | Names found, rest not read |
| `PHYS` | 141 KB | Physics: by its name and its float data, most likely collision shapes | Not read yet |

The level geometry itself (rooms, walls, floors) is in `Backgrounds\<LEVEL>\NifExport.naf` and `.pc.naf`, with
`PVS.txt` and `PLS.txt` (which rooms see and light which), `rooms.txt` and `banks.inf`.

## Moving objects (level editing)

**Likely possible for props, with care.** A prop's place is the world matrix of its root node in `DYNL`, a plain
4x4 float matrix that the reader already finds. Changing those 64 bytes keeps the file the same size, so an edited
`.xbd` can go in the mods folder like a texture or text edit. What is not known yet:

- whether the game also keeps the prop's position somewhere else (`DOBS` names many of the same objects, and has
  data after its name table that is not decoded);
- whether a moved prop's collision moves with it (see hit boxes below);
- which room a prop belongs to for drawing: a prop moved into another room may not be drawn there (the rooms and
  their visibility are in `NifExport.naf` and `PVS.txt`).

Scripts already place many things at run time (they spawn characters at named points, open doors, move cameras), so
a lot of "level editing" is possible today through scripts: the Scripts screen and the function list show which
calls take positions.

`DOBS` starts with a u32 (2) and a u32 count (626 in 01_HOUSE), then a 260-byte record per object that begins with
its name (such as `BEDROOM_DOOR_01`, `CYLINDER_TRIG_EXTERNAL01`, `PLANAR_TRIG_INTERNAL_01`). The records are mostly
zero after the name; the rest of the chunk (about 190 KB) follows the table and is likely where shapes and positions
are. Decoding it is the next step for both object placement and triggers.

The level geometry (walls and floors) is harder: rooms are packed with portals, visibility lists and lightmaps that
all depend on each other. Editing it in place is not realistic; adding new rooms would need a level compiler.

## Hit boxes and collision

**Not possible yet; probably `PHYS`.** The chunk starts with a u32 (1), a float (2.9), then counts and many floats
that look like positions. The named trigger volumes (`CYLINDER_TRIG_...`, `PLANAR_TRIG_...`) are in `DOBS`.
Characters have 24-byte records per bone in `CHAR` (a node id and five floats), which look like hit capsules or
ragdoll sizes; these are read but not used. Changing a value there keeps the size, so it could be tried once a
record is understood: making a bone's capsule larger and seeing if shots hit more easily would confirm it.

## Animations

**Not readable yet.** The characters show in their rest pose. Each character in `CHAR` ends with a list of pairs of
u32 that most likely point at its animations, and `RESL` is large enough and has animation-like names in it. Playing
animations needs `RESL` decoded: likely per bone, keys of rotation (quaternions, maybe compressed) and position.
This is the biggest remaining piece of work on the formats. Trololp's COC_DCoTE_export (no license, so only read for
reference) may describe more of it.

## Text in pictures and other text

Text drawn into pictures (menus, signs, notes) is in the textures, and can be changed today in the Textures screen
by replacing the picture. On-screen text that is not a picture (subtitles, item names and descriptions, prompts)
is in the text tables and can be changed with `dcotemod text set` or in the Inspector for voice lines. A Text screen
listing every line with its archive, and the script lines that show it, is planned.

Scripts that show text call it by its id, so a field-based script editor can show the words next to the call and
edit them through the text tables, without changing the script.

## Other projects to learn from

- **sucklead's DCoTETools** (MIT, used here): the script tool chain; its site documents the script functions.
- **sucklead's xbdsplit, DCoTEPatch, DCoTETex, DCoTEIDE** (no license: link only): an archive splitter, a patch,
  a texture tool and a script IDE. Their behaviour can be described here but no code copied.
- **Trololp's COC_DCoTE_export** (no license: reference only): level and object export, the start of the format notes.

What these suggest the tools could add: the settings and script function references are covered; still missing are
the `RESL` animations, the `PHYS` and `DOBS` data, the shader files in `Resources\PC\SHADERS`, and the `IoTables`
and `Settings` folders at the top of the game folder, which have not been looked at yet.
