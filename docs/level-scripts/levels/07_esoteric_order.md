# 07 Esoteric Order level scripts

Bundle `Scripts\07_esoteric_order.bat`. Made by the level script survey on 2026-12-16 from the GOG game files. `dcotemod level logic` gives the same facts for tools.

Sub-levels named here: 07_ESOTERIC_ORDER, 07_ESOTERIC_ORDER_PT2.

## Who runs what

596 scripts: 71 run in every game (level start and everything it starts), 362 run only in the game of the player who set them off (0 confirmed from the level file, 362 likely), 10 run in both ways, 123 nothing starts by name, 30 debug.

"1P" below marks a change made by a one-player script: in co-op it happens only in that player's game unless the multiplayer layer shares it. "all" means every game does it by itself.

## What co-op has to share in this level

947 changes are made by one-player scripts: 680 world state changes, 141 one-time world actions (cutscenes, animations, level changes), 126 character changes. Each is listed in the sections below with **1P**.

## Level changes

- LoadSubLevel `07_ESOTERIC_ORDER_PT2` from g:load_level/load_part_2.hfs (1P?)
- LoadLevel `08_BOAT` from g:temp/end_level.hfs (1P?)

## Object hooks

Not read yet: this level's .xbd file is not in Drive (the Drive connector stops at 10 MB). Scripts that nothing names are marked "1P?" because object hooks start them.

## Collision barriers (static physics)

- **1P** `DC_COLLAPSED_ROCK_PHYSICS` SetStaticPhysicsCollidable: 1/1 by g:crusty_attack/set_dynamite.hfs (1P?)
- `DESTRUCTABLE_PILLAR_A_1st_PICK` SetStaticPhysicsCollidable: 0/0 by s:deepone_sorc/sorc1/sorc1_check_pillars.hfs (?); 0/0 by s:deepone_sorc/sorc2/sorc2_check_pillars.hfs (?)
- `DESTRUCTABLE_PILLAR_A_2nd_PICK` SetStaticPhysicsCollidable: 0/0 by s:deepone_sorc/sorc1/sorc1_check_pillars.hfs (?); 0/0 by s:deepone_sorc/sorc2/sorc2_check_pillars.hfs (?)
- `DESTRUCTABLE_PILLAR_A_3rd_PICK` SetStaticPhysicsCollidable: 0/0 by s:deepone_sorc/sorc1/sorc1_check_pillars.hfs (?); 0/0 by s:deepone_sorc/sorc2/sorc2_check_pillars.hfs (?)
- **1P** `ESOTERIC_TUNNEL_ENTRANCE` SetStaticPhysicsCollidable: 0/0 by g:action_flame_thrower/door_is_melted.hfs (1P?); 1/1 by g:flame_marine/generate_flame_briefing.hfs (1P?); 0/0 by s:esoteric7.hfs (all)
- `ESOTERIC_WATERSIDE_ENTRANCE_BLOCK_01` SetStaticPhysicsCollidable: 0/0 by s:human/marines/grabat/grabat_convers.hfs (all)
- **1P** `FLAMER_THROWER_PHYSICS` SetStaticPhysicsCollidable: 1/1 by s:esoteric7.hfs (all); 1/1 by s:human/marines/flame_marine/flame_marine_drops_thrower.hfs (1P?)
- **1P** `PHYSICS_STARFISH_DAMAGED` SetStaticPhysicsCollidable: 1/0 by g:crusty_attack/set_dynamite.hfs (1P?); 1/0 by s:esoteric7.hfs (all)
- **1P** `PHYSICS_STARFISH_NONDAMAGED` SetStaticPhysicsCollidable: 0/0 by g:crusty_attack/set_dynamite.hfs (1P?); 0/0 by s:esoteric7.hfs (all)
- **1P** `ROCK_COLLAPSE_01` SetStaticPhysicsCollidable: 0/0 by g:smugglers_tunnels/collapse_rock_floor.hfs (1P?)
- **1P** `STOREROOM_TRAP_DOOR_HEAD_PHYSICS_01` SetStaticPhysicsCollidable: 0/0 by g:door_s:distance_check_trap.hfs (1P?); 1/1 by g:door_s:distance_check_trap.hfs (1P?)
- **1P** `TOP_OF_ROPE_01` SetStaticPhysicsCollidable: 0/0 by g:health_monitoring/monitor_flame_marine.hfs (1P?); 0/0 by g:health_monitoring/monitor_marines_on_top.hfs (1P?); 0/0 by s:human/marines/flame_marine/flame_marine_takes_up_position.hfs (all+1P)
- **1P** `WINE_CELLAR_DOORS_PHYSICS` SetStaticPhysicsCollidable: 0/0 by g:crusty_attack/set_dynamite.hfs (1P?); 0/0 by s:esoteric7.hfs (all)
- **1P** `WORSHIP_PIT_LID` SetStaticPhysicsCollidable: 1/1 by g:ceremony/close_lid.hfs (1P?); 0/0 by g:mackey/mackey_monitors_room.hfs (1P?); 1/1 by g:winchroom/close_lid.hfs (1P?); 0/0 by g:winchroom/lift_lid.hfs (1P?)
- **1P** `WORSHIP_PIT_LID_PICKMESH` SetStaticPhysicsCollidable: 1/1 by g:ceremony/close_lid.hfs (1P?); 0/0 by g:mackey/mackey_monitors_room.hfs (1P?)
- **1P** `WORSHIP_PIT_LID_RAISED` SetStaticPhysicsCollidable: 1/1 by g:mackey/mackey_monitors_room.hfs (1P?)
- **1P** `WORSHIP_PIT_LID_RAISED_PICKMESH` SetStaticPhysicsCollidable: 1/1 by g:mackey/mackey_monitors_room.hfs (1P?)
- **1P** `WORSHIP_ROOM_LID_CLOSED_INNER` SetStaticPhysicsCollidable: 1/1 by g:ceremony/close_lid.hfs (1P?); 0/0 by g:mackey/mackey_monitors_room.hfs (1P?)

## Triggers

- **1P** `01_FLAME_PAUSE` EnablePlanarTrigger: 0 by g:flame_marine/pausing_flame_marine/stop_player_waiting_01.hfs (1P?); 1 by s:human/marines/flame_marine/flame_marine_briefs_player.hfs (?)
- **1P** `02_FLAME_PAUSE` EnablePlanarTrigger: 0 by g:flame_marine/pausing_flame_marine/stop_player_waiting_01.hfs (1P?); 1 by s:human/marines/flame_marine/flame_marine_briefs_player.hfs (?)
- **1P** `03_FLAME_PAUSE` EnablePlanarTrigger: 0 by g:flame_marine/pausing_flame_marine/stop_player_waiting_01.hfs (1P?); 1 by s:human/marines/flame_marine/flame_marine_briefs_player.hfs (?)
- **1P** `04_FLAME_PAUSE` EnablePlanarTrigger: 0 by g:flame_marine/pausing_flame_marine/stop_player_waiting_01.hfs (1P?); 1 by s:human/marines/flame_marine/flame_marine_briefs_player.hfs (?)
- **1P** `ACTIVATE_ENTRANCE_BALANCED` EnablePlanarTrigger: 0 by g:loading_s:character_loading/hybrid/balancing/load_balanced_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_all_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_reset_all_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/deactivate_all_entrance_hybrids.hfs (1P?)
- **1P** `ACTIVATE_MACKEY` EnablePlanarTrigger: 0 by g:door_s:open_lucas_mackey_cell.hfs (1P?)
- **1P** `ADD_RAMONA_TO_MUTTERING` EnablePlanarTrigger: 0 by g:muttering_voices/smugglers_path/add_ramona_to_muttering.hfs (1P?)
- **1P** `BALCONY_DEACTIVATE_HYB` EnablePlanarTrigger: 1 by g:loading_s:character_loading/hybrid/balancing/load_balanced_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_all_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_reset_all_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/deactivate_all_entrance_hybrids.hfs (1P?)
- **1P** `BE_CAREFUL` EnablePlanarTrigger: 0 by g:action_nodes/corr/player_should_be_careful.hfs (1P?)
- **1P** `BOULDER_ATTACK_GEN` EnablePlanarTrigger: 1 by s:human/mackey/mackey_follows_player.hfs (1P?)
- **1P** `CLOSE_LID` EnablePlanarTrigger: 0 by g:ceremony/close_lid.hfs (1P?); 0 by g:winchroom/close_lid.hfs (1P?); 1 by g:winchroom/lift_lid.hfs (1P?)
- **1P** `CLOSE_SHRINE_DOOR` EnablePlanarTrigger: 0 by g:ceremony/close_shrine_door.hfs (1P?)
- **1P** `COLLAPSE_ICE_1` EnablePlanarTrigger: 0 by g:ice/crack_ice/crack_first_ice.hfs (1P?)
- **1P** `COLLAPSE_ICE_2` EnablePlanarTrigger: 0 by g:ice/crack_ice/crack_second_ice.hfs (1P?)
- **1P** `COLLAPSE_ICE_3` EnablePlanarTrigger: 0 by g:ice/crack_ice/crack_third_ice.hfs (1P?)
- **1P** `COLLAPSE_ROCKS` EnablePlanarTrigger: 0 by g:smugglers_tunnels/collapse_rock_floor.hfs (1P?)
- **1P** `CORR_TO_PORTAL_FORCE_TRIG` EnablePlanarTrigger: 0 by g:door_s:action_lower_mural_door.hfs (1P?); 0 by g:door_s:action_upper_mural_door.hfs (1P?)
- **1P** `DYNAMITE_ATTACK_GEN` EnablePlanarTrigger: 1 by s:human/mackey/mackey_follows_player.hfs (1P?)
- **1P** `ENTRANCE_ACTIVATE_ALL_WELL` EnablePlanarTrigger: 0 by g:loading_s:character_loading/hybrid/balancing/load_balanced_well_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/wellhybrids/activate_all_well_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/wellhybrids/deactivate_all_well_hybrids.hfs (1P?)
- **1P** `ENTRANCE_DEACTIVATE_ALL_WELL` EnablePlanarTrigger: 1 by g:loading_s:character_loading/hybrid/balancing/load_balanced_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/balancing/load_balanced_well_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_all_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_reset_all_entrance_hybrids.hfs (1P?) (+3 more)
- **1P** `ENTRY_HALL_BALC_RESPAWN_LOWER_HYB` EnablePlanarTrigger: 0 by g:loading_s:respawning/increase_hybs/increase_hybrids.hfs (1P?); 0 by g:loading_s:respawning/respawn_entrance_hybs/respawn_entrance_hybs.hfs (1P?)
- **1P** `FIRST_MARSH_MINDSWAP` EnablePlanarTrigger: 1 by g:mindswaps/marsh_praying/activate_marsh_swap_trigger.hfs (1P?); 0 by g:mindswaps/marsh_praying/play_marsh_praying_01.hfs (1P?)
- **1P** `FLAMETHROWER_MARINE_BRIEFS` EnablePlanarTrigger: 0 by g:flame_marine/generate_flame_briefing.hfs (1P?)
- **1P** `FLAME_MARINE_RETREATS` EnablePlanarTrigger: 0 by g:flame_marine/flame_marine_retreats.hfs (1P?)
- `GRAB_BRIEFS_PLAYER` EnablePlanarTrigger: 0 by g:grabat/grabat_follow.hfs (all)
- **1P** `HIDE1` EnablePlanarTrigger: 1 by g:crusty_attack/set_dynamite.hfs (1P?); 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `HIDE2` EnablePlanarTrigger: 1 by g:crusty_attack/set_dynamite.hfs (1P?); 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- `HILLHYBRID_RE_USE` EnablePlanarTrigger: 0 by g:loading_s:character_loading/hybrid/entrancehybrids/re_use_entrance_hybrid_models.hfs (all)
- `INCREASE_HYBRID3_VIS_RANGE` EnablePlanarTrigger: 0 by s:hybrids/entrancehybrids/entrancehybrid3/entrancehybrid3decreasevrange.hfs (?); 0 by s:hybrids/entrancehybrids/entrancehybrid3/entrancehybrid3increasevrange.hfs (?); 0 by s:hybrids/entrancehybrids/entrancehybrid4/entrancehybrid4increasevrange.hfs (?)
- `INCREASE_HYBRID4_VIS_RANGE` EnablePlanarTrigger: 0 by s:hybrids/entrancehybrids/entrancehybrid3/entrancehybrid3decreasevrange.hfs (?); 0 by s:hybrids/entrancehybrids/entrancehybrid3/entrancehybrid3increasevrange.hfs (?); 0 by s:hybrids/entrancehybrids/entrancehybrid4/entrancehybrid4increasevrange.hfs (?)
- **1P** `INCREASE_WIND1` EnablePlanarTrigger: 0 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `INCREASE_WIND2` EnablePlanarTrigger: 0 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `INCREASE_WIND3` EnablePlanarTrigger: 0 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `INTERUPT_CEREMONY` EnablePlanarTrigger: 0 by g:ceremony/interupt_ceremony.hfs (1P?)
- **1P** `JOSIAH_HITTABLE` EnablePlanarTrigger: 0 by g:josiahbentley/_old/josiah_monitors_dist.hfs (1P?); 0 by g:josiahbentley/_old/monitor_josiah_health.hfs (1P?)
- **1P** `JOSIAH_LURED` EnablePlanarTrigger: 1 by g:josiahbentley/_old/_josiah_returns_fast.hfs (1P?); 0 by g:josiahbentley/_old/_josiah_returns_fast.hfs (1P?); 0 by g:josiahbentley/_old/generatejosiahluredout.hfs (1P?); 1 by g:josiahbentley/_old/josiah_monitors_dist.hfs (1P?) (+6 more)
- **1P** `JOSIAH_LURED_01` EnablePlanarTrigger: 0 by g:josiahbentley/_old/generatejosiahluredout.hfs (1P?); 1 by g:josiahbentley/_old/josiah_monitors_dist.hfs (1P?); 0 by g:josiahbentley/_old/josiah_monitors_dist.hfs (1P?); 0 by g:josiahbentley/_old/monitor_josiah_health.hfs (1P?) (+3 more)
- **1P** `JOSIAH_LURED_02` EnablePlanarTrigger: 0 by g:josiahbentley/_old/generatejosiahluredout.hfs (1P?); 1 by g:josiahbentley/_old/josiah_monitors_dist.hfs (1P?); 0 by g:josiahbentley/_old/josiah_monitors_dist.hfs (1P?); 0 by g:josiahbentley/_old/monitor_josiah_health.hfs (1P?) (+3 more)
- **1P** `JOSIAH_PASS_FUDGE` EnablePlanarTrigger: 1 by g:josiahbentley/_old/generatejosiahluredout.hfs (1P?); 0 by g:josiahbentley/_old/josiah_monitors_dist.hfs (1P?); 0 by g:josiahbentley/_old/josiah_not_hittable.hfs (1P?); 0 by g:josiahbentley/_old/monitor_josiah_health.hfs (1P?) (+1 more)
- **1P** `LAUNCH_JOSIAH_MINDSWAP2` EnablePlanarTrigger: 0 by g:action_flame_thrower/launch_josiah_pov1.hfs (1P?)
- **1P** `LAUNCH_JOSIAH_MINDSWAPS` EnablePlanarTrigger: 0 by g:action_flame_thrower/launch_josiah_pov.hfs (1P?)
- **1P** `LEFT_PILLAR_SAFE_LEFT` EnablePlanarTrigger: 0 by g:ceremony/monitor_sorcs.hfs (1P?); 0 by g:ceremony/player_behind_left_pillar.hfs (1P?); 0 by g:ceremony/player_in_left_safe_zone.hfs (1P?); 0 by g:ceremony/player_not_behind_left_pillar.hfs (1P?)
- **1P** `LEFT_PILLAR_SAFE_RIGHT` EnablePlanarTrigger: 0 by g:ceremony/monitor_sorcs.hfs (1P?); 0 by g:ceremony/player_behind_left_pillar.hfs (1P?); 0 by g:ceremony/player_in_left_safe_zone.hfs (1P?); 0 by g:ceremony/player_not_behind_left_pillar.hfs (1P?)
- **1P** `LUCAS_TALKS` EnablePlanarTrigger: 1 by g:josiahbentley/_old/monitor_josiah_health.hfs (1P?); 0 by g:mackey/release_mackey.hfs (1P?); 1 by s:esoteric7.hfs (all); 0 by s:esoteric7.hfs (all)
- **1P** `MOUTH_OF_ICE` EnablePlanarTrigger: 1 by g:flame_marine/generate_flame_briefing.hfs (1P?)
- **1P** `PLAYER_ATTACKED_BY_CRUST` EnablePlanarTrigger: 0 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by g:josiahbentley/_old/monitor_josiah_health.hfs (1P?); 1 by s:esoteric7.hfs (all); 0 by s:esoteric7.hfs (all)
- **1P** `PLAYPOSITIONAL_GUNFIRE` EnablePlanarTrigger: 0 by g:battle_sounds/playpositional_battle_noises.hfs (1P?)
- **1P** `PRE_ENTRY_ACTIVATE_HYB` EnablePlanarTrigger: 0 by g:loading_s:character_loading/hybrid/balancing/load_balanced_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_all_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_reset_all_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/deactivate_all_entrance_hybrids.hfs (1P?)
- **1P** `RAMONA_CUTSCENE_PLAY` EnablePlanarTrigger: 0 by g:ramona_insanity/ramona_play_scare.hfs (1P?)
- **1P** `RELEASE_FLAME_MARINE_ZONE` EnablePlanarTrigger: 0 by g:flame_marine/release_flame_marine_zone.hfs (1P?)
- **1P** `REMOVE_RAMONA_FROM_MUTTERING` EnablePlanarTrigger: 0 by g:muttering_voices/smugglers_path/remove_ramona_from_muttering.hfs (1P?)
- **1P** `RIGHT_PILLAR_SAFE_LEFT` EnablePlanarTrigger: 0 by g:ceremony/monitor_sorcs.hfs (1P?); 0 by g:ceremony/player_behind_right_pillar.hfs (1P?); 0 by g:ceremony/player_in_right_safe_zone.hfs (1P?); 0 by g:ceremony/player_not_behind_right_pillar.hfs (1P?)
- **1P** `RIGHT_PILLAR_SAFE_RIGHT` EnablePlanarTrigger: 0 by g:ceremony/monitor_sorcs.hfs (1P?); 0 by g:ceremony/player_behind_right_pillar.hfs (1P?); 0 by g:ceremony/player_in_right_safe_zone.hfs (1P?); 0 by g:ceremony/player_not_behind_right_pillar.hfs (1P?)
- **1P** `RUSHING_WATER` EnablePlanarTrigger: 0 by g:ceremony/hear_rushing_water.hfs (1P?)
- **1P** `SAFE_ROOM_FORCE_FIELD` EnablePlanarTrigger: 0 by g:door_s:action_lower_mural_door.hfs (1P?); 0 by g:door_s:action_upper_mural_door.hfs (1P?)
- **1P** `SECOND_MARSH_MINDSWAP` EnablePlanarTrigger: 1 by g:mindswaps/marsh_praying/activate_marsh_swap_trigger_02.hfs (1P?); 0 by g:mindswaps/marsh_praying/play_marsh_praying_02.hfs (1P?)
- **1P** `SECRET_PASS_SAY` EnablePlanarTrigger: 0 by g:action_nodes/corr/secret_pass_say.hfs (1P?)
- **1P** `STAIRS_ACTIVATE_ALL_WELL` EnablePlanarTrigger: 0 by g:loading_s:character_loading/hybrid/balancing/load_balanced_well_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/wellhybrids/activate_all_well_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/wellhybrids/deactivate_all_well_hybrids.hfs (1P?)
- **1P** `STAIRS_DEACTIVATE_ENTRANCE_HYB` EnablePlanarTrigger: 1 by g:loading_s:character_loading/hybrid/balancing/load_balanced_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_all_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_reset_all_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/deactivate_all_entrance_hybrids.hfs (1P?)
- **1P** `START_HILL_HYBRIRDS` EnablePlanarTrigger: 0 by g:hillhybrids/generatehillhybridattack.hfs (1P?)
- **1P** `START_JOSIAH_BUILDUP_MUSIC` EnablePlanarTrigger: 0 by g:josiahbentley/sound/start_overlay.hfs (1P?)
- **1P** `STOP_EXPLOSION_FIRES` EnablePlanarTrigger: 0 by g:crusty_attack/stop_part2_fire.hfs (1P?)
- **1P** `STORE_ROOM_ACTIVATE_ENT` EnablePlanarTrigger: 0 by g:loading_s:character_loading/hybrid/balancing/load_balanced_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_all_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_reset_all_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/deactivate_all_entrance_hybrids.hfs (1P?)
- **1P** `STORE_ROOM_DEACTIVATE_ENT` EnablePlanarTrigger: 1 by g:loading_s:character_loading/hybrid/balancing/load_balanced_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_all_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_reset_all_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/deactivate_all_entrance_hybrids.hfs (1P?)
- **1P** `TEMP_DYNAMITE_SET` EnablePlanarTrigger: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `TEMP_OPEN_DOOR1` EnablePlanarTrigger: 0 by g:temp/temp_open_door1.hfs (1P?)
- **1P** `TOP_OF_STAIRS_DEACTIVATE_ENT` EnablePlanarTrigger: 1 by g:loading_s:character_loading/hybrid/balancing/load_balanced_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_all_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_reset_all_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/deactivate_all_entrance_hybrids.hfs (1P?)
- **1P** `TRAPDOOR_CORR_FORCE_FIELD` EnablePlanarTrigger: 0 by g:door_s:action_lower_mural_door.hfs (1P?); 0 by g:door_s:action_upper_mural_door.hfs (1P?)
- **1P** `TRAPDOOR_DOOR_ACTIVATE_ALL_ENTRANCE` EnablePlanarTrigger: 0 by g:loading_s:character_loading/hybrid/balancing/load_balanced_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_all_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_reset_all_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/deactivate_all_entrance_hybrids.hfs (1P?)
- **1P** `TRAP_DOOR_DEACTIVATE_WELL_01` EnablePlanarTrigger: 1 by g:loading_s:character_loading/hybrid/balancing/load_balanced_well_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/wellhybrids/activate_all_well_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/wellhybrids/deactivate_all_well_hybrids.hfs (1P?)
- **1P** `TRAP_DOOR_DEACTIVATE_WELL_02` EnablePlanarTrigger: 1 by g:loading_s:character_loading/hybrid/balancing/load_balanced_well_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/wellhybrids/activate_all_well_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/wellhybrids/deactivate_all_well_hybrids.hfs (1P?)
- **1P** `WELL_ACTIVATE_ALL_WELL` EnablePlanarTrigger: 0 by g:loading_s:character_loading/hybrid/balancing/load_balanced_well_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/wellhybrids/activate_all_well_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/wellhybrids/deactivate_all_well_hybrids.hfs (1P?)
- **1P** `WELL_DEACTIVATE_ALL_ENT` EnablePlanarTrigger: 1 by g:loading_s:character_loading/hybrid/balancing/load_balanced_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_all_entrance_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_reset_all_entrance_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/deactivate_all_entrance_hybrids.hfs (1P?)
- **1P** `WELL_DEACTIVATE_ALL_WELL` EnablePlanarTrigger: 0 by g:loading_s:character_loading/hybrid/balancing/load_balanced_well_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/balancing/load_balanced_well_hybrids.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/wellhybrids/activate_all_well_hybrids.hfs (1P?); 1 by g:loading_s:character_loading/hybrid/wellhybrids/activate_all_well_hybrids.hfs (1P?) (+2 more)
- **1P** `WELL_ROOM_UPPER_CORR_FORCE` EnablePlanarTrigger: 0 by g:door_s:action_lower_mural_door.hfs (1P?); 0 by g:door_s:action_upper_mural_door.hfs (1P?)
- **1P** `WINCH_ROOM_SPAWN_EXTRA_HYBRIDS` EnablePlanarTrigger: 0 by g:loading_s:respawning/increase_hybs/increase_hybrids.hfs (1P?); 0 by g:loading_s:respawning/spawn_winch_hyb/spawn_winch_hybrids.hfs (1P?)
- **1P** `WINE_CELLAR_ATTACK_GEN` EnablePlanarTrigger: 1 by s:human/mackey/mackey_follows_player.hfs (1P?)
- **1P** `ACTIVATE_RAMONA_SHOCK` EnableCylinderTrigger: 0 by g:ramona_insanity/play_ramona_camera_glide.hfs (1P?)
- **1P** `BARREL1_DAMAGE` EnableCylinderTrigger: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?)
- **1P** `BARREL2_DAMAGE` EnableCylinderTrigger: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?)
- **1P** `BARREL3_DAMAGE` EnableCylinderTrigger: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?)
- **1P** `BARREL4_DAMAGE` EnableCylinderTrigger: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?)
- **1P** `BARREL5_DAMAGE` EnableCylinderTrigger: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?)
- **1P** `BARREL6_DAMAGE` EnableCylinderTrigger: 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?)
- **1P** `BARREL7_DAMAGE` EnableCylinderTrigger: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?)
- **1P** `BARREL9_DAMAGE` EnableCylinderTrigger: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?)
- **1P** `BOOKCASE_HINT` EnableCylinderTrigger: 0 by g:door_s:open_secret_door.hfs (1P?); 0 by g:hints/bookcase_hint.hfs (1P?)
- **1P** `BURNING_JOSIAH` EnableCylinderTrigger: 1 by s:josiah/josiah_burn.hfs (1P?)
- **1P** `CENTRAL_GRATE_KNEEL` EnableCylinderTrigger: 1 by g:action_nodes/ceremony/activate_ceremony_action_nodes.hfs (1P?); 1 by g:ceremony/press_cthulhu_button.hfs (1P?); 1 by g:ceremony/press_dagon_button.hfs (1P?); 1 by g:ceremony/press_hydra_button.hfs (1P?)
- **1P** `COLLAPSE_CENTRAL_ICE` EnableCylinderTrigger: 0 by g:ice/crack_ice/crack_second_ice.hfs (1P?)
- **1P** `LEFT_DAGON_GRATE_KNEEL` EnableCylinderTrigger: 1 by g:action_nodes/ceremony/activate_ceremony_action_nodes.hfs (1P?); 1 by g:ceremony/press_cthulhu_button.hfs (1P?); 1 by g:ceremony/press_dagon_button.hfs (1P?); 1 by g:ceremony/press_hydra_button.hfs (1P?)
- **1P** `LEFT_PILLAR` EnableCylinderTrigger: 1 by g:ceremony/activate_pillar_cyl_trig.hfs (1P?); 0 by g:ceremony/deactivate_pillar_cyl_trig.hfs (1P?); 1 by g:ceremony/deactivate_pillar_cyl_trig.hfs (1P?); 0 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `MOVE_ONTO_SCENE_3` EnableCylinderTrigger: 1 by s:esoteric7.hfs (all); 0 by s:human/marines/grabat/grabat_climb_down_ladder.hfs (all+1P); 1 by s:human/marines/grabat/grabat_convers.hfs (all)
- **1P** `RIGHT_HYDRA_GRATE_KNEEL` EnableCylinderTrigger: 1 by g:action_nodes/ceremony/activate_ceremony_action_nodes.hfs (1P?); 1 by g:ceremony/press_cthulhu_button.hfs (1P?); 1 by g:ceremony/press_dagon_button.hfs (1P?); 1 by g:ceremony/press_hydra_button.hfs (1P?)
- **1P** `RIGHT_PILLAR` EnableCylinderTrigger: 1 by g:ceremony/activate_pillar_cyl_trig.hfs (1P?); 0 by g:ceremony/deactivate_pillar_cyl_trig.hfs (1P?); 1 by g:ceremony/deactivate_pillar_cyl_trig.hfs (1P?); 0 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `START_MARINES_ATTACK_CRAWLING` EnableCylinderTrigger: 1 by g:grabat/player_on_first_block.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `CARTER_FALLING` EnableVisibilityTrigger: 0 by g:insanity/carter_dies_hit/carter_sanity_hit.hfs (1P?); 1 by s:human/marines/grabat/grabat_climb_down_ladder.hfs (all+1P); 0 by s:human/marines/grabat/grabat_climb_down_ladder.hfs (all+1P)
- **1P** `FAR_HYBRID_GO_MENTAL` EnableVisibilityTrigger: 0 by g:mackey/vis_trigger_madness.hfs (1P?); 1 by g:mackey/vis_trigger_madness.hfs (1P?)
- **1P** `LEFT_PILLAR_BASE` EnableShootTrigger: 0 by g:ceremony/shoot_triggers/check_left_pillar.hfs (1P?)
- **1P** `LEFT_PILLAR_BOTTOM` EnableShootTrigger: 0 by g:ceremony/shoot_triggers/check_left_pillar.hfs (1P?)
- **1P** `LEFT_PILLAR_MIDDLE` EnableShootTrigger: 0 by g:ceremony/shoot_triggers/check_left_pillar.hfs (1P?)
- **1P** `LEFT_PILLAR_TOP` EnableShootTrigger: 0 by g:ceremony/shoot_triggers/check_left_pillar.hfs (1P?)
- **1P** `RIGHT_PILLAR_BASE` EnableShootTrigger: 0 by g:ceremony/shoot_triggers/check_right_pillar.hfs (1P?)
- **1P** `RIGHT_PILLAR_BOTTOM` EnableShootTrigger: 0 by g:ceremony/shoot_triggers/check_right_pillar.hfs (1P?)
- **1P** `RIGHT_PILLAR_MIDDLE` EnableShootTrigger: 0 by g:ceremony/shoot_triggers/check_right_pillar.hfs (1P?)
- **1P** `RIGHT_PILLAR_TOP` EnableShootTrigger: 0 by g:ceremony/shoot_triggers/check_right_pillar.hfs (1P?)

## Action nodes (things the player can use)

- **1P** `ACTION_EMPTY_SAFE` EnableActionNode: 1 by g:safe/open_eso_safe.hfs (1P?)
- **1P** `ACTION_PORTAL` EnableActionNode: 0 by g:portal_room/action_portal.hfs (1P?); 1 by g:portal_room/action_portal.hfs (1P?)
- **1P** `ACTION_SAFE` EnableActionNode: 0 by g:pickups/jack_picks_up_diary.hfs (1P?)
- **1P** `BACK_DOOR_ACTION` EnableActionNode: 0 by g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?)
- **1P** `BOOKSHELF_01` EnableActionNode: 0 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?); 1 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?)
- **1P** `BOOKSHELF_02` EnableActionNode: 0 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?); 1 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?)
- **1P** `BOOKSHELF_03` EnableActionNode: 0 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?); 1 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?)
- **1P** `BOOKSHELF_04` EnableActionNode: 0 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?); 1 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?)
- **1P** `BOOKSHELF_05` EnableActionNode: 0 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?); 1 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?)
- **1P** `BOOKSHELF_06` EnableActionNode: 0 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?); 1 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?)
- **1P** `BOOKSHELF_07` EnableActionNode: 0 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?); 1 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?)
- **1P** `BOOKSHELF_08` EnableActionNode: 0 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?); 1 by g:action_nodes/meeting_room/player_actions_bookshelves.hfs (1P?)
- **1P** `BOTTOM_OF_ROPE` EnableActionNode: 1 by g:grabat/player_on_first_block.hfs (1P?)
- **1P** `BROKEN_SYMBOLS` EnableActionNode: 1 by g:action_nodes/ceremony/activate_ceremony_action_nodes.hfs (1P?); 0 by g:action_nodes/ceremony/use_book_of_dagon_symbols_mural.hfs (1P?); 1 by g:action_nodes/ceremony/use_book_of_dagon_symbols_mural.hfs (1P?)
- **1P** `CER_MURAL` EnableActionNode: 1 by g:action_nodes/ceremony/activate_ceremony_action_nodes.hfs (1P?); 0 by g:action_nodes/ceremony/use_book_of_dagon_ceremony_mural.hfs (1P?); 1 by g:action_nodes/ceremony/use_book_of_dagon_ceremony_mural.hfs (1P?)
- **1P** `CHANTS` EnableActionNode: 0 by g:mackey/mackey_monitors_room.hfs (1P?)
- **1P** `CTHULHU_STATUE` EnableActionNode: 1 by g:action_nodes/ceremony/activate_ceremony_action_nodes.hfs (1P?)
- **1P** `DAGON_STATUE` EnableActionNode: 1 by g:action_nodes/ceremony/activate_ceremony_action_nodes.hfs (1P?)
- **1P** `EXPLODING_BARREL` EnableActionNode: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `FLAME_ACTION_NODE` EnableActionNode: 0 by g:action_flame_thrower/deactivate_flame_reach.hfs (1P?); 0 by g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?); 1 by g:action_flame_thrower/player_release_flame_thrower.hfs (1P?); 1 by g:action_flame_thrower/reactivate_flame_reach.hfs (1P?) (+2 more)
- **1P** `FLOWER_BED_01` EnableActionNode: 0 by g:action_nodes/green_house/action_flower_beds.hfs (1P?); 1 by g:action_nodes/green_house/action_flower_beds.hfs (1P?)
- **1P** `FLOWER_BED_02` EnableActionNode: 0 by g:action_nodes/green_house/action_flower_beds.hfs (1P?); 1 by g:action_nodes/green_house/action_flower_beds.hfs (1P?)
- **1P** `FLOWER_BED_03` EnableActionNode: 0 by g:action_nodes/green_house/action_flower_beds.hfs (1P?); 1 by g:action_nodes/green_house/action_flower_beds.hfs (1P?)
- **1P** `FLOWER_BED_04` EnableActionNode: 0 by g:action_nodes/green_house/action_flower_beds.hfs (1P?); 1 by g:action_nodes/green_house/action_flower_beds.hfs (1P?)
- **1P** `HYDRA_STATUE` EnableActionNode: 1 by g:action_nodes/ceremony/activate_ceremony_action_nodes.hfs (1P?)
- **1P** `JOSIAH_DEAD_BODY` EnableActionNode: 1 by s:josiah/josiah_burn.hfs (1P?)
- **1P** `LECTURN_BOOK` EnableActionNode: 1 by g:pickups/picked_up_cell_key.hfs (1P?)
- **1P** `LEFT_CROUCH_CHECK` EnableActionNode: 0 by g:ceremony/kneeling/action_left_grate.hfs (1P?); 1 by g:ceremony/kneeling/player_kneeling_left.hfs (1P?); 0 by g:ceremony/kneeling/player_kneeling_left.hfs (1P?); 0 by g:ceremony/kneeling/stop_left_crouch_monitor.hfs (1P?)
- **1P** `LEFT_STATUE` EnableActionNode: 0 by g:action_nodes/green_house/action_statues.hfs (1P?); 1 by g:action_nodes/green_house/action_statues.hfs (1P?)
- **1P** `LOWER_MURAL_EXT` EnableActionNode: 0 by g:action_nodes/plaques/use_book_of_dagon_on_doors.hfs (1P?); 1 by g:action_nodes/plaques/use_book_of_dagon_on_doors.hfs (1P?); 0 by g:door_s:action_lower_mural_door.hfs (1P?); 1 by g:door_s:action_lower_mural_door.hfs (1P?) (+2 more)
- **1P** `LOWER_MURAL_EXT_PLAQUE` EnableActionNode: 0 by g:action_nodes/plaques/use_book_of_dagon_plaque.hfs (1P?); 1 by g:action_nodes/plaques/use_book_of_dagon_plaque.hfs (1P?)
- **1P** `LOWER_MURAL_INT` EnableActionNode: 0 by g:action_nodes/plaques/use_book_of_dagon_on_doors.hfs (1P?); 1 by g:action_nodes/plaques/use_book_of_dagon_on_doors.hfs (1P?); 0 by g:door_s:action_lower_mural_door.hfs (1P?); 1 by g:door_s:action_lower_mural_door.hfs (1P?) (+2 more)
- **1P** `LOWER_MURAL_INT_PLAQUE` EnableActionNode: 0 by g:action_nodes/plaques/use_book_of_dagon_plaque.hfs (1P?); 1 by g:action_nodes/plaques/use_book_of_dagon_plaque.hfs (1P?)
- **1P** `MIDDLE_CROUCH_CHECK` EnableActionNode: 0 by g:ceremony/kneeling/action_central_grate.hfs (1P?); 1 by g:ceremony/kneeling/player_kneeling_middle.hfs (1P?); 0 by g:ceremony/kneeling/player_kneeling_middle.hfs (1P?); 0 by g:ceremony/kneeling/stop_middle_crouch_monitor.hfs (1P?)
- **1P** `OFFICE_MURAL` EnableActionNode: 0 by g:pickups/translate_mural.hfs (1P?); 0 by g:pickups/translate_title.hfs (1P?); 1 by g:pickups/translate_title.hfs (1P?)
- **1P** `PLAY_WINCH_ANIM` EnableActionNode: 0 by g:mackey/mackey_monitors_room.hfs (1P?); 0 by g:winchroom/play_winch_anim.hfs (1P?); 1 by g:winchroom/play_winch_anim.hfs (1P?); 0 by g:winchroom/play_winch_arm_anim.hfs (1P?) (+2 more)
- **1P** `PUSH_BOOK_SHELF` EnableActionNode: 0 by g:action_nodes/meeting_room/player_pushs_bookcase.hfs (1P?)
- **1P** `RIGHT_CROUCH_CHECK` EnableActionNode: 0 by g:ceremony/kneeling/action_right_grate.hfs (1P?); 1 by g:ceremony/kneeling/player_kneeling_right.hfs (1P?); 0 by g:ceremony/kneeling/player_kneeling_right.hfs (1P?); 0 by g:ceremony/kneeling/stop_right_crouch_monitor.hfs (1P?)
- **1P** `RIGHT_STATUE` EnableActionNode: 0 by g:action_nodes/green_house/action_statues.hfs (1P?); 1 by g:action_nodes/green_house/action_statues.hfs (1P?)
- **1P** `SAFE_TABLE` EnableActionNode: 1 by g:pickups/pickup_knife.hfs (1P?)
- **1P** `SEALED_DOOR_02` EnableActionNode: 1 by g:action_nodes/ceremony/activate_ceremony_action_nodes.hfs (1P?); 0 by g:ceremony/press_cthulhu_button.hfs (1P?); 0 by g:ceremony/press_dagon_button.hfs (1P?); 0 by g:ceremony/press_hydra_button.hfs (1P?)
- **1P** `SECRET_DOOR_NO_HANDLE` EnableActionNode: 1 by g:door_s:close_secret_door.hfs (1P?); 0 by g:door_s:open_secret_door.hfs (1P?)
- **1P** `SHATTER_01` EnableActionNode: 0 by g:action_nodes/glass_shatter/shatter_01.hfs (1P?)
- **1P** `SHATTER_04` EnableActionNode: 0 by g:action_nodes/glass_shatter/shatter_04.hfs (1P?)
- **1P** `SHATTER_FAKE` EnableActionNode: 0 by g:action_nodes/glass_shatter/shatter_01_fake.hfs (1P?)
- **1P** `STAR_DOOR` EnableActionNode: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `TEST_TEST_TEST` EnableActionNode: 0 by g:temp/action_test.hfs (1P?); 1 by g:temp/release.hfs (1P?)
- **1P** `TRANSLATE_CEREMONY_TABLET` EnableActionNode: 0 by g:ceremony/action_ceremony_tablet.hfs (1P?); 1 by g:ceremony/action_ceremony_tablet.hfs (1P?); 1 by g:ceremony/monitor_sorcs.hfs (1P?); 0 by g:ceremony/translate_ceremony_tablet.hfs (1P?) (+1 more)
- **1P** `TRAPDOOR_LOCKED` EnableActionNode: 0 by g:door_s:action_locked_trap_door.hfs (1P?); 1 by g:door_s:action_locked_trap_door.hfs (1P?); 0 by g:door_s:activate_trapdoor_reach.hfs (1P?); 1 by g:door_s:deactivate_trapdoor_reach.hfs (1P?)
- **1P** `UPPER_MURAL_EXT` EnableActionNode: 0 by g:action_nodes/plaques/use_book_of_dagon_on_doors.hfs (1P?); 1 by g:action_nodes/plaques/use_book_of_dagon_on_doors.hfs (1P?); 0 by g:door_s:action_lower_mural_door.hfs (1P?); 1 by g:door_s:action_lower_mural_door.hfs (1P?) (+2 more)
- **1P** `UPPER_MURAL_EXT_PLAQUE` EnableActionNode: 0 by g:action_nodes/plaques/use_book_of_dagon_plaque.hfs (1P?); 1 by g:action_nodes/plaques/use_book_of_dagon_plaque.hfs (1P?)
- **1P** `UPPER_MURAL_INT` EnableActionNode: 0 by g:action_nodes/plaques/use_book_of_dagon_on_doors.hfs (1P?); 1 by g:action_nodes/plaques/use_book_of_dagon_on_doors.hfs (1P?); 0 by g:door_s:action_lower_mural_door.hfs (1P?); 1 by g:door_s:action_lower_mural_door.hfs (1P?) (+2 more)
- **1P** `UPPER_MURAL_INT_PLAQUE` EnableActionNode: 0 by g:action_nodes/plaques/use_book_of_dagon_plaque.hfs (1P?); 1 by g:action_nodes/plaques/use_book_of_dagon_plaque.hfs (1P?)
- **1P** `$szVar763` EnableActionNodePlayerAction: 0 by g:mackey/use_dynamite_on_cells.hfs (1P?); 1 by g:mackey/use_dynamite_on_cells.hfs (1P?); 0 by g:mackey/use_keys_on_cells.hfs (1P?); 1 by g:mackey/use_keys_on_cells.hfs (1P?)
- **1P** `$szVar764` EnableActionNodePlayerAction: 0 by g:action_nodes/tunnels/use_dynamite_on_mackey_door.hfs (1P?); 1 by g:action_nodes/tunnels/use_dynamite_on_mackey_door.hfs (1P?)
- **1P** `CER_MURAL` EnableActionNodePlayerAction: 0 by g:action_nodes/ceremony/action_ceremony_mural.hfs (1P?); 1 by g:action_nodes/ceremony/action_ceremony_mural.hfs (1P?)
- **1P** `COLLAPSED_ROCK` EnableActionNodePlayerAction: 0 by g:action_nodes/tunnels/use_dynamite_on_collapsed_tun.hfs (1P?); 1 by g:action_nodes/tunnels/use_dynamite_on_collapsed_tun.hfs (1P?); 1 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `DEAD_MARINE` EnableActionNodePlayerAction: 0 by g:action_nodes/tunnels/use_dynamite_on_dead_marine.hfs (1P?); 1 by g:action_nodes/tunnels/use_dynamite_on_dead_marine.hfs (1P?)
- **1P** `JOSIAH_DEAD_BODY` EnableActionNodePlayerAction: 0 by g:action_nodes/tunnels/use_dynamite_on_dead_josiah.hfs (1P?); 1 by g:action_nodes/tunnels/use_dynamite_on_dead_josiah.hfs (1P?)
- **1P** `OFFICE_MURAL` EnableActionNodePlayerAction: 0 by g:pickups/action_office_mural.hfs (1P?); 1 by g:pickups/action_office_mural.hfs (1P?); 0 by g:pickups/use_book_on_mural.hfs (1P?); 1 by g:pickups/use_book_on_mural.hfs (1P?)
- **1P** `STAR_DOOR` EnableActionNodePlayerAction: 0 by g:action_nodes/tunnels/use_dynamite_on_star_tun.hfs (1P?); 1 by g:action_nodes/tunnels/use_dynamite_on_star_tun.hfs (1P?)
- **1P** `STAR_TUN_01` EnableActionNodePlayerAction: 0 by g:action_nodes/tunnels/use_dynamite_on_star_tun.hfs (1P?); 1 by g:action_nodes/tunnels/use_dynamite_on_star_tun.hfs (1P?)
- **1P** `STAR_TUN_02` EnableActionNodePlayerAction: 0 by g:action_nodes/tunnels/use_dynamite_on_star_tun.hfs (1P?); 1 by g:action_nodes/tunnels/use_dynamite_on_star_tun.hfs (1P?)
- **1P** `STAR_TUN_03` EnableActionNodePlayerAction: 0 by g:action_nodes/tunnels/use_dynamite_on_star_tun.hfs (1P?); 1 by g:action_nodes/tunnels/use_dynamite_on_star_tun.hfs (1P?)
- **1P** `STAR_TUN_04` EnableActionNodePlayerAction: 0 by g:action_nodes/tunnels/use_dynamite_on_star_tun.hfs (1P?); 1 by g:action_nodes/tunnels/use_dynamite_on_star_tun.hfs (1P?)

## Doors

- **1P** `$ESOTERIC_CELL_SLIDING_DOOR_PARENT` SetDoorLocked: 0 by g:door_s:open_lucas_mackey_cell.hfs (1P?)
- **1P** `ESOTERIC_HEAVY_WOOD_DOOR_WINE_CELLAR` SetDoorLocked: 0 by g:door_s:openwinecellar.hfs (1P?); 0 by s:esoteric7.hfs (all)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_07` SetDoorLocked: 0 by g:door_s:action_lower_mural_door.hfs (1P?); 0 by g:door_s:action_upper_mural_door.hfs (1P?)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_13` SetDoorLocked: 0 by g:door_s:openstoreroom.hfs (1P?)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_TOP_STAIRS` SetDoorLocked: 0 by g:door_s:action_lower_mural_door.hfs (1P?); 0 by g:door_s:action_upper_mural_door.hfs (1P?)
- **1P** `SAFEDOOR_ESOTERIC` SetDoorLocked: 0 by g:safe/open_eso_safe.hfs (1P?)
- **1P** `$ESOTERIC_CELL_SLIDING_DOOR_PARENT` SetDoorOpen: 1 by g:door_s:open_lucas_mackey_cell.hfs (1P?)
- **1P** `CTHULHU_DOORS_01` SetDoorOpen: 0 by g:ceremony/close_shrine_door1.hfs (1P?); 1 by g:ceremony/monitor_sorcs.hfs (1P?); 1 by g:temp/temp_open_door1.hfs (1P?)
- **1P** `CTHULHU_DOORS_02` SetDoorOpen: 0 by g:ceremony/close_shrine_door.hfs (1P?); 0 by g:ceremony/interupt_ceremony.hfs (1P?); 1 by g:ceremony/press_cthulhu_button.hfs (1P?); 1 by g:ceremony/press_dagon_button.hfs (1P?) (+2 more)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_03` SetDoorOpen: 0 by g:loading_s:character_loading/door_shutting_scripts_for_loading/door_closing_s:close_balcony_door.hfs (1P?)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_07` SetDoorOpen: 0 by g:loading_s:character_loading/door_shutting_scripts_for_loading/door_closing_s:close_lower_door.hfs (1P?)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_50` SetDoorOpen: 1 by g:loading_s:respawning/spawn_winch_hyb/spawn_winch_hybrids.hfs (1P?)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_SECRET_DOOR` SetDoorOpen: 0 by g:door_s:close_secret_door.hfs (1P?)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_TOP_STAIRS` SetDoorOpen: 0 by g:loading_s:character_loading/door_shutting_scripts_for_loading/door_closing_s:close_upper_door.hfs (1P?)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_TO_MEET_OFFICE` SetDoorOpen: 0 by g:insanity/conservatory/player_in_scary_conservatory.hfs (1P?)
- **1P** `SECRET_RAP_DOOR_01` SetDoorOpen: 0 by g:winchroom/blind_well_hybrid_flag.hfs (1P?)
- **1P** `CTHULHU_DOORS_01` SetDoorOpenPlayer: 1 by g:ceremony/interupt_ceremony.hfs (1P?)
- **1P** `CTHULHU_DOORS_02` SetDoorOpenPlayer: 1 by g:ceremony/interupt_ceremony.hfs (1P?)
- **1P** `ESOTERIC_HEAVY_WOOD_DOOR_WINE_CELLAR` SetDoorOpenPlayer: 1 by g:door_s:openwinecellar.hfs (1P?)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_13` SetDoorOpenPlayer: 1 by g:door_s:openstoreroom.hfs (1P?)
- **1P** `SAFEDOOR_ESOTERIC` SetDoorOpenPlayer: 1 by g:safe/open_eso_safe.hfs (1P?)
- **1P** `SECRET_RAP_DOOR_01` SetDoorOpenPlayer: 0 by g:door_s:close_trapdoor.hfs (1P?); 0 by g:door_s:distance_check_trap.hfs (1P?); 0 by g:loading_s:character_loading/hybrid/entrancehybrids/activate_all_entrance_hybrids.hfs (1P?)
- **1P** `$ESOTERIC_CELL_SLIDING_DOOR_PARENT` SetDoorReachTargetsEnabled: 0 by g:door_s:open_lucas_mackey_cell.hfs (1P?)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_07` SetDoorReachTargetsEnabled: 1 by g:door_s:action_lower_mural_door.hfs (1P?); 1 by g:door_s:action_upper_mural_door.hfs (1P?); 0 by s:esoteric7.hfs (all)
- **1P** `ESOTERIC_ORDER_STANDARD_ORNATE_DOOR_TOP_STAIRS` SetDoorReachTargetsEnabled: 1 by g:door_s:action_lower_mural_door.hfs (1P?); 1 by g:door_s:action_upper_mural_door.hfs (1P?); 0 by s:esoteric7.hfs (all)
- `SAFEDOOR_ESOTERIC` SetDoorReachTargetsEnabled: 0 by s:esoteric7.hfs (all)
- **1P** `SECRET_RAP_DOOR_01` SetDoorReachTargetsEnabled: 1 by g:door_s:activate_trapdoor_reach.hfs (1P?); 0 by g:door_s:deactivate_trapdoor_reach.hfs (1P?)

## Ladders

- **1P** `ESOTERIC_SECRET_HATCH_01` SetLadderEnable: 1 by g:door_s:activate_trapdoor_reach.hfs (1P?); 0 by g:door_s:close_trapdoor.hfs (1P?); 0 by g:door_s:disable_ladder_zone.hfs (1P?); 0 by g:door_s:distance_check_trap.hfs (1P?) (+3 more)
- **1P** `ESOTERIC_SECRET_HATCH_02` SetLadderEnable: 1 by g:door_s:activate_trapdoor_reach.hfs (1P?); 0 by g:door_s:close_trapdoor.hfs (1P?); 0 by g:door_s:disable_ladder_zone.hfs (1P?); 0 by g:door_s:distance_check_trap.hfs (1P?) (+3 more)
- **1P** `ESOTERIC_SECRET_HATCH_03` SetLadderEnable: 1 by g:door_s:activate_trapdoor_reach.hfs (1P?); 0 by g:door_s:close_trapdoor.hfs (1P?); 0 by g:door_s:disable_ladder_zone.hfs (1P?); 0 by g:door_s:distance_check_trap.hfs (1P?) (+3 more)
- **1P** `WATERSIDE_ROPE` SetLadderEnable: 0 by g:grabat/player_on_first_block.hfs (1P?)

## Geometry shown or hidden

- **1P** `*DOB(ANIMATEDUV){STEAM_FLAMETHROWER_01}` CullGeometry: 0 by g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?); 1 by g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `*DOB(HEATHAZE){BGJOSIAH_HEATHAZE}` CullGeometry: 1 by s:esoteric7.hfs (all); 0 by s:josiah/josiah_burn.hfs (1P?)
- **1P** `*DOB(HEATHAZE){FLAMER_HEAT_HAZE}` CullGeometry: 0 by g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?); 1 by g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?); 1 by s:esoteric7.hfs (all); 1 by s:josiah/josiah_burn.hfs (1P?)
- **1P** `*DOB(SCENERYMORPH){DC_DOOR_ICE_FULL}` CullGeometry: 1 by g:action_flame_thrower/last_josiah_cut.hfs (1P?)
- **1P** `*DOB(SCENERYMORPH){STARFISHPATCH01}` CullGeometry: 1 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `*DOB(SCENERYMORPH){STARFISHPATCH02}` CullGeometry: 1 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `*DOB(SCENERYMORPH){STARFISHPATCH03}` CullGeometry: 1 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `*DOB(SCENERYMORPH){STARFISHPATCH04}` CullGeometry: 1 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `*DOB(SCENERYMORPH){STARFISHPATCH05}` CullGeometry: 1 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `*DOB(SCENERYMORPH){STARFISHPATCH06}` CullGeometry: 1 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `*DOB(SCENERYMORPH){STARFISHPATCH07}` CullGeometry: 1 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `*DOB(SCENERYMORPH){STARFISHPATCH08}` CullGeometry: 1 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by s:esoteric7.hfs (all)
- `BROKEN_CELLAR_DUMMY_02` CullGeometry: 1 by s:esoteric7.hfs (all)
- `STARFISH_BURN_CULL` CullGeometry: 0 by s:esoteric7.hfs (all); 1 by s:esoteric7.hfs (all)
- **1P** `BROKEN_CELLAR_DUMMY_02` TaggedGeomCull: 0 by g:crusty_attack/set_dynamite.hfs (1P?); 0 by s:esoteric7.hfs (all)
- **1P** `COLLAPSED_TUNNEL_ROCK` TaggedGeomCull: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `DYNAMITE_PLACED` TaggedGeomCull: 0 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `FLAMER_THROWER_PARENT` TaggedGeomCull: 0 by s:esoteric7.hfs (all); 0 by s:human/marines/flame_marine/flame_marine_drops_thrower.hfs (1P?)
- **1P** `JOSIAH_DEAD` TaggedGeomCull: 0 by s:josiah/josiah_burn.hfs (1P?)
- **1P** `NONBROKEN_CELLAR_DUMMY_03` TaggedGeomCull: 1 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `ROCK_BEAM_NON_BROKEN` TaggedGeomCull: 1 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `STARFISH_BURN_CULL` TaggedGeomCull: 0 by g:crusty_attack/set_dynamite.hfs (1P?); 0 by s:esoteric7.hfs (all)

## Scenery morphs, animated physics and reach targets

- **1P** `DC_DOOR_ICE_FULL` SceneryMorphEnable: 1 by g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `STARFISHPATCH01` SceneryMorphEnable: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `STARFISHPATCH02` SceneryMorphEnable: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `STARFISHPATCH03` SceneryMorphEnable: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `STARFISHPATCH04` SceneryMorphEnable: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `STARFISHPATCH05` SceneryMorphEnable: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `STARFISHPATCH06` SceneryMorphEnable: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `STARFISHPATCH07` SceneryMorphEnable: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `STARFISHPATCH08` SceneryMorphEnable: 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `ESOTERIC_BUTTON_CTHULHU` EnableAnimatedReachTargetMulti: 0 by g:ceremony/press_cthulhu_button.hfs (1P?); 1 by g:ceremony/press_cthulhu_button.hfs (1P?); 0 by g:ceremony/press_dagon_button.hfs (1P?); 1 by g:ceremony/press_dagon_button.hfs (1P?) (+2 more)
- **1P** `ESOTERIC_BUTTON_DAGON` EnableAnimatedReachTargetMulti: 0 by g:ceremony/press_cthulhu_button.hfs (1P?); 1 by g:ceremony/press_cthulhu_button.hfs (1P?); 0 by g:ceremony/press_dagon_button.hfs (1P?); 1 by g:ceremony/press_dagon_button.hfs (1P?) (+2 more)
- **1P** `ESOTERIC_BUTTON_HYDRA` EnableAnimatedReachTargetMulti: 0 by g:ceremony/press_cthulhu_button.hfs (1P?); 1 by g:ceremony/press_cthulhu_button.hfs (1P?); 0 by g:ceremony/press_dagon_button.hfs (1P?); 1 by g:ceremony/press_dagon_button.hfs (1P?) (+2 more)
- **1P** `AUTOPSY_PRESS_FLAME_THROWER` EnableClingTarget: 0 by s:esoteric7.hfs (all); 0 by s:human/marines/flame_marine/flame_marine_drops_thrower.hfs (1P?)

## Pickups placed in the level

- `cells_Rifle` DobPickUpShow: 0 by s:esoteric7.hfs (all)
- **1P** `SAFE_SCRIPTURE` DobPickUpEnable: 1 by g:safe/open_eso_safe.hfs (1P?)
- `cells_Rifle` DobPickUpEnable: 0 by s:esoteric7.hfs (all)
- `ELDER_SIGN_CELL_RIFLE` EnableBonusPickup: 0 by s:esoteric7.hfs (all)
- `ESOTERIC_USE_LIST` InitaliseInventoryUseDOB: set by s:esoteric7.hfs (all)

## Other world state (lights, particles, water, weather, insanity emitters)

- `$szVar769` PsSetActive: 3 by g:ice/automated_ice_monitor/automated_ice_crack.hfs (all)
- **1P** `BARREL_FIRE1` PsSetActive: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `BARREL_FIRE2` PsSetActive: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `BARREL_FIRE3` PsSetActive: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `BARREL_FIRE4` PsSetActive: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `BARREL_FIRE5` PsSetActive: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `BARREL_FIRE6` PsSetActive: 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?)
- **1P** `BARREL_FIRE7` PsSetActive: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `BARREL_FIRE9` PsSetActive: 1 by g:crusty_attack/start_flames_part1.hfs (1P?); 0 by g:crusty_attack/start_flames_part2.hfs (all); 0 by g:crusty_attack/stop_part2_fire.hfs (1P?); 1 by s:esoteric7.hfs (all)
- **1P** `BLOCK_DAMAGE_LEFT_BOTTOM` PsSetActive: 3 by g:ceremony/shoot_triggers/check_left_pillar.hfs (1P?); 3 by s:deepone_sorc/sorc1/sorc1_check_pillars.hfs (?); 3 by s:deepone_sorc/sorc2/sorc2_check_pillars.hfs (?)
- **1P** `BLOCK_DAMAGE_LEFT_MID` PsSetActive: 3 by g:ceremony/shoot_triggers/check_left_pillar.hfs (1P?); 3 by s:deepone_sorc/sorc1/sorc1_check_pillars.hfs (?); 3 by s:deepone_sorc/sorc2/sorc2_check_pillars.hfs (?)
- **1P** `BLOCK_DAMAGE_LEFT_TOP` PsSetActive: 3 by g:ceremony/shoot_triggers/check_left_pillar.hfs (1P?); 3 by s:deepone_sorc/sorc1/sorc1_check_pillars.hfs (?); 3 by s:deepone_sorc/sorc2/sorc2_check_pillars.hfs (?)
- **1P** `BLOCK_DAMAGE_RIGHT_BOTTOM` PsSetActive: 3 by g:ceremony/shoot_triggers/check_right_pillar.hfs (1P?); 3 by s:deepone_sorc/sorc1/sorc1_check_pillars.hfs (?); 3 by s:deepone_sorc/sorc2/sorc2_check_pillars.hfs (?)
- **1P** `BLOCK_DAMAGE_RIGHT_MID` PsSetActive: 3 by g:ceremony/shoot_triggers/check_right_pillar.hfs (1P?); 3 by s:deepone_sorc/sorc1/sorc1_check_pillars.hfs (?); 3 by s:deepone_sorc/sorc2/sorc2_check_pillars.hfs (?)
- **1P** `BLOCK_DAMAGE_RIGHT_TOP` PsSetActive: 3 by g:ceremony/shoot_triggers/check_right_pillar.hfs (1P?); 3 by s:deepone_sorc/sorc1/sorc1_check_pillars.hfs (?); 3 by s:deepone_sorc/sorc2/sorc2_check_pillars.hfs (?)
- **1P** `CRAWLING_HYBRID3_BLOOD_SPLAT` PsSetActive: 3 by s:human/marines/marine1/marine1_attack_crawling.hfs (1P?)
- **1P** `DOOR_SPELL_01` PsSetActive: 0 by g:door_s:action_lower_mural_door.hfs (1P?); 0 by g:door_s:action_upper_mural_door.hfs (1P?)
- **1P** `DOOR_SPELL_01_A` PsSetActive: 0 by g:door_s:action_lower_mural_door.hfs (1P?); 0 by g:door_s:action_upper_mural_door.hfs (1P?)
- **1P** `DOOR_SPELL_02` PsSetActive: 0 by g:door_s:action_lower_mural_door.hfs (1P?); 0 by g:door_s:action_upper_mural_door.hfs (1P?)
- **1P** `DOOR_SPELL_02_A` PsSetActive: 0 by g:door_s:action_lower_mural_door.hfs (1P?); 0 by g:door_s:action_upper_mural_door.hfs (1P?)
- **1P** `FLAME_THROWER` PsSetActive: 1 by g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?); 0 by g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?)
- **1P** `ICE_SPLASH_01` PsSetActive: 3 by s:human/marines/grabat/grabat_climb_down_ladder.hfs (all+1P); 0 by s:human/marines/grabat/grabat_climb_down_ladder.hfs (all+1P)
- **1P** `ICE_SPLASH_18` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_18.hfs (1P?)
- **1P** `ICE_SPLASH_19` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_19.hfs (1P?)
- **1P** `ICE_SPLASH_20` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_20.hfs (1P?)
- **1P** `ICE_SPLASH_21` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_21.hfs (1P?)
- **1P** `ICE_SPLASH_22` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_22.hfs (1P?)
- **1P** `ICE_SPLASH_23` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_23.hfs (1P?)
- **1P** `ICE_SPLASH_24` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_24.hfs (1P?)
- **1P** `ICE_SPLASH_25` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_25.hfs (1P?)
- **1P** `ICE_SPLASH_26` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_26.hfs (1P?)
- **1P** `ICE_SPLASH_27` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_27.hfs (1P?)
- **1P** `ICE_SPLASH_28` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_28.hfs (1P?)
- **1P** `ICE_SPLASH_29` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_29.hfs (1P?)
- **1P** `ICE_SPLASH_30` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_30.hfs (1P?)
- **1P** `ICE_SPLASH_31` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_31.hfs (1P?)
- **1P** `ICE_SPLASH_32` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_32.hfs (1P?)
- **1P** `ICE_SPLASH_33` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_33.hfs (1P?)
- **1P** `ICE_SPLASH_34` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_34.hfs (1P?)
- **1P** `ICE_SPLASH_35` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_35.hfs (1P?)
- **1P** `ICE_SPLASH_36` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_36.hfs (1P?)
- **1P** `ICE_SPLASH_37` PsSetActive: 3 by g:ice/crack_ice/crack_second_ice.hfs (1P?); 3 by g:ice/red/red_ice_block_collapse_37.hfs (1P?)
- **1P** `ICE_SPLASH_38` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_38.hfs (1P?)
- **1P** `ICE_SPLASH_39` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_39.hfs (1P?)
- **1P** `ICE_SPLASH_40` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_40.hfs (1P?)
- **1P** `ICE_SPLASH_41` PsSetActive: 3 by g:ice/red/red_ice_block_collapse_41.hfs (1P?)
- **1P** `ICE_SPLASH_42` PsSetActive: 3 by g:hillhybrids/generatehillhybridattack.hfs (1P?)
- **1P** `ICE_SPLASH_43` PsSetActive: 3 by g:hillhybrids/generatehillhybridattack.hfs (1P?)
- **1P** `ICE_SPLASH_44` PsSetActive: 3 by g:hillhybrids/generatehillhybridattack.hfs (1P?); 3 by g:ice/crack_ice/crack_third_ice.hfs (1P?)
- **1P** `ICE_SPLASH_45` PsSetActive: 3 by g:ice/crack_ice/crack_third_ice.hfs (1P?)
- **1P** `ICE_SPLASH_46` PsSetActive: 3 by g:ice/crack_ice/crack_third_ice.hfs (1P?)
- **1P** `ICE_SPLASH_47` PsSetActive: 3 by g:ice/crack_ice/crack_third_ice.hfs (1P?); 3 by s:human/marines/marine1/marine1_attack_crawling.hfs (1P?)
- **1P** `ICE_SPLASH_48` PsSetActive: 3 by g:ice/crack_ice/crack_third_ice.hfs (1P?)
- **1P** `ICE_SPLASH_49` PsSetActive: 3 by g:ice/crack_ice/crack_third_ice.hfs (1P?)
- `ICE_SPLASH_50` PsSetActive: 3 by g:flame_marine/ice_crack_particles.hfs (?)
- `ICE_SPLASH_51` PsSetActive: 3 by g:flame_marine/ice_crack_particles.hfs (?)
- `ICE_SPLASH_52` PsSetActive: 3 by g:flame_marine/ice_crack_particles.hfs (?)
- **1P** `JOSIAH_DEAD_FIRE` PsSetActive: 1 by s:josiah/josiah_burn.hfs (1P?)
- **1P** `JOSIAH_ON_FIRE` PsSetActive: 1 by s:josiah/josiah_burn.hfs (1P?); 0 by s:josiah/josiah_burn.hfs (1P?)
- **1P** `MARSH_FX` PsSetActive: 1 by g:ceremony/interupt_ceremony.hfs (1P?); 0 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `STARFISH_EXPLOSION_01` PsSetActive: 3 by g:crusty_attack/set_dynamite.hfs (1P?); 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `STARFISH_EXPLOSION_02` PsSetActive: 3 by g:crusty_attack/set_dynamite.hfs (1P?); 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `STARFISH_EXPLOSION_03` PsSetActive: 3 by g:crusty_attack/set_dynamite.hfs (1P?); 0 by g:crusty_attack/set_dynamite.hfs (1P?)
- **1P** `TORCH_FLAMES_24` PsSetActive: 0 by g:ceremony/create_constant_wind.hfs (1P?); 1 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `TORCH_FLAMES_25` PsSetActive: 0 by g:ceremony/create_constant_wind.hfs (1P?); 1 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `TORCH_FLAMES_26` PsSetActive: 0 by g:ceremony/create_constant_wind.hfs (1P?); 1 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `TORCH_FLAMES_27` PsSetActive: 0 by g:ceremony/create_constant_wind.hfs (1P?); 1 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `TORCH_FLAMES_28` PsSetActive: 0 by g:ceremony/create_constant_wind.hfs (1P?); 1 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `TORCH_FLAMES_29` PsSetActive: 0 by g:ceremony/create_constant_wind.hfs (1P?); 1 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `TORCH_FLAMES_30` PsSetActive: 0 by g:ceremony/create_constant_wind.hfs (1P?); 1 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `TORCH_FLAMES_31` PsSetActive: 0 by g:ceremony/create_constant_wind.hfs (1P?); 1 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `TORCH_FLAMES_32` PsSetActive: 0 by g:ceremony/create_constant_wind.hfs (1P?); 1 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `TORCH_FLAMES_33` PsSetActive: 0 by g:ceremony/create_constant_wind.hfs (1P?); 0 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `STEAM_FLAMETHROWER_01` AnimatedUVEnable: 1 by g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?); 0 by g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?)
- **1P** `SL_SCR_CARTER_FALL_THROUGH_ICE` SmInsanityEmitterActivate: 1 by g:insanity/carter_dies_hit/carter_sanity_hit.hfs (1P?)
- `SL_SCR_JOSIAH_EATING` SmInsanityEmitterActivate: 1 by g:josiahbentley/josiah_monitors_dist.hfs (?)
- **1P** `SL_SCR_MARINE_DIES` SmInsanityEmitterActivate: 1 by s:human/marines/marine1/marine1_attack_crawling.hfs (1P?); 1 by s:human/marines/marine2/marine2_attack_crawling.hfs (1P?)
- **1P** `SL_SCR_RAMONA_FLASH` SmInsanityEmitterActivate: 1 by g:ramona_insanity/ramona_play_scare.hfs (1P?); 0 by g:ramona_insanity/ramona_play_scare.hfs (1P?)
- **1P** `SL_SCR_TEMPLE_DOORS_OPEN` SmInsanityEmitterActivate: 1 by g:ceremony/interupt_ceremony.hfs (1P?)
- **1P** `SL_TRI_CONSERV` SmInsanityEmitterActivate: 1 by g:insanity/conservatory/player_in_scary_conservatory.hfs (1P?); 0 by g:insanity/conservatory/player_not_in_scary_conservatory.hfs (1P?)
- **1P** `SL_TRI_JOSIAH` SmInsanityEmitterActivate: 1 by g:insanity/restart_josiah_emitter/restart_josiah_emitter.hfs (1P?); 0 by s:josiah/josiah_burn.hfs (1P?)
- **1P** `SL_TRI_MAIN_DOOR` SmInsanityEmitterActivate: 1 by g:insanity/main_doors/reset_main_doors_sanity.hfs (1P?); 1 by g:insanity/main_doors/start_main_doors_sanity.hfs (1P?); 0 by g:insanity/main_doors/stop_main_doors_sanity.hfs (1P?)
- **1P** `SL_TRI_TEMPLE_FEAR` SmInsanityEmitterActivate: 0 by g:ceremony/monitor_sorcs.hfs (1P?)
- **1P** `SL_TRI_VIEW_MURAL` SmInsanityEmitterActivate: 1 by g:insanity/main_doors/reset_main_doors_trigger_sanity.hfs (1P?)
- **1P** `STARFISH` SetStarfishActive: 0 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by g:crusty_attack/start_crusty_attack.hfs (1P?); 0 by g:crusty_attack/stop_crusty_attack.hfs (1P?)
- **1P** `STARFISH_2` SetStarfishActive: 0 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by g:crusty_attack/start_crusty_attack.hfs (1P?); 0 by g:crusty_attack/stop_crusty_attack.hfs (1P?)
- **1P** `STARFISH_3` SetStarfishActive: 0 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by g:crusty_attack/start_crusty_attack.hfs (1P?); 0 by g:crusty_attack/stop_crusty_attack.hfs (1P?)
- **1P** `STARFISH_4` SetStarfishActive: 0 by g:crusty_attack/set_dynamite.hfs (1P?); 1 by g:crusty_attack/start_crusty_attack.hfs (1P?); 0 by g:crusty_attack/stop_crusty_attack.hfs (1P?)
- **1P** `SL_TRI_JOSIAH` SmInsanityEmitterReset: set by g:insanity/restart_josiah_emitter/restart_josiah_emitter.hfs (1P?)
- **1P** `SL_TRI_MAIN_DOOR` SmInsanityEmitterReset: set by g:insanity/main_doors/reset_main_doors_sanity.hfs (1P?)
- **1P** `SL_TRI_VIEW_MURAL` SmInsanityEmitterReset: set by g:insanity/main_doors/reset_main_doors_trigger_sanity.hfs (1P?)
- **1P** `SAFE` EnableSafeDOB: 1 by g:pickups/jack_picks_up_diary.hfs (1P?); 0 by g:safe/open_eso_safe.hfs (1P?)
- `SNOW_SYSTEM` RainEnable: 1 by s:esoteric7.hfs (all)
- **1P** `CRAWLING_HYBRID3_BLOOD_SPLAT` PsSetStartPosition: $ptVar794 by s:human/marines/marine1/marine1_attack_crawling.hfs (1P?); $ptVar791 by s:human/marines/marine2/marine2_attack_crawling.hfs (1P?)
- **1P** `JOSIAH_ON_FIRE` PsSetParticleSystemTrackNodeById: $nVar766 by s:josiah/josiah_burn.hfs (1P?)
- `JOSIAH_SPRAY` PsSetParticleSystemTrackNodeById: $nVar763 by s:josiah/josiahstartup.hfs (all)
- **1P** `SL_TRI_JOSIAH` SmInsanityEmitterEnableTrigger: 0 by s:josiah/josiah_burn.hfs (1P?)
- `SL_TRI_JOSIAH` SetInsanityEmitterTrackNodeById: $nVar763 by s:josiah/josiahstartup.hfs (all)

## Cutscenes and one-time world actions

- AnimatedPhysicsPlay: **1P** `DESTRUCTABLE_PILLAR_A_1st_PICK` in g:ceremony/shoot_triggers/check_left_pillar.hfs (1P?); **1P** `DESTRUCTABLE_PILLAR_A_2nd_PICK` in g:ceremony/shoot_triggers/check_left_pillar.hfs (1P?); **1P** `DESTRUCTABLE_PILLAR_A_3rd_PICK` in g:ceremony/shoot_triggers/check_left_pillar.hfs (1P?); **1P** `DESTRUCTABLE_PILLAR_B_1st_PICK` in g:ceremony/shoot_triggers/check_right_pillar.hfs (1P?); **1P** `DESTRUCTABLE_PILLAR_B_2nd_PICK` in g:ceremony/shoot_triggers/check_right_pillar.hfs (1P?); **1P** `DESTRUCTABLE_PILLAR_B_3rd_PICK` in g:ceremony/shoot_triggers/check_right_pillar.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_46` in g:health_monitoring/monitor_crawling_health.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_47` in g:health_monitoring/monitor_crawling_health.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_45` in g:health_monitoring/monitor_crawling_health.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_48` in g:health_monitoring/monitor_crawling_health.hfs (1P?); **1P** `$RED_BREAKING_ICE_39` in g:health_monitoring/monitor_marines_on_ice.hfs (1P?); **1P** `$RED_BREAKING_ICE_38` in g:health_monitoring/monitor_marines_on_ice.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_42` in g:hillhybrids/generatehillhybridattack.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_43` in g:hillhybrids/generatehillhybridattack.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_44` in g:hillhybrids/generatehillhybridattack.hfs (1P?); `$szVar768` in g:ice/automated_ice_monitor/automated_ice_crack.hfs (all); **1P** `$RED_BREAKING_ICE_37` in g:ice/crack_ice/crack_second_ice.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_44` in g:ice/crack_ice/crack_third_ice.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_45` in g:ice/crack_ice/crack_third_ice.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_46` in g:ice/crack_ice/crack_third_ice.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_47` in g:ice/crack_ice/crack_third_ice.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_48` in g:ice/crack_ice/crack_third_ice.hfs (1P?); **1P** `$BLACK_BREAKING_ICE_49` in g:ice/crack_ice/crack_third_ice.hfs (1P?); **1P** `$RED_BREAKING_ICE_18` in g:ice/red/red_ice_block_collapse_18.hfs (1P?); **1P** `$RED_BREAKING_ICE_19` in g:ice/red/red_ice_block_collapse_19.hfs (1P?); **1P** `$RED_BREAKING_ICE_20` in g:ice/red/red_ice_block_collapse_20.hfs (1P?); **1P** `$RED_BREAKING_ICE_21` in g:ice/red/red_ice_block_collapse_21.hfs (1P?); **1P** `$RED_BREAKING_ICE_22` in g:ice/red/red_ice_block_collapse_22.hfs (1P?); **1P** `$RED_BREAKING_ICE_23` in g:ice/red/red_ice_block_collapse_23.hfs (1P?); **1P** `$RED_BREAKING_ICE_24` in g:ice/red/red_ice_block_collapse_24.hfs (1P?); **1P** `$RED_BREAKING_ICE_25` in g:ice/red/red_ice_block_collapse_25.hfs (1P?); **1P** `$RED_BREAKING_ICE_26` in g:ice/red/red_ice_block_collapse_26.hfs (1P?); **1P** `$RED_BREAKING_ICE_27` in g:ice/red/red_ice_block_collapse_27.hfs (1P?); **1P** `$RED_BREAKING_ICE_28` in g:ice/red/red_ice_block_collapse_28.hfs (1P?); **1P** `$RED_BREAKING_ICE_29` in g:ice/red/red_ice_block_collapse_29.hfs (1P?); **1P** `$RED_BREAKING_ICE_30` in g:ice/red/red_ice_block_collapse_30.hfs (1P?); **1P** `$RED_BREAKING_ICE_31` in g:ice/red/red_ice_block_collapse_31.hfs (1P?); **1P** `$RED_BREAKING_ICE_32` in g:ice/red/red_ice_block_collapse_32.hfs (1P?); **1P** `$RED_BREAKING_ICE_33` in g:ice/red/red_ice_block_collapse_33.hfs (1P?); **1P** `$RED_BREAKING_ICE_34` in g:ice/red/red_ice_block_collapse_34.hfs (1P?) (+10 more)
- CullCutScene: **1P** `FLAMER_EFFECTS` in g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?); **1P** `DYNAMITE_FUSE` in g:crusty_attack/set_dynamite.hfs (1P?); **1P** `02_RAMONA_INSANITY_SHOCK` in g:ramona_insanity/ramona_play_scare.hfs (1P?); `FLAMER_EFFECTS` in s:esoteric7.hfs (all); `DYNAMITE_FUSE` in s:esoteric7.hfs (all)
- LoadLevel: **1P** `08_BOAT` in g:temp/end_level.hfs (1P?)
- LoadSubLevel: **1P** `07_ESOTERIC_ORDER_PT2` in g:load_level/load_part_2.hfs (1P?)
- PlayDobCutScene: **1P** `FLAMER_EFFECTS` in g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?); **1P** `DYNAMITE_FUSE` in g:crusty_attack/set_dynamite.hfs (1P?); **1P** `EXPLODING_BARREL_CUT` in g:crusty_attack/set_dynamite.hfs (1P?); **1P** `RESISTING_01_PASSIVE` in g:mackey/activate_resisting_hybrid_cutscene.hfs (1P?); **1P** `RESISTING_02_MENTAL` in g:mackey/activate_resisting_hybrid_cutscene.hfs (1P?); **1P** `RESISTING_02_PASSIVE` in g:mackey/activate_resisting_hybrid_cutscene.hfs (1P?); **1P** `RESISTING_01_MENTAL` in g:mackey/vis_trigger_madness.hfs (1P?); **1P** `RESISTING_01_PASSIVE` in g:mackey/vis_trigger_madness.hfs (1P?); **1P** `02_RAMONA_INSANITY_SHOCK` in g:ramona_insanity/ramona_play_scare.hfs (1P?); **1P** `01_RAMONA_INSANITY_PASSIVE` in g:ramona_insanity/start_ramona_cutscene.hfs (1P?); **1P** `JACK_DROWNING` in g:temp/end_level.hfs (1P?)
- PlayKfAnimation: **1P** `OPEN_ESOTERIC_BACK_DOOR` in g:action_flame_thrower/door_is_melted.hfs (1P?); **1P** `BARREL_EXPLOSION` in g:crusty_attack/set_dynamite.hfs (1P?); **1P** `OPEN_ESOTERIC_BACK_DOOR` in g:temp/run_pre-cans.hfs (1P?); `OPEN_ESOTERIC_BACK_DOOR` in s:esoteric7.hfs (all)
- PlayKfAnimationMulti: **1P** `LID` in g:ceremony/close_lid.hfs (1P?); **1P** `PILLAR1` in g:ceremony/shoot_triggers/check_left_pillar.hfs (1P?); **1P** `PILLAR2` in g:ceremony/shoot_triggers/check_right_pillar.hfs (1P?); **1P** `WINCH_ROOM` in g:mackey/mackey_monitors_room.hfs (1P?); **1P** `LID` in g:mackey/mackey_monitors_room.hfs (1P?); **1P** `COLLAPSE_FLOOR` in g:smugglers_tunnels/collapse_rock_floor.hfs (1P?); **1P** `WINCH_ROOM` in g:winchroom/close_lid.hfs (1P?); **1P** `LID` in g:winchroom/close_lid.hfs (1P?); **1P** `WINCH_ROOM` in g:winchroom/lift_lid.hfs (1P?); **1P** `LID` in g:winchroom/lift_lid.hfs (1P?); **1P** `WINCH_ROOM` in g:winchroom/play_winch_anim.hfs (1P?); **1P** `LID` in g:winchroom/play_winch_anim.hfs (1P?); `PILLAR1` in s:deepone_sorc/sorc1/sorc1_check_pillars.hfs (?); `PILLAR2` in s:deepone_sorc/sorc1/sorc1_check_pillars.hfs (?); `PILLAR1` in s:deepone_sorc/sorc2/sorc2_check_pillars.hfs (?); `PILLAR2` in s:deepone_sorc/sorc2/sorc2_check_pillars.hfs (?)
- PolypWindEffectPlay: **1P** `SORC_WIND_EFFECT` in g:ceremony/create_constant_wind.hfs (1P?)
- PolypWindEffectSetMaxOpacity: **1P** `SORC_WIND_EFFECT` in g:ceremony/create_constant_wind.hfs (1P?); **1P** `SORC_WIND_EFFECT` in g:ceremony/decrement_wind_strength.hfs (1P?); **1P** `SORC_WIND_EFFECT` in g:ceremony/increment_wind_strength.hfs (1P?); **1P** `SORC_WIND_EFFECT` in g:ceremony/player_behind_left_pillar.hfs (1P?); **1P** `SORC_WIND_EFFECT` in g:ceremony/player_behind_right_pillar.hfs (1P?); **1P** `SORC_WIND_EFFECT` in g:ceremony/player_in_left_safe_zone.hfs (1P?); **1P** `SORC_WIND_EFFECT` in g:ceremony/player_in_right_safe_zone.hfs (1P?); **1P** `SORC_WIND_EFFECT` in g:ceremony/player_not_behind_left_pillar.hfs (1P?); **1P** `SORC_WIND_EFFECT` in g:ceremony/player_not_behind_right_pillar.hfs (1P?); **1P** `SORC_WIND_EFFECT` in g:ceremony/player_not_in_left_safe_zone.hfs (1P?); **1P** `SORC_WIND_EFFECT` in g:ceremony/player_not_in_right_safe_zone.hfs (1P?); **1P** `SORC_WIND_EFFECT` in g:ceremony/wind_throw_back_player.hfs (1P?)
- PolypWindEffectStop: `SORC_WIND_EFFECT` in g:$debug/debugred.hfs (dbg); **1P** `SORC_WIND_EFFECT` in g:ceremony/monitor_sorcs.hfs (1P?)
- SetSkipCutScene: **1P** `1` in g:mackey/mackey_talks_from_cells.hfs (1P?); **1P** `0` in g:mackey/mackey_talks_from_cells.hfs (1P?); **1P** `0` in g:skip_cutscene/skip_cutscene.hfs (1P?); **1P** `1` in s:human/mackey/mackey_follows_player.hfs (1P?); **1P** `0` in s:human/mackey/mackey_follows_player.hfs (1P?); **1P** `1` in s:human/marines/flame_marine/flame_marine_drops_thrower.hfs (1P?); **1P** `0` in s:human/marines/flame_marine/flame_marine_drops_thrower.hfs (1P?); `1` in s:human/marines/grabat/grabat_convers.hfs (all); `0` in s:human/marines/grabat/grabat_convers.hfs (all)
- StopDobCutScene: **1P** `JOSIAH_POV5` in g:action_flame_thrower/last_josiah_cut.hfs (1P?); **1P** `JOSIAH_POV` in g:action_flame_thrower/launch_josiah_pov.hfs (1P?); **1P** `JOSIAH_POV2` in g:action_flame_thrower/launch_josiah_pov1.hfs (1P?); **1P** `FLAMER_EFFECTS` in g:action_flame_thrower/player_actions_flame_thrower.hfs (1P?); **1P** `BALCONY_PATROL` in g:action_nodes/corr/player_should_be_careful.hfs (1P?); `HILL_VIEW` in g:loading_s:character_loading/hybrid/icehybrids/activate_ice_hybrids.hfs (all); **1P** `ATTACKING_WINCH` in g:loading_s:respawning/spawn_winch_hyb/spawn_winch_hybrids.hfs (1P?); **1P** `RESISTING_02_MENTAL` in g:mackey/activate_resisting_hybrid_cutscene.hfs (1P?); **1P** `RESISTING_02_PASSIVE` in g:mackey/activate_resisting_hybrid_cutscene.hfs (1P?); **1P** `RESISTING_01_PASSIVE` in g:mackey/deactivate_resisting_hybrid_cutscene.hfs (1P?); **1P** `RESISTING_01_MENTAL` in g:mackey/deactivate_resisting_hybrid_cutscene.hfs (1P?); **1P** `RESISTING_02_MENTAL` in g:mackey/deactivate_resisting_hybrid_cutscene.hfs (1P?); **1P** `RESISTING_02_PASSIVE` in g:mackey/deactivate_resisting_hybrid_cutscene.hfs (1P?); **1P** `RESISTING_01_MENTAL` in g:mackey/vis_trigger_madness.hfs (1P?); `REFINERY_VIEW` in g:mindswaps/hill_gateroom_swap/hill_gateroom_swap.hfs (all); **1P** `WORSHIPS_MINDSWAP` in g:mindswaps/marsh_praying/play_marsh_praying_01.hfs (1P?); **1P** `WORSHIPS_MINDSWAP` in g:mindswaps/marsh_praying/play_marsh_praying_02.hfs (1P?); **1P** `01_RAMONA_INSANITY_PASSIVE` in g:ramona_insanity/ramona_play_scare.hfs (1P?); **1P** `01_RAMONA_INSANITY_PASSIVE` in g:ramona_insanity/stop_ramona_cutscene.hfs (1P?)

## Characters

- `EntranceHybrid1` model `EntranceHybrid1Model`, starts `07_ESOTERIC_ORDER/Hybrids/EntranceHybrids/EntranceHybrid1/EntranceHybrid1Startup.hfs`, added by g:loading_s:character_loading/hybrid/entrancehybrids/re_use_entrance_hybrid_models.hfs (all)
- `EntranceHybrid2` model `EntranceHybrid2Model`, starts `07_ESOTERIC_ORDER/Hybrids/EntranceHybrids/EntranceHybrid2/EntranceHybrid2Startup.hfs`, added by g:loading_s:character_loading/hybrid/entrancehybrids/re_use_entrance_hybrid_models.hfs (all)
- **1P** `TunnelHybrid1` model `TunnelHybrid1Model`, starts `07_ESOTERIC_ORDER\Hybrids\TunnelHybrids\TunnelHybrid1\TunnelHybrid1Startup.hfs`, added by g:loading_s:respawning/increase_hybs/increase_hybrids.hfs (1P?)
- **1P** `RoamingHybrid1` model `RoamingHybrid1Model`, starts `07_ESOTERIC_ORDER\Hybrids\RoamingHybrids\RoamingHybrid1\RoamingHybrid1Startup.hfs`, added by g:loading_s:respawning/increase_hybs/increase_hybrids.hfs (1P?)
- **1P** `RoamingHybrid2` model `RoamingHybrid2Model`, starts `07_ESOTERIC_ORDER\Hybrids\RoamingHybrids\RoamingHybrid2\RoamingHybrid2Startup.hfs`, added by g:loading_s:respawning/increase_hybs/increase_hybrids.hfs (1P?)
- **1P** `RoamingHybrid3` model `RoamingHybrid3Model`, starts `07_ESOTERIC_ORDER\Hybrids\RoamingHybrids\RoamingHybrid3\RoamingHybrid3Startup.hfs`, added by g:loading_s:respawning/increase_hybs/increase_hybrids.hfs (1P?)
- **1P** `RoamingHybrid4` model `RoamingHybrid4Model`, starts `07_ESOTERIC_ORDER\Hybrids\RoamingHybrids\RoamingHybrid4\RoamingHybrid4Startup.hfs`, added by g:loading_s:respawning/increase_hybs/increase_hybrids.hfs (1P?)
- **1P** `RoamingHybrid5` model `RoamingHybrid5Model`, starts `07_ESOTERIC_ORDER\Hybrids\RoamingHybrids\RoamingHybrid5\RoamingHybrid5Startup.hfs`, added by g:loading_s:respawning/increase_hybs/increase_hybrids.hfs (1P?)
- **1P** `RoamingHybrid6` model `RoamingHybrid6Model`, starts `07_ESOTERIC_ORDER\Hybrids\RoamingHybrids\RoamingHybrid6\RoamingHybrid6Startup.hfs`, added by g:loading_s:respawning/increase_hybs/increase_hybrids.hfs (1P?)
- `IceHybrid1` model `IceHybrid1Model`, starts `07_ESOTERIC_ORDER\Hybrids\IceHybrids\IceHybrid1\IceHybrid1Startup.hfs`, added by g:loading_s:respawning/respawn_icehybrid1.hfs (?)
- `IceHybrid2` model `IceHybrid2Model`, starts `07_ESOTERIC_ORDER\Hybrids\IceHybrids\IceHybrid2\IceHybrid2Startup.hfs`, added by g:loading_s:respawning/respawn_icehybrid2.hfs (?)
- `IceHybrid3` model `IceHybrid3Model`, starts `07_ESOTERIC_ORDER\Hybrids\IceHybrids\IceHybrid3\IceHybrid3Startup.hfs`, added by g:loading_s:respawning/respawn_icehybrid3.hfs (?)
- `IceHybrid4` model `IceHybrid4Model`, starts `07_ESOTERIC_ORDER\Hybrids\IceHybrids\IceHybrid4\IceHybrid4Startup.hfs`, added by g:loading_s:respawning/respawn_icehybrid4.hfs (?)
- `Mackey` model `MackeyModel`, starts `07_ESOTERIC_ORDER/Human/Mackey/MackeyStartup.hfs`, added by s:esoteric7.hfs (all)
- `HillHybrid1` model `EntranceHybrid1Model`, starts `07_ESOTERIC_ORDER/Hybrids/HillHybrids/HillHybrid1/HillHybrid1Startup.hfs`, added by s:esoteric7.hfs (all)
- `HillHybrid2` model `EntranceHybrid2Model`, starts `07_ESOTERIC_ORDER/Hybrids/HillHybrids/HillHybrid2/HillHybrid2Startup.hfs`, added by s:esoteric7.hfs (all)
- `Grabat` model `GrabatModel`, starts `07_ESOTERIC_ORDER/Human/Marines/Grabat/GrabatStartup.hfs`, added by s:esoteric7.hfs (all)
- `Flame_Marine` model `Flame_Marine_Model`, starts `07_ESOTERIC_ORDER/Human/Marines/Flame_Marine/Flame_Marine_Startup.hfs`, added by s:esoteric7.hfs (all)
- `Marine1` model `Marine1Model`, starts `07_ESOTERIC_ORDER/Human/Marines/Marine1/Marine1Startup.hfs`, added by s:esoteric7.hfs (all)
- `Marine2` model `Marine2Model`, starts `07_ESOTERIC_ORDER/Human/Marines/Marine2/Marine2Startup.hfs`, added by s:esoteric7.hfs (all)
- `CrawlingHybrid1` model `CrawlingHybrid1Model`, starts `07_ESOTERIC_ORDER/Stage4Hybrid/CrawlingHybrid1/CrawlingHybrid1Startup.hfs`, added by s:esoteric7.hfs (all)
- `CrawlingHybrid2` model `CrawlingHybrid2Model`, starts `07_ESOTERIC_ORDER/Stage4Hybrid/CrawlingHybrid2/CrawlingHybrid2Startup.hfs`, added by s:esoteric7.hfs (all)
- `CrawlingHybrid3` model `CrawlingHybrid3Model`, starts `07_ESOTERIC_ORDER/Stage4Hybrid/CrawlingHybrid3/CrawlingHybrid3Startup.hfs`, added by s:esoteric7.hfs (all)
- `Josiah` model `JosiahModel`, starts `07_ESOTERIC_ORDER/Josiah/JosiahStartup.hfs`, added by s:esoteric7.hfs (all)
- `IceHybrid1` model `IceHybrid1Model`, starts `07_ESOTERIC_ORDER\Hybrids\IceHybrids\IceHybrid1\IceHybrid1Startup.hfs`, added by s:esoteric7.hfs (all)
- `IceHybrid2` model `IceHybrid2Model`, starts `07_ESOTERIC_ORDER\Hybrids\IceHybrids\IceHybrid2\IceHybrid2Startup.hfs`, added by s:esoteric7.hfs (all)
- `IceHybrid3` model `IceHybrid3Model`, starts `07_ESOTERIC_ORDER\Hybrids\IceHybrids\IceHybrid3\IceHybrid3Startup.hfs`, added by s:esoteric7.hfs (all)
- `IceHybrid4` model `IceHybrid4Model`, starts `07_ESOTERIC_ORDER\Hybrids\IceHybrids\IceHybrid4\IceHybrid4Startup.hfs`, added by s:esoteric7.hfs (all)
- `Grabat` model `GrabatModel`, starts `07_ESOTERIC_ORDER/Human/Marines/Grabat/GrabatStartup.hfs`, added by s:esoteric7.hfs (all)
- `Flame_Marine` model `Flame_Marine_Model`, starts `07_ESOTERIC_ORDER/Human/Marines/Flame_Marine/Flame_Marine_Startup.hfs`, added by s:esoteric7.hfs (all)
- `Marine1` model `Marine1Model`, starts `07_ESOTERIC_ORDER/Human/Marines/Marine1/Marine1Startup.hfs`, added by s:esoteric7.hfs (all)
- `Marine2` model `Marine2Model`, starts `07_ESOTERIC_ORDER/Human/Marines/Marine2/Marine2Startup.hfs`, added by s:esoteric7.hfs (all)
- `CrawlingHybrid1` model `CrawlingHybrid1Model`, starts `07_ESOTERIC_ORDER/Stage4Hybrid/CrawlingHybrid1/CrawlingHybrid1Startup.hfs`, added by s:esoteric7.hfs (all)
- `CrawlingHybrid2` model `CrawlingHybrid2Model`, starts `07_ESOTERIC_ORDER/Stage4Hybrid/CrawlingHybrid2/CrawlingHybrid2Startup.hfs`, added by s:esoteric7.hfs (all)
- `CrawlingHybrid3` model `CrawlingHybrid3Model`, starts `07_ESOTERIC_ORDER/Stage4Hybrid/CrawlingHybrid3/CrawlingHybrid3Startup.hfs`, added by s:esoteric7.hfs (all)
- `Josiah` model `JosiahModel`, starts `07_ESOTERIC_ORDER/Josiah/JosiahStartup.hfs`, added by s:esoteric7.hfs (all)
- `Josiah` model `JosiahModel`, starts `07_ESOTERIC_ORDER/Josiah/JosiahStartup.hfs`, added by s:esoteric7.hfs (all)
- `Flame_Marine` model `Flame_Marine_Model`, starts `07_ESOTERIC_ORDER/Human/Marines/Flame_Marine/Flame_Marine_Startup.hfs`, added by s:esoteric7.hfs (all)
- `Josiah` model `JosiahModel`, starts `07_ESOTERIC_ORDER/Josiah/JosiahStartup.hfs`, added by s:esoteric7.hfs (all)
- `EntranceHybrid3` model `EntranceHybrid3Model`, starts `07_ESOTERIC_ORDER/Hybrids/EntranceHybrids/EntranceHybrid3/EntranceHybrid3Startup.hfs`, added by s:esoteric7.hfs (all)
- `EntranceHybrid4` model `EntranceHybrid4Model`, starts `07_ESOTERIC_ORDER/Hybrids/EntranceHybrids/EntranceHybrid4/EntranceHybrid4Startup.hfs`, added by s:esoteric7.hfs (all)
- `EntranceHybrid5` model `EntranceHybrid5Model`, starts `07_ESOTERIC_ORDER/Hybrids/EntranceHybrids/EntranceHybrid5/EntranceHybrid5Startup.hfs`, added by s:esoteric7.hfs (all)
- `EntranceHybrid6` model `EntranceHybrid6Model`, starts `07_ESOTERIC_ORDER/Hybrids/EntranceHybrids/EntranceHybrid6/EntranceHybrid6Startup.hfs`, added by s:esoteric7.hfs (all)
- `Sorc1` model `Sorc1Model`, starts `07_ESOTERIC_ORDER/DeepOne_Sorc/Sorc1/Sorc1Startup.hfs`, added by s:esoteric7.hfs (all)
- `Sorc2` model `Sorc2Model`, starts `07_ESOTERIC_ORDER/DeepOne_Sorc/Sorc2/Sorc2Startup.hfs`, added by s:esoteric7.hfs (all)
- `WellHybrid1` model `WellHybrid1Model`, starts `07_ESOTERIC_ORDER/Hybrids/WellHybrids/WellHybrid1/WellHybrid1Startup.hfs`, added by s:esoteric7.hfs (all)
- `WellHybrid2` model `WellHybrid2Model`, starts `07_ESOTERIC_ORDER/Hybrids/WellHybrids/WellHybrid2/WellHybrid2Startup.hfs`, added by s:esoteric7.hfs (all)
- `WellHybrid3` model `WellHybrid3Model`, starts `07_ESOTERIC_ORDER/Hybrids/WellHybrids/WellHybrid3/WellHybrid3Startup.hfs`, added by s:esoteric7.hfs (all)
- `WellHybrid4` model `WellHybrid4Model`, starts `07_ESOTERIC_ORDER/Hybrids/WellHybrids/WellHybrid4/WellHybrid4Startup.hfs`, added by s:esoteric7.hfs (all)
- `WellHybrid5` model `WellHybrid5Model`, starts `07_ESOTERIC_ORDER/Hybrids/WellHybrids/WellHybrid5/WellHybrid5Startup.hfs`, added by s:esoteric7.hfs (all)
- `WellHybrid6` model `WellHybrid6Model`, starts `07_ESOTERIC_ORDER/Hybrids/WellHybrids/WellHybrid6/WellHybrid6Startup.hfs`, added by s:esoteric7.hfs (all)
- `Marsh` model `MarshModel`, starts `07_ESOTERIC_ORDER/Hybrids/Marsh/MarshStartup.hfs`, added by s:esoteric7.hfs (all)
- `WinchHybrid1` model `WinchHybrid1Model`, starts `07_ESOTERIC_ORDER\Hybrids\WinchHybrids\WinchHybrid1\WinchHybrid1Startup.hfs`, added by s:esoteric7.hfs (all)
- `WinchHybrid2` model `WinchHybrid2Model`, starts `07_ESOTERIC_ORDER\Hybrids\WinchHybrids\WinchHybrid2\WinchHybrid2Startup.hfs`, added by s:esoteric7.hfs (all)
- `EntranceHybrid1_Respawn` model `EntranceHybrid1_RespawnModel`, starts `07_ESOTERIC_ORDER\Hybrids\EntranceHybrids_Respawn\EntranceHybrid1_Respawn\EntranceHybrid1_Respawn_Startup.hfs`, added by s:esoteric7.hfs (all)
- `EntranceHybrid2_Respawn` model `EntranceHybrid2_RespawnModel`, starts `07_ESOTERIC_ORDER\Hybrids\EntranceHybrids_Respawn\EntranceHybrid2_Respawn\EntranceHybrid2_Respawn_Startup.hfs`, added by s:esoteric7.hfs (all)

Models made with CreateModel(name, type, variant): `CrawlingHybrid1Model` 29/0, `CrawlingHybrid2Model` 29/0, `CrawlingHybrid3Model` 29/0, `EntranceHybrid1Model` 5/0, `EntranceHybrid1_RespawnModel` 6/0, `EntranceHybrid2Model` 5/1, `EntranceHybrid2_RespawnModel` 6/1, `EntranceHybrid3Model` 6/0, `EntranceHybrid4Model` 6/1, `EntranceHybrid5Model` 5/0, `EntranceHybrid6Model` 6/0, `Flame_Marine_Model` 17/1, `GrabatModel` 17/3, `IceHybrid1Model` 5/0, `IceHybrid1Model` 5/3, `IceHybrid2Model` 5/0, `IceHybrid2Model` 5/4, `IceHybrid3Model` 5/0, `IceHybrid3Model` 6/0, `IceHybrid4Model` 5/0, `IceHybrid4Model` 6/1, `JosiahModel` 8/0, `MackeyModel` 14/0, `Marine1Model` 17/2, `Marine2Model` 17/0, `MarshModel` 36/0, `RoamingHybrid1Model` 5/1, `RoamingHybrid2Model` 5/0, `RoamingHybrid3Model` 5/1, `RoamingHybrid4Model` 5/0, `RoamingHybrid5Model` 5/1, `RoamingHybrid6Model` 5/0, `Sorc1Model` 43/0, `Sorc2Model` 43/0, `TunnelHybrid1Model` 5/1, `WellHybrid1Model` 6/0, `WellHybrid2Model` 6/1, `WellHybrid3Model` 5/0, `WellHybrid4Model` 5/1, `WellHybrid5Model` 6/0, `WellHybrid6Model` 5/1, `WinchHybrid1Model` 5/0, `WinchHybrid2Model` 5/1

Character changes made by one-player scripts: ActivateCharacter $cVar782 (x1), ActivateCharacter $cVar786 (x1), ActivateCharacter CrawlingHybrid1 (x1), ActivateCharacter CrawlingHybrid2 (x1), ActivateCharacter CrawlingHybrid3 (x1), ActivateCharacter EntranceHybrid1 (x3), ActivateCharacter EntranceHybrid1_Respawn (x1), ActivateCharacter EntranceHybrid2 (x3), ActivateCharacter EntranceHybrid2_Respawn (x1), ActivateCharacter EntranceHybrid3 (x3), ActivateCharacter EntranceHybrid4 (x3), ActivateCharacter EntranceHybrid5 (x3), ActivateCharacter EntranceHybrid6 (x3), ActivateCharacter HillHybrid1 (x1), ActivateCharacter HillHybrid2 (x1), ActivateCharacter Josiah (x1), ActivateCharacter Mackey (x1), ActivateCharacter Marsh (x1), ActivateCharacter RoamingHybrid1 (x1), ActivateCharacter RoamingHybrid2 (x1), ActivateCharacter RoamingHybrid3 (x1), ActivateCharacter RoamingHybrid4 (x1), ActivateCharacter RoamingHybrid5 (x1), ActivateCharacter RoamingHybrid6 (x1), ActivateCharacter Sorc1 (x1), ActivateCharacter Sorc2 (x1), ActivateCharacter TunnelHybrid1 (x1), ActivateCharacter WellHybrid1 (x1), ActivateCharacter WellHybrid2 (x1), ActivateCharacter WellHybrid3 (x1), ActivateCharacter WellHybrid4 (x1), ActivateCharacter WellHybrid5 (x1), ActivateCharacter WellHybrid6 (x1), ActivateCharacter WinchHybrid1 (x1), ActivateCharacter WinchHybrid2 (x1), AddCharacter RoamingHybrid1 (x1), AddCharacter RoamingHybrid2 (x1), AddCharacter RoamingHybrid3 (x1), AddCharacter RoamingHybrid4 (x1), AddCharacter RoamingHybrid5 (x1), AddCharacter RoamingHybrid6 (x1), AddCharacter TunnelHybrid1 (x1), CullCharacter $Me (x1), CullCharacter Marsh (x1), DeactivateCharacter $Me (x3), DeactivateCharacter CrawlingHybrid1 (x2), DeactivateCharacter CrawlingHybrid2 (x2), DeactivateCharacter CrawlingHybrid3 (x1), DeactivateCharacter EntranceHybrid1 (x1), DeactivateCharacter EntranceHybrid1_Respawn (x1), DeactivateCharacter EntranceHybrid2 (x1), DeactivateCharacter EntranceHybrid2_Respawn (x1), DeactivateCharacter EntranceHybrid3 (x1), DeactivateCharacter EntranceHybrid4 (x1), DeactivateCharacter EntranceHybrid5 (x1), DeactivateCharacter EntranceHybrid6 (x1), DeactivateCharacter Flame_Marine (x2), DeactivateCharacter Grabat (x1), DeactivateCharacter IceHybrid1 (x1), DeactivateCharacter IceHybrid2 (x1), DeactivateCharacter IceHybrid3 (x1), DeactivateCharacter IceHybrid4 (x1), DeactivateCharacter Mackey (x2), DeactivateCharacter Marine1 (x3), DeactivateCharacter Marine2 (x2), DeactivateCharacter Marsh (x1), DeactivateCharacter RoamingHybrid1 (x1), DeactivateCharacter RoamingHybrid2 (x1), DeactivateCharacter RoamingHybrid3 (x1), DeactivateCharacter RoamingHybrid4 (x1), DeactivateCharacter RoamingHybrid5 (x1), DeactivateCharacter RoamingHybrid6 (x1), DeactivateCharacter TunnelHybrid1 (x2), DeactivateCharacter WellHybrid1 (x1), DeactivateCharacter WellHybrid2 (x1), DeactivateCharacter WellHybrid3 (x1), DeactivateCharacter WellHybrid4 (x1), DeactivateCharacter WellHybrid5 (x1), DeactivateCharacter WellHybrid6 (x1), DeactivateCharacter WinchHybrid1 (x1), DeactivateCharacter WinchHybrid2 (x1), TeleportToPosition $ptVar774 (x1), TeleportToPosition $ptVar811 (x1), TeleportToPosition $ptVar812 (x5), TeleportToPosition $ptVar813 (x1), TeleportToPosition $ptVar815 (x1), TeleportToPositionEx EntranceHybrid1 (x1), TeleportToPositionEx EntranceHybrid2 (x1), TeleportToPositionEx EntranceHybrid3 (x1), TeleportToPositionEx EntranceHybrid4 (x1), TeleportToPositionEx EntranceHybrid5 (x2), TeleportToPositionEx EntranceHybrid6 (x2), TeleportToPositionEx Flame_Marine (x4), TeleportToPositionEx Marine1 (x1), TeleportToPositionEx Marine2 (x1)

## Inventory, weapons and journal

- AddPlayerWeaponItem: `coltsemi` (all)
- AddToInventory: `BOOK_OF_DAGON` (all), `CELLKEY` (all), `LUCAS_MACKEY_GUN` (all), `LUCAS_MACKEY_GUN` (1P?), `WINECELLARKEY` (all), `WINECELLARKEY` (?)
- IncrementMythosScore: `10F` (1P?), `1F` (1P?), `4F` (1P?), `5F` (1P?)
- JournalAddEntry: `1` (1P?), `2` (1P?)
- RemoveAllOfItem: `CELLKEY` (1P?), `ESO_DYNAMITE` (1P?), `LUCAS_MACKEY_GUN` (1P?), `PONAPESCRIPTURES` (1P?), `STOREROOMKEY` (1P?), `WINECELLARKEY` (1P?)
- RemovePlayerWeaponEx: `coltsemi` (1P?), `knife` (1P?), `shotgundouble` (1P?), `springfieldrifle` (1P?)

## Events (D_GenerateEvent, D_GenerateAiEvent, SendEvent → SetEventResponse)

An answer runs in the game that raised the event.

- `$szVar772` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `$szVar786` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `ActionFlame_Marine` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/marines/flame_marine/flame_marine_actioned.hfs
- `ActionGrabat` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/marines/grabat/grabat_actioned.hfs
- `ActionMackey` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyaction.hfs
- `Attack_Crawling` runs in one player: raised by g:marines_attack_crawling/generate_marines_attack_crawling.hfs → s:human/marines/marine1/marine1_attack_crawling.hfs, s:human/marines/marine2/marine2_attack_crawling.hfs
- `Attack_HillHybrid1` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/marines/marine2/marine2_attack_hill.hfs
- `Attack_Jack` runs in every game or one, depending on who started the raiser: raised by g:health_monitoring/monitor_flame_marine.hfs, g:health_monitoring/monitor_marines_on_ice.hfs, g:health_monitoring/monitor_marines_on_top.hfs, s:human/marines/flame_marine/flame_marine_shotbyplayer.hfs → s:human/marines/grabat/grabat_attack_jack.hfs, s:human/marines/marine1/marine1_attack_jack.hfs, s:human/marines/marine2/marine2_attack_jack.hfs
- `Attack_Mackey` runs in one player: raised by g:mackey/changehybridattacking.hfs → no answer found
- `Death` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/generic/generichybriddeathcount.hfs, s:hybrids/generic/generichybriddeathcountloud.hfs
- `EntranceHybrid1EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `EntranceHybrid2EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `EntranceHybrid3EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `EntranceHybrid4EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `EntranceHybrid5EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `EntranceHybrid6EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `GeneralConversationRequest` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:general/behaviour/willingtotalk.hfs
- `Grabat_Resume` runs in every game or one, depending on who started the raiser: raised by s:human/marines/marine1/marine1_move_onto_ice.hfs → no answer found
- `HeardSuspiciousSound` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/generic/generichybridheardsuspsound.hfs
- `HeardUrgentSound` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/generic/generichybridheardsound.hfs, s:hybrids/generic/genericwellhybridheardsound.hfs
- `Josiah_Attack` runs in every game or one, depending on who started the raiser: raised by g:josiahbentley/josiah_monitors_dist.hfs → s:josiah/josiah_attack.hfs
- `Josiah_Burn` runs in one player: raised by g:action_flame_thrower/player_actions_flame_thrower.hfs → s:josiah/josiah_burn.hfs
- `Josiah_To_Door` runs in every game or one, depending on who started the raiser: raised by g:josiahbentley/josiah_monitors_dist.hfs, s:josiah/josiah_attack.hfs, s:josiah/josiah_to_nest.hfs → s:josiah/josiah_to_door.hfs
- `Josiah_To_Nest` runs in one player: raised by g:action_flame_thrower/player_actions_flame_thrower.hfs, s:josiah/josiah_to_door.hfs → s:josiah/josiah_to_nest.hfs
- `LostTrackOfPlayer` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/marines/marine1/marine1_lost_track.hfs, s:human/marines/marine2/marine2_lost_track.hfs, s:hybrids/generic/generichybridlosttrack.hfs, s:hybrids/hillhybrids/hillhybrid1/hillhybrid1losttrack.hfs
- `Mackey_Dying` runs in one player: raised by g:mackey/monitor_mackey_health.hfs → s:human/mackey/mackey_dying.hfs
- `Mackey_Shot_By_Hybrid` runs in one player: raised by g:mackey/monitor_mackey_health.hfs → s:human/mackey/mackey_shot_by_hybrid.hfs
- `Marine1_Move_Onto_Ice` runs in every game or one, depending on who started the raiser: raised by g:grabat/glideplayerdownstairs.hfs, s:esoteric7.hfs, s:human/marines/marine2/marine2_move_onto_ice.hfs → s:human/marines/marine1/marine1_move_onto_ice.hfs
- `Marine2_Move_Onto_Ice` runs in every game or one, depending on who started the raiser: raised by g:grabat/glideplayerdownstairs.hfs, s:esoteric7.hfs, s:human/marines/grabat/grabat_convers.hfs → s:human/marines/marine2/marine2_move_onto_ice.hfs
- `Marine2_Resume` runs in every game or one, depending on who started the raiser: raised by s:human/marines/marine1/marine1_move_onto_ice.hfs → no answer found
- `Move_Crawling` runs in one player: raised by g:marines_attack_crawling/generate_marines_attack_crawling.hfs → s:stage4hybrid/crawlinghybrid1/crawlinghybrid1moves.hfs, s:stage4hybrid/crawlinghybrid2/crawlinghybrid2moves.hfs, s:stage4hybrid/crawlinghybrid3/crawlinghybrid3moves.hfs
- `PlayerEnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/entrancehybrids/entrancehybrid1/entrancehybrid1reposattack.hfs, s:hybrids/entrancehybrids/entrancehybrid2/entrancehybrid2reposattack.hfs, s:hybrids/entrancehybrids/entrancehybrid3/entrancehybrid3reposattack.hfs, s:hybrids/entrancehybrids/entrancehybrid4/entrancehybrid4reposattack.hfs
- `Repos_Search` runs in one player: raised by s:human/mackey/mackey_follows_player.hfs → no answer found
- `ResumeEndMindSwap` runs in every game or one, depending on who started the raiser: raised by g:action_flame_thrower/last_josiah_cut.hfs, g:action_flame_thrower/launch_josiah_pov.hfs, g:action_flame_thrower/launch_josiah_pov1.hfs, g:action_nodes/corr/player_should_be_careful.hfs → no answer found
- `RoamingHybrid1EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `RoamingHybrid2EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `RoamingHybrid3EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `RoamingHybrid4EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `RoamingHybrid5EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `RoamingHybrid6EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `RoamingHybrid7EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `ShotByPlayer` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackey_shot_by_player.hfs, s:human/marines/flame_marine/flame_marine_shotbyplayer.hfs, s:human/marines/grabat/grabatshotbyplayer.hfs, s:human/marines/marine1/marine1shotbyplayer.hfs
- `Shout_At_Jack` runs in every game or one, depending on who started the raiser: raised by s:human/marines/flame_marine/flame_marine_takes_up_position.hfs → s:human/marines/grabat/grabat_shouts_at_jack.hfs
- `Stop_Hybrid_Scripts` runs in one player: raised by g:mackey/changehybridattacking.hfs → no answer found
- `StopForConversation` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:general/behaviour/stopforconversation.hfs
- `Tactical_Retreat` runs in one player: raised by g:grabat/player_on_first_block.hfs → s:human/marines/marine1/marine1_attack_jack.hfs, s:human/marines/marine2/marine2_attack_jack.hfs
- `TunnelHybrid1EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `TunnelHybrid2EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `WellHybrid1EnteredView` runs in one player: raised by g:mackey/mackey_monitors_room.hfs → s:human/mackey/mackeyhybridentersview.hfs
- `WellHybrid1Patrol` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/wellhybrids/wellhybrid1/wellhybrid1patrol.hfs
- `WellHybrid2EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `WellHybrid2Patrol` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/wellhybrids/wellhybrid2/wellhybrid2patrol.hfs
- `WellHybrid3EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `WellHybrid3Patrol` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/wellhybrids/wellhybrid3/wellhybrid3patrol.hfs
- `WellHybrid4EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `WellHybrid4Patrol` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/wellhybrids/wellhybrid4/wellhybrid4patrol.hfs
- `WellHybrid5EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `WellHybrid5Patrol` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/wellhybrids/wellhybrid5/wellhybrid5patrol.hfs
- `WellHybrid6EnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:human/mackey/mackeyhybridentersview.hfs
- `WellHybrid6Patrol` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/wellhybrids/wellhybrid6/wellhybrid6patrol.hfs

## Globals that one player's scripts change and other scripts read

These are the candidates for sharing. Names that look per-player (speech, sound, camera, skip, sanity) probably stay local.

- `01_Flame_Pause`: set by one-player scripts 2 times, every-game scripts 0 times, read 3 times
- `02_Flame_Pause`: set by one-player scripts 2 times, every-game scripts 0 times, read 3 times
- `03_Flame_Pause`: set by one-player scripts 2 times, every-game scripts 0 times, read 3 times
- `04_Flame_Pause`: set by one-player scripts 2 times, every-game scripts 0 times, read 3 times
- `aChant_Names` (array): set by one-player scripts 11 times, every-game scripts 0 times, read 1 times
- `aChant_Times` (array): set by one-player scripts 11 times, every-game scripts 0 times, read 1 times
- `aHybrid_Names` (array): set by one-player scripts 13 times, every-game scripts 0 times, read 3 times
- `AiEventList` (array): set by one-player scripts 14 times, every-game scripts 0 times, read 1 times
- `Allow_Flame_Marine_Skip`: set by one-player scripts 3 times, every-game scripts 1 times, read 11 times; looks per-player
- `Allow_Grabat_Conv_Skip`: set by one-player scripts 1 times, every-game scripts 3 times, read 1 times; looks per-player
- `Allow_Mackey_Cell_Skip`: set by one-player scripts 3 times, every-game scripts 1 times, read 11 times; looks per-player
- `Allow_Mackey_Gun_Skip`: set by one-player scripts 3 times, every-game scripts 1 times, read 8 times; looks per-player
- `aLoud_Room_Names` (array): set by one-player scripts 9 times, every-game scripts 0 times, read 2 times
- `aMedium_Room_Names` (array): set by one-player scripts 6 times, every-game scripts 0 times, read 2 times
- `aQuiet_Room_Names` (array): set by one-player scripts 12 times, every-game scripts 0 times, read 2 times
- `aReposArray` (array): set by one-player scripts 6 times, every-game scripts 0 times, read 6 times
- `aStatuePuzzle` (array): set by one-player scripts 7 times, every-game scripts 2 times, read 21 times
- `aTimeArrayFloat` (array): set by one-player scripts 32 times, every-game scripts 3 times, read 1 times
- `AttackingArrayLower` (array): set by one-player scripts 26 times, every-game scripts 0 times, read 2 times
- `AttackingArrayUpper` (array): set by one-player scripts 13 times, every-game scripts 0 times, read 1 times
- `aWhisper_Names` (array): set by one-player scripts 5 times, every-game scripts 0 times, read 1 times; looks per-player
- `BookShelf_Speech`: set by one-player scripts 3 times, every-game scripts 1 times, read 1 times; looks per-player
- `Ceremony_Mural_Translated`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Current_Ceremony_Mural_Speech`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `Current_Mural_Book_Of_Dagon_Speech`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `Current_Mural_Speech`: set by one-player scripts 4 times, every-game scripts 1 times, read 1 times; looks per-player
- `Current_Statue_Speech`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `End_Left_Loop`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `End_Middle_Loop`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `End_Right_Loop`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `EntranceHybridNameList` (array): set by one-player scripts 14 times, every-game scripts 0 times, read 3 times
- `Fallen_Tunnel_Dyna_Speech`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `FlameThrower_Active`: set by one-player scripts 1 times, every-game scripts 3 times, read 2 times
- `Generate_Hybrid_Attack`: set by one-player scripts 1 times, every-game scripts 1 times, read 4 times
- `Gloabl_Crying_handle`: set by one-player scripts 1 times, every-game scripts 0 times, read 2 times; looks per-player
- `Gloabl_Respawning_Begun`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Global_Above_Well_Room_Door`: set by one-player scripts 1 times, every-game scripts 0 times, read 3 times
- `Global_Attack_Distance`: set by one-player scripts 2 times, every-game scripts 1 times, read 3 times
- `Global_Behind_Left_Pil`: set by one-player scripts 4 times, every-game scripts 1 times, read 2 times
- `Global_Behind_Right_Pil`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `Global_Button_Check`: set by one-player scripts 3 times, every-game scripts 0 times, read 1 times
- `Global_Current_Battle_Room`: set by one-player scripts 3 times, every-game scripts 1 times, read 27 times
- `Global_Currently_Activating`: set by one-player scripts 2 times, every-game scripts 0 times, read 1 times
- `Global_Door_Is_melted`: set by one-player scripts 2 times, every-game scripts 3 times, read 1 times
- `Global_EntranceH1_Repos`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Global_EntranceH2_Repos`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Global_EntranceH3_Repos`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Global_EntranceH4_Repos`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Global_EntranceH5_Repos`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Global_EntranceH6_Repos`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Global_First_Run`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Global_Grabat_Move_Int`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Global_Left_Pillar_Impacts`: set by one-player scripts 4 times, every-game scripts 1 times, read 3 times
- `Global_Left_Pillar_State`: set by one-player scripts 1 times, every-game scripts 1 times, read 6 times
- `Global_Loud_Limit`: set by one-player scripts 1 times, every-game scripts 0 times, read 2 times
- `Global_Lower_Doors_Force_Field`: set by one-player scripts 1 times, every-game scripts 0 times, read 3 times
- `Global_Mackey_Following`: set by one-player scripts 5 times, every-game scripts 1 times, read 4 times
- `Global_Mackey_Given_Weapon`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Global_Mackey_No_Speak`: set by one-player scripts 4 times, every-game scripts 1 times, read 5 times
- `Global_MainDoor_Battle`: set by one-player scripts 1 times, every-game scripts 0 times, read 3 times
- `Global_Marines_Attack_Player`: set by one-player scripts 9 times, every-game scripts 1 times, read 6 times
- `Global_MaxWind_Magnitude`: set by one-player scripts 1 times, every-game scripts 0 times, read 10 times
- `Global_Medium_Limit`: set by one-player scripts 1 times, every-game scripts 0 times, read 2 times
- `Global_MidWind_Magnitude`: set by one-player scripts 1 times, every-game scripts 0 times, read 5 times
- `Global_nInterupt_Speech`: set by one-player scripts 1 times, every-game scripts 1 times, read 4 times; looks per-player
- `Global_Player_In_Flame_Marine_Way`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `Global_Player_Location_Int`: set by one-player scripts 1 times, every-game scripts 1 times, read 4 times
- `Global_Player_On_First_Block`: set by one-player scripts 2 times, every-game scripts 2 times, read 5 times
- `Global_Player_Pos_For_Briefing`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `Global_Player_Safe`: set by one-player scripts 3 times, every-game scripts 0 times, read 1 times
- `Global_Ponape_Translated`: set by one-player scripts 1 times, every-game scripts 2 times, read 3 times
- `Global_Positional_Chant`: set by one-player scripts 20 times, every-game scripts 0 times, read 4 times
- `Global_Quiet_Limit`: set by one-player scripts 1 times, every-game scripts 0 times, read 2 times
- `Global_Right_Pillar_Impacts`: set by one-player scripts 4 times, every-game scripts 1 times, read 3 times
- `Global_Right_Pillar_State`: set by one-player scripts 1 times, every-game scripts 1 times, read 8 times
- `Global_Scene`: set by one-player scripts 8 times, every-game scripts 3 times, read 3 times
- `Global_Statue_Puz_Pos`: set by one-player scripts 7 times, every-game scripts 1 times, read 4 times
- `Global_Upper_Doors_Force_Field`: set by one-player scripts 1 times, every-game scripts 0 times, read 3 times
- `Global_UpperLeft_Battle`: set by one-player scripts 1 times, every-game scripts 0 times, read 3 times
- `Global_UpperRight_Battle`: set by one-player scripts 1 times, every-game scripts 0 times, read 3 times
- `Global_Wind_Strength`: set by one-player scripts 4 times, every-game scripts 1 times, read 18 times
- `GlobalLoopStopper`: set by one-player scripts 10 times, every-game scripts 1 times, read 3 times
- `Howling_Wind_Fade_Global`: set by one-player scripts 1 times, every-game scripts 0 times, read 9 times; looks per-player
- `Howling_Wind_Global`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times
- `Ice_Respawn`: set by one-player scripts 2 times, every-game scripts 1 times, read 12 times
- `In_Front_Of_Flame`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `Jacks_Turn_On_Ladder`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Josiah_Burning`: set by one-player scripts 2 times, every-game scripts 2 times, read 2 times
- `Josiah_Dyna_Speech`: set by one-player scripts 3 times, every-game scripts 1 times, read 1 times; looks per-player
- `Josiah_In_DoorWay`: set by one-player scripts 3 times, every-game scripts 1 times, read 6 times
- `Lucas_Dying_Randomiser`: set by one-player scripts 4 times, every-game scripts 1 times, read 1 times
- `Lucas_Shot_By_Hybrid_Randomiser`: set by one-player scripts 4 times, every-game scripts 1 times, read 1 times
- `Lucas_Speech_Randomiser`: set by one-player scripts 5 times, every-game scripts 1 times, read 2 times; looks per-player
- `Lucas_Spotted_Randomiser`: set by one-player scripts 4 times, every-game scripts 1 times, read 1 times
- `Mackey_Door_Dyna_Speech`: set by one-player scripts 3 times, every-game scripts 1 times, read 1 times; looks per-player
- `Mackey_Next_Talk_Time`: set by one-player scripts 3 times, every-game scripts 1 times, read 5 times
- `Mackey_Previous_Dying_Health`: set by one-player scripts 1 times, every-game scripts 4 times, read 1 times
- `Mackey_Previous_Health`: set by one-player scripts 2 times, every-game scripts 4 times, read 1 times
- `Mackey_Raised_Lid`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `Mackey_Talking`: set by one-player scripts 6 times, every-game scripts 1 times, read 5 times
- `Marine1_Died`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `Marine2_Died`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `Marine_Dyna_Speech`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `Marine_Names` (array): set by one-player scripts 10 times, every-game scripts 0 times, read 2 times
- `Mural_Dagon_Translated`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `NameList` (array): set by one-player scripts 13 times, every-game scripts 0 times, read 1 times
- `nMackeyGreetingAlreadyRunning`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `nRamona_Effect_Handle1`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times; looks per-player
- `nRamona_Effect_Handle2`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times; looks per-player
- `nRamona_Effect_Handle3`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times; looks per-player
- `nRelease_Mackey`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `P07_nPlayerPickedUpAmmoRifle` (persistent, carries to later levels): set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `P07_nPlayerPickedUpRifle` (persistent, carries to later levels): set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Player_Actioning_Safe`: set by one-player scripts 3 times, every-game scripts 1 times, read 1 times
- `Player_Blocks_Winch`: set by one-player scripts 2 times, every-game scripts 1 times, read 3 times
- `Player_Has_Mackey`: set by one-player scripts 1 times, every-game scripts 1 times, read 4 times
- `Player_Holding_On`: set by one-player scripts 2 times, every-game scripts 0 times, read 3 times
- `Player_Is_In_Scary_Room`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `Player_Temple_Location`: set by one-player scripts 3 times, every-game scripts 0 times, read 3 times
- `Protected_Door_Speech`: set by one-player scripts 4 times, every-game scripts 1 times, read 2 times; looks per-player
- `Secret_First_Close`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `Third_Ice_Cracked`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `To_Nest`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `TrapDoor_Speech`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `WellHybridNameList` (array): set by one-player scripts 14 times, every-game scripts 0 times, read 3 times
- `Winch_Played_Once`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
