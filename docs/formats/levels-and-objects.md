# Level geometry and objects

> The layout of the level geometry, props, characters, named objects and collision that `dcotemod level` and `dcotemod model` read and write.

This page describes the files that `dcotemod level` and `dcotemod model` read. It covers the static level geometry
(`Backgrounds\<LEVEL>\NifExport.naf` and its resource file), and the props and characters packed into
`Resources\Xbox\<LEVEL>.xbd`. Everything here was checked against the GOG build. Trololp's
[COC_DCoTE_export](https://github.com/Trololp/COC_DCoTE_export) was the first public description of these layouts;
see [CREDITS.md](../../CREDITS.md).

All integers are little-endian. `vec3` is three 32-bit floats and `vec4` is four. The game works in centimetres with
Z up.

## Level geometry: `NifExport.naf`

Each level folder under `Backgrounds\` holds:

| File | Contents |
|---|---|
| `NifExport.naf` | Rooms, texture sets and tri-shapes (format version 104) |
| `NifExport.pc.naf` | The vertex buffers and textures that the tri-shapes use |
| `banks.inf` | Texture coordinate scales for each vertex buffer |
| `rooms.txt` | Room names, one `<index> *<NAME>` per line |

Several sections start with a sync byte, the character `*`. A reader can check it to catch layout errors early.

### Header and rooms

| Field | Type | Notes |
|---|---|---|
| version | u32 | 104 |
| rooms | u32 | Number of rooms |

Then, for each room:

| Field | Type | Notes |
|---|---|---|
| sync | u8 | `*` |
| bounds | vec3, vec3 | Minimum and maximum corners |
| planes | u32 | Number of portal planes, each 16 bytes plus a u32 count `n` and `n` × 4 bytes |
| origin | vec3 | Centre that vertex positions are relative to |
| scale | float | Size that vertex positions are scaled by |

Two blocks follow that the exporter skips: for each room, a sync byte, a u16 count, and that many entries of a u16 and
a u16 count `c` followed by `c` × 12 bytes; then a sync byte, a u16 count `amt`, a u16, and `amt` × 10 bytes.

### Texture sets

A u16 count, then for each set three u16 texture indexes: diffuse, lightmap and detail. `0xFFFF` means none.

### Tri-shapes

A u32 count, then for each shape:

| Field | Type | Notes |
|---|---|---|
| sync | u8 | `*` |
| flags | u8 | Blend mode and alpha test, see below |
| center | vec4 | Unused for level shapes |
| room | u16 | The room the shape belongs to |
| texture set | u16 | Index into the texture sets |
| vertices | u32 | Number of vertices used |
| (unknown) | u32 | |
| vertex buffer | u32 | Index into the vertex buffers of `NifExport.pc.naf` |
| first vertex | u32 | First vertex in that buffer |
| faces | u32 | Bit `0x40000000` set: a triangle strip with this many indexes. Clear: a list of `faces` × 3 indexes |
| indexes | u16 × n | Relative to the first vertex |

Strips are unrolled the usual way: every other triangle has its winding reversed, and triangles with two equal
indexes are dropped.

### Shape flags

| Bits | Meaning |
|---|---|
| `0x03` | Blend mode: 0 opaque, 1 alpha blend, 2 multiply (decals such as dirt and blood), 3 additive (glows) |
| `0x08` | Alpha test (cut-out) |

### Resources: `NifExport.pc.naf`

| Field | Type | Notes |
|---|---|---|
| banks | u32 | Number of vertex buffer banks |

Each bank holds two vertex buffers, then a sync byte. Each vertex buffer is a u32 vertex count, a u8 flag, and the
vertices: 24 bytes each when the flag is set, 20 when it is not.

Then a u32 texture count, and for each texture a u16 index, a u32 size, a complete DDS file of that size, and a sync
byte. Level textures are DXT5, with full mip chains. `dcotemod texture replace` rewrites one in place, keeping its size,
format and mip count, so every offset in the file stays the same. With `--size picture` an entry can grow (a larger
DDS, its u32 size updated): the textures are the last thing in the file and each is read by its own size, so the rest
of the file is unchanged. An object archive's `.pc.xbd` entry (u16 id, the 4-byte DXT name, u16 width, u16 height, u32
size, then the DDS) has its width, height and size rewritten the same way.

### Level vertices

| Offset | Type | Meaning |
|---|---|---|
| 0 | int16 × 3 | Position: `origin + value / 32767 × scale`, using the room's origin and scale |
| 6 | 2 bytes | Padding |
| 8 | u8 × 4 | Baked lighting as RGBA, stored at half brightness (the game doubles it) |
| 12 | int16 × 2 | Texture coordinates: `value / 32767 ×` the buffer's scale from `banks.inf` |
| 16 | int16 × 2 | Lightmap coordinates: `value / 32767` |
| 20 | int16 × 2 | Detail coordinates (24-byte vertices only): `value / 32767 ×` the detail scale |

Every vertex of all 27 levels falls inside its room's bounds with this formula.

`banks.inf` is a list of numbers: a count, then seven values per vertex buffer (index, U scale, V scale, two lightmap
values, detail U scale, detail V scale).

## Objects: `Resources\Xbox\<LEVEL>.xbd`

An `.xbd` file is a chunk archive:

| Field | Type | Notes |
|---|---|---|
| magic | 4 bytes | `KNHC` |
| version | u32 | |
| chunks | u32 | Number of chunks |

Each chunk is a 4-byte signature, stored reversed, a u32 size and the data. A level archive has `RESL`, `DYNL`, `LNGL`,
`CHAR`, `DOBS` and `PHYS`; `common.xbd` has `RESC`, `DYNC`, `SHDR`, `ARMS` and `LNGC`. The exporter reads `DYNL`, the
level's placed props, and `DYNC`, which has the same layout and holds the objects every level shares (the weapons as
the player holds them, the player's arm, the ammunition box, the health screen's body). `LNGL` and `LNGC` hold the game's text; see [language-tables.md](language-tables.md).

### `DYNL`

A u32 version (1) and a u32 object count. Each object:

| Field | Type | Notes |
|---|---|---|
| nodes | u16 | `0xFFFF` marks an empty slot |
| node × n | | u16 type, parent, child, sibling, id and one more; then two row-major 4×4 float matrices, local and world |
| (unknown) | u32 | |
| texture sets | u16, then u16 × 3 each | Diffuse, lightmap and detail, as in the level file |
| normal shapes | u32 count, shapes | |
| alpha shapes | u32 count, shapes | |
| skinned shapes | u32 count, shapes | |

Each shape is a level tri-shape record (the room field is unused), followed by a u32 mesh id, which matches the id of
the node that places it, and a u8 morph flag with its morph data when set. Skinned shapes add their bone palette and
bind data. The exporter places each shape with its node's world matrix.

In object shapes, the u32 after the vertex count holds a Direct3D FVF code for static shapes (`0x152`, `0x112`, `0x52` or `0x252`),
which gives the packed vertex size. Its vertex buffer field is a virtual id; buffers are matched to shapes by that size
and by checking that the positions fit the shape's bounds.

### Object vertices

| Data | Type | Meaning |
|---|---|---|
| Position | int16 × 3 | `center.xyz + value / 32767 × center.w`, using the shape's center |
| Normal | int16 × 3 | |
| Texture coordinates | int16 × 2 per set | `value / 327.67` |
| Colour | u8 × 4 | |

### Object texture ids

A texture id in an object's texture set names one of three lists:

| Id | Texture |
|---|---|
| `0x8000` bit set | `id & 0x7FFF` in the level geometry's `NifExport.pc.naf` |
| 20000 and up | `id - 20000` in the level's `<LEVEL>.pc.xbd` |
| Below 20000 | `id` in `common.pc.xbd`, shared by every level |

`common.xbd`'s own objects (`DYNC`) use different ids for `common.pc.xbd`: from 112 up, given out by the game as it
loads them. The ids they use, in order, are the file's first textures (the player's arm is 0 and its bump map 1). A
one-id gap is a texture no object names; a wider gap is ids given to something else. Checked by eye on every weapon.

### Copies of props

`dcotemod model move <LEVEL> C<n>-<k>` adds a copy of prop n at the end of `DYNL`: the prop's record from the game's
own chunk with every node matrix moved, so it draws the same shapes from the same vertex buffers. The chunk's object
count and size grow; nothing else in the archive points into `DYNL` (a chunk carries its own size and the archive has
no total). `DOBS` and `PHYS` don't know the copy, so it has no collision of its own and no script can find it.

### Rooms in parts, items in pieces

A room is one block of scenery whose tri-shapes share vertex buffers, and some prop items draw several separate things
with one shape. Both are split into connected parts: triangles that share vertices (or vertices at the same place),
with small parts whose boxes touch joined into one. Parts are numbered from the game's own geometry, so the numbers
stay the same after a move: `R3.12` is part 12 of room 3, `4.62/1` piece 1 of item 4.62. Moving a room part rewrites
its vertices in a copy of `NifExport.pc.naf` and the bounding spheres in a copy of `NifExport.naf` (the game culls by
them); moving a piece rewrites its vertices in the level's `.pc.xbd` copy and the shape's middle and radius in the
`.xbd` copy. A vertex buffer two shapes share is pooled: such a shape is left alone, so moving one never moves the
other.

### `DOBS`: dynamic objects

A u32 version (2) and a count, then that many entries of 260 bytes: a name of up to 256 bytes, zero padded, and a u32
id. Then a u32 size, a u16 count of records, and a record per object:

| Field | Type | Notes |
|---|---|---|
| kind | u32 | a number per kind: 0 doors, 22 use points, 6 glows, ... (the records with a `DOB` text name their kind in it too) |
| id | u32 | the id of its name in the table |
| size | u32 | the bytes that follow |
| count | u16 | its properties, then that many properties |

A property is a u32 size (the bytes after it), a u32 key, a u32 type and size - 8 bytes of value. A property whose
value is itself a u16 count and properties (type 21 and others) is a group: an object's sounds, scripts and the like.
Key 100 with type 0 is the text `DOB(KIND){NAME}`, such as `DOB(DOOR){...}`. Key 101 with type 4 is the id of the
`DYNL` node the object is drawn with; dcotemod maps it to the prop or item
that holds the node (`dcotemod level names`). The kinds seen: `DOOR`, `FAKEDOOR`, `MAXPICKUP`, `STATICPHYSICS`,
`GLASSSHATTER`, `CORONA`, `SCENERYMORPH`, `ANIMATEDUV`, `TAGGEDGEOMETRY`, `CLOTH`, `LADDER`, `LIGHTBEAM`,
`LIGHTCONE`, `HEATHAZE`, `ELDERSIGN`, `WATERPATCH`, `ANIMATEDREACHTARGET`, `ANIMATEDREACHTARGETMULTI`,
`PLAYERARMSANDCAMERA`, `FLOCK` and `PARTICLESYSTEMSTORE`. The other properties are read for some kinds (below);
sounds and most positions are not yet. All levels together name 949 props and items this way.

**Reach (research, not used yet).** The things the player uses (`DOOR`, `ANIMATEDREACHTARGET` such as a deadbolt,
`MAXPICKUP`) share a block of properties that looks like where and how far they can be used from. Type 1 is a float.
Seen so far: key 0 an int, key 1 a flag, key 2 always 0.0, key 3 90.0 (likely an angle in degrees), key 4 200.0 or
250.0 (likely the reach in cm), key 5 170.0 or 200.0, key 6 an int. Key 200 (and 202 on doors) holds `DYNL` node ids,
probably the points the hand reaches for; 44100 values elsewhere in the record are sound rates. Changing these would be
same-size patches of the level's copy, like moved props, once checked in game.

**Properties.** Type 0 is text (a u16 length and the characters, no closing zero), type 1 a float, type 2 a byte,
type 4 an int (or a `DYNL` node id), type 5 three floats (a place or a direction, in centimetres with Z up). The keys
mean different things in each kind.

**Save points (`ELDERSIGN`).** 58 in all the levels. Each has three properties:

| Key | Type | What |
|---|---|---|
| 101 | int | the `DYNL` node of the save point: the node above the Elder Sign's symbol (a see-through shape) |
| 1 | float | how near the player must be to use it, in centimetres (80 to 200) |
| 3 | int | a text id: the place name the save list shows (6277 to 6315; the same id where one save point is in two parts of a level) |

So a save point is where its node is. `dcotemod level names` lists each one as the item that draws the symbol, and
moving that item moves the node above it too (the node that holds nothing else), so the save point goes with its
symbol. A copied symbol gets a new `ELDERSIGN` record (and a name in the table, `<NAME>_C<k>`) with the original's
properties, key 100 renamed and key 101 set to the copy's node, appended to `DOBS` (the chunk size is the only other
number that changes). Two scripts also open the save menu themselves (`D_SaveMenu()`), from a use point.

**Light glows (`CORONA`).** 2,243 in all, named after their lamps (`LIGHT_08`, `TUNNEL_LIGHT_02`, `BLUE_LIGHT_01`).
Key 101 is the node the glow sits on, so it says where each lamp is. Key 5 is the glow's size, key 6 how far away it
still shows (4000 or 6000 cm), key 1 its brightness; keys 7 and 9 are always 2 and 0. The colour comes from the glow
texture. `LIGHTCONE` (car headlights) and `LIGHTBEAM` (visible shafts of light) work the same way. The table of names
also holds real-time lights (`RT_LIGHT_HOUSE_01` and so on, 36 in 01_HOUSE) with no `DOB` record: where their data
is has not been found.

**Script hooks and use points.** An object runs scripts through properties whose key is the event and whose value is
the script's path (type 0), directly or inside a group. The events:

| Event | When | Seen |
|---|---|---|
| 1 | the player uses something | 1,890: comments the player says (401 run a script in `GENERAL\PlayerSpeech`), pickups, buttons, the save menu |
| 3 and 6 | the player enters or leaves a trigger volume | 1,466 and 1,177 |
| 2, 4, 5, 7 to 18 | not known yet | a few hundred |

A use point is an object of its own (kind 22, 143 in 01_HOUSE), named for what it describes (`STORE_ROOM_SHELVES_02`,
`BOTTOM_OF_STAIRS_PIC01`), with its place right before its script: a property of key 0, type 5, three floats in
centimetres. It has no `DYNL` node, so nothing ties it to the prop it is about. 1,706 use points have a place (141 in
01_HOUSE); the other event 1 hooks belong to an object that has its own place (a pickup, a door).
`dcotemod level uses <LEVEL>` lists them and the Levels screen shows them as Use point markers. Moving one is a
same-size patch of those 12 bytes in the level's copy (`dcotemod model move <LEVEL> U<n>`), and dcotemod moves the
use points standing on a moved item or room part with it. Adding one is a new name in the table and a copy of a use
point record with a new id, place and script (`level uses --add`): the name count, the record size and count, and
the chunk's size grow with it.

### Collision: `PHYS`

The level's collision: what the player and characters walk on and bump into. `dcotemod level collision` reads and
writes it; reading and writing back gives the same bytes in all 27 levels that have one.

| Field | Type | Notes |
|---|---|---|
| version | u32 | 1 |
| (unknown) | float | 2.9 in every level |
| nodes | u32 | the tree's nodes, leaves included |
| triangles | u32 | |
| pairs | u32 | P |
| B | u32 | a number of the same kind as the tags below |
| pairs | u32 x 2 x P | not known; the second numbers are tags |
| blocks | | one or more, while the second u32 is 12 |
| &nbsp;&nbsp;vertices | u32 | V, at most 65535 (u16 indices) |
| &nbsp;&nbsp;vertex size | u32 | 12 |
| &nbsp;&nbsp;vertices | float x 3 x V | centimetres, Z up |
| box | float x 6 | the level's: max, then min |
| tag | u32 | the top node's tag |
| tree | | the top node, then the nodes under it, depth first |
| shapes | | the rest: a u32 count, then shapes for physics objects (kept as they are) |

Big levels have two or three blocks of vertices (`05_STREETS_THREE`, `07_ESOTERIC_ORDER`, `09_REEF` and the two
`10_AIR_FILLED_TUNNELS`).

A node is a u8 kind and a u32 count:

- kind 0, an inner node: `count` children (always 2), each a box (max, then min: six floats), a u32 tag and the
  child node. The tag is `0xFFFFFFFF` or a number that also appears among the pairs and in B (perhaps a room or zone).
- kind 1, a leaf: `count` triangles (up to 20, a few have 40 or 60) of 9 bytes each, then a u32 that is always 0.

A triangle:

| Byte | Field | Notes |
|---|---|---|
| 0 | lowest corners | 2 bits per axis (X in bits 0 and 1, Y in 2 and 3, Z in 4 and 5): which corner (0, 1, 2) is lowest on that axis, the first of equal ones; bits 6 and 7: the vertex block |
| 1 | highest corners | the same for the highest corner |
| 2 | corners | three u16 vertex indices into the block |
| 8 | surface | the surface type, most likely the sound of footsteps (19 is the most common) |

Every box is exactly the box of the triangles under it. So moving corners means fitting the boxes again and working out
the two corner bytes of the triangles that use them, which `--import` does. The game's tree and its tags are always
kept: removed triangles leave their leaves (an empty leaf gets a box of no size), and added triangles (an imported OBJ
with more, or the shapes you add) go on a new branch beside the game's tree, under a new top node, their corners in the
last block or a new one. An earlier version built a whole new tree for those changes; without the tags it blocked the
player in places far from the change, so the tags matter to the game.

Nothing in `PHYS` says which prop or room part a triangle belongs to. To move collision with a moved thing, dcotemod
takes the triangles whose three corners are each within 30 cm of one of the thing's drawn vertices (and inside its box,
grown by 10 cm, when the thing is at most 5 m across), the smallest thing first. Their corners move as the thing does,
in place when no other triangle uses them, else as new vertices in the same block; the tree is kept and refitted, so the
triangle order stays the game's.

**Loose pieces.** Triangles that share a corner (by place, to the millimetre) make a piece. A piece none of whose
triangles lies on a prop, item or room part (by the same test, with nothing moved) is collision of its own: an invisible
wall, a blocker across a street, a step. Most are small (2 to 12 triangles); a level has about 70 to 150
(`01_HOUSE` 68, `03_STREETS_TWO_PT1` 114, `08_BOAT` 151). Pieces of more than 2000 triangles are the level's ground or
walls and are not counted. `dcotemod level collision <LEVEL> --pieces` lists them, each named by the number of its first
triangle in the game's order, which is the same in every copy of the game. A moved, turned or removed piece is found
again by where the game has its triangles, so the change applies on top of an imported OBJ or moved things too: its
triangles leave their leaves and the moved copies go on the new branch, as for an imported OBJ.

### Resources: `<LEVEL>.pc.xbd`

A sequence of entries with no header:

- A texture: u16 index, the text `DXT5` (or another DXT name), u16 width, u16 height, u32 size, and a DDS file of that
  size.
- A vertex buffer: u16 index, u32 stride, u32 size, and the vertex data.

## Not yet understood

- The skinned vertex layout (36 bytes) is partly known: position, normal, bone indexes and weights, then texture
  coordinates. Characters in `CHAR` are not converted yet.
- The unknown fields above, the portal planes, and the blocks the exporter skips.
- The rest of a `DOBS` record (sounds, scripts, positions, and the reach block above); the tags, pairs and physics object shapes of `PHYS`.

## Related

- [Levels screen](../studio/levels.md)
- [Research notes](../research.md)
- [Command reference: levels and models](../commands.md#levels-and-models)
