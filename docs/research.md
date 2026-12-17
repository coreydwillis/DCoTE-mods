# Research notes

> What is known about the game's data for features that are not built, or not finished, yet.

These notes record what was checked, what is a guess, and how hard each feature looks. Everything was checked on the
GOG build. For the built features and their status, see the [Roadmap](roadmap.md).

## Where things are

A level's `Resources\Xbox\<LEVEL>.xbd` is a chunk archive (see
[Levels and objects](formats/levels-and-objects.md)). In `01_HOUSE.xbd`:

| Chunk | Size | What it is | Status |
|---|---|---|---|
| `RESL` | 12.9 MB | Resource list: tuning tables, and probably the animations | Partly read |
| `DYNL` | 1.0 MB | The props: node trees and meshes | Read and written |
| `LNGL` | 57 KB | The level's text | Read and written |
| `CHAR` | 444 KB | The characters: skeletons and skinned meshes | Read |
| `DOBS` | 346 KB | Named dynamic objects: doors, triggers, use points, save points, glows | Names, kinds and nodes read; use and save points written |
| `PHYS` | 141 KB | The collision mesh | Read and written |

The rooms, walls and floors are in `Backgrounds\<LEVEL>\NifExport.naf` and `.pc.naf`, with `PVS.txt` and `PLS.txt`
(which rooms see and light each other), `rooms.txt` and `banks.inf`.

## Feasibility

| Feature | Feasibility | Next step |
|---|---|---|
| Animations | Hard: the keys are not found yet. Which animation each body uses is known | Find the pool's table of contents in `RESL` |
| Rebuilding baked lighting | Possible in stages; stage 1 is built | Point lights at the lamps' glows, fitted to the bake |
| Copying room parts | Needs new shapes written into `NifExport.naf` | Write a copied shape and its vertex bank |
| Cameras | Possible with scripts today | A camera marker and path editor in Levels that writes script calls |
| Hit boxes | Possibly, by editing values in place | Enlarge one bone record in `CHAR` and test shots |
| AI navigation | Unknown | Find the nav mesh the exe uses |
| Resource lists (`RESL`, `RESC`) | Partly: typed sections after a header of counts | Decode the header's counts |
| Editing walls and floors | Not realistic in place | Would need a level compiler |
| Patching save files | Statuses and moved props: likely, in place. New characters: no | Change one script status in a copy of a save and load it |
| New areas | Very hard | Geometry, navigation and packed data together |

## Animations

Characters show in their rest pose. What is known:

- **Skeletons** are read: each `CHAR` character has its bones (a parent and a bind matrix) and 24-byte records per
  bone that look like hit capsules.
- **Skinning** is right for every character and animated prop. A skinned shape is drawn in ranges, each with a
  palette of bone ids, and a vertex's bone byte is a slot in its range's palette.
- **The pairs at the end of each `CHAR` character** are (action, animation): an action number the whole game
  shares (0 to about 330) and an index into the level's animation pool, whose size is `RESL`'s fourth u32. Every
  human body has the same 70 bones in the same order. See [Characters from other levels](cross-level-characters.md#what-the-game-files-show).
- **`RESL`** starts with u32 5, 64, 50 and 897 and is mostly unnamed data. Its few names are effects (`RS_STEAM`,
  `RS_BLOOD`) and rare animation names, so animations are reached by number, most likely through the pairs of u32 at
  the end of each character.
- **Other animation data:** `Development\*.anm` (the player's arms and camera, bit-packed keys), and keyframed doors
  and scenery in `DOBS` (`KFANIMDOOR`, `SCENERYMORPH`).

**Plan:**

1. Follow a character's pairs into `RESL`. A block whose size is a multiple of the bone count, with values from -1 to
   1 in fours, is quaternion keys.
2. Find the time base by matching one animation's length to the game.
3. Play it in the Models screen with Godot's `Skeleton3D` and an `Animation` track per bone.
4. Export it to glTF with the model.

## Baked lighting

A level's light and shadow are baked in two places: every level vertex has a colour (RGBA at half brightness), and
many texture sets add a lightmap (21 lightmaps in `01_HOUSE`, as DXT textures in `NifExport.pc.naf`). Both can be
rewritten in place.

1. **Contact shadows (built).** Each moved item, copy and room part has a footprint. Its old place is lifted to the
   light of the floor around it; its new place is darkened inside the outline with a soft edge. Lightmapped surfaces
   are shaded in the lightmap only, others in their vertex colours. Only changed 4x4 blocks are encoded again, and
   every write starts from the game's data, so resetting the moves removes it. Not yet checked in the game.
2. **Lights fitted from the bake.** Every lamp has a glow: a `CORONA` object in `DOBS` (2,243 in the game) on a
   `DYNL` node, with its size and brightness. A point light at each glow, fitted to the baked colours around it, gives
   real places to start from. Windows and the moon have no glow and need fitting from the bake alone.
3. **Rebaking.** Trace those lights against the rooms and moved props, and write new vertex colours and lightmaps.

## Save points

The save symbols are `ELDERSIGN` objects in `DOBS`: 58 in the game. Each names its `DYNL` node (the node above the
symbol), how near the player must be (80 to 200 cm) and the place name the save list shows. The save logic is the
object, not a script.

- **Moving a save point** moves its symbol and the node above it. Built.
- **A new save point** is a copied symbol: the level's copy gets a new `ELDERSIGN` record, `<NAME>_C<k>`. Built, not
  yet checked in the game.
- **Today**, a use point or script that calls `D_SaveMenu()` opens the save menu anywhere.

## Use points

A use point is a `DOBS` object (kind 22): a name, a place and the script to run when the player presses use (event
1). The game has 1,890 event 1 hooks, 401 of them the player's spoken comments. Trigger volumes run scripts the same
way (events 3 and 6: entering and leaving).

A use point has no `DYNL` node, so dcotemod links it to the smallest item or room part (up to 5 m across) whose box
holds it, within 30 cm. 117 of the 141 in `01_HOUSE` stand on one.

A new use point is a new name in the table and a copy of one of the level's use point records with the new place and
script. `DOBS` grows; nothing else in the archive points into it.

**Next:** check in the game that moved and added use points work, and that older saves still load. Then decode the
other events and the trigger volumes' shapes, to add new triggers the same way.

## Tuning tables and shaders

- **Tuning tables:** 148 in `common.xbd`'s `RESC`, and each level's in its `RESL`. 21 match loose `IoTables` files,
  which name them. To name more: their sizes and ranges, and the exe's uses (`m_pDamageTable`, the arm stamina
  tables). The levels' tables are named in `DOBS` (kind 75 is a camera shake with four tables), once the lookup from a
  name to a table is found. See [Tuning tables](formats/io-tables.md).
- **Shaders:** the exe loads them by name from `Resources\Pc\Shaders\`. Effects that take their strength from
  constants the game sets while running (the sepia blend's `c7`) need those values found in the exe. See
  [Shaders](formats/shaders.md).

## AI navigation

`Development\<LEVEL>.AI1` starts with `IAVN` (NAVI) and holds float points; `.AI2` lists named entries, mostly
`none`. The exe has a nav mesh with cells and waypoints, and asserts when a character stands outside it. No archive
contains `IAVN`, so the game's copy is elsewhere or in another form. Finding it would let Levels show where
characters can walk, and let characters walk around added props.

`.AI3` holds the tactical waypoints (`CoCAITacticalData`): zones of up to 512 positions each, and which of them see each other.
A character that fights looks for them near itself (`GetWaypointsInRange`, `0x5C00A0`). Seven level files have none.

## Cameras

No script function places a free camera. Cutscenes are animations stored in the level's `.xbd` and played by name
(`D_PlayDobCutScene`, 324 calls over 84 names). Scripted moments in the player's own view use `D_SetInputMode`,
`D_PlayerLookAtPoint` and `D_SetFovOverride`, which **Edit > Insert Camera Shot** writes. Placing and animating
cameras needs the `.anm` and cutscene animations decoded. The plan: camera markers in Levels with a preview, a path
of keys with times, written as the calls a cutscene script uses.

## Bodies after death

Combat deaths use two independent engine paths:

- `CoCCharacterDeath` (`0x59B240`) records the death time and a removal deadline five seconds later. An
  animation note (`0x59BC05` to `0x59B1D0`) sends an alpha fade to the blend controller (`0x4CB480`).
- The character update (`0x596610`) compares the game tick to the same death state's removal deadline and sets
  the removal flag at actor offset `0x4C`. The registry checks the flag immediately after the update returns
  (`0x5CA12F` to `0x5CA15D`), removes the actor from the active list, and frees it for reuse. This happens even
  when the blend controller never receives a fade.

- `StartDeathFade(c)` starts the same fade from a script and returns 5. 9 scripts call it on story deaths, then
  `DeactivateCharacter` after `Wait`.
- `SetVisibility(c, on, seconds)` drives the same controller: `SetVisibility(c, 1, 0.1F)` on a dead character while
  its fade runs brings the body back. It does nothing on a character that is not active.
- The controller holds 16 fades at once; more are dropped.
- `BloodSettings` (`Fixed_Alive_For`, `Random_Alive_For`) time blood decals, not bodies.

Studio's former script watcher tried to reverse a fade after it started. A rebuilt House bundle contained that
watcher and its startup call, but testing still showed early fades for both combat and scripted deaths.
Missing watcher messages in the game log do not establish whether it ran. The same run also omitted messages
from the game's own script `Print` calls.

In the House scripts, Police1, Police6 and Cultist2 explicitly request `StartDeathFade` and later deactivate.
Police2's scripted shooting plays a death animation and sets `Police2_Dead`; it has no matching explicit
fade request in that sequence. The animation and VM fade paths therefore both matter, even within the same level.

In the 0.4.7 in-game test, Police1 and Police6 faded on schedule after one minute. The log showed
the hook queued the death-animation fades for Police2, Police3 and Police4 as well, but ordinary combat
bodies still disappeared early. Tracing the registry update identified the separate removal deadline above.

The 0.4.8 GOG hook defers automatic combat removal until the selected hold and the fade on the original
controller both finish. Combat holds start at the recorded death time. The removal path also queues a hold
when the animation produced no fade note. The VM still receives the original five-second return value from
`StartDeathFade` and defers paired scripted deactivation. The hook checks actor identity and clears pending
fades on level reset. Studio supplies the policy in `mods/Settings/DCoTEBodyFade.ini`.

To add this fix to your own mod, see the launcher's
[fix guide](https://github.com/coreydwillis/DCotE-Launcher/blob/main/docs/fixes/gameplay-and-stability.md#bodies-after-death).

## Character textures

A level's texture ids from 20000 up are handed out as the game loads, so `dcotemod` works out which texture in the
`.pc.xbd` each id means. Each character's own textures come in pairs: its colour texture, then its normal map.

Some characters name a colour id that a level object also uses:

- **Joe Sargent** names the bus's texture. His real colour is the texture just before his normal map.
- **The Deep Ones** (08 Boat, 10 Air Filled Tunnels), **the Tainted Man** and **Charles Gilman** name the colour that
  a body lying in the level shares. Their ids are right. The texture before their normal map is another character's
  normal map, or no character's at all.

`dcotemod` takes the texture before the normal map only when that texture is another character's colour. Before this
rule the Deep Ones in the Lore portraits wore a normal map: an olive picture of red and green bumps.

## Functions missing from the table

sucklead's `functiontable.csv` maps script function names to the ids the game's exe dispatches on. Some ids have no
name. The game's own `FunctionTable.bin`, next to its scripts, gives each script id the number of its handler in the
exe and how many arguments it takes. The exe keeps most handlers' names in their error messages
(`CoCGSVMFunctions::VM_FUNCTION_...`), so the handler for an id gives its name. Where sucklead's table has a name too, the two
agree, though often in other words (`D_SetGlobalFloat` is `SETFLOAT` in the exe, and `D_GetInventoryItem` is
`ISITEMININVENTORY`).

`dcotemod` adds these finds to the table from `data/functiontable-extra.csv`, so sucklead's copy stays unchanged. That
file lists 89 functions, each with its number of arguments. The types of the arguments are not known yet, so try a new
function in a test level first. Some to start with:

| Id | Name | What it does |
|---|---|---|
| 570 | `D_PlayerHealthSet(Float percent)` | Sets the player's health. It takes the scale `D_PlayerHealthGet` returns (0 to 100) and stores it with no limit, so keep it in that range. It sets the health value only: broken bones and bleeding stay |
| 563 | `D_SetSepiaToneLevel` | 3 arguments |
| 566, 567 | `D_AnimateParticleSystemPath`, `D_AnimateParticleSystemPathSpeed` | 4 arguments each |
| 572 | `D_DagonGetHealth()` | Named from what it does, as its handler has no error message. In 08 Boat it gives Dagon's health (100 at the start), and in any other level 0 |
| 453 | `D_RestrictViewAngleToCharacterDirection` | 2 arguments. sucklead's table puts it at 399, where the handler does nothing, so 399 goes unnamed |

A name in `functiontable-extra.csv` that sucklead's table also has moves to the new id. About 85 ids still have no name:
their handlers have no error message, or share one with another id. 565 runs the same handler as `D_TaggedGeomCull`
(564), and 635 the same as `D_AddInsanitySound` (634). A call to a function with no name decompiles as
`Function<id>`, as in `Function582()`, and compiles back to that id.

## The older function table

The 122 scripts in `06_refinery_explosion.bat` were compiled before functions were added to the game. That includes the
developer debug scripts (`RestoreHealth.hfs` and the others) and the level `06_REFINERY_EXPLOSION`. Today's refinery
has its own explosion scripts in `06_refinery.bat`. Their headers give base address 605, where today's scripts give 760.
Values come after the function numbers, so the base address grew as functions were added. Their function numbers are
the older ones, so where today's game runs one of them, its calls reach other functions.

`data/functiontable-605.csv` gives today's number for each older one. `dcotemod decompile` gives each call today's name,
and the script's first line says it came from the older table. Compiled again, it uses today's numbers and runs in
today's game. `dcotemod disasm` shows both numbers.

How the table was found:

- 25 scripts are in both `06_refinery_explosion.bat` and `06_refinery.bat`. Lined up, the same calls give pairs of
  older and today's numbers. The numbers only move up, so functions were only added. Where two pairs moved by the same
  amount, nothing was added between them.
- For the rest, only one function in the possible range takes the same values and gives the same result, or the values
  passed name it. `"Death"` sent to every character is `D_GenerateAiEvent`, and `"07_ESOTERIC_ORDER"` is `D_LoadLevel`.

Two older numbers have no match yet: 296 (takes nothing, called after a locked door's line in
`GenericActionLockedDoor.hfs` and two other door scripts) and 428 (takes an Int, 1 when Hoover's debrief starts and 0
after it fades out; today's 482 or 484). They decompile as `OldFunction296` and `OldFunction428`, which do not compile,
so those 4 scripts keep their compiled code. Old 399 (`"Hoover", 70F`) is today's 453,
`D_RestrictViewAngleToCharacterDirection` (see above).

Older extractions, made before this, have these scripts with the wrong names and no first-line note. They still
compile to the older form, as before.

## The developer debug menu

`settings.xml` has `Application/AllowDebugMenu` (0 in the shipped game), and the exe loads `DebugScripts.xml`: 85 debug
scripts in groups (general toggles such as the debugger, AI debug info and pause mode; player helpers such as
`GiveMedicalItems.hfs`; `KillAllCharacters.hfs`). With the flag on, the menu state handles two input events (551 and
552: a press and a release less than half a second apart). Which key sends them is not known yet. Set
**AllowDebugMenu** to 1 on **Logic > Settings**, **Run**, and try the keys to find it.

## Sound banks

A level plays only the sound effects in its own sound bank and the common one. The exe loads
`Pc Sound\XACT\<LEVEL>\<LEVEL>.xap` and `Pc Sound\XACT\COMMON\CommonSounds.xap` (its strings name both, and it
reports "Bank was not found" otherwise). In 01_HOUSE every `D_PlaySoundPositional` of the game plays a sound of the
01_HOUSE bank. A Studio-added sound from the 03_STREETS_TWO bank played there in silence.

The `.xap` files are XACT project text: a **Wave Bank** with one **Entry** per wave (name, file, format, length) and a
**Sound Bank** with a **Sound** and a **Cue** per wave. Playing any sound in any level would mean adding those three
blocks, copied from the bank that has the sound, to the level's `.xap` on install, with a backup, and a mod pack
carrying the edit as a list of sounds to add. Whether the PC engine reads the `.xap` text at run time or only its
name needs an in-game test: add one known sound to a copy of 01_HOUSE.xap and play it.

## Copying room parts

Props are copied by adding a `DYNL` record that draws the same shapes elsewhere. Room parts are shapes of a room in
`NifExport.naf`, with their own vertex banks and lightmaps. A copy means writing a new shape into the room it lands
in. Until then, copy a similar prop with **Add > Object from This Level Here**.

## Hit boxes

Level collision is `PHYS` (see [Collision](formats/levels-and-objects.md#collision-phys)). Characters have 24-byte
records per bone in `CHAR` (a node id and five floats) that look like hit capsules or ragdoll sizes. Enlarging one and
checking whether shots hit more easily would confirm it.

## Save files

A save is `Documents\Bethesda\Call of Cthulhu\<save name>\Progress.Data`, about 1.2 to 1.3 MB. It is one stream
of the game's own serialisation: values are written one after another, most items start with a `*` byte as a check
mark, and nothing says how long a part is. So a part can only be read once its layout is known. Saves hold script
paths, not script code. `dcotemod save info <file>` reads what is listed below as known; it never writes.

These notes come from 13 saves of three levels (Prologue, Attack of the Fishmen, The Air-Filled Tunnels), including
saves made seconds apart, read on copies.

### Layout

| Part | What it holds | Status |
|---|---|---|
| Header | u32 file size (must match the file), u32 `0x87654321`, u32 1, then a few u32: one changes between saves (0x10), one is a level number (0x18) | Read |
| Start (about 50 KB) | Many 4x4 matrices, then a list of 80-byte slots that name use scripts (mostly empty) | Not read |
| Level objects (about 1 MB) | One record per prop node: node id, mesh id, then its local and world position. Most positions that `model places` lists were found here | Found, not read |
| Game clock | Floats that grow with play time | Found |
| Running scripts | Each script that is running: a short name (such as `police6_die.hfs`) and its values, each a type byte (1 float, 2 int, 3 text) and the value | Found, not read |
| Model table | 50 slots of 40 bytes: a 32-byte name, the type and variant from `CreateModel` | Read |
| Characters | One record per character from `AddCharacter` (see below) | Read in part |
| Globals | Global floats, then ints, then points (`MakePoint`), each a length, name and value; then arrays and text | Floats, ints and points read |
| Script list | Script paths in lower case, some with the name they were launched under | Found |
| Sound | The sounds playing: sample rate, volume, position | Found |

Two saves made four seconds apart at one save point differ only in the game clock, one header value and the sound
part. Everything else is the same, so nothing in the stream is a time stamp or a checksum of the whole file.

### Characters

A character record starts with `**`, a byte 1, u32 64 and a 64-byte name. Then come:

1. **A fixed block** of about 130 bytes of floats and flags. Some fit known values (a vision range of 5000, health
   values such as 90 and 120 for hybrids), but which field is which is not checked yet.
2. **A text buffer** of 128 bytes with the path of the script the character is running, often empty.
3. **Three tables**, each `*`, u32 `0x37` and a count, then entries of `*`, a name (u32 length and text), a u32
   type, the value and 4 more bytes:
   - **Built-in statuses** (about 40: `Health`, `Friendly`, `TurnOnPlayer`, `Hittable`, `VisionRange` and the rest).
     Almost all are type 4, "not set": the live values are in the fixed block. `Name` and `ResourceID` have values.
   - **Event responses**: the event name, the script path (type 3) and a float priority in the last 4 bytes.
   - **Script statuses**: what the character's scripts made with `SetStatus`, such as `PreferredWeapon` (text),
     `fInitialHealth` (float) or `nVoiceVariation` (int).

Types are 1 float, 2 int, 3 text (u32 length and the bytes) and 4 not set (no value). Records are 3 to 7 KB. A
character that is gone (dead and cleared, or not added yet) has no record: a Tunnels save holds only the player.

### Verdict

- **Changing a saved character's statuses: likely, for script statuses and event responses.** They are named and
  typed, and a number can be changed in place without moving anything. A text value, such as `PreferredWeapon`, changes
  the file's length, so the header's size must change with it. Not yet checked in the game. Built-in statuses such as
  `Health` need the fixed block mapped first: change one value in the game, save, and compare.
- **Moving props in a save: likely.** Each prop node's record holds its position, the same size whatever the value.
  Writing the project's moves into those records would match a new game. Not built or checked.
- **Adding a character to a save: not realistic.** The record holds the game's live state for that character, and
  the engine keeps more of it elsewhere (its model slot, AI, physics and the scene). The stream has no table of
  contents, so inserting a record means knowing every part that refers to it. A wrong guess crashes the load.
- **Running scripts.** A save names the scripts that are running and keeps their values. When it loads, the game
  reads those scripts from the bundles again, so an edited script that was already running probably resumes at the
  wrong place. Scripts that had not started yet run the mod's version.

### What to build instead

To test a new character in a saved game, spawn it from a script that runs after the load: one called by a trigger,
use point or event the player has not reached yet, guarded by a global so it runs once. The level-start autosave is
another lead: one made as a level begins still has the level's setup scripts running and holds only the player, so
loading it may run the project's setup scripts. Check both in the game.

**Next:** in a copy of a save, change one script status (such as a character's `PreferredWeapon`) and one event
response's script path, fix the header size, and load it. Then map the fixed block with a saved `SetStatus` change.

## How the game loads modded files

The DCoTE Launcher redirects files the game opens as `..\X` to `<game>\mods\X` by hooking the exe's `CreateFileA` and
`GetFileAttributesA`. Pictures loaded through `D3DXCreateTextureFromFile(Ex)A` are opened by `d3dx9_28.dll` itself,
so the patch hooks those calls too. Any other file type that does not change in the game may be loaded by another DLL
the same way: check its imports first.

## Other projects

| Project | License | Use here |
|---|---|---|
| sucklead's DCoTETools | MIT | The script tool chain, used and credited |
| sucklead's xbdsplit, DCoTEPatch, DCoTETex, DCoTEIDE | None | Linked only; no code copied |
| Trololp's [COC_DCoTE_export](https://github.com/Trololp/COC_DCoTE_export) | None | Reference for the level and object formats |

## Related

- [Roadmap](roadmap.md)
- [Game files](game-files.md)
- [File formats](README.md#reference)
