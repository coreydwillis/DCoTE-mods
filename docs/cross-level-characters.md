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
| Animations | The pairs at the end of each `CHAR` record: (action, animation). The action is a number the whole game shares; the animation is an index into the level's own pool, kept in `RESL` (see below) | The pool, yes. The action numbers, no |
| The model a script asks for | `CreateModel(name, class, variant)` fills a slot of a table of 50 slots of 40 bytes (a 32 byte name, the class, the variant) at `0x8B09D0`. The count is at `0x8AAE08`. A new level sets the count to 0 and leaves the old rows in place | Cleared per level |
| The character | `AddCharacter(name, model, startup script)`, then `ActivateCharacter`. The startup script is looked up in the level's script bundle | Yes |
| Animation players and other pools | The level's `StaticPools` (`HfSkeletonAnimPlayer` and others). See [#32](https://github.com/coreydwillis/DCoTE-mods/issues/32) | Yes |
| Sounds | The level's XACT bank and the common one. See [Research notes](research.md#sound-banks) | Yes |
| Combat positions | `Development\<LEVEL>.AI3`. See [Characters and spawning](characters-and-spawning.md#hunting-the-player) | Yes |

So a body exists in a level only when that level's `.xbd` and `.pc.xbd` hold it. `dcotemod character bodies` lists
which levels hold each body.

## What the game files show

Checked on December 16, 2026 with the archives of `01_HOUSE`, `02_STREETS_ONE_PT1`, `04_JAIL_BREAK` and
`05_STREETS_THREE_PT1` (38 bodies).

- **One skeleton for every human.** Every human body in those levels, Jack included, has the same 70 bone names in
  the same order (`MASTER02`, `MASTER01`, `Bip01` and down to `*WEAPONR1`). Their node trees and rest places differ
  (Jack has 65 nodes, a police body 39), but the bones the animations drive are the same.
- **The pairs are (action, animation).** The first number is the action, from 0 to about 330. The same action has
  the same number in every level: 133 numbers are used in all. The second number is an index into the level's
  animation pool, and every one is below `RESL`'s fourth u32 (897 in `01_HOUSE`, 1791 in `02_STREETS_ONE_PT1`, 1317
  in `04_JAIL_BREAK`, 722 in `05_STREETS_THREE_PT1`). So that u32 is the pool's size, and the pool belongs to the
  level.
- **Bodies of one level share the pool.** The four police bodies have the same pairs. Different classes give the
  same action different animations (a police walk and a cultist walk).
- **Every other level has a full donor for Jack.** Jack has 91 actions. In each of the three other levels, several
  human bodies have all 91 (for example Nathan Birch, the stage 1 hybrids and the Innsmouth men), with 5 to 23
  more. In `01_HOUSE`, the police bodies lack 5 of Jack's actions (186 to 194) and have 10 he lacks.
- **The animation data itself** is bit packed in `RESL`, after a header (5, then three counts, the last the pool's
  size). It is not decoded, and with the donor approach it doesn't need to be.

`dcotemod character donors <level> <class>:<variant>` lists, for a body, the bodies of other levels that have its
actions and its bones.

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

The files settle how Jack gets his animations in another level: **copy Jack's record and give it a donor's pairs.**
The donor is a human body of that level with all of Jack's actions (`dcotemod character donors 01_HOUSE 50:1`
names them). Each of Jack's actions then points at the donor's animation in that level's own pool, and the skeleton
is the same, so no animation data has to be copied. Actions the donor has and Jack lacks can come along too, which
is how Jack picks up basic moves he never had.

In `01_HOUSE` itself, Jack can borrow the police bodies' 10 extra actions the same way, without any copying of art.

The stand in's startup script must still be one the level's bundle holds, as today.

What is still open is the art: how the game numbers a level's textures and vertex buffers when it loads them, so
that Jack's can be added to another level's `.pc.xbd` and his record can name them. The ids in a record (20000 up)
follow one counter for textures and buffers, and the tools only match them to the file by their order. Reading the
exe's loader, or one test in game, settles it.

## What to check next, in order

Each step has a command that answers it from the player's own game files. None of them writes anything.

1. **Which bodies each level holds:** `dcotemod character bodies`. Done: Jack 50:1 is in `01_HOUSE` only.
2. **What Jack's record holds:** `dcotemod character study 01_HOUSE 50:1`. Done: see What the game files show.
3. **Are the pairs per skeleton or per body:** done. They are (action, animation), per level.
4. **Does Jack's skeleton fit a body in another level:** done. Every human has the same bones;
   `dcotemod character donors 01_HOUSE 50:1` lists the donors.
5. **Work out how a level numbers its textures and buffers, and copy one body.** Then a `dcotemod character copy` command writes the `mods` copies, and
   the first in game test is a body copied into a level that never had it, spawned by a script.
6. **Multiplayer uses it:** the launcher builds the copies for the session's levels and makes every other player
   Jack, with the same pool reserve as today.

## Related

- [Characters and spawning](characters-and-spawning.md)
- [Research notes](research.md#animations)
- [Levels and objects](formats/levels-and-objects.md)
- Launcher [#201](https://github.com/coreydwillis/DCotE-Launcher/issues/201) and DCotE Recomp
  [#24](https://github.com/coreydwillis/DCotE-Recomp/issues/24)
