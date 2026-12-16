# Characters from other levels

> What it takes to use a character body from one level in another, and the steps to get there. Issue
> [#38](https://github.com/coreydwillis/DCoTE-mods/issues/38).

The first goal is co-op in the [DCoTE Launcher](https://github.com/coreydwillis/DCotE-Launcher): every player is
Jack, using the mirror Jack body of `01_HOUSE` (class 50, variant 1), in every level. Where that body has no walk,
run or other basic animation, it takes them from another character. The same work lets the Studio spawn any
character in any level.

Everything here was checked on the GOG build. What is not checked yet is marked as a guess.

## How a level gets its characters

| Part | Where it is | Per level? |
|---|---|---|
| The body: skeleton, bone names, per bone records, skinned meshes, eyes | The `CHAR` chunk of `Resources\Xbox\<LEVEL>.xbd`: one record per body, found by class and variant | Yes |
| The body's textures and vertex buffers | `<LEVEL>.pc.xbd`. Texture ids from 20000 up are numbered in the order the file holds them, and a body's own textures come just before its vertex buffers | Yes |
| Animations | Not decoded. A guess: in the level's `RESL` chunk, reached through the pairs of u32 at the end of each `CHAR` record | Yes, probably |
| The model a script asks for | `CreateModel(name, class, variant)` fills a slot of a table of 50 slots of 40 bytes (a 32 byte name, the class, the variant) at `0x8B09D0`. The count is at `0x8AAE08`. A new level sets the count to 0 and leaves the old rows in place | Cleared per level |
| The character | `AddCharacter(name, model, startup script)`, then `ActivateCharacter`. The startup script is looked up in the level's script bundle | Yes |
| Animation players and other pools | The level's `StaticPools` (`HfSkeletonAnimPlayer` and others). See [#32](https://github.com/coreydwillis/DCoTE-mods/issues/32) | Yes |
| Sounds | The level's XACT bank and the common one. See [Research notes](research.md#sound-banks) | Yes |
| Combat positions | `Development\<LEVEL>.AI3`. See [Characters and spawning](characters-and-spawning.md#hunting-the-player) | Yes |

So a body exists in a level only when that level's `.xbd` and `.pc.xbd` hold it. `dcotemod character bodies` lists
which levels hold each body.

## What goes wrong today

`CreateModel` does not check that the level holds the body. It fills the model slot anyway, and
`ActivateCharacter` then crashes on the missing art (`CoCMainWin32.exe+0x197483`).

A Windows crash dump from December 16, 2026 shows it. At the crash, on the level after `01_HOUSE`, the model count
is 1 and slot 0 is `MpModel1_1`, class 18 variant 1: a police body, made by launcher multiplayer for the other
player. Only `01_HOUSE` holds police bodies. The rows after it are `01_HOUSE`'s own (`PoliceModel1` and the others),
left from the level before. The same character was also given a startup script from `01_HOUSE`'s bundle, which that
level doesn't have ([launcher #201](https://github.com/coreydwillis/DCotE-Launcher/issues/201)). Either can be the
cause, and both have to be avoided.

The rule until bodies can be copied: **make only bodies the level holds, with a startup script the level's bundle
holds.** This applies to the Studio's spawns and to multiplayer's characters for other players.

## Two ways to bring a body over

**1. A copy of the level's archive in `mods` (chosen).** Copy the body's `CHAR` record into the level's `.xbd` copy
in `mods\Resources\Xbox\`, and its textures and vertex buffers into the `.pc.xbd` copy, with the ids in the record
changed to their new numbers. The DCoTE Launcher's hook already gives the game the `mods` copy, and the Studio
already writes these copies for moved props. Multiplayer can build the copies when a session starts and remove them
when it ends.

**2. Loading a second archive while the game runs.** Have the game's own loader read a body from another level's
archive. This needs the loader worked out in the exe, including how it numbers textures, and the result can't be
checked without running the game. Kept as a fallback.

## Jack for every player

Two ways to give the copied Jack animations, in the order to try:

1. **Copy Jack and the animations his pairs name.** Works if the pairs are animations in `RESL` and they can be
   copied with him. Jack keeps his own class.
2. **Jack's look on another body's animations.** If the pairs are shared by all bodies of one skeleton, and Jack's
   skeleton matches a human body that the level already animates (police, FBI agents, stage 1 hybrids), copy that
   body's record with Jack's meshes in it as a new variant of that body's class. The class picks the skeleton,
   animations and AI; the variant picks the look. The level's own animations then move Jack. A skeleton with other
   proportions would stretch the meshes, so the closest match wins.

In both, the stand in's startup script must be one the level's bundle holds, as today.

## What to check next, in order

Each step has a command that answers it from the player's own game files. None of them writes anything.

1. **Which bodies each level holds:** `dcotemod character bodies`. Confirms Jack 50:1 is in `01_HOUSE` only and
   lists the human bodies of every level.
2. **What Jack's record holds:** `dcotemod character study 01_HOUSE 50:1`. Shows the five unknown u32, the 11 bytes
   after the meshes and the pairs, and whether the pairs fit inside `RESL` as offsets.
3. **Are the pairs per skeleton or per body:** the same command's last line lists the other bodies in the level
   with the same pairs. Then `dcotemod character compare 01_HOUSE 50:1 01_HOUSE 18:0` (Jack and a police body).
4. **Does Jack's skeleton fit a body in another level:** `dcotemod character compare 01_HOUSE 50:1 <level> <body>`
   for a human body there. The same bone names, the same node tree and rest places within a few centimetres mean
   the meshes fit.
5. **Decode the pairs and copy one body.** Then a `dcotemod character copy` command writes the `mods` copies, and
   the first in game test is a body copied into a level that never had it, spawned by a script.
6. **Multiplayer uses it:** the launcher builds the copies for the session's levels and makes every other player
   Jack, with the same pool reserve as today.

## Related

- [Characters and spawning](characters-and-spawning.md)
- [Research notes](research.md#animations)
- [Levels and objects](formats/levels-and-objects.md)
- Launcher [#201](https://github.com/coreydwillis/DCotE-Launcher/issues/201) and DCotE Recomp
  [#24](https://github.com/coreydwillis/DCotE-Recomp/issues/24)
