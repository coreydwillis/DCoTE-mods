# City of Dreams 1 level scripts

Bundle `Scripts\misc01_city_of_dreams_01.bat`. Made by the level script survey on 2026-12-16 from the GOG game files. `dcotemod level logic` gives the same facts for tools.

Sub-levels named here: MISC01_CITY_OF_DREAMS_01.

## Who runs what

5 scripts: 4 run in every game (level start and everything it starts), 1 run only in the game of the player who set them off (0 confirmed from the level file, 1 likely), 0 run in both ways, 0 nothing starts by name, 0 debug.

"1P" below marks a change made by a one-player script: in co-op it happens only in that player's game unless the multiplayer layer shares it. "all" means every game does it by itself.

## What co-op has to share in this level

9 changes are made by one-player scripts: 0 world state changes, 9 one-time world actions (cutscenes, animations, level changes), 0 character changes. Each is listed in the sections below with **1P**.

## Level changes

- LoadLevel `03_STREETS_TWO_PT1` from g:skip.hfs (1P?)
- LoadLevel `03_STREETS_TWO_PT1` from s:shadow1_2.hfs (all)

## Geometry shown or hidden

- `$RS_PORTAL_BLAST` CullGeometry: 0 by s:shadow1_1.hfs (all)
- `$Ythian07b` CullGeometry: 0 by s:shadow1_1.hfs (all)
- `$Ythianb` CullGeometry: 0 by s:shadow1_1.hfs (all)
- `*DOB(MAXPICKUP){GILMAN_HOTEL_KEY}` CullGeometry: 1 by s:shadow1_2.hfs (all)
- `*DOB(TAGGEDGEOMETRY){GILMAN_HOTEL_KEY_CUT_01}` CullGeometry: 1 by s:shadow1_2.hfs (all); 0 by s:shadow1_2.hfs (all)
- `*DOB(TAGGEDGEOMETRY){GILMAN_HOTEL_KEY_CUT_02}` CullGeometry: 1 by s:shadow1_2.hfs (all); 0 by s:shadow1_2.hfs (all)
- `*NOFOG_$AB_CRYS_GLOW` CullGeometry: 0 by s:shadow1_1.hfs (all)
- `*DOB(TAGGEDGEOMETRY){GILMAN_HOTEL_KEY_CUT_01}` TaggedGeomCull: 1 by s:shadow1_2.hfs (all)
- `*DOB(TAGGEDGEOMETRY){GILMAN_HOTEL_KEY_CUT_02}` TaggedGeomCull: 0 by s:shadow1_2.hfs (all)

## Other world state (lights, particles, water, weather, insanity emitters)

- `BLUE_LIGHT_03` DOBCoronaEnable: 1 by s:shadow1_1.hfs (all)
- `BLUE_LIGHT_04` DOBCoronaEnable: 1 by s:shadow1_1.hfs (all)
- `ON_OFF_01` DOBCoronaEnable: 1 by s:shadow1_1.hfs (all)
- `PORTAL_ON_01` DOBCoronaEnable: 1 by s:shadow1_1.hfs (all)
- `PORTAL_ON_02` DOBCoronaEnable: 1 by s:shadow1_1.hfs (all)
- `*NDLRM_HOUSE_YITH_DIMENSIONAL_GATE_ROOM` SetRoomFogData: 10F/4000F/0.5F/1F/1F/1F/1 by s:shadow1_1.hfs (all)

## Cutscenes and one-time world actions

- EnableAttractMode: `0` in s:shadow.hfs (all)
- LoadLevel: **1P** `03_STREETS_TWO_PT1` in g:skip.hfs (1P?); `03_STREETS_TWO_PT1` in s:shadow1_2.hfs (all)
- PlayDobCutScene: `PRE_SHADOW_01` in s:shadow1_1.hfs (all); `PRE_SHADOW_02` in s:shadow1_1.hfs (all); `SHADOW_OUT_OF_TIME_01` in s:shadow1_1.hfs (all); `SHADOW_OUT_OF_TIME_02` in s:shadow1_1.hfs (all); `SHADOW_OUT_OF_TIME_02_LOOKUP` in s:shadow1_1.hfs (all); `SHADOW_OUT_OF_TIME_03` in s:shadow1_2.hfs (all); `SHADOW_OUT_OF_TIME_04` in s:shadow1_2.hfs (all); `SHADOW_OUT_OF_TIME_05` in s:shadow1_2.hfs (all)
- SetSkipCutScene: **1P** `1` in g:skip.hfs (1P?); `1` in s:shadow1_1.hfs (all)
- StopDobCutScene: **1P** `PRE_SHADOW_01` in g:skip.hfs (1P?); **1P** `PRE_SHADOW_02` in g:skip.hfs (1P?); **1P** `SHADOW_OUT_OF_TIME_01` in g:skip.hfs (1P?); **1P** `SHADOW_OUT_OF_TIME_02` in g:skip.hfs (1P?); **1P** `SHADOW_OUT_OF_TIME_02_LOOKUP` in g:skip.hfs (1P?); **1P** `SHADOW_OUT_OF_TIME_03` in g:skip.hfs (1P?); **1P** `SHADOW_OUT_OF_TIME_04` in g:skip.hfs (1P?); **1P** `SHADOW_OUT_OF_TIME_05` in g:skip.hfs (1P?); `PRE_SHADOW_01` in s:shadow1_1.hfs (all); `SHADOW_OUT_OF_TIME_02` in s:shadow1_1.hfs (all); `SHADOW_OUT_OF_TIME_02_LOOKUP` in s:shadow1_1.hfs (all); `SHADOW_OUT_OF_TIME_03` in s:shadow1_2.hfs (all)

## Inventory, weapons and journal

- IncrementMythosScore: `1F` (all), `1F` (1P?)
