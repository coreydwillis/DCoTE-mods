# Asylum cutscene level scripts

Bundle `Scripts\misc03_asylum_cutscene.bat`. Made by the level script survey on 2026-12-16 from the GOG game files. `dcotemod level logic` gives the same facts for tools.

Sub-levels named here: none named by D_SetLevelName.

## Who runs what

6 scripts: 5 run in every game (level start and everything it starts), 1 run only in the game of the player who set them off (0 confirmed from the level file, 1 likely), 0 run in both ways, 0 nothing starts by name, 0 debug.

"1P" below marks a change made by a one-player script: in co-op it happens only in that player's game unless the multiplayer layer shares it. "all" means every game does it by itself.

## What co-op has to share in this level

1 changes are made by one-player scripts: 0 world state changes, 1 one-time world actions (cutscenes, animations, level changes), 0 character changes. Each is listed in the sections below with **1P**.

## Level changes

- LoadLevel `01_HOUSE` from g:house_loading_failsafe.hfs (all)
- LoadLevel `01_HOUSE` from g:skip.hfs (1P?)
- LoadLevel `01_HOUSE` from s:asylum.hfs (all)

## Other world state (lights, particles, water, weather, insanity emitters)

- `ASYLUM_RAIN` RainEnable: 1 by s:asylum.hfs (all); 0 by s:asylum.hfs (all)
- `ASYLUM_RAIN` RainReset: set by s:asylum.hfs (all)

## Cutscenes and one-time world actions

- LoadLevel: `01_HOUSE` in g:house_loading_failsafe.hfs (all); **1P** `01_HOUSE` in g:skip.hfs (1P?); `01_HOUSE` in s:asylum.hfs (all)
- PlayDobCutScene: `INTRO_00` in s:asylum.hfs (all)
- SetSkipCutScene: **1P** `1` in g:skip.hfs (1P?); `1` in s:asylum.hfs (all)
