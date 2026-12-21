# 06 Refinery Explosion level scripts

Bundle `Scripts\06_refinery_explosion.bat`. Made by the level script survey on 2026-12-16 from the GOG game files. `dcotemod level logic` gives the same facts for tools.

Sub-levels named here: none named by D_SetLevelName.

## Who runs what

33 scripts: 3 run in every game (level start and everything it starts), 0 run only in the game of the player who set them off (0 confirmed from the level file, 0 likely), 0 run in both ways, 1 nothing starts by name, 29 debug.

"1P" below marks a change made by a one-player script: in co-op it happens only in that player's game unless the multiplayer layer shares it. "all" means every game does it by itself.

## What co-op has to share in this level

0 changes are made by one-player scripts: 0 world state changes, 0 one-time world actions (cutscenes, animations, level changes), 0 character changes. Each is listed in the sections below with **1P**.

## Object hooks (from the level file)

Every hook runs only in the game of the player who set it off.

- 06_REFINERY_EXPLOSION `REFINERY_EXPLODE_CUTSCENE` playerarmsandcamera starts → g:general/resumeplayercameraanim.hfs
- 06_REFINERY_EXPLOSION `REFINERY_EXPLODE_CUTSCENE` playerarmsandcamera ends → g:general/endplayercameraanim.hfs
- 06_REFINERY_EXPLOSION `REFINERY_EXPLODE_CUTSCENE_HOOVER_TALK` playerarmsandcamera starts → g:general/resumeplayercameraanim.hfs
- 06_REFINERY_EXPLOSION `REFINERY_EXPLODE_CUTSCENE_HOOVER_TALK` playerarmsandcamera ends → g:general/endplayercameraanim.hfs
- 06_REFINERY_EXPLOSION `REFINERY_EXPLODE_CUTSCENE_TURN` playerarmsandcamera starts → g:general/resumeplayercameraanim.hfs
- 06_REFINERY_EXPLOSION `REFINERY_EXPLODE_CUTSCENE_TURN` playerarmsandcamera ends → g:general/endplayercameraanim.hfs

## Cutscenes and one-time world actions


## Characters

- `Hoover` model `HeadFbi`, starts `06_REFINERY_EXPLOSION/FbiAgents/Hoover/HooverStartup.hfs`, added by s:gameparts/gamepart0.hfs (?)

Models made with CreateModel(name, type, variant): `HeadFbi` 30/0
