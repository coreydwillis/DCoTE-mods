# City of Dreams 3 level scripts

Bundle `Scripts\misc01_city_of_dreams_03.bat`. Made by the level script survey on 2026-12-16 from the GOG game files. `dcotemod level logic` gives the same facts for tools.

Sub-levels named here: MISC01_CITY_OF_DREAMS_03.

## Who runs what

10 scripts: 8 run in every game (level start and everything it starts), 2 run only in the game of the player who set them off (0 confirmed from the level file, 2 likely), 0 run in both ways, 0 nothing starts by name, 0 debug.

"1P" below marks a change made by a one-player script: in co-op it happens only in that player's game unless the multiplayer layer shares it. "all" means every game does it by itself.

## What co-op has to share in this level

2 changes are made by one-player scripts: 0 world state changes, 2 one-time world actions (cutscenes, animations, level changes), 0 character changes. Each is listed in the sections below with **1P**.

## Geometry shown or hidden

- `ROMANA1` CullGeometry: 1 by s:shadow3_5.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ROMANA2` CullGeometry: 1 by s:shadow3_5.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ROMANABip01` CullGeometry: 1 by s:shadow3_5.hfs (all); 0 by s:shadow3_5.hfs (all)

## Other world state (lights, particles, water, weather, insanity emitters)

- `BREAK_BALL` PsSetActive: 1 by s:shadow3_3.hfs (all); 0 by s:shadow3_3.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `DL_BREAKABLE_10` PsSetActive: 1 by s:shadow3_3.hfs (all); 0 by s:shadow3_3.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `DL_BREAKABLE_11` PsSetActive: 1 by s:shadow3_3.hfs (all); 0 by s:shadow3_3.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ERASERHEAD` PsSetActive: 3 by s:shadow3_4.hfs (all); 0 by s:shadow3_4.hfs (all)
- `ERASERHEAD2` PsSetActive: 3 by s:shadow3_4.hfs (all); 0 by s:shadow3_4.hfs (all); 1 by s:shadow3_4.hfs (all)
- `FLYING_PLATFORM` PsSetActive: 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `FLYING_PLATFORM_2` PsSetActive: 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `NEEDLE_NODE` PsSetActive: 3 by s:shadow3_4.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `NEEDLE_NODE_2` PsSetActive: 3 by s:shadow3_4.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `NEEDLE_NODE_3` PsSetActive: 3 by s:shadow3_4.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ROCK_1` PsSetActive: 1 by s:shadow3_3.hfs (all); 0 by s:shadow3_3.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ROCK_2` PsSetActive: 1 by s:shadow3_2.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ROCK_3` PsSetActive: 1 by s:shadow3_2.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ROCK_4` PsSetActive: 1 by s:shadow3_2.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ROCK_5` PsSetActive: 1 by s:shadow3_3.hfs (all); 0 by s:shadow3_3.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ROCK_7` PsSetActive: 1 by s:shadow3_2.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ROCK_8` PsSetActive: 1 by s:shadow3_2.hfs (all); 0 by s:shadow3_2.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ROCK_9` PsSetActive: 1 by s:shadow3_3.hfs (all); 0 by s:shadow3_3.hfs (all); 0 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `ROUND_ROOM_PART_1` PsSetActive: 1 by s:shadow3_3.hfs (all); 0 by s:shadow3_3.hfs (all)
- `SPARKOLOGIST` PsSetActive: 1 by s:shadow3_4.hfs (all); 0 by s:shadow3_4.hfs (all); 3 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `SPARKOLOGIST_2` PsSetActive: 1 by s:shadow3_4.hfs (all); 0 by s:shadow3_4.hfs (all); 3 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `SPARKOLOGIST_3` PsSetActive: 1 by s:shadow3_4.hfs (all); 0 by s:shadow3_4.hfs (all); 3 by s:shadow3_4.hfs (all); 0 by s:shadow3_5.hfs (all)
- `*NDLRM_YITH_CITY_INTERIOR_PT` SetRoomFogData: -15000F/17000F/5F/0.15F/0.15F/0.05F/1 by s:shadow3_3.hfs (all)

## Cutscenes and one-time world actions

- CompleteGame: `None` in s:shadow3.hfs (all)
- EnableAttractMode: `0` in s:shadow3.hfs (all)
- PlayDobCutScene: `SHADOW_OUT_OF_TIME3_01` in s:shadow3_1.hfs (all); `SHADOW_OUT_OF_TIME3_03` in s:shadow3_1.hfs (all); `SHADOW_OUT_OF_TIME3_04` in s:shadow3_1.hfs (all); `SHADOW_OUT_OF_TIME3_07` in s:shadow3_2.hfs (all); `SHADOW_OUT_OF_TIME3_07_2` in s:shadow3_2.hfs (all); `SHADOW_OUT_OF_TIME3_11_EXTRA_1` in s:shadow3_3.hfs (all); `SHADOW_OUT_OF_TIME3_11_EXTRA_2` in s:shadow3_4.hfs (all); `SHADOW_OUT_OF_TIME3_INTRO_05` in s:shadow3_5.hfs (all)
- QuitToGameCompleteDisplay: **1P** `None` in g:skip.hfs (1P?); `None` in s:shadow3_5.hfs (all)
- SetSkipCutScene: **1P** `1` in g:skip.hfs (1P?)
- StopDobCutScene: `SHADOW_OUT_OF_TIME3_02` in s:shadow3_1.hfs (all); `SHADOW_OUT_OF_TIME3_07` in s:shadow3_1.hfs (all); `SHADOW_OUT_OF_TIME3_07` in s:shadow3_2.hfs (all); `SHADOW_OUT_OF_TIME3_11_EXTRA_2` in s:shadow3_4.hfs (all)
- UnlockContent: `2` in s:shadow3.hfs (all)

## Inventory, weapons and journal

- IncrementMythosScore: `1F` (all)
- JournalAddEntry: `0` (all), `0` (1P?)
- JournalEntryDisplaySuspend: `0` (all)
- JournalEntryRead: `0` (1P?)
