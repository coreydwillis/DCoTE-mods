# Text tables (LNGC, LNGL)

> The layout of the text tables that hold the game's subtitles and on-screen text.

The game's on-screen text is kept in chunks of the `.xbd` archives under `Resources\Xbox\`. This includes subtitles,
the descriptions of items and objects, and other short lines. `common.xbd` has an `LNGC` chunk with the text used
everywhere, and each level's `.xbd` has an `LNGL` chunk with that level's text. `dcotemod sound info` reads them to
show the words of each voice line. See [levels-and-objects.md](levels-and-objects.md) for the `.xbd` container.
Everything here was checked against the GOG build.

All integers are little-endian. Text is Windows-1252.

## Layout

| Field | Type | Notes |
|---|---|---|
| version | u32 | 2 |
| sections | u16 | 3 |
| name length | u32 | |
| name | bytes | `ENGLISH` |
| lines | u32 | Number of lines in this table |
| (unknown) | u16 | 0 |
| line × n | 8 bytes each | See below |
| text | bytes | The lines one after another, each ending in a zero byte |

Each line record:

| Field | Type | Notes |
|---|---|---|
| voice | u16 | The id of its recorded voice line, or 0 when nothing is spoken (an item description, for example). Where it is set, it equals the text id |
| id | u16 | The text id |
| end | u32 | Where the line's text ends in the text block, counted from the start of the block and including the closing zero byte. A line starts where the previous one ended; the first starts at 0 |

The text block holds exactly one string per record, and the last record's `end` is the length of the block.

Two more sections follow the text. The first is a u16 count and a list of (u32 id, u32 row) pairs naming the lines
that have a recording; the other is not described yet. `dcotemod` reads only the first table.

A few level archives that the game no longer loads (`02_STREETS_ONE.xbd`, `05_STREETS_THREE.xbd`,
`07_ESOTERIC_ORDER.xbd`, `06_REFINERY_EXPLOSION.xbd`) keep an older layout without the `sections` field, with
the text written next to each record. The level parts that replaced them (`..._PT1`, `..._PT2` and so on) use the
layout above.

## Voice lines

A voice line's file is named after its text id, padded to six digits, in the folder of the level that plays it:

```
text id 5960  ->  Pc Sound\Voice\GLOBAL\005960.ogg
```

Scripts name the same file as `Sound/Voice/GLOBAL/005960.wav`. Of the 4,953 voice files in the GOG build, 4,950
have a line in these tables. Some level archives repeat lines from `common.xbd` with the same text.

Sound effects (`Pc Sound\SFX\`) have no text. A few are recordings of lines that also exist as voice lines, but
nothing in the game files links the two: `SFX\07529.ogg` and `Voice\GLOBAL\005960.ogg` say the same words, but they
are different recordings.

## Sound banks

The game also ships its original XACT sound projects, `Pc Sound\XACT\<LEVEL>\<LEVEL>.xap`, as text. Each wave bank
entry names its source file, for example `File = ..\..\Sound\SFX\02190.wav;`, which tells which levels' banks hold a
sound. The entry names are only the numbers again, so they give no description. About half of the sound effects
are in a level's bank or named in a script. The others, like `SFX\07529.ogg`, are played by the engine itself.

## Related

- [Text screen](../studio/assets.md#text)
- [Sounds](../sounds.md)
- [Command reference: game text](../commands.md#game-text)
