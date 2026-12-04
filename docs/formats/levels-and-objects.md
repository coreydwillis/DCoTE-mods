# Level geometry and objects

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
format and mip count, so every offset in the file stays the same.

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
level's placed props. `LNGL` and `LNGC` hold the game's text; see [language-tables.md](language-tables.md).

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

### Resources: `<LEVEL>.pc.xbd`

A sequence of entries with no header:

- A texture: u16 index, the text `DXT5` (or another DXT name), u16 width, u16 height, u32 size, and a DDS file of that
  size.
- A vertex buffer: u16 index, u32 stride, u32 size, and the vertex data.

## Not yet understood

- The skinned vertex layout (36 bytes) is partly known: position, normal, bone indexes and weights, then texture
  coordinates. Characters in `CHAR` are not converted yet.
- The unknown fields above, the portal planes, and the blocks the exporter skips.
- `DOBS` and `PHYS` (likely destructible objects and physics).
