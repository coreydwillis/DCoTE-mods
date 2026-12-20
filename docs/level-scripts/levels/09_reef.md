# 09 Reef level scripts

Bundle `Scripts\09_reef.bat`. Made by the level script survey on 2026-12-16 from the GOG game files. `dcotemod level logic` gives the same facts for tools.

Sub-levels named here: 09_REEF.

## Who runs what

200 scripts: 6 run in every game (level start and everything it starts), 150 run only in the game of the player who set them off (0 confirmed from the level file, 150 likely), 1 run in both ways, 5 nothing starts by name, 38 debug.

"1P" below marks a change made by a one-player script: in co-op it happens only in that player's game unless the multiplayer layer shares it. "all" means every game does it by itself.

## What co-op has to share in this level

480 changes are made by one-player scripts: 395 world state changes, 85 one-time world actions (cutscenes, animations, level changes), 0 character changes. Each is listed in the sections below with **1P**.

## Level changes

- LoadLevel `10_AIR_FILLED_TUNNELS_PT1` from g:scene3/endoflevel.hfs (1P?)

## Object hooks

Not read yet: this level's .xbd file is not in Drive (the Drive connector stops at 10 MB). Scripts that nothing names are marked "1P?" because object hooks start them.

## Collision barriers (static physics)

- **1P** `ROTATING_SPIKE_TRAP_STATIC_PHYSICS_01` SetStaticPhysicsCollidable: 0/0 by g:scene2/_activatepokingspikes.hfs (1P?); 0/1 by g:scene2/_activateswingingspikes.hfs (1P?); 1/0 by g:scene2/_activateswingingspikes.hfs (1P?); 0/0 by g:scene2/_activateswingingspikes.hfs (1P?) (+4 more)
- **1P** `SAILOR_THROWN_FLESH_PHYSICS` SetStaticPhysicsCollidable: 1/1 by g:scene1/enteredbodyfallzone.hfs (1P?)
- **1P** `SHRINE_ROOM_DOOR_BLOCK` SetStaticPhysicsCollidable: 0/0 by g:scene2/putdiscintomural.hfs (1P?)
- **1P** `SWINGING_LOG_BARRIER_LOWERED` SetStaticPhysicsCollidable: 0/0 by g:scene1/activatelogtrap.hfs (1P?); 1/1 by g:scene1/activatelogtrap.hfs (1P?)
- **1P** `SWINGING_LOG_BARRIER_RAISED` SetStaticPhysicsCollidable: 1/1 by g:scene1/activatelogtrap.hfs (1P?); 0/0 by g:scene1/activatelogtrap.hfs (1P?)
- **1P** `SAILOR_THROWN_FLESH_PHYSICS` SetStaticPhysicsVisible: 1 by g:scene1/enteredbodyfallzone.hfs (1P?)

## Triggers

- **1P** `BATS_CLIFF_EDGE` EnablePlanarTrigger: 0 by g:scene1/activatebatscliffedge.hfs (1P?); 0 by g:scene1/beforecollapseledges.hfs (1P?)
- **1P** `CLOSE_DOORS_TO_AIR_FILLED_TUNNELS` EnablePlanarTrigger: 0 by g:scene3/closedoorstoaft.hfs (1P?)
- **1P** `DAGON_MINDSWAPSEA` EnablePlanarTrigger: 0 by g:scene1/dagonmindswap.hfs (1P?)
- **1P** `DANGER_ZONE_SWINGING_LOG_2` EnablePlanarTrigger: 0 by g:scene1/activatelogtrap.hfs (1P?)
- **1P** `END_OF_LEVEL` EnablePlanarTrigger: 0 by g:scene3/_tunnelteleport1.hfs (1P?); 0 by g:scene3/tunnelteleport1.hfs (1P?)
- **1P** `LOG_TRAP_SPIKE_WALL_RUN_INTO` EnablePlanarTrigger: 1 by g:scene1/activatelogtrap.hfs (1P?); 0 by g:scene1/activatelogtrap.hfs (1P?)
- **1P** `PLAYER_ENTERING_AIR_FILLED_TUNNELS` EnablePlanarTrigger: 0 by g:scene3/playerhasenteredaft.hfs (1P?)
- **1P** `PLAYER_SAY_HEAVY_WINDS` EnablePlanarTrigger: 0 by g:scene1/playersayheavywinds.hfs (1P?)
- **1P** `SOUND_BEFORE_LEDGES` EnablePlanarTrigger: 0 by g:scene1/beforecollapseledges.hfs (1P?)
- **1P** `SWITCH_OFF_STARFISH_SHOCKS` EnablePlanarTrigger: 0 by g:scene2/switchoffstarfishshocks.hfs (1P?)
- **1P** `SWITCH_OFF_ZADOK_RUMBLE` EnablePlanarTrigger: 0 by g:scene1/pickedupdiscrelic.hfs (1P?)
- **1P** `TRIGGER_BODY_FALLING_FROM_ROCKS` EnablePlanarTrigger: 0 by g:scene1/enteredbodyfallzone.hfs (1P?)
- **1P** `TRIGGER_CORPSE_SHOCK` EnablePlanarTrigger: 0 by g:scene2/activatecorpseshock.hfs (1P?)
- **1P** `TUNNELTELEPORT1` EnablePlanarTrigger: 0 by g:scene3/_tunnelteleport1.hfs (1P?); 0 by g:scene3/tunnelteleport1.hfs (1P?)
- **1P** `WAVE_LEDGE_TO_CHASM` EnablePlanarTrigger: 0 by g:scene3/scene3start.hfs (1P?)
- **1P** `WIND_TUNNEL_TOP_OF_HOLE` EnablePlanarTrigger: 0 by g:scene3/enteredwindtunnel.hfs (1P?)
- **1P** `CYLINDER_FOR_FALLING_ROCK` EnableCylinderTrigger: 0 by g:scene3/activatefallingrock.hfs (1P?)
- **1P** `END_TUNNEL_HINT` EnableCylinderTrigger: 0 by g:scene3/endtunnelhint.hfs (1P?)
- **1P** `INNER_JETTY_AREA` EnableCylinderTrigger: 0 by g:scene1/disablevertigocylinder.hfs (1P?); 1 by g:scene1/enablevertigocylinder.hfs (1P?)
- **1P** `SHOCKING_CORPSE` EnableVisibilityTrigger: 0 by g:scene2/stoplevertalk.hfs (1P?)

## Action nodes (things the player can use)

- **1P** `$szVar763` EnableActionNode: 0 by g:actionnodes/actionchestsecretchamber.hfs (1P?); 1 by g:actionnodes/actionchestsecretchamber.hfs (1P?); 0 by g:actionnodes/actiondeadbody.hfs (1P?); 1 by g:actionnodes/actiondeadbody.hfs (1P?) (+22 more)
- **1P** `$szVar764` EnableActionNode: 0 by g:actionnodes/actionmuralbattle.hfs (1P?); 1 by g:actionnodes/actionmuralbattle.hfs (1P?); 0 by g:actionnodes/actionsailorbody.hfs (1P?); 1 by g:actionnodes/actionsailorbody.hfs (1P?)
- **1P** `$szVar765` EnableActionNode: 0 by g:actionnodes/actionmuralroggering.hfs (1P?); 1 by g:actionnodes/actionmuralroggering.hfs (1P?); 0 by g:scene3/putgreengemongreenstand.hfs (1P?); 1 by g:scene3/putgreengemongreenstand.hfs (1P?) (+2 more)
- **1P** `$szVar766` EnableActionNode: 0 by g:actionnodes/actionmuralhanging.hfs (1P?); 1 by g:actionnodes/actionmuralhanging.hfs (1P?)
- **1P** `$szVar768` EnableActionNode: 0 by g:actionnodes/actiontrap.hfs (1P?); 1 by g:actionnodes/actiontrap.hfs (1P?)
- **1P** `$szVar772` EnableActionNode: 0 by g:actionnodes/actionredgemstand.hfs (1P?); 1 by g:actionnodes/actionredgemstand.hfs (1P?)
- **1P** `$szVar784` EnableActionNode: 0 by g:actionnodes/actiongreengemstand.hfs (1P?); 1 by g:actionnodes/actiongreengemstand.hfs (1P?)
- **1P** `DEEP_ONE_GOLD_SECRET_CHAMBER` EnableActionNode: 1 by g:scene2/pickeduptraphandle.hfs (1P?)
- **1P** `FIRST_TRAP` EnableActionNode: 1 by g:scene1/activatelogtrap.hfs (1P?)
- **1P** `GREEN_GEM_STAND` EnableActionNode: 1 by g:scene3/activatemap.hfs (?); 1 by g:scene3/pickedupgreengem.hfs (1P?); 0 by g:scene3/putgreengemongreenstand.hfs (1P?)
- **1P** `JETTY_SHACKALS_MIDDLE` EnableActionNode: 1 by g:scene1/enableactionshackles.hfs (1P?)
- **1P** `RED_GEM_STAND` EnableActionNode: 1 by g:scene3/activatemap.hfs (?); 1 by g:scene3/pickedupredgem.hfs (1P?); 0 by g:scene3/putredgemonredstand.hfs (1P?); 1 by g:scene3/putredgemonredstand.hfs (1P?)
- **1P** `$szVar766` EnableActionNodePlayerAction: 0 by g:actionnodes/actionmuralsummoning.hfs (1P?); 1 by g:actionnodes/actionmuralsummoning.hfs (1P?)
- **1P** `$szVar770` EnableActionNodePlayerAction: 0 by g:actionnodes/actionropebridge.hfs (1P?); 1 by g:actionnodes/actionropebridge.hfs (1P?)

## Geometry shown or hidden

- **1P** `$ARMS_REEF_BEACH_PLANK_01` CullGeometry: 0 by g:scene1/scene1start_2.hfs (1P?); 0 by g:skip.hfs (1P?); 0 by s:reeflevelsetup.hfs (all)
- `$BGANIM_LASER_EYES02` CullGeometry: 0 by g:scene3/activatemap.hfs (?); 1 by g:scene3/activatemap.hfs (?); 1 by s:reeflevelsetup.hfs (all)
- `$Deep_swim_01` CullGeometry: 1 by g:deeponeswimmingevent1.hfs (?); 0 by g:deeponeswimmingevent1.hfs (?)
- `$Deep_swim_02` CullGeometry: 1 by g:deeponeswimmingevent2.hfs (?); 0 by g:deeponeswimmingevent2.hfs (?)
- **1P** `$REEF_WAKEUP_Camera01` CullGeometry: 1 by g:skip.hfs (1P?); 1 by s:reeflevelsetup.hfs (all)
- **1P** `$REEF_WAKEUP_LARM` CullGeometry: 1 by g:skip.hfs (1P?); 1 by s:reeflevelsetup.hfs (all)
- **1P** `$REEF_WAKEUP_LHAND` CullGeometry: 1 by g:skip.hfs (1P?); 1 by s:reeflevelsetup.hfs (all)
- **1P** `$REEF_WAKEUP_RARM` CullGeometry: 1 by g:skip.hfs (1P?); 1 by s:reeflevelsetup.hfs (all)
- **1P** `$REEF_WAKEUP_RHAND` CullGeometry: 1 by g:skip.hfs (1P?); 1 by s:reeflevelsetup.hfs (all)
- **1P** `*DOB(ANIMATEDREACHTARGETMULTI){ORNATE_LEVER_PARENT_01}` CullGeometry: 0 by g:scene2/putleverinlevermechanism.hfs (1P?); 1 by s:reeflevelsetup.hfs (all)
- **1P** `*DOB(SCENERYMORPH){*NOFOG_BLOODSPLAT_SAILOR_AGAINST_WALL}` CullGeometry: 0 by g:scene1/enteredbodyfallzone.hfs (1P?); 1 by s:reeflevelsetup.hfs (all)
- **1P** `*REMOVEINSTATIC_$BGANIM_AIR_TUNNEL_FALLIG_ROCK` CullGeometry: 1 by g:scene3/activatefallingrock.hfs (1P?)
- **1P** `*REMOVEINSTATIC_BGANIM_BLOODMARKS` CullGeometry: 0 by g:scene1/enteredbodyfallzone.hfs (1P?); 1 by s:reeflevelsetup.hfs (all)
- `ORNATE_LEVER_01[R:01]` CullGeometry: 1 by s:reeflevelsetup.hfs (all)
- **1P** `RELIC_DISC_CULL` CullGeometry: 0 by g:scene2/putdiscintomural.hfs (1P?); 1 by s:reeflevelsetup.hfs (all)
- **1P** `RELIC_DISC_CULL_PARENT` CullGeometry: 0 by g:scene2/putdiscintomural.hfs (1P?)
- **1P** `WAVE_TRACK_VISIBLE_NODE_01` CullGeometry: 0 by g:generatewaterpushing.hfs (1P?); 1 by g:generatewaterpushing.hfs (1P?); 1 by g:scene1/scene1start_2.hfs (1P?); 1 by g:skip.hfs (1P?) (+1 more)
- **1P** `WAVE_TRACK_VISIBLE_NODE_02` CullGeometry: 0 by g:generatewaterpushing.hfs (1P?); 1 by g:generatewaterpushing.hfs (1P?); 1 by g:scene1/scene1start_2.hfs (1P?); 1 by g:skip.hfs (1P?) (+1 more)
- **1P** `WAVE_TRACK_VISIBLE_NODE_03` CullGeometry: 0 by g:generatewaterpushing.hfs (1P?); 1 by g:generatewaterpushing.hfs (1P?); 1 by g:scene1/scene1start_2.hfs (1P?); 1 by g:skip.hfs (1P?) (+1 more)
- **1P** `bridgepully_body_cut` CullGeometry: 0 by g:scene3/attachpulleytorope_2.hfs (1P?); 1 by g:scene3/attachpulleytorope_2.hfs (1P?); 1 by g:skip.hfs (1P?); 1 by s:reeflevelsetup.hfs (all)
- **1P** `bridgepully_turn_cut` CullGeometry: 0 by g:scene3/attachpulleytorope_2.hfs (1P?); 1 by g:scene3/attachpulleytorope_2.hfs (1P?); 1 by g:skip.hfs (1P?); 1 by s:reeflevelsetup.hfs (all)
- **1P** `DC_NEW_BUTTON_BROOCH` TaggedGeomCull: 0 by g:scene3/enablebroochbutton.hfs (1P?)
- `MARKERS_ON` TaggedGeomCull: 0 by g:scene3/activatemap.hfs (?); 1 by g:scene3/activatemap.hfs (?)
- **1P** `ORNATE_LEVER_BASE_TO_CULL_PARENT` TaggedGeomCull: 1 by g:scene2/putleverinlevermechanism.hfs (1P?)
- **1P** `RELIC_DISC_CULL_PARENT` TaggedGeomCull: 0 by g:scene2/putdiscintomural.hfs (1P?)

## Scenery morphs, animated physics and reach targets

- **1P** `$CLOSE_SEA_SURFACE_02` SceneryMorphEnable: 0 by g:scene3/corridoor_water_off.hfs (1P?); 1 by g:scene3/corridoor_water_on.hfs (1P?); 1 by g:startwatereffect.hfs (1P?); 0 by g:stopwatereffect.hfs (1P?)
- **1P** `*NOFOG_BLOODSPLAT_SAILOR_AGAINST_WALL` SceneryMorphEnable: 1 by g:scene1/enteredbodyfallzone.hfs (1P?)
- **1P** `DROP_WIND_FX` SceneryMorphEnable: 1 by g:scene3/enteredwindtunnel.hfs (1P?)
- **1P** `PLANKFALL_SEAWEED_01` SceneryMorphEnable: 1 by g:scene2/activateplanktrap2.hfs (1P?)
- **1P** `PLANKFALL_SEAWEED_02` SceneryMorphEnable: 1 by g:scene2/activateplanktrap2.hfs (1P?)
- **1P** `REEF_EXIT_WIND_FX` SceneryMorphEnable: 1 by g:scene3/playerhasenteredaft.hfs (1P?)
- **1P** `REEF_WIND_01` SceneryMorphEnable: 1 by g:scene1/enteringmaincliffarea.hfs (1P?); 0 by g:scene1/leavingmaincliffarea.hfs (1P?)
- **1P** `REEF_WIND_02` SceneryMorphEnable: 0 by g:scene3/corridoor_water_off.hfs (1P?); 1 by g:scene3/corridoor_water_on.hfs (1P?); 1 by g:startwatereffect.hfs (1P?); 0 by g:stopwatereffect.hfs (1P?)
- **1P** `TRAP_STONE_SEAWEED_01` SceneryMorphEnable: 1 by g:scene2/activateplanktrap1.hfs (1P?)
- **1P** `TRAP_STONE_SEAWEED_02` SceneryMorphEnable: 1 by g:scene2/activateplanktrap1.hfs (1P?)
- **1P** `TRAP2_BUTTON_02` AnimatedPhysicsEnableCollision: 0 by g:scene2/_activatepokingspikes.hfs (1P?); 0 by g:scene2/activatepokingspikes.hfs (1P?)
- **1P** `TRAP2_ROTATE_SPIKES` AnimatedPhysicsEnableCollision: 0 by g:scene2/__activateswingingspikes.hfs (1P?); 1 by g:scene2/__activateswingingspikes.hfs (1P?)
- **1P** `TRAP2_BUTTON_01` AnimatedPhysicsEnableScript: 1 by g:scene2/__activatepokingspikes.hfs (1P?); 1 by g:scene2/_activatepokingspikes.hfs (1P?); 1 by g:scene2/activatepokingspikes.hfs (1P?); 0 by g:scene2/usedoublespiketraplever.hfs (all) (+1 more)
- **1P** `TRAP2_BUTTON_02` AnimatedPhysicsEnableScript: 1 by g:scene2/__activatepokingspikes.hfs (1P?); 0 by g:scene2/_activatepokingspikes.hfs (1P?); 1 by g:scene2/_activatepokingspikes.hfs (1P?); 0 by g:scene2/activatepokingspikes.hfs (1P?) (+3 more)
- **1P** `none` AnimatedPhysicsEnableScript: 1 by g:scene1/collapseledgerandomlyex.hfs (1P?)
- **1P** `MAP_BUTTON` EnableAnimatedReachTargetMulti: 0 by g:scene3/activatemap.hfs (?); 1 by g:scene3/activatemap.hfs (?); 1 by g:scene3/enablebroochbutton.hfs (1P?)
- **1P** `ORNATE_LEVER_PARENT_01` EnableAnimatedReachTargetMulti: 1 by g:scene2/putleverinlevermechanism.hfs (1P?); 0 by g:scene2/usedoublespiketraplever.hfs (all); 1 by g:scene2/usedoublespiketraplever.hfs (all); 0 by s:reeflevelsetup.hfs (all)
- `ORNATE_LEVER_PARENT_02` EnableAnimatedReachTargetMulti: 0 by g:scene2/usedoublespiketraplever.hfs (all); 1 by g:scene2/usedoublespiketraplever.hfs (all)
- `1` EnablePhysics: set by s:reefstartup.hfs (all)

## Pickups placed in the level

- **1P** `GREEN_GEM` DobPickUpShow: 1 by g:scene3/putgreengemongreenstand.hfs (1P?)
- **1P** `RED_GEM` DobPickUpShow: 1 by g:scene3/putredgemonredstand.hfs (1P?)
- **1P** `GREEN_GEM` DobPickUpEnable: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?); 1 by g:scene3/putgreengemongreenstand.hfs (1P?); 0 by s:reeflevelsetup.hfs (all)
- **1P** `RED_GEM` DobPickUpEnable: 0 by g:scene3/activatemap.hfs (?); 1 by g:scene3/putredgemonredstand.hfs (1P?)
- `CAVE_LEFT_OF_WATERPATCH` EnableBonusPickup: 1 by s:reefdifficultysettings.hfs (all)
- `CAVE_NEXT_TO_CAVE_TO_WATERSWITCH` EnableBonusPickup: 1 by s:reefdifficultysettings.hfs (all)
- `SACRIFICAL_CHAMBER` EnableBonusPickup: 1 by s:reefdifficultysettings.hfs (all)

## Other world state (lights, particles, water, weather, insanity emitters)

- **1P** `BEGINING_WAVE` PsSetActive: 3 by g:generatewatereffectsatbegining.hfs (1P?)
- **1P** `BEGINING_WAVE_2` PsSetActive: 3 by g:generatewatereffectsatbegining.hfs (1P?)
- **1P** `BEGINING_WAVE_3` PsSetActive: 3 by g:generatewatereffectsatbegining.hfs (1P?)
- **1P** `BEGINING_WAVE_4` PsSetActive: 3 by g:generatewatereffectsatbegining.hfs (1P?)
- **1P** `CORRIDOOR_WAVE_1` PsSetActive: 3 by g:generatewatereffectsatcorridoor.hfs (1P?)
- **1P** `CORRIDOOR_WAVE_2` PsSetActive: 3 by g:generatewatereffectsatcorridoor.hfs (1P?)
- **1P** `CORRIDOOR_WAVE_3` PsSetActive: 3 by g:generatewatereffectsatcorridoor.hfs (1P?)
- **1P** `CORRIDOOR_WAVE_4` PsSetActive: 3 by g:generatewatereffectsatcorridoor.hfs (1P?)
- `DEEPONE2_SWIM_A_SPLASH` PsSetActive: 2 by g:deeponeswimmingevent2.hfs (?); 0 by g:deeponeswimmingevent2.hfs (?)
- `DEEPONE2_SWIM_B_SPLASH` PsSetActive: 2 by g:deeponeswimmingevent2.hfs (?); 0 by g:deeponeswimmingevent2.hfs (?)
- `DEEPONE2_SWIM_C_SPLASH` PsSetActive: 2 by g:deeponeswimmingevent2.hfs (?); 0 by g:deeponeswimmingevent2.hfs (?)
- `DEEPONE_SWIM_A_SPLASH` PsSetActive: 2 by g:deeponeswimmingevent1.hfs (?)
- `DEEPONE_SWIM_B_SPLASH` PsSetActive: 2 by g:deeponeswimmingevent1.hfs (?)
- `DEEPONE_SWIM_C_SPLASH` PsSetActive: 2 by g:deeponeswimmingevent1.hfs (?)
- **1P** `LEDGE_A_DUST` PsSetActive: 3 by g:scene1/activatebatscliffedge.hfs (1P?); 0 by g:scene1/activatebatscliffedge.hfs (1P?); 3 by g:scene1/collapseledgerandomlyex.hfs (1P?); 0 by g:scene1/collapseledgerandomlyex.hfs (1P?)
- **1P** `LEDGE_B_DUST` PsSetActive: 3 by g:scene1/collapseledgerandomlyex.hfs (1P?); 0 by g:scene1/collapseledgerandomlyex.hfs (1P?)
- **1P** `LEDGE_C_DUST` PsSetActive: 3 by g:scene1/beforecollapseledges.hfs (1P?); 0 by g:scene1/beforecollapseledges.hfs (1P?); 3 by g:scene1/collapseledgerandomlyex.hfs (1P?); 0 by g:scene1/collapseledgerandomlyex.hfs (1P?)
- **1P** `LEDGE_D_DUST` PsSetActive: 3 by g:scene1/collapseledgerandomlyex.hfs (1P?); 0 by g:scene1/collapseledgerandomlyex.hfs (1P?)
- **1P** `LEDGE_E_DUST` PsSetActive: 3 by g:scene1/collapseledgerandomlyex.hfs (1P?); 0 by g:scene1/collapseledgerandomlyex.hfs (1P?)
- `MARKER_01` PsSetActive: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `MARKER_02` PsSetActive: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `MARKER_03` PsSetActive: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `MARKER_04` PsSetActive: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `MARKER_05` PsSetActive: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `MARKER_06` PsSetActive: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `MARKER_07` PsSetActive: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `MARKER_08` PsSetActive: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `MARKER_09` PsSetActive: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `MARKER_10` PsSetActive: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `MARKER_11` PsSetActive: 1 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `RED_GEM_DUSTY_DOOR` PsSetActive: 2 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- `RED_GEM_SHINE` PsSetActive: 2 by g:scene3/activatemap.hfs (?); 0 by g:scene3/activatemap.hfs (?)
- **1P** `REEF_TORCH_01` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_02` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_03` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_04` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_05` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_06` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_07` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_08` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_09` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_10` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_11` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_12` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_13` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_14` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_15` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_16` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_17` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_18` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_19` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_20` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_21` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_22` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_23` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_24` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_25` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_26` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_27` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_28` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_29` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_30` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_31` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_32` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_33` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_34` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_35` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_36` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_37` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_38` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_39` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_40` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_41` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_42` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_43` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_44` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_45` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `REEF_TORCH_46` PsSetActive: 1 by g:generateflameeffect.hfs (1P?); 0 by g:removeflameeffect.hfs (1P?)
- **1P** `SAILOR_BLOOD` PsSetActive: 2 by g:scene1/enteredbodyfallzone.hfs (1P?); 0 by g:scene1/enteredbodyfallzone.hfs (1P?)
- **1P** `SAILOR_BLOOD_2` PsSetActive: 2 by g:scene1/enteredbodyfallzone.hfs (1P?); 0 by g:scene1/enteredbodyfallzone.hfs (1P?)
- **1P** `SHRINE_DUSTY_DOOR` PsSetActive: 3 by g:scene2/putdiscintomural.hfs (1P?); 0 by g:scene2/putdiscintomural.hfs (1P?)
- **1P** `WATERFALL_SPLASH_1` PsSetActive: 1 by g:scene2/enteringsacrificechambertunnel.hfs (1P?); 0 by g:scene2/leavingsacrificechambertunnel.hfs (1P?)
- **1P** `WATERFALL_SPLASH_2` PsSetActive: 1 by g:scene2/enteringsacrificechambertunnel.hfs (1P?); 0 by g:scene2/leavingsacrificechambertunnel.hfs (1P?)
- **1P** `WATERFALL_SPLASH_3` PsSetActive: 1 by g:scene2/enteringsacrificechambertunnel.hfs (1P?); 0 by g:scene2/leavingsacrificechambertunnel.hfs (1P?)
- **1P** `WATER_SPLASH` PsSetActive: 0 by g:scene1/leavingmaincliffarea.hfs (1P?)
- **1P** `WATER_SPLASH_1_1` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_1_2` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_1_3` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_2` PsSetActive: 0 by g:scene1/leavingmaincliffarea.hfs (1P?)
- **1P** `WATER_SPLASH_2_1` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_2_2` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_2_3` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_3` PsSetActive: 0 by g:scene1/leavingmaincliffarea.hfs (1P?)
- **1P** `WATER_SPLASH_3_1` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_3_2` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_3_3` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_4` PsSetActive: 0 by g:scene1/leavingmaincliffarea.hfs (1P?)
- **1P** `WATER_SPLASH_4_1` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_4_2` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_4_3` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_5` PsSetActive: 0 by g:scene1/leavingmaincliffarea.hfs (1P?)
- **1P** `WATER_SPLASH_5_1` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_5_2` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_5_3` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_6` PsSetActive: 0 by g:scene1/leavingmaincliffarea.hfs (1P?)
- **1P** `WATER_SPLASH_6_1` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_6_2` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_6_3` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_7` PsSetActive: 0 by g:scene1/leavingmaincliffarea.hfs (1P?)
- **1P** `WATER_SPLASH_7_1` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_7_2` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_7_3` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_8_1` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_8_2` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_8_3` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_9_1` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_9_2` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_9_3` PsSetActive: 3 by g:_generatewatereffectsatdevilsreef.hfs (1P?); 3 by g:generatewatereffectsatdevilsreef.hfs (1P?)
- **1P** `WATER_SPLASH_UNDER_LEDGE_C` PsSetActive: 3 by g:scene1/beforecollapseledges.hfs (1P?)
- **1P** `WATER_SPLASH_UNDER_LEDGE_C_2` PsSetActive: 3 by g:scene1/beforecollapseledges.hfs (1P?)
- **1P** `WAVE` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- **1P** `WAVE_2` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- **1P** `WAVE_3` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- **1P** `WAVE_AT_DEVILS_POINT_1_1` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- **1P** `WAVE_AT_DEVILS_POINT_1_2` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- **1P** `WAVE_AT_DEVILS_POINT_1_3` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- **1P** `WAVE_AT_DEVILS_POINT_2_1` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- **1P** `WAVE_AT_DEVILS_POINT_2_2` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- **1P** `WAVE_AT_DEVILS_POINT_2_3` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- **1P** `WAVE_AT_DEVILS_POINT_2_4` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- **1P** `WAVE_AT_DEVILS_POINT_2_5` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- **1P** `WAVE_AT_DEVILS_POINT_2_6` PsSetActive: 3 by g:generatewatereffectsatdevilspoint.hfs (1P?)
- `REEF_TORCH_31` PsSetLookAtPosition: $ptVar763 by g:affectredgemflames.hfs (?)
- `REEF_TORCH_32` PsSetLookAtPosition: $ptVar764 by g:affectredgemflames.hfs (?)
- `REEF_TORCH_33` PsSetLookAtPosition: $ptVar765 by g:affectredgemflames.hfs (?)
- `REEF_TORCH_34` PsSetLookAtPosition: $ptVar766 by g:affectredgemflames.hfs (?)
- **1P** `SL_SCR_1_SHOCKREAL_DEAD_SAILOR` SmInsanityEmitterActivate: 1 by g:scene1/enteredbodyfallzone.hfs (1P?)
- **1P** `SL_SCR_2_SHOCKFALSEALARM_BATS` SmInsanityEmitterActivate: 1 by g:scene1/activatebatscliffedge.hfs (1P?)
- **1P** `SL_TRI_3_SCARYAREA_AFT` SmInsanityEmitterActivate: 1 by g:scene3/closedoorstoaft.hfs (1P?); 0 by g:scene3/enteredwindtunnel.hfs (1P?)
- **1P** `REEF_STARFISH_01` SetStarfishActive: 1 by g:scene2/enteringsacrificechambertunnel.hfs (1P?); 0 by g:scene2/leavingsacrificechambertunnel.hfs (1P?)
- **1P** `REEF_STARFISH_02` SetStarfishActive: 1 by g:scene2/enteringsacrificechambertunnel.hfs (1P?); 0 by g:scene2/leavingsacrificechambertunnel.hfs (1P?)
- **1P** `REEF_STARFISH_03` SetStarfishActive: 1 by g:scene2/enteringsacrificechambertunnel.hfs (1P?); 0 by g:scene2/leavingsacrificechambertunnel.hfs (1P?)
- **1P** `REEF_STARFISH_04` SetStarfishActive: 1 by g:scene2/enteringsacrificechambertunnel.hfs (1P?); 0 by g:scene2/leavingsacrificechambertunnel.hfs (1P?)
- **1P** `REEF_STARFISH_05` SetStarfishActive: 1 by g:scene2/enteringsacrificechambertunnel.hfs (1P?); 0 by g:scene2/leavingsacrificechambertunnel.hfs (1P?)
- **1P** `SL_TRI_1_SCARYAREA_MURAL_ROOM` SmInsanityEmitterEnableTrigger: 1 by g:scene2/switchoffstarfishshocks.hfs (1P?)
- **1P** `SL_TRI_2_SCARYSIGHTORSOUND_HUNG_BODY` SmInsanityEmitterEnableTrigger: 1 by g:scene2/putdiscintomural.hfs (1P?)
- `*DOB(ANIMATEDUV){GLOW_EYES_01` AnimatedUVEnable: 1 by g:scene3/activatemap.hfs (?)
- `*DOB(ANIMATEDUV){GLOW_EYES_02` AnimatedUVEnable: 1 by g:scene3/activatemap.hfs (?)
- `*DOB(ANIMATEDUV){GLOW_EYES_03` AnimatedUVEnable: 1 by g:scene3/activatemap.hfs (?)
- `*DOB(ANIMATEDUV){GLOW_EYES_04` AnimatedUVEnable: 1 by g:scene3/activatemap.hfs (?)
- ... 2 more; `dcotemod level logic` lists every entry

## Cutscenes and one-time world actions

- AnimatedPhysicsPlay: **1P** `FALLING_LEDGE_A` in g:scene1/activatebatscliffedge.hfs (1P?); **1P** `FALLING_LEDGE_C` in g:scene1/beforecollapseledges.hfs (1P?); **1P** `none` in g:scene1/collapseledgerandomlyex.hfs (1P?); **1P** `PLANKTRAP` in g:scene2/activateplanktrap1.hfs (1P?); **1P** `PLANKFALL` in g:scene2/activateplanktrap2.hfs (1P?)
- AnimatedReachTargetMultiPlayIndex: `ORNATE_LEVER_PARENT_02` in g:scene2/usedoublespiketraplever.hfs (all); `ORNATE_LEVER_PARENT_01` in g:scene2/usedoublespiketraplever.hfs (all)
- CullCutScene: **1P** `BATS_CLIFF_CRACK` in g:scene1/activatebatscliffedge.hfs (1P?); **1P** `BATS_CLIFF_CRACK` in g:scene1/beforecollapseledges.hfs (1P?); **1P** `DAGON_MINDSWAP` in g:scene1/dagonmindswap.hfs (1P?); `BATS_CLIFF_CRACK` in s:reeflevelsetup.hfs (all); `DAGON_MINDSWAP` in s:reeflevelsetup.hfs (all)
- EnableAttractMode: `0` in s:reefstartup.hfs (all)
- LoadLevel: **1P** `10_AIR_FILLED_TUNNELS_PT1` in g:scene3/endoflevel.hfs (1P?)
- PlayDobCutScene: `DEEPONE1_SWIM_A` in g:deeponeswimmingevent1.hfs (?); `DEEPONE1_SWIM_B` in g:deeponeswimmingevent1.hfs (?); `DEEPONE1_SWIM_C` in g:deeponeswimmingevent1.hfs (?); `DEEPONE2_SWIM_A` in g:deeponeswimmingevent2.hfs (?); `DEEPONE2_SWIM_B` in g:deeponeswimmingevent2.hfs (?); `DEEPONE2_SWIM_C` in g:deeponeswimmingevent2.hfs (?); **1P** `BATS_CLIFF_CRACK` in g:scene1/activatebatscliffedge.hfs (1P?); **1P** `BATS_CLIFF_CRACK` in g:scene1/beforecollapseledges.hfs (1P?); **1P** `SAILOR_THROWN_OVER_ROCKS` in g:scene1/enteredbodyfallzone.hfs (1P?); **1P** `HANGMAN` in g:scene2/enteringsacrificechambertunnel.hfs (1P?); `LAZER_BEAMS` in g:scene3/activatemap.hfs (?)
- PlayKfAnimation: **1P** `LOG_TRAP_STONE_TRIGGER` in g:scene1/activatelogtrap.hfs (1P?); **1P** `LOG_TRAP_SWINGING_RAM` in g:scene1/activatelogtrap.hfs (1P?); **1P** `BLOOD_FROM_FALLING_SAILOR` in g:scene1/enteredbodyfallzone.hfs (1P?); **1P** `REEF_WAKE_UP_KF_2` in g:scene1/scene1start_2.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_STONE_TRIGGER_2` in g:scene2/___activateswingingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_STONE_TRIGGER_1` in g:scene2/__activatepokingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_STONE_TRIGGER_2` in g:scene2/__activateswingingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_STONE_TRIGGER_1` in g:scene2/_activatepokingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_STONE_TRIGGER_2` in g:scene2/_activateswingingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_STONE_TRIGGER_1` in g:scene2/activatepokingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_STONE_TRIGGER_2` in g:scene2/activateswingingspikes.hfs (1P?); **1P** `SECRET_DOOR_OPENING_SACRIFICE_ROOM` in g:scene2/putdiscintomural.hfs (1P?); **1P** `BROKEN_BRIDGE_RIDE_KF_2` in g:scene3/attachpulleytorope_2.hfs (1P?); **1P** `WAVE_TRACK_DUMMY_01` in g:startwatereffect.hfs (1P?); **1P** `WAVE_TRACK_DUMMY_02` in g:startwatereffect.hfs (1P?); **1P** `WAVE_TRACK_DUMMY_03` in g:startwatereffect.hfs (1P?)
- PlayKfAnimationMulti: **1P** `LOG_TRAP_SPIKE_WALL` in g:scene1/activatelogtrap.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_SWINGING_SPIKES` in g:scene2/___activateswingingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_POKING_SPIKES` in g:scene2/__activatepokingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_SWINGING_SPIKES` in g:scene2/__activateswingingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_POKING_SPIKES` in g:scene2/_activatepokingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_SWINGING_SPIKES` in g:scene2/_activateswingingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_POKING_SPIKES` in g:scene2/activatepokingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_SWINGING_SPIKES` in g:scene2/activateswingingspikes.hfs (1P?); `SLIDING_WALKWAY` in g:scene2/usedoublespiketraplever.hfs (all); **1P** `AIR_TUNNELS_FALLING_ROCK` in g:scene3/activatefallingrock.hfs (1P?); `MAP_REVEALING` in g:scene3/activatemap.hfs (?); `GREEN_GEM_CLAWS` in g:scene3/activatemap.hfs (?); `RED_GEM_CLAWS` in g:scene3/activatemap.hfs (?); `DOORS_TO_AIR_FILLED_TUNNELS_MULTI` in g:scene3/activatemap.hfs (?); **1P** `DOORS_TO_AIR_FILLED_TUNNELS_MULTI` in g:scene3/closedoorstoaft.hfs (1P?)
- PolypWindEffectPlayScenery: **1P** `MAIN_CLIFF_AREA` in g:scene1/enteringmaincliffarea.hfs (1P?); **1P** `PWE_WIND_TUNNEL` in g:scene3/enteredwindtunnel.hfs (1P?); **1P** `MAIN_CLIFF_AREA` in g:watereffectarea2_wind_start.hfs (1P?); **1P** `MAIN_CLIFF_AREA` in g:watereffectarea_wind_start.hfs (1P?)
- PolypWindEffectSetMaxOpacity: **1P** `MAIN_CLIFF_AREA` in g:scene1/enteringmaincliffarea.hfs (1P?); **1P** `PWE_WIND_TUNNEL` in g:scene3/_tunnelteleport1.hfs (1P?); **1P** `PWE_WIND_TUNNEL` in g:scene3/enteredwindtunnel.hfs (1P?); **1P** `PWE_WIND_TUNNEL` in g:scene3/tunnelteleport1.hfs (1P?); **1P** `MAIN_CLIFF_AREA` in g:watereffectarea2_wind_start.hfs (1P?); **1P** `MAIN_CLIFF_AREA` in g:watereffectarea_wind_start.hfs (1P?)
- PolypWindEffectStop: **1P** `MAIN_CLIFF_AREA` in g:scene1/leavingmaincliffarea.hfs (1P?); **1P** `PWE_WIND_TUNNEL` in g:scene3/_tunnelteleport1.hfs (1P?); **1P** `PWE_WIND_TUNNEL` in g:scene3/tunnelteleport1.hfs (1P?); **1P** `MAIN_CLIFF_AREA` in g:watereffectarea_wind_stop.hfs (1P?)
- SaveMenu: **1P** `None` in g:actionnodes/actioneldersave.hfs (1P?)
- SceneryMorphSetFrequencyMultiplier: **1P** `WIND_CONE` in g:scene3/_tunnelteleport1.hfs (1P?); **1P** `WIND_CONE` in g:scene3/tunnelteleport1.hfs (1P?)
- SetSkipCutScene: **1P** `1` in g:scene1/scene1start_2.hfs (1P?); **1P** `1` in g:scene3/attachpulleytorope_2.hfs (1P?); **1P** `1` in g:skip.hfs (1P?)
- StopDobCutScene: **1P** `DAGON_MINDSWAP` in g:scene1/dagonmindswap.hfs (1P?); **1P** `SAILOR_THROWN_OVER_ROCKS` in g:scene1/enteredbodyfallzone.hfs (1P?); **1P** `HANGMAN` in g:scene2/leavingsacrificechambertunnel.hfs (1P?)
- StopKfAnimation: **1P** `DOUBLE_SPIKE_TRAP_STONE_TRIGGER_1` in g:scene2/_activatepokingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_STONE_TRIGGER_1` in g:scene2/activatepokingspikes.hfs (1P?); **1P** `DOUBLE_SPIKE_TRAP_STONE_TRIGGER_2` in g:scene2/activateswingingspikes.hfs (1P?); **1P** `REEF_WAKE_UP_KF_2` in g:skip.hfs (1P?); **1P** `BROKEN_BRIDGE_RIDE_KF_2` in g:skip.hfs (1P?); **1P** `WAVE_TRACK_DUMMY_01` in g:stopwatereffect.hfs (1P?); **1P** `WAVE_TRACK_DUMMY_02` in g:stopwatereffect.hfs (1P?); **1P** `WAVE_TRACK_DUMMY_03` in g:stopwatereffect.hfs (1P?)

## Inventory, weapons and journal

- AddPlayerWeaponItem: `coltsemi` (dbg), `springfieldrifle` (dbg), `tommygun` (dbg)
- AddToInventory: `ANTIDOTE` (dbg), `BANDAGES` (dbg), `BOOK_OF_DAGON` (all), `BOOK_OF_DAGON` (dbg), `BROOCH` (all), `CEREMONIAL_DISC` (dbg), `GREEN_GEM` (dbg), `LEVER` (all), `LEVER` (dbg), `PULLEY` (dbg), `RED_GEM` (all), `RED_GEM` (dbg), `SPLINT` (dbg), `SUTURES` (dbg)
- IncrementMythosScore: `5F` (1P?)
- JournalAddEntry: `0` (1P?)
- JournalEntryDisplaySuspend: `0` (1P?)
- RemoveAllOfItem: `BROOCH` (1P?), `CEREMONIAL_DISC` (1P?), `GREEN_GEM` (1P?), `LEVER` (1P?), `PULLEY` (1P?), `RED_GEM` (1P?)

## Events (D_GenerateEvent, D_GenerateAiEvent, SendEvent → SetEventResponse)

An answer runs in the game that raised the event.

- `ResumeEndMindSwap` runs in one player: raised by g:scene1/dagonmindswap.hfs → no answer found

## Globals that one player's scripts change and other scripts read

These are the candidates for sharing. Names that look per-player (speech, sound, camera, skip, sanity) probably stay local.

- `bActionMuralHanging_FirstTime`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `bActionMuralSummoning_FirstTime`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `bBroochInPlace`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `bCeremonialDiscSetIntoMural`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `bDO_ONCE`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `BEGINING_WAVE_ON`: set by one-player scripts 2 times, every-game scripts 0 times, read 1 times
- `bGreenGemSetInGreenGemStand`: set by one-player scripts 2 times, every-game scripts 1 times, read 4 times
- `bJackIsSpeaking`: set by one-player scripts 23 times, every-game scripts 0 times, read 11 times
- `bLeverPutIntoMechanism`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `bPlayerCanSeeSwimmingEvents`: set by one-player scripts 4 times, every-game scripts 1 times, read 5 times
- `bPlayerHoldingAnyHook`: set by one-player scripts 1 times, every-game scripts 0 times, read 4 times
- `bPlayerInDangerZoneCentreLogTrap`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `bPlayerInDangerZoneLogTrap`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `bPlayerInDangerZonePokingSpikes`: set by one-player scripts 2 times, every-game scripts 1 times, read 3 times
- `bPlayerInDangerZoneSpikeWall`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `bPlayerInDangerZoneSwingingSpikes`: set by one-player scripts 4 times, every-game scripts 1 times, read 4 times
- `bPlayerInWindyCliffArea`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `bPlayerJumpedDown`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `bPlayerSeenBats`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `bPlayingMusicHeavyInsanity`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `bPlayingMusicMain`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `bPlayingMusicMildInsanity`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `bPlayingMusicTempo`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `bRedGemSetInRedGemStand`: set by one-player scripts 2 times, every-game scripts 1 times, read 3 times
- `bTranslatedMap`: set by one-player scripts 1 times, every-game scripts 1 times, read 9 times
- `bZadokFade`: set by one-player scripts 4 times, every-game scripts 0 times, read 3 times; looks per-player
- `DIFF_fDevilsPointWaterStrength_MIN`: set by one-player scripts 1 times, every-game scripts 4 times, read 2 times
- `EnteredWindRoom`: set by one-player scripts 5 times, every-game scripts 0 times, read 1 times
- `nChantON`: set by one-player scripts 5 times, every-game scripts 0 times, read 1 times
- `ndo_StopWaterEffectonce`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `nPlayerInWaterArea2`: set by one-player scripts 6 times, every-game scripts 0 times, read 6 times
- `nPlayerNearWaterArea2`: set by one-player scripts 4 times, every-game scripts 0 times, read 5 times
- `nPulleyDone`: set by one-player scripts 2 times, every-game scripts 0 times, read 1 times
- `nRemoveTorchGroup`: set by one-player scripts 12 times, every-game scripts 0 times, read 1 times
- `nSceneNumber`: set by one-player scripts 2 times, every-game scripts 1 times, read 4 times
- `nTimesButtonPressed`: set by one-player scripts 1 times, every-game scripts 0 times, read 4 times
- `nTimesTeleported`: set by one-player scripts 3 times, every-game scripts 1 times, read 2 times
- `nTorchGroup`: set by one-player scripts 8 times, every-game scripts 0 times, read 1 times
- `PERSIS_bPushedRockDownHoleOnReef` (persistent, carries to later levels): set by one-player scripts 1 times, every-game scripts 1 times, read 0 times
- `SH_nAFT_1`: set by one-player scripts 1 times, every-game scripts 0 times, read 2 times
- `SH_nAFT_2`: set by one-player scripts 1 times, every-game scripts 0 times, read 2 times
- `SH_nAFT_3`: set by one-player scripts 1 times, every-game scripts 0 times, read 2 times
- `SH_nAFT_4`: set by one-player scripts 1 times, every-game scripts 0 times, read 2 times
- `SH_nAmbientCrustaceans`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `SH_nAmbientEffect`: set by one-player scripts 1 times, every-game scripts 1 times, read 4 times
- `SH_nBreathing`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times; looks per-player
- `SH_nChant1`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nChoking`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nDeep1`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nDeepOne3`: set by one-player scripts 1 times, every-game scripts 0 times, read 2 times
- `SH_nHole`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nHole_13`: set by one-player scripts 4 times, every-game scripts 0 times, read 4 times
- `SH_nHole_14`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `SH_nHole_15`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `SH_nMazeCrustaceans1`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `SH_nMazeCrustaceans2`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `SH_nPulleyNoise`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nStarfish1`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nStarfish2`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nStarfish3`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nStarfish4`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nStarfish5`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch1`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `SH_nTorch10`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch11`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch12`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch13`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch14`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch15`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch16`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch17`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch18`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch19`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch2`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `SH_nTorch20`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch21`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch22`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch23`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch24`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch25`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch26`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch27`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch28`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch29`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch3`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch30`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch31`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch32`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch33`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch34`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch35`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch36`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch37`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch38`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch39`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch4`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch40`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch41`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch42`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch45`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch46`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch5`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch6`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch7`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch8`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTorch9`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTunnelBeforeLever`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTunnelBeforeLever2`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nTunnelBeforeLever3`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nWaterfallSacrificeChamber`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `SH_nWaterfallSacrificeChamberAmbience`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nWheezing`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `SH_nWindForceDevilsPoint`: set by one-player scripts 1 times, every-game scripts 0 times, read 2 times
- `SH_nWindInTunnel`: set by one-player scripts 1 times, every-game scripts 0 times, read 3 times
- `SH_nWindInTunnel2`: set by one-player scripts 1 times, every-game scripts 0 times, read 3 times
- `SH_nWindInTunnel3`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `SH_nWindInTunnel4`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `SH_nWindPushingForce`: set by one-player scripts 1 times, every-game scripts 0 times, read 3 times
- `SH_nWindPushingForce2`: set by one-player scripts 1 times, every-game scripts 0 times, read 3 times
- `SH_nZadok_Rumble_Handle`: set by one-player scripts 4 times, every-game scripts 0 times, read 5 times; looks per-player
- `SH_ptSmallPoolOfWater`: set by one-player scripts 2 times, every-game scripts 0 times, read 1 times
- `SH_ptSwingingNoise`: set by one-player scripts 2 times, every-game scripts 0 times, read 1 times
- `UsingHandle1`: set by one-player scripts 2 times, every-game scripts 0 times, read 1 times; looks per-player
