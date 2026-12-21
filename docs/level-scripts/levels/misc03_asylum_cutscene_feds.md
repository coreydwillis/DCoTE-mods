# Asylum cutscene (feds) level scripts

Bundle `Scripts\misc03_asylum_cutscene_feds.bat`. Made by the level script survey on 2026-12-16 from the GOG game files. `dcotemod level logic` gives the same facts for tools.

Sub-levels named here: MISC03_ASYLUM_CUTSCENE_FEDS.

## Who runs what

13 scripts: 9 run in every game (level start and everything it starts), 4 run only in the game of the player who set them off (0 confirmed from the level file, 4 likely), 0 run in both ways, 0 nothing starts by name, 0 debug.

"1P" below marks a change made by a one-player script: in co-op it happens only in that player's game unless the multiplayer layer shares it. "all" means every game does it by itself.

## What co-op has to share in this level

20 changes are made by one-player scripts: 11 world state changes, 9 one-time world actions (cutscenes, animations, level changes), 0 character changes. Each is listed in the sections below with **1P**.

## Level changes

- LoadLevel `06_REFINERY_PT1` from g:skip.hfs (1P?)
- LoadLevel `06_REFINERY_PT1` from s:asylum4.hfs (all)

## Triggers

- **1P** `LOOK_AT_FBI` EnableVisibilityTrigger: 0 by g:people_fbi.hfs (1P?); 0 by s:asylum.hfs (all); 0 by s:asylum2.hfs (all); 1 by s:asylum3.hfs (all) (+3 more)
- **1P** `LOOK_AT_WAITE` EnableVisibilityTrigger: 1 by g:people_fbi.hfs (1P?); 0 by g:people_waite.hfs (all); 0 by s:asylum.hfs (all)

## Geometry shown or hidden

- `#LOD[0]{0}` CullGeometry: 0 by s:asylum2.hfs (all); 0 by s:asylum3.hfs (all); 0 by s:asylum4.hfs (all)
- `#LOD[0]{1}` CullGeometry: 0 by s:asylum2.hfs (all); 0 by s:asylum3.hfs (all); 0 by s:asylum4.hfs (all)
- `*DOB(CORONA){ANIM_LIGHT_FEDS}` CullGeometry: 1 by s:asylum1.hfs (all); 0 by s:asylum2.hfs (all)
- **1P** `*DOB(LIGHTCONE){ASYLUM_FBI_LAMP_BEAM}` CullGeometry: 1 by g:insanity_pit.hfs (1P?); 0 by g:insanity_pit.hfs (1P?); 1 by g:people_romonaex.hfs (all); 0 by g:people_romonaex.hfs (all) (+1 more)
- **1P** `2 FBI_#LOD[0]{0}` CullGeometry: 1 by g:people_fbi.hfs (1P?); 0 by g:people_waite.hfs (all); 1 by s:asylum1.hfs (all); 0 by s:asylum2.hfs (all)
- **1P** `2 FBI_#LOD[0]{1}` CullGeometry: 1 by g:people_fbi.hfs (1P?); 0 by g:people_waite.hfs (all); 1 by s:asylum1.hfs (all); 0 by s:asylum2.hfs (all)
- **1P** `2 FBI_Bip01` CullGeometry: 1 by g:people_fbi.hfs (1P?); 0 by g:people_waite.hfs (all); 1 by s:asylum1.hfs (all); 0 by s:asylum2.hfs (all)
- `CLIP_LEFT_A` CullGeometry: 1 by s:asylum1.hfs (all); 1 by s:asylum2.hfs (all); 0 by s:asylum2.hfs (all); 1 by s:asylum3.hfs (all) (+2 more)
- `CLIP_LEFT_B` CullGeometry: 1 by s:asylum1.hfs (all); 1 by s:asylum2.hfs (all); 0 by s:asylum2.hfs (all); 1 by s:asylum3.hfs (all) (+2 more)
- `CLIP_RIGHT_A` CullGeometry: 1 by s:asylum1.hfs (all); 1 by s:asylum2.hfs (all); 0 by s:asylum2.hfs (all); 1 by s:asylum3.hfs (all) (+2 more)
- `CLIP_RIGHT_B` CullGeometry: 1 by s:asylum1.hfs (all); 1 by s:asylum2.hfs (all); 0 by s:asylum2.hfs (all); 1 by s:asylum3.hfs (all) (+2 more)
- `SYRINGE_OUTER` CullGeometry: 1 by s:asylum1.hfs (all); 0 by s:asylum2.hfs (all); 1 by s:asylum2.hfs (all); 0 by s:asylum3.hfs (all) (+2 more)
- `WAITE#LOD[0]{0}` CullGeometry: 1 by s:asylum1.hfs (all)
- `WAITE#LOD[0]{1}` CullGeometry: 1 by s:asylum1.hfs (all)
- `WAITE_Bip01` CullGeometry: 1 by s:asylum1.hfs (all)

## Other world state (lights, particles, water, weather, insanity emitters)

- `*DOB(CORONA){ANIM_LIGHT_FEDS}` DOBCoronaEnable: 0 by s:asylum1.hfs (all); 1 by s:asylum2.hfs (all)
- `SPARKOLOGIST` PsSetActive: 3 by s:asylum2.hfs (all); 0 by s:asylum2.hfs (all); 1 by s:asylum2.hfs (all); 3 by s:asylum4.hfs (all) (+2 more)
- `SPARKOLOGIST_2` PsSetActive: 3 by s:asylum2.hfs (all); 0 by s:asylum2.hfs (all); 1 by s:asylum2.hfs (all); 3 by s:asylum4.hfs (all) (+2 more)
- `SQUIRT` PsSetActive: 1 by s:asylum2.hfs (all); 0 by s:asylum2.hfs (all); 1 by s:asylum4.hfs (all); 0 by s:asylum4.hfs (all)

## Cutscenes and one-time world actions

- CullCutScene: **1P** `WAITE1_PASSIVE` in g:people_fbi.hfs (1P?); `BUG` in g:people_romonaex.hfs (all); `PASSIVE_1` in g:people_romonaex.hfs (all); `ROMONA_PASSIVE` in g:people_romonaex.hfs (all); `WAITE1_PASSIVE` in g:people_waite.hfs (all); `WAITE1_PASSIVE` in s:asylum1.hfs (all); `ROMONA_PASSIVE` in s:asylum1.hfs (all); `BUG` in s:asylum1.hfs (all); `WAITE1_PASSIVE` in s:asylum2.hfs (all); `ROMONA_PASSIVE` in s:asylum2.hfs (all); `BUG` in s:asylum2.hfs (all)
- EnableAttractMode: `0` in s:asylum.hfs (all)
- LoadLevel: **1P** `06_REFINERY_PT1` in g:skip.hfs (1P?); `06_REFINERY_PT1` in s:asylum4.hfs (all)
- PlayDobCutScene: **1P** `BEDDY_TIMES` in g:insanity_pit.hfs (1P?); **1P** `WAITE1_PASSIVE` in g:people_fbi.hfs (1P?); `DOOR1_OPEN` in g:people_romonaex.hfs (all); `BUG` in g:people_romonaex.hfs (all); `PASSIVE_1` in g:people_romonaex.hfs (all); `ROMONA_PASSIVE` in g:people_romonaex.hfs (all); `DOOR2_CLOSED` in g:people_romonaex.hfs (all); `DOCTOR1_WALK_CORRIDOOR` in s:asylum.hfs (all); `SHOT_01` in s:asylum1.hfs (all); `SHOT_02` in s:asylum1.hfs (all); `DOOR1_OPEN` in s:asylum1.hfs (all); `DOCTOR1_WALK_CORRIDOOR` in s:asylum1.hfs (all); `SHOT_03` in s:asylum1.hfs (all); `DOCTOR2_WALK_INTO_ROOM` in s:asylum1.hfs (all); `FBI1_PASSIVE_EXIT_1` in s:asylum2.hfs (all); `DOOR2_CLOSED` in s:asylum2.hfs (all); `DOCTOR3_INJECTION` in s:asylum2.hfs (all); `LIGHT_PASSIVE` in s:asylum2.hfs (all); `LIGHT_MOVE` in s:asylum2.hfs (all); `HOOVERA_WALK_TO_LIGHT` in s:asylum2.hfs (all); `HOOVER1_WALK_IN` in s:asylum2.hfs (all); `HOOVER2_PASSIVE_EXIT_1` in s:asylum2.hfs (all); `HOOVER7_LEANS_CLOSE_TALK` in s:asylum2.hfs (all); `HOOVER8_LEANS_STAND_UP_LOOK_FBI` in s:asylum2.hfs (all); `HOOVER4_TALK_1LOOP` in s:asylum2.hfs (all); `FBI4_PASSIVE_AT_BED` in s:asylum2.hfs (all); `FBI5_WALK_BACK` in s:asylum2.hfs (all); `HOOVER4_TALK_2` in s:asylum2.hfs (all); `HOOVER9_WALK_OUT` in s:asylum2.hfs (all); `DOCTOR4_SHOCK_IN` in s:asylum2.hfs (all); `DOCTOR5_SHOCK_LOOP` in s:asylum2.hfs (all); `DOCTOR6_SHOCK_OUT` in s:asylum2.hfs (all); `HOOVER1_WALK_IN` in s:asylum3.hfs (all); `HOOVER2_PASSIVE` in s:asylum3.hfs (all); `HOOVER6_LEANS_CLOSE` in s:asylum3.hfs (all); `HOOVER6_LEANS_CLOSE_LOOK_DOC` in s:asylum3.hfs (all); `HOOVER8_LEANS_STAND_UP` in s:asylum3.hfs (all); `DOCTOR3_INJECTION_2` in s:asylum3.hfs (all); `FBI2_WALK_TO_BED` in s:asylum3.hfs (all); `FBI4_PASSIVE_AT_BED` in s:asylum3.hfs (all) (+18 more)
- SetNextCutScene: `FBI1_PASSIVE_EXIT_1` in s:asylum2.hfs (all); `FBI1_PASSIVE_EXIT_2` in s:asylum2.hfs (all); `FBI1_PASSIVE_EXIT_3` in s:asylum2.hfs (all); `HOOVER2_PASSIVE_EXIT_1` in s:asylum2.hfs (all); `HOOVER2_PASSIVE_EXIT_2` in s:asylum2.hfs (all); `HOOVER2_PASSIVE_EXIT_3` in s:asylum2.hfs (all); `FBI1_PASSIVE` in s:asylum2.hfs (all); `FBI1_PASSIVE` in s:asylum3.hfs (all); `HOOVER2_PASSIVE_EXIT_1` in s:asylum4.hfs (all); `HOOVER2_PASSIVE_EXIT_2` in s:asylum4.hfs (all); `HOOVER2_PASSIVE_EXIT_3` in s:asylum4.hfs (all); `FBI1_PASSIVE` in s:asylum4.hfs (all)
- SetSkipCutScene: **1P** `1` in g:skip.hfs (1P?); `1` in s:asylum1.hfs (all)
- StopDobCutScene: `DOOR2_CLOSED` in g:people_romonaex.hfs (all); `DOOR1_OPEN` in g:people_romonaex.hfs (all); `WAITE1_PASSIVE` in g:people_waite.hfs (all); **1P** `SHOT_01` in g:skip.hfs (1P?); **1P** `SHOT_02` in g:skip.hfs (1P?); **1P** `DOCTOR1_WALK_CORRIDOOR` in g:skip.hfs (1P?); **1P** `SHOT_03` in g:skip.hfs (1P?); **1P** `DOCTOR2_WALK_INTO_ROOM` in g:skip.hfs (1P?); `DOCTOR3_INJECTION` in s:asylum2.hfs (all); `LIGHT_PASSIVE` in s:asylum2.hfs (all); `HOOVER7_LEANS_CLOSE_TALK` in s:asylum2.hfs (all); `FBI4_PASSIVE_AT_BED` in s:asylum2.hfs (all); `HOOVER4_TALK_1LOOP` in s:asylum2.hfs (all); `HOOVER4_TALK_2` in s:asylum2.hfs (all); `DOCTOR5_SHOCK_LOOP` in s:asylum2.hfs (all); `HOOVER2_PASSIVE` in s:asylum3.hfs (all); `HOOVER6_LEANS_CLOSE` in s:asylum3.hfs (all); `HOOVER6_LEANS_CLOSE_LOOK_DOC` in s:asylum3.hfs (all); `FBI1_PASSIVE` in s:asylum3.hfs (all); `FBI4_PASSIVE_AT_BED` in s:asylum3.hfs (all); `HOOVER4_GESTURE` in s:asylum4.hfs (all); `HOOVER4_TALK_3` in s:asylum4.hfs (all); `HOOVER1_WALK_IN` in s:asylum4.hfs (all); `HOOVER6_LEANS_CLOSE` in s:asylum4.hfs (all); `HOOVER7_LEANS_CLOSE_PASSIVE` in s:asylum4.hfs (all); `HOOVER2_PASSIVE` in s:asylum4.hfs (all); `FBI1_PASSIVE` in s:asylum4.hfs (all); `FBI4_PASSIVE_AT_BED` in s:asylum4.hfs (all)

## Inventory, weapons and journal

- AddToInventory: `BROOCH` (all)
- IncrementMythosScore: `1F` (all), `1F` (1P?)
- JournalAddEntry: `0` (all), `0` (1P?)
- JournalEntryDisplaySuspend: `0` (all), `0` (1P?)

## Globals that one player's scripts change and other scripts read

These are the candidates for sharing. Names that look per-player (speech, sound, camera, skip, sanity) probably stay local.

- `AreWeWatchingScaryWaites`: set by one-player scripts 2 times, every-game scripts 0 times, read 1 times
- `nNumberPlaying`: set by one-player scripts 1 times, every-game scripts 9 times, read 5 times; looks per-player
