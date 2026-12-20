# Level scripts: what every level does

> A reference for every level script in the game: who runs each script, what it changes in the world, and what a
> DCoTE Launcher multiplayer session has to share so every player sees it. For modders who change a level's logic,
> and for the launcher's multiplayer work.

How a level's scripts start and how that decides which players' games run them is explained in
[Script logic and multiplayer](../multiplayer-script-logic.md). This folder is the per-level detail: a survey of all
5,318 decompiled scripts in the GOG game's `Scripts\*.bat` (17 bundles plus `general` and `debug`), made on
2026-12-16.

- [commands.md](commands.md): all 588 script commands, grouped by what multiplayer must do with them (share, share
  once, keep to the player, follows the character), with how often each is called and an example.
- `levels/<bundle>.md`: one page per bundle, listed below.

For the same facts in a form tools can read, or for a level of your own, run `dcotemod level logic <LEVEL>` (add
`--json` for tools). It reads one level file a run, so for a bundle with sub-levels, run it for each of them
(`02_STREETS_ONE_PT1`, `02_STREETS_ONE_PT2` and so on) to see every object hook. It reads the scripts from your
project and the object hooks from the installed game's level file. For scripts elsewhere, pass `--scripts DIR`; for
a level whose objects you changed, pass that level file's raw `DOBS` chunk with `--dobs FILE`. With `--scripts`, the
hooks come only from `--dobs`. Mod Studio shows it under **View > Level Logic** ([Levels](../studio/levels.md#level-logic)). See [Use the report](../multiplayer-script-logic.md#use-the-report).

## What a level page holds

Each page has these sections, as far as the level has them:

- **Who runs what**: how many scripts run in every game, how many only in the game of the player who set them off,
  and how many nothing starts by name.
- **What co-op has to share**: the count of changes made by one-player scripts, by kind.
- **Level changes**, **Object hooks** (from the level file), **barriers**, **triggers**, **action nodes**, **doors**,
  **ladders**, **geometry**, **cutscenes**, **characters**, **items**, **events** and the **globals** that one player's
  scripts set and other scripts read.

A bold **1P** at the start of a line means the change is made by at least one script that runs in only one game. The
mark in brackets after a script says who runs that script:

- **(all)**: every game, because the level's start runs it or something every game runs starts it. Nothing needs
  sharing.
- **(1P)**: only the game of the player who set it off: an object hook read from the level file, or a script such a
  hook starts.
- **(1P?)**: most likely only one player's game. Nothing names the script, which is what an object hook looks like,
  but no level file read for this survey has a hook that starts it (see
  [What's not covered yet](#whats-not-covered-yet)). Reading a level file confirms only the scripts its hooks name;
  others can stay **(1P?)**.
- **(all+1P)**: both. Something every game runs starts it, and so does something only one game runs.
- **(?)**: not known: a character script that nothing names, or a script started only by scripts whose runner isn't
  known.
- **(dbg)**: a debug script, left out of the counts.

`s:` and `g:` before a path mean a script under `scripts/<bundle>/` or `gamescripts/<bundle>/`.

"1P" describes the game's own behaviour. The DCoTE Launcher now shares part of it: since 0.6.12, 43 of the 74
world-state commands (barriers, triggers, use points, ladders, door bolts, lights and more) and whole-number globals
other than the ones that are a player's own (speech, sound, camera and the like); since 0.7.1, a first set of one
player's triggered scripts played in every game. Its
[co-op level scripts page](https://github.com/coreydwillis/DCotE-Launcher/blob/main/docs/co-op-level-scripts.md)
says what is shared and what is left.

## Levels

"Level files read" says whether the object hooks in the level's `.xbd` files were read, which turns **(1P?)** marks into
**(1P)** and adds the Object hooks section.

| Level | Scripts | 1P changes | Events | Characters added | Barrier calls | Level files read |
|---|---|---|---|---|---|---|
| [01 House](levels/01_house.md) | 341 | 723 | 24 | 9 | 15 | All (01_HOUSE) |
| [02 Streets One](levels/02_streets_one.md) | 465 | 796 | 31 | 46 | 10 | PT1 only |
| [03 Streets Two](levels/03_streets_two.md) | 890 | 904 | 123 | 10 | 13 | None |
| [04 Jail Break](levels/04_jail_break.md) | 425 | 280 | 83 | 8 | 2 | All (04_JAIL_BREAK) |
| [05 Streets Three](levels/05_streets_three.md) | 380 | 214 | 83 | 101 | 3 | 05_STREETS_THREE and PT1; not PT2 |
| [06 Refinery](levels/06_refinery.md) | 942 | 1,471 | 68 | 108 | 48 | None |
| [06 Refinery Explosion](levels/06_refinery_explosion.md) | 33 | 0 | 0 | 1 | 0 | All |
| [07 Esoteric Order](levels/07_esoteric_order.md) | 596 | 947 | 60 | 56 | 18 | None |
| [08 Boat](levels/08_boat.md) | 346 | 561 | 71 | 28 | 7 | All (08_BOAT) |
| [09 Reef](levels/09_reef.md) | 200 | 480 | 1 | 0 | 5 | None |
| [10 Air Filled Tunnels](levels/10_air_filled_tunnels.md) | 535 | 710 | 77 | 42 | 33 | None |
| [General (every level uses it)](levels/general.md) | 121 | 130 | 12 | 0 | 2 | Not a level |
| [City of Dreams 1](levels/misc01_city_of_dreams_01.md) | 5 | 9 | 0 | 0 | 0 | All (no hooks) |
| [City of Dreams 2](levels/misc01_city_of_dreams_02.md) | 4 | 1 | 0 | 0 | 0 | All (no hooks) |
| [City of Dreams 3](levels/misc01_city_of_dreams_03.md) | 10 | 2 | 0 | 0 | 0 | All (no hooks) |
| [Jack's Office cutscene](levels/misc02_jacks_office_cutscene.md) | 6 | 41 | 0 | 0 | 0 | All (no hooks) |
| [Asylum cutscene](levels/misc03_asylum_cutscene.md) | 6 | 1 | 0 | 0 | 0 | All (no hooks) |
| [Asylum cutscene (feds)](levels/misc03_asylum_cutscene_feds.md) | 13 | 20 | 0 | 0 | 0 | None |

Across all levels: 7,290 world changes come from scripts that run in only one player's game. 302 events are raised
only by such scripts, and 143 have no script that raises them (the game raises them, such as `Action<Name>` when a
player uses a character).

Story order, from the level loads in the scripts: Asylum cutscene, 01 House, Jack's Office, 02 Streets One (PT1 to
PT3), City of Dreams 1, 03 Streets Two (PT1 to PT3), 04 Jail Break, 05 Streets Three (PT1, PT2), Asylum (feds),
06 Refinery (PT1 to PT5), 07 Esoteric Order PT1, 08 Boat, City of Dreams 2 or 07 Esoteric Order PT2, 09 Reef,
10 Air Filled Tunnels (PT1, PT2), City of Dreams 3. 06 Refinery Explosion is a bundle of its own.

## Examples worth knowing

- **The policeman on 01 House's top steps.** The trigger `PLANAR_TRIG_EXTERNAL_02` (walked into) runs
  `gamescripts/01_house/instruct_player.hfs` in the walker's game. It raises `Instruct_Player`, and Police1's answer
  `scripts/01_house/police/police1/police1instructplayer.hfs` turns off the barrier
  (`D_SetStaticPhysicsCollidable("SP_TOP_STEPS_01", 0, 0)`). All of it runs in one game only.
  `gamescripts/01_house/corner_cultist_run.hfs` turns the same barrier on again, also in one game.
- **08 Boat's cannon.** The ship's cannon (`BIGGUN`, kind `SHIPCANNON`) runs five scripts from object events 14 to 18:
  `scene6/dagonhit.hfs`, `cannonend.hfs`, `cannonfired.hfs`, `scene3/sorcererhit.hfs` and `cannonchangeview.hfs`, all
  in the gunner's game only. `scene6/dagondeath.hfs` loads the next level from that game.
- **Progress globals.** `nGamePart` in 05 Streets Three and 06 Refinery records how far the player got; triggers set
  it and the level start reads it back after a load. 42 globals named `P02_` to `P10_` and `PERSIS_` use the
  persistent forms and carry to later levels, such as `P04_OathsOfDagonTaken` and `P10_bRobertMarshDead`.

## What's not covered yet

- **Object hooks for 19 level files.** The survey read 12 of the 31 level `.xbd` files. The others (02 Streets One
  PT2, PT3 and the combined file; 03 Streets Two PT1 to PT3; 05 Streets Three PT2; 06 Refinery PT1 to PT5; 07 Esoteric
  Order, PT1 and PT2; 09 Reef; 10 Air Filled Tunnels PT1 and PT2; the Asylum cutscene with the feds) weren't
  available to it. In those levels a script that nothing names is marked **(1P?)**. `dcotemod level logic` reads the
  level files from an installed game, one a run, so running it for each level and sub-level fills the gap.
- **Locked doors' "it's locked" script.** Level Logic reads hooks numbered 1 to 99. Locked doors also carry a script
  under 397 (usually `GENERAL/GenericActionLockedDoor.hfs`), which isn't listed. It runs only in the game of the player
  who tried the door.
- **06 Refinery Explosion.** Its own copies of scripts were built with an older function table. Decompiling them was
  fixed later (#65), but the page was made before that, so treat its command names as rough.
- **25 missing scripts.** Some scripts name scripts that the game doesn't ship (old `_old` scripts, debug scripts,
  `none`).
- **Events** are matched to their answers by name within a bundle, whatever the case.
- **Branches aren't followed.** Who runs a script is worked out from what starts it, not by running it, so a **1P**
  line inside an `if` may happen only some of the time.
