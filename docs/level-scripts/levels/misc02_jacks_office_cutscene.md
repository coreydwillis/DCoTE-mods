# Jack's Office cutscene level scripts

Bundle `Scripts\misc02_jacks_office_cutscene.bat`. Made by the level script survey on 2026-12-16 from the GOG game files. `dcotemod level logic` gives the same facts for tools.

Sub-levels named here: MISC02_JACKS_OFFICE.

## Who runs what

6 scripts: 5 run in every game (level start and everything it starts), 1 run only in the game of the player who set them off (0 confirmed from the level file, 1 likely), 0 run in both ways, 0 nothing starts by name, 0 debug.

"1P" below marks a change made by a one-player script: in co-op it happens only in that player's game unless the multiplayer layer shares it. "all" means every game does it by itself.

## What co-op has to share in this level

41 changes are made by one-player scripts: 0 world state changes, 41 one-time world actions (cutscenes, animations, level changes), 0 character changes. Each is listed in the sections below with **1P**.

## Level changes

- LoadLevel `02_STREETS_ONE_PT1` from g:skip.hfs (1P?)
- LoadLevel `02_STREETS_ONE_PT1` from s:phonecall2.hfs (all)

## Geometry shown or hidden

- `$RS_PORTAL_BLAST` CullGeometry: 0 by s:phonecall2.hfs (all)
- `*NOFOG_$AB_CRYS_GLOW` CullGeometry: 0 by s:phonecall2.hfs (all)

## Other world state (lights, particles, water, weather, insanity emitters)

- `#LOD[0]{0}` SetShadowCastingNode: 1 by s:phonecall1.hfs (all); 0 by s:phonecall2.hfs (all)
- `#LOD[0]{1}` SetShadowCastingNode: 1 by s:phonecall1.hfs (all); 0 by s:phonecall2.hfs (all)
- `BLUE_LIGHT_03` DOBCoronaEnable: 1 by s:phonecall2.hfs (all)
- `BLUE_LIGHT_04` DOBCoronaEnable: 1 by s:phonecall2.hfs (all)
- `ON_OFF_01` DOBCoronaEnable: 1 by s:phonecall2.hfs (all)
- `PORTAL_ON_01` DOBCoronaEnable: 1 by s:phonecall2.hfs (all)
- `PORTAL_ON_02` DOBCoronaEnable: 1 by s:phonecall2.hfs (all)
- `CIGERETTE` PsSetActive: 0 by s:phonecall2.hfs (all); 1 by s:phonecall2.hfs (all)
- `EXHALE` PsSetActive: 1 by s:phonecall2.hfs (all); 0 by s:phonecall2.hfs (all)

## Cutscenes and one-time world actions

- EnableAttractMode: `0` in s:phonecall.hfs (all)
- LoadLevel: **1P** `02_STREETS_ONE_PT1` in g:skip.hfs (1P?); `02_STREETS_ONE_PT1` in s:phonecall2.hfs (all)
- PlayDobCutScene: `MYST_PHONE_CALL_00` in s:phonecall.hfs (all); `MYST_PHONE_CALL_09` in s:phonecall.hfs (all); `MYST_PHONE_CALL_04_CONTINUED_2` in s:phonecall.hfs (all); `MYST_PHONE_CALL_15` in s:phonecall.hfs (all); `MYST_PHONE_CALL_13` in s:phonecall2.hfs (all); `MYST_PHONE_CALL_18` in s:phonecall2.hfs (all)
- SetNextCutScene: `MYST_PHONE_CALL_15` in s:phonecall.hfs (all)
- SetSkipCutScene: **1P** `1` in g:skip.hfs (1P?); `1` in s:phonecall1.hfs (all)
- StopDobCutScene: **1P** `MYST_PHONE_CALL_00` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_01` in g:skip.hfs (1P?); **1P** `FLASH_CAMERA_01` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_02` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_04` in g:skip.hfs (1P?); **1P** `FLASH_CAMERA_02` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_04_CONTINUED` in g:skip.hfs (1P?); **1P** `FLASH_CAMERA_03` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_06` in g:skip.hfs (1P?); **1P** `FLASH_CAMERA_04` in g:skip.hfs (1P?); **1P** `FLASH_CAMERA_05` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_07` in g:skip.hfs (1P?); **1P** `FLASH_ASSYLUM_01` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_07A` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_08` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_08B` in g:skip.hfs (1P?); **1P** `FLASH_ASSYLUM_02` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_08B_CONTINUED` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_08C` in g:skip.hfs (1P?); **1P** `FLASH_ASSYLUM_03` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_09` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_10` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_11` in g:skip.hfs (1P?); **1P** `FLASH_CAMERA_YITH` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_11_CONTINUED` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_12` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_12_WITH_CAMERA20` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_12_WITH_CAMERA21` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_12_WITH_CAMERA22` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_13` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_14` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_15` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_16` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_17` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_17_WITH_CAMERA20` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_17_WITH_CAMERA21` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_17_WITH_CAMERA22` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_18` in g:skip.hfs (1P?); **1P** `MYST_PHONE_CALL_19` in g:skip.hfs (1P?); `MYST_PHONE_CALL_12_WITH_CAMERA20` in s:phonecall2.hfs (all) (+6 more)

## Inventory, weapons and journal

- IncrementMythosScore: `1F` (all), `1F` (1P?)
- JournalAddEntry: `0` (all), `0` (1P?), `1` (all)
- JournalEntryDisplaySuspend: `0` (all), `0` (1P?)
- JournalEntryRead: `0` (all)

## Globals that one player's scripts change and other scripts read

These are the candidates for sharing. Names that look per-player (speech, sound, camera, skip, sanity) probably stay local.

- `nNumberPlaying`: set by one-player scripts 1 times, every-game scripts 37 times, read 4 times; looks per-player
