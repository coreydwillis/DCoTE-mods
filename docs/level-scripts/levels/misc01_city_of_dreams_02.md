# City of Dreams 2 level scripts

Bundle `Scripts\misc01_city_of_dreams_02.bat`. Made by the level script survey on 2026-12-16 from the GOG game files. `dcotemod level logic` gives the same facts for tools.

Sub-levels named here: MISC01_CITY_OF_DREAMS_02.

## Who runs what

4 scripts: 2 run in every game (level start and everything it starts), 2 run only in the game of the player who set them off (0 confirmed from the level file, 2 likely), 0 run in both ways, 0 nothing starts by name, 0 debug.

"1P" below marks a change made by a one-player script: in co-op it happens only in that player's game unless the multiplayer layer shares it. "all" means every game does it by itself.

## What co-op has to share in this level

1 changes are made by one-player scripts: 0 world state changes, 1 one-time world actions (cutscenes, animations, level changes), 0 character changes. Each is listed in the sections below with **1P**.

## Level changes

- LoadLevel `09_REEF` from g:skip.hfs (1P?)
- LoadLevel `09_REEF` from s:shadow2.hfs (all)

## Geometry shown or hidden

- `POLYP_MAIN_BODY` CullGeometry: 0 by s:shadow2.hfs (all); 1 by s:shadow2.hfs (all)

## Other world state (lights, particles, water, weather, insanity emitters)

- `RAINY_RAIN_RAIN` RainEnable: 0 by s:shadow2.hfs (all); 1 by s:shadow2.hfs (all)
- `BUBBLES_SEA_4` PsSetParticleSystemTrackNode: shdw2drown_Cam by s:shadow2.hfs (all)
- `BLOOD_DRIP` PsSetActive: 2 by s:shadow2.hfs (all); 0 by s:shadow2.hfs (all)
- `BLOOD_DRIP_2` PsSetActive: 2 by s:shadow2.hfs (all); 0 by s:shadow2.hfs (all)
- `BUBBLES` PsSetActive: 0 by s:shadow2.hfs (all)
- `BUBBLES_SEA` PsSetActive: 0 by s:shadow2.hfs (all)
- `BUBBLES_SEA_2` PsSetActive: 0 by s:shadow2.hfs (all)
- `BUBBLES_SEA_3` PsSetActive: 0 by s:shadow2.hfs (all)
- `BUBBLES_SEA_4` PsSetActive: 0 by s:shadow2.hfs (all)
- `BUBBLES_SEA_5` PsSetActive: 0 by s:shadow2.hfs (all)
- `CAVE_LIGHT` SetLightOn: 1 by s:shadow2.hfs (all); 0 by s:shadow2.hfs (all)
- `*NDLRM_PORTAL_PRISON` SetRoomFogData: 1500F/2000F/0.5F/0.6F/0.6F/0.6F/1 by s:shadow2.hfs (all)
- `BLUE_LIGHT_03` DOBCoronaEnable: 1 by s:shadow2.hfs (all)
- `BLUE_LIGHT_04` DOBCoronaEnable: 1 by s:shadow2.hfs (all)
- `ON_OFF_01` DOBCoronaEnable: 1 by s:shadow2.hfs (all)
- `PORTAL_ON_01` DOBCoronaEnable: 1 by s:shadow2.hfs (all)
- `PORTAL_ON_02` DOBCoronaEnable: 1 by s:shadow2.hfs (all)

## Cutscenes and one-time world actions

- EnableAttractMode: `0` in s:shadow2.hfs (all)
- LoadLevel: **1P** `09_REEF` in g:skip.hfs (1P?); `09_REEF` in s:shadow2.hfs (all)
- PlayDobCutScene: `SHADOW_OUT_OF_TIME2_01` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_02` in s:shadow2.hfs (all); `WATERY_WATER` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_03` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_07_BEFORE_1` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_07_BEFORE_3_POLLOP` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_04` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_07_BEFORE_4` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_07_BEFORE_5_POLLOP` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_05` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_07_CONTINUED` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_08` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_10` in s:shadow2.hfs (all); `SHADOW_OUT_OF_TIME2_11` in s:shadow2.hfs (all)
- SetSkipCutScene: **1P** `1` in g:skip.hfs (1P?); `1` in s:shadow2.hfs (all)
- StopDobCutScene: `SHADOW_OUT_OF_TIME2_04` in s:shadow2.hfs (all); `WATERY_WATER` in s:shadow2.hfs (all)

## Inventory, weapons and journal

- IncrementMythosScore: `1F` (all), `1F` (1P?)
