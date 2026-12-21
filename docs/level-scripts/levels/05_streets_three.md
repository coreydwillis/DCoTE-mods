# 05 Streets Three level scripts

Bundle `Scripts\05_streets_three.bat`. Made by the level script survey on 2026-12-16 from the GOG game files. `dcotemod level logic` gives the same facts for tools.

Sub-levels named here: 05_STREETS_THREE_PT2.

## Who runs what

380 scripts: 101 run in every game (level start and everything it starts), 191 run only in the game of the player who set them off (101 confirmed from the level file, 90 likely), 11 run in both ways, 37 nothing starts by name, 40 debug.

"1P" below marks a change made by a one-player script: in co-op it happens only in that player's game unless the multiplayer layer shares it. "all" means every game does it by itself.

## What co-op has to share in this level

214 changes are made by one-player scripts: 167 world state changes, 34 one-time world actions (cutscenes, animations, level changes), 13 character changes. Each is listed in the sections below with **1P**.

## Level changes

- LoadLevel `MISC03_ASYLUM_CUTSCENE_FEDS` from g:skipcutscene/outoftown/outoftownskiptruckscene.hfs (1P?)
- LoadSubLevel `05_STREETS_THREE_PT2` from s:jack/jackdriventodocks.hfs (1P)
- LoadLevel `MISC03_ASYLUM_CUTSCENE_FEDS` from s:jack/jackfinalcutscene.hfs (all+1P)

## Object hooks (from the level file)

Every hook runs only in the game of the player who set it off.

- 05_STREETS_THREE_A `CAN_ACROSS_SOUTH_STORAGE` trigger walked into → g:triggers/cannery/canneryclosertoruth.hfs
- 05_STREETS_THREE_A `CAN_ACROSS_SOUTH_STORAGE` trigger walked out of → g:triggers/cannery/cannerysouthofruth.hfs
- 05_STREETS_THREE_A `CAN_ACROSS_WEST_STORAGE` trigger walked into → g:triggers/cannery/canneryruthshouttojack.hfs
- 05_STREETS_THREE_A `CAN_BELOW_BREAKABLE_LEDGE` trigger walked into → g:triggers/cannery/canneryplayeronruthledge.hfs
- 05_STREETS_THREE_A `CAN_BELOW_RUTH_LEDGE_BEAM` trigger walked into → g:triggers/cannery/canneryontobeamsfromruthledge.hfs
- 05_STREETS_THREE_A `CAN_LEDGE_FALL_AREA` trigger walked into → g:triggers/cannery/canneryplayerunderruthledge.hfs
- 05_STREETS_THREE_A `CAN_LEDGE_FALL_AREA` trigger walked out of → g:triggers/cannery/canneryplayernotunderruthledge.hfs
- 05_STREETS_THREE_A `CAN_MAIN_ENTRANCE_DOOR` trigger walked into → g:triggers/cannery/cannerymovetruck.hfs
- 05_STREETS_THREE_A `CAN_MAIN_EXIT_DOOR_SND` trigger walked into → g:triggers/exterior/extplayerenteredexteriorfrommainstore.hfs
- 05_STREETS_THREE_A `CAN_MAIN_EXIT_DOOR_SND` trigger walked out of → g:triggers/exterior/extplayerexitedexteriortomainstore.hfs
- 05_STREETS_THREE_A `CAN_MIDDLE_OF_COLD_ROOM_COR` trigger walked into → g:triggers/cannery/cannerytowardsprocesshybrids.hfs
- 05_STREETS_THREE_A `CAN_MIDDLE_OF_COLD_ROOM_COR` trigger walked out of → g:triggers/cannery/canneryawayfromprocesshybrids.hfs
- 05_STREETS_THREE_A `CAN_NEAR_ROOF_BEAM_W_END` trigger walked out of → g:triggers/cannery/canneryawayfromroofbeams.hfs
- 05_STREETS_THREE_A `CAN_NORTH_SHATTER_WINDOW_SND` trigger walked into → g:triggers/cannery/cannerystoproofweather.hfs
- 05_STREETS_THREE_A `CAN_NORTH_SHATTER_WINDOW_SND` trigger walked out of → g:triggers/cannery/canneryplayroofweather.hfs
- 05_STREETS_THREE_A `CAN_N_END_OF_COLD_ROOM_CORRIDOR` trigger walked into → g:triggers/cannery/cannerystoragesideofofficebalcony.hfs
- 05_STREETS_THREE_A `CAN_N_END_OF_COLD_ROOM_CORRIDOR` trigger walked out of → g:triggers/cannery/canneryprocesssideofofficebalcony.hfs
- 05_STREETS_THREE_A `CAN_PROCESS_ROOM_EXIT` trigger walked into → g:triggers/cannery/cannerytowardsyardbalcony.hfs
- 05_STREETS_THREE_A `CAN_PROCESS_ROOM_EXIT` trigger walked out of → g:triggers/cannery/canneryawayfromyardbalcony.hfs
- 05_STREETS_THREE_A `CAN_ROOF_BEAM_NEAR_W_END` trigger walked into → g:triggers/cannery/canneryruthshouttojackonroof.hfs
- 05_STREETS_THREE_A `CAN_ROOF_BEAM_W_END` trigger walked into → g:triggers/cannery/canneryontobeamsfromruthledge.hfs
- 05_STREETS_THREE_A `CAN_ROOF_BEAM_W_END` trigger walked out of → g:triggers/cannery/canneryontoruthledgefrombeams.hfs
- 05_STREETS_THREE_A `CAN_ROOF_EXT_DOOR` trigger walked into → g:triggers/cannery/canneryplayerinledgearea.hfs
- 05_STREETS_THREE_A `CAN_ROOF_EXT_DOOR` trigger walked out of → g:triggers/cannery/canneryplayeroutofledgearea.hfs
- 05_STREETS_THREE_A `CAN_ROOF_EXT_DOOR_SND` trigger walked into → g:triggers/cannery/canneryplayerleftroofroom.hfs
- 05_STREETS_THREE_A `CAN_ROOF_EXT_DOOR_SND` trigger walked out of → g:triggers/cannery/canneryplayerenteredroofroom.hfs
- 05_STREETS_THREE_A `CAN_ROOF_EXT_DOOR_STORE_AREA` trigger walked into → g:triggers/cannery/cannerytowardsstorehybrids.hfs
- 05_STREETS_THREE_A `CAN_ROOF_EXT_DOOR_STORE_AREA` trigger walked out of → g:triggers/cannery/canneryawayfromstorehybrids.hfs
- 05_STREETS_THREE_A `CAN_ROOF_LEDGE_DOOR` trigger walked into → g:triggers/cannery/canneryplayeronstorageroof.hfs
- 05_STREETS_THREE_A `CAN_ROOF_LEDGE_DOOR` trigger walked out of → g:triggers/cannery/canneryplayerleftstorageroof.hfs
- 05_STREETS_THREE_A `CAN_ROOF_LEDGE_DOOR_SND` trigger walked into → g:triggers/cannery/canneryplayerleftmainstoretoroof.hfs
- 05_STREETS_THREE_A `CAN_ROOF_LEDGE_DOOR_SND` trigger walked out of → g:triggers/cannery/canneryplayerenteredmainstorefromroof.hfs
- 05_STREETS_THREE_A `CAN_RUTH_FALL_DEATH_POS` trigger comes into view → g:triggers/visibility/cannery/canseeruthdead.hfs
- 05_STREETS_THREE_A `CAN_RUTH_LEDGE_DOOR` trigger walked into → g:triggers/cannery/canneryplayeronstorageroof.hfs
- 05_STREETS_THREE_A `CAN_RUTH_LEDGE_DOOR` trigger walked out of → g:triggers/cannery/canneryplayerleftstorageroof.hfs
- 05_STREETS_THREE_A `CAN_RUTH_LEDGE_DOOR_SND` trigger walked into → g:triggers/cannery/canneryplayerleftmainstoretoroof.hfs
- 05_STREETS_THREE_A `CAN_RUTH_LEDGE_DOOR_SND` trigger walked out of → g:triggers/cannery/canneryplayerenteredmainstorefromroof.hfs
- 05_STREETS_THREE_A `CAN_SOUTH_COLD_ROOM_CORRIDOR` trigger walked into → g:triggers/cannery/cannerynearruthandhybridcoldroom.hfs
- 05_STREETS_THREE_A `CAN_SOUTH_COLD_ROOM_CORRIDOR` trigger walked out of → g:triggers/cannery/cannerynotnearruthandhybridcoldroom.hfs
- 05_STREETS_THREE_A `CAN_SOUTH_SHATTER_WINDOW_SND` trigger walked into → g:triggers/cannery/cannerystoproofweather.hfs
- 05_STREETS_THREE_A `CAN_SOUTH_SHATTER_WINDOW_SND` trigger walked out of → g:triggers/cannery/canneryplayroofweather.hfs
- 05_STREETS_THREE_A `CAN_STORAGE_ENTRANCE` trigger walked into → g:triggers/cannery/cannerytowardsstorehybrids.hfs
- 05_STREETS_THREE_A `CAN_STORAGE_ENTRANCE` trigger walked out of → g:triggers/cannery/canneryawayfromstorehybrids.hfs
- 05_STREETS_THREE_A `CAN_STORAGE_ROOF_BEAMS` trigger walked into → g:triggers/cannery/canneryplayerfallofroofbeams.hfs
- 05_STREETS_THREE_A `CAN_S_END_OF_COLD_ROOM_CORRIDOR` trigger walked into → g:triggers/cannery/canneryintocoldroomcorridorarea.hfs
- 05_STREETS_THREE_A `CAN_S_END_OF_COLD_ROOM_CORRIDOR` trigger walked out of → g:triggers/cannery/canneryintostoragearea.hfs
- 05_STREETS_THREE_A `COAST_EAST_OF_SHED` trigger walked into → g:triggers/coast/coasttruckspotted.hfs
- 05_STREETS_THREE_A `COAST_END_OF_CHURCH` trigger walked into → g:triggers/coast/coasthybridchurchfrontoutofview.hfs
- 05_STREETS_THREE_A `COAST_NORTH_OF_DOCKS` trigger walked into → g:triggers/coast/coastdockhybridsinview.hfs
- 05_STREETS_THREE_A `COAST_START_OF_SHED` trigger walked into → g:triggers/coast/coasthybridchurchsiderunfromchurch.hfs
- 05_STREETS_THREE_A `DOCK_BEGINNING_OF_ALLEY` trigger walked into → g:triggers/docks/docksinalley.hfs
- 05_STREETS_THREE_A `DOCK_BEGINNING_OF_ALLEY` trigger walked out of → g:triggers/docks/docksoutofalley.hfs
- 05_STREETS_THREE_A `DOCK_COASTAL_ENTRANCE` trigger walked into → g:triggers/docks/docksenterfromcoast.hfs
- 05_STREETS_THREE_A `DOCK_ENTER_DOCK_STREET` trigger walked into → g:triggers/docks/docksenterdockstreet.hfs
- 05_STREETS_THREE_A `DOCK_ENTER_PARKING_STREET` trigger walked into → g:triggers/docks/docksenterparkingstreet.hfs
- 05_STREETS_THREE_A `DOCK_N_END_OF_CAN_E_SIDE` trigger walked out of → g:triggers/docks/docksapproachingdockhybrids.hfs
- 05_STREETS_THREE_A `DOCK_OPPOSITE_DOCK_GATE` trigger walked into → g:triggers/docks/dockspreventhybridslosingtrackofplayer.hfs
- 05_STREETS_THREE_A `DOCK_OPPOSITE_DOCK_GATE` trigger walked out of → g:triggers/docks/docksallowhybridstolosetrackofplayer.hfs
- 05_STREETS_THREE_A `DOCK_ROAD_NEXT_TO_ALLEY` trigger walked into → g:triggers/docks/dockspassingalley.hfs
- 05_STREETS_THREE_A `DOCK_SOUTH_OF_ENTRANCE_ONTO_DOCK` trigger walked into → g:triggers/docks/dockskilljack.hfs
- 05_STREETS_THREE_A `DOCK_START_OF_SEA_FRONT_ROAD` trigger walked into → g:triggers/docks/docksstartofseafrontroad.hfs
- 05_STREETS_THREE_A `DOCK_S_END_OF_CAN_E_SIDE` trigger walked out of → g:triggers/docks/docksapproachingcanneryhybrids.hfs
- 05_STREETS_THREE_A `END_OF_FIFTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsexitfifthstreet.hfs
- 05_STREETS_THREE_A `END_OF_FIRST_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsescapeesspotted.hfs
- 05_STREETS_THREE_A `END_OF_SIXTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsexitsixthstreet.hfs
- 05_STREETS_THREE_A `END_OF_THIRD_STRECH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsexitthirdstreet.hfs
- 05_STREETS_THREE_A `EXT_BOTTOM_OF_BACK_YARD_RAMP` trigger walked into → g:triggers/exterior/extruthruntotruck.hfs
- 05_STREETS_THREE_A `EXT_BOTTOM_OF_CRATES_BELOW_WINDOW` trigger walked into → g:triggers/exterior/extcanruthclimbeoutofwindow.hfs
- 05_STREETS_THREE_A `EXT_BRIAN_IN_CAR_AT_REAR_OF_CANNERY` trigger used → g:actionnodes/exterior/exterioractionbrian.hfs
- 05_STREETS_THREE_A `EXT_CAN_REAR_MIDDLE_OF_TOP_FLOOR` trigger walked into → g:triggers/cannery/canneryplayeroutofledgearea.hfs
- 05_STREETS_THREE_A `EXT_CAN_REAR_MIDDLE_OF_TOP_FLOOR` trigger walked out of → g:triggers/cannery/canneryplayerinledgearea.hfs
- 05_STREETS_THREE_A `EXT_MIDDLE_OF_1ST_GETAWAY_STREET_SND` trigger walked into → g:triggers/exterior/extplayerexitedexteriortomainstore.hfs
- 05_STREETS_THREE_A `EXT_MIDDLE_OF_1ST_GETAWAY_STREET_SND` trigger walked out of → g:triggers/exterior/extmovingtowardscannery.hfs
- 05_STREETS_THREE_A `EXT_RUTH_ESCAPE_WINDOW_SND` trigger walked into → g:triggers/exterior/extplayerenteredcannerythroughwindow.hfs
- 05_STREETS_THREE_A `EXT_RUTH_ESCAPE_WINDOW_SND` trigger walked out of → g:triggers/exterior/extplayerleftcannerythroughwindow.hfs
- 05_STREETS_THREE_A `HYBRID_TRUCK_CANISTERS` trigger comes into view → g:triggers/shoot/coast/coastblowuphybridtruck.hfs
- 05_STREETS_THREE_A `INSIDE_NORTH_END_OF_COAST_TUNNEL` trigger walked into → g:triggers/coast/coasthybridshedoutofview.hfs
- 05_STREETS_THREE_A `JAIL_MIDDLE_OF_THIRD_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetshybridfireescapecanseeplayer.hfs
- 05_STREETS_THREE_A `JAIL_START_OF_THIRD_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetshybridporchcanseeplayer.hfs
- 05_STREETS_THREE_A `LEAVING_STREETS_OF_INNSMOUTH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsentercoast.hfs
- 05_STREETS_THREE_A `MIDDLE_OF_FIFTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsmiddleoffifthstreet.hfs
- 05_STREETS_THREE_A `MIDDLE_OF_SIXTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsmiddleofsixthstreet.hfs
- 05_STREETS_THREE_A `MIDDLE_OF_STATION_PLATFORM` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetseastendofstationplatform.hfs
- 05_STREETS_THREE_A `OUTSIDE_SOUTH_END_OF_COAST_TUNNEL` trigger walked into → g:triggers/coast/coasthybridbrokenfenceoutofview.hfs
- 05_STREETS_THREE_A `PH_JAILBREAK_FAKE_DOOR_01` fakedoor tried → g:general/genericactionfakedoor.hfs
- 05_STREETS_THREE_A `PLAN_TRAIN_END_OF_FORTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsexitforthstreet.hfs
- 05_STREETS_THREE_A `PLAN_TRAIN_MIDDLE_OF_FORTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsmiddleofforthstreet.hfs
- 05_STREETS_THREE_A `SHOOT_CANNERY_PADLOCK` trigger comes into view → g:triggers/shoot/cannery/canneryaccesstorearcannery.hfs
- 05_STREETS_THREE_A `START_OF_FIFTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsenterfifthstreet.hfs
- 05_STREETS_THREE_A `START_OF_FORTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsenterforthstreet.hfs
- 05_STREETS_THREE_A `START_OF_SEVENTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsenterseventhstreet.hfs
- 05_STREETS_THREE_A `START_OF_SIXTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsentersixthstreet.hfs
- 05_STREETS_THREE_A `STATION_ALLEY_ENTRANCE_TO_EAST_RAIL_LINE` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsstationalleyentrancetoeastrailline.hfs
- 05_STREETS_THREE_A `WEST_END_OF_EAST_RAIL_LINE` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetswestendofeastrailline.hfs
- 05_STREETS_THREE_A `WEST_END_OF_STATION_PLATFORM` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetswestendofstationplatform.hfs
- 05_STREETS_THREE_A `WEST_ENTRANCE_TO_EAST_RAIL_LINE` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetswestentrancetoeastrailline.hfs
- 05_STREETS_THREE_B `COAST_EAST_OF_SHED` trigger walked into → g:triggers/coast/coasttruckspotted.hfs
- 05_STREETS_THREE_B `COAST_END_OF_CHURCH` trigger walked into → g:triggers/coast/coasthybridchurchfrontoutofview.hfs
- 05_STREETS_THREE_B `COAST_START_OF_SHED` trigger walked into → g:triggers/coast/coasthybridchurchsiderunfromchurch.hfs
- 05_STREETS_THREE_B `DOCK_COASTAL_ENTRANCE` trigger walked into → g:triggers/docks/docksenterfromcoast.hfs
- 05_STREETS_THREE_B `DOCK_START_OF_SEA_FRONT_ROAD` trigger walked into → g:triggers/docks/docksstartofseafrontroad.hfs
- 05_STREETS_THREE_B `END_OF_FIFTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsexitfifthstreet.hfs
- 05_STREETS_THREE_B `END_OF_FIRST_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsescapeesspotted.hfs
- 05_STREETS_THREE_B `END_OF_SIXTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsexitsixthstreet.hfs
- 05_STREETS_THREE_B `END_OF_THIRD_STRECH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsexitthirdstreet.hfs
- 05_STREETS_THREE_B `HYBRID_TRUCK_CANISTERS` trigger comes into view → g:triggers/shoot/coast/coastblowuphybridtruck.hfs
- 05_STREETS_THREE_B `INSIDE_NORTH_END_OF_COAST_TUNNEL` trigger walked into → g:triggers/coast/coasthybridshedoutofview.hfs
- 05_STREETS_THREE_B `JAIL_MIDDLE_OF_THIRD_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetshybridfireescapecanseeplayer.hfs
- 05_STREETS_THREE_B `JAIL_START_OF_THIRD_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetshybridporchcanseeplayer.hfs
- 05_STREETS_THREE_B `LEAVING_STREETS_OF_INNSMOUTH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsentercoast.hfs
- 05_STREETS_THREE_B `MIDDLE_OF_FIFTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsmiddleoffifthstreet.hfs
- 05_STREETS_THREE_B `MIDDLE_OF_SIXTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsmiddleofsixthstreet.hfs
- 05_STREETS_THREE_B `OUTSIDE_SOUTH_END_OF_COAST_TUNNEL` trigger walked into → g:triggers/coast/coasthybridbrokenfenceoutofview.hfs
- 05_STREETS_THREE_B `PLAN_TRAIN_END_OF_FORTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsexitforthstreet.hfs
- 05_STREETS_THREE_B `PLAN_TRAIN_MIDDLE_OF_FORTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsmiddleofforthstreet.hfs
- 05_STREETS_THREE_B `REVOLVER_CANNERY_EXTERIOR` maxpickup picked up → g:maxpickups/docks/docksgetrevolver.hfs
- 05_STREETS_THREE_B `START_OF_FIFTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsenterfifthstreet.hfs
- 05_STREETS_THREE_B `START_OF_FORTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsenterforthstreet.hfs
- 05_STREETS_THREE_B `START_OF_SEVENTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsenterseventhstreet.hfs
- 05_STREETS_THREE_B `START_OF_SIXTH_STRETCH` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetsentersixthstreet.hfs
- 05_STREETS_THREE_B `VISTRIG_INIT_TRUCK_PASSENGER_SEAT` trigger comes into view → g:triggers/visibility/trucktodocks/inittruckramonaposinview.hfs
- 05_STREETS_THREE_B `WEST_END_OF_EAST_RAIL_LINE` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetswestendofeastrailline.hfs
- 05_STREETS_THREE_B `WEST_END_OF_STATION_PLATFORM` trigger walked into → g:triggers/innsmouthstreets/innsmouthstreetswestendofstationplatform.hfs

## Collision barriers (static physics)

- **1P** `COLLAPSING_WALKWAY` SetStaticPhysicsCollidable: 0/0 by g:timers/cannery/canneryruthledgecollapse.hfs (1P)
- **1P** `FALLEN_CANNERY_CRATES` SetStaticPhysicsCollidable: 1/0 by g:timers/cannery/canneryruthledgecollapse.hfs (1P)
- **1P** `GATE_ENT_BLOCK` SetStaticPhysicsCollidable: 1/1 by g:triggers/cannery/cannerymovetruck.hfs (1P)

## Triggers

- **1P** `CAN_BELOW_RUTH_LEDGE_BEAM` EnablePlanarTrigger: 0 by g:timers/cannery/canneryruthledgecollapse.hfs (1P); 0 by g:triggers/cannery/canneryontobeamsfromruthledge.hfs (1P); 0 by g:triggers/exterior/extcanruthclimbeoutofwindow.hfs (1P); 0 by s:ruth/ruthdeathscript.hfs (?)
- **1P** `CAN_MAIN_ENTRANCE_DOOR` EnablePlanarTrigger: 0 by g:triggers/cannery/cannerymovetruck.hfs (1P)
- **1P** `CAN_MAIN_ENTRANCE_DOOR_02` EnablePlanarTrigger: 0 by g:timers/ruthmindswapavailability.hfs (1P?)
- **1P** `CAN_MAIN_EXIT_DOOR_02` EnablePlanarTrigger: 0 by g:triggers/shoot/cannery/canneryaccesstorearcannery.hfs (1P)
- **1P** `CAN_ROOF_BEAM_W_END` EnablePlanarTrigger: 0 by g:timers/cannery/canneryruthledgecollapse.hfs (1P); 0 by g:triggers/cannery/canneryontobeamsfromruthledge.hfs (1P); 0 by g:triggers/exterior/extcanruthclimbeoutofwindow.hfs (1P); 1 by g:triggers/shoot/cannery/canneryaccesstorearcannery.hfs (1P) (+1 more)
- **1P** `CAN_ROOF_LEDGE_DOOR_02` EnablePlanarTrigger: 0 by g:triggers/shoot/cannery/canneryaccesstorearcannery.hfs (1P)
- **1P** `CAN_RUTH_LEDGE_DOOR_02` EnablePlanarTrigger: 0 by g:triggers/exterior/extcanruthclimbeoutofwindow.hfs (1P)
- **1P** `COAST_EAST_OF_SHED` EnablePlanarTrigger: 0 by g:triggers/coast/coasttruckspotted.hfs (1P)
- **1P** `COAST_END_OF_CHURCH` EnablePlanarTrigger: 0 by g:triggers/coast/coasthybridchurchfrontoutofview.hfs (1P)
- **1P** `COAST_NORTH_OF_DOCKS` EnablePlanarTrigger: 0 by g:triggers/coast/coastdockhybridsinview.hfs (1P)
- **1P** `COAST_START_OF_SHED` EnablePlanarTrigger: 0 by g:triggers/coast/coasthybridchurchsiderunfromchurch.hfs (1P)
- **1P** `DOCK_COASTAL_ENTRANCE` EnablePlanarTrigger: 0 by g:triggers/docks/docksenterfromcoast.hfs (1P)
- **1P** `DOCK_START_OF_SEA_FRONT_ROAD` EnablePlanarTrigger: 0 by g:triggers/docks/docksstartofseafrontroad.hfs (1P)
- **1P** `END_OF_FIFTH_STRETCH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsexitfifthstreet.hfs (1P)
- **1P** `END_OF_FIRST_STRETCH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsescapeesspotted.hfs (1P)
- **1P** `END_OF_SIXTH_STRETCH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsexitsixthstreet.hfs (1P)
- **1P** `END_OF_THIRD_STRECH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsexitthirdstreet.hfs (1P)
- **1P** `EXT_BOTTOM_OF_BACK_YARD_RAMP` EnablePlanarTrigger: 0 by g:timers/cannery/canneryruthledgecollapse.hfs (1P); 0 by g:triggers/exterior/extruthruntotruck.hfs (1P); 0 by s:ruth/ruthdeathscript.hfs (?); 0 by s:ruth/ruthfollowjackfromroofstatus.hfs (1P) (+2 more)
- **1P** `EXT_BOTTOM_OF_CRATES_BELOW_WINDOW` EnablePlanarTrigger: 0 by g:timers/cannery/canneryruthledgecollapse.hfs (1P); 0 by g:triggers/exterior/extcanruthclimbeoutofwindow.hfs (1P); 0 by s:ruth/ruthdeathscript.hfs (?); 0 by s:ruth/ruthfollowjackfromroofstatus.hfs (1P) (+2 more)
- **1P** `INSIDE_NORTH_END_OF_COAST_TUNNEL` EnablePlanarTrigger: 0 by g:triggers/coast/coasthybridshedoutofview.hfs (1P)
- **1P** `LEAVING_STREETS_OF_INNSMOUTH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsentercoast.hfs (1P)
- **1P** `MIDDLE_OF_FIFTH_STRETCH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsmiddleoffifthstreet.hfs (1P)
- **1P** `MIDDLE_OF_SIXTH_STRETCH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsmiddleofsixthstreet.hfs (1P)
- **1P** `OUTSIDE_SOUTH_END_OF_COAST_TUNNEL` EnablePlanarTrigger: 0 by g:triggers/coast/coasthybridbrokenfenceoutofview.hfs (1P)
- **1P** `PLANTRIG_CANCOLDRM_WALKWAY_MIDDLE` EnablePlanarTrigger: 0 by g:triggers/cannery/cannerybalconyhybridschangepatrol.hfs (1P?)
- **1P** `PLANTRIG_CANROOFROOM_MIDDLE_02` EnablePlanarTrigger: 0 by g:triggers/cannery/canneryaddhybridsforroof.hfs (1P?)
- **1P** `PLANTRIG_CANSTORERM_CROUCH_CRATES_ENTRANCE` EnablePlanarTrigger: 0 by g:triggers/shoot/cannery/canneryaccesstorearcannery.hfs (1P)
- **1P** `PLANTRIG_CAN_N_OFFICE_COR` EnablePlanarTrigger: 0 by g:timers/ruthmindswapavailability.hfs (1P?); 0 by g:triggers/cannery/canneryruthmindswapavailability2.hfs (1P?)
- **1P** `PLANTRIG_DOCK_S_END_CANNERY_ROAD` EnablePlanarTrigger: 0 by g:fromscript/ruthmindswap.hfs (1P?); 0 by g:timers/ruthmindswapavailability.hfs (1P?)
- **1P** `PLANTRIG_DOCK_TRUCK_GATE_DOORS` EnablePlanarTrigger: 0 by g:triggers/docks/docksstartupseafronthybrids.hfs (1P?)
- **1P** `PLAN_TRAIN_END_OF_FORTH_STRETCH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsexitforthstreet.hfs (1P)
- **1P** `PLAN_TRAIN_MIDDLE_OF_FORTH_STRETCH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsmiddleofforthstreet.hfs (1P)
- **1P** `START_OF_FIFTH_STRETCH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsenterfifthstreet.hfs (1P)
- **1P** `START_OF_FORTH_STRETCH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsenterforthstreet.hfs (1P)
- **1P** `START_OF_SEVENTH_STRETCH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsenterseventhstreet.hfs (1P)
- **1P** `START_OF_SIXTH_STRETCH` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetsentersixthstreet.hfs (1P)
- **1P** `WEST_END_OF_EAST_RAIL_LINE` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetswestendofeastrailline.hfs (1P)
- **1P** `WEST_END_OF_STATION_PLATFORM` EnablePlanarTrigger: 0 by g:triggers/innsmouthstreets/innsmouthstreetswestendofstationplatform.hfs (1P)
- **1P** `CAN_LEDGE_FALL_AREA` EnableCylinderTrigger: 0 by g:timers/cannery/canneryruthledgecollapse.hfs (1P); 0 by g:triggers/exterior/extcanruthclimbeoutofwindow.hfs (1P); 0 by s:ruth/ruthdeathscript.hfs (?)
- **1P** `CAN_NEAR_ROOF_BEAM_W_END` EnableCylinderTrigger: 0 by g:timers/cannery/canneryruthledgecollapse.hfs (1P); 0 by g:triggers/cannery/canneryontobeamsfromruthledge.hfs (1P); 1 by g:triggers/cannery/canneryontoruthledgefrombeams.hfs (1P); 0 by g:triggers/exterior/extcanruthclimbeoutofwindow.hfs (1P) (+2 more)
- **1P** `CYLTRIG_CAN_RUTH_HIDING` EnableCylinderTrigger: 0 by g:triggers/cannery/cannerytalktoruthonledgewhennear.hfs (1P?); 0 by g:triggers/shoot/cannery/canneryaccesstorearcannery.hfs (1P)
- **1P** `CAN_RUTH_FALL_DEATH_POS` EnableVisibilityTrigger: 0 by g:triggers/visibility/cannery/canseeruthdead.hfs (1P); 1 by s:ruth/ruthdeadaftercollapsingledge.hfs (1P)
- **1P** `VISTRIG_CAN_RUTH_FALL_DEATH_POS_PHRASE` EnableVisibilityTrigger: 0 by g:triggers/visibility/cannery/canseeruthdeadphrase.hfs (1P?); 1 by s:ruth/ruthdeadaftercollapsingledge.hfs (1P)
- **1P** `VISTRIG_CAN_RUTH_LEDGE_FROM_BELOW_01` EnableVisibilityTrigger: 1 by g:triggers/cannery/canneryinstoreroomfloorarea.hfs (1P?); 0 by g:triggers/cannery/canneryleftstoreroomfloorarea.hfs (1P?); 1 by g:triggers/cannery/canneryplayerfallofroofbeams.hfs (1P)
- **1P** `VISTRIG_INIT_TRUCK_PASSENGER_SEAT` EnableVisibilityTrigger: 0 by g:triggers/visibility/trucktodocks/inittruckramonaposinview.hfs (1P); 1 by s:jack/jackrideinbackoftruck.hfs (all); 0 by s:jack/jackrideinbackoftruck.hfs (all)
- **1P** `HYBRID_TRUCK_CANISTERS` EnableShootTrigger: 0 by g:triggers/shoot/coast/coastblowuphybridtruck.hfs (1P); 1 by s:hybrids/coast/hybridtruckdriver/hybridtruckdrivergetoutoftruck.hfs (all)
- **1P** `SHOOT_CANNERY_PADLOCK` EnableShootTrigger: 0 by g:triggers/shoot/cannery/canneryaccesstorearcannery.hfs (1P)

## Action nodes (things the player can use)

- **1P** `ACNODE_CAN_COLLAPSED_LEDGE_02` EnableActionNode: 1 by s:ruth/ruthdeadaftercollapsingledge.hfs (1P)
- **1P** `ACNODE_CAN_COLLAPSED_LEDGE_03` EnableActionNode: 1 by s:ruth/ruthdeadaftercollapsingledge.hfs (1P)
- **1P** `ACNODE_CAN_COLLAPSED_LEDGE_04` EnableActionNode: 1 by s:ruth/ruthdeadaftercollapsingledge.hfs (1P)
- **1P** `ACNODE_CAN_RUTH_DEAD_BODY` EnableActionNode: 1 by g:timers/cannery/canneryruthledgecollapse.hfs (1P)
- **1P** `ACNODE_CAN_RUTH_LEDGE_FROM_BELOW_01` EnableActionNode: 0 by s:ruth/ruthdeadaftercollapsingledge.hfs (1P); 1 by s:ruth/ruthdeadaftercollapsingledge.hfs (1P)
- **1P** `CANNED_FISH_10` EnableActionNode: 1 by g:triggers/cannery/canneryallowroofroomactionnodes.hfs (1P?); 1 by g:triggers/cannery/canneryplayerenteredroofroom.hfs (1P); 0 by g:triggers/cannery/canneryplayerleftroofroom.hfs (1P); 0 by g:triggers/cannery/cannerypreventroofroomactionnodes.hfs (1P?)
- **1P** `CAR_GONE_LOCKED_DOORS` EnableActionNode: 1 by g:triggers/cannery/cannerymovetruck.hfs (1P)
- **1P** `EXT_BRIAN_IN_CAR_AT_REAR_OF_CANNERY` EnableActionNode: 0 by g:actionnodes/exterior/exterioractionbrian.hfs (1P); 0 by g:triggers/exterior/extruthruntotruck.hfs (1P)
- **1P** `FISH_NET_11` EnableActionNode: 1 by g:triggers/cannery/canneryallowroofroomactionnodes.hfs (1P?); 1 by g:triggers/cannery/canneryplayerenteredroofroom.hfs (1P); 0 by g:triggers/cannery/canneryplayerleftroofroom.hfs (1P); 0 by g:triggers/cannery/cannerypreventroofroomactionnodes.hfs (1P?)
- **1P** `FISH_NET_12` EnableActionNode: 1 by g:triggers/cannery/canneryallowroofroomactionnodes.hfs (1P?); 1 by g:triggers/cannery/canneryplayerenteredroofroom.hfs (1P); 0 by g:triggers/cannery/canneryplayerleftroofroom.hfs (1P); 0 by g:triggers/cannery/cannerypreventroofroomactionnodes.hfs (1P?)
- **1P** `FISH_NET_14` EnableActionNode: 1 by g:triggers/cannery/canneryallowroofroomactionnodes.hfs (1P?); 1 by g:triggers/cannery/canneryplayerenteredroofroom.hfs (1P); 0 by g:triggers/cannery/canneryplayerleftroofroom.hfs (1P); 0 by g:triggers/cannery/cannerypreventroofroomactionnodes.hfs (1P?)
- **1P** `TRUCK_AT_DOCKS` EnableActionNode: 1 by g:triggers/docks/docksjumpofftruck.hfs (1P?); 0 by g:triggers/docks/docksjumpontotruck.hfs (1P?)
- **1P** `$szVar763` EnableActionNodePlayerAction: 0 by g:actionnodes/cannery/actionruthsdeadbody.hfs (1P?); 1 by g:actionnodes/cannery/actionruthsdeadbody.hfs (1P?)
- **1P** `ACNODE_CAN_COLLAPSED_LEDGE_02` EnableActionNodePlayerAction: 0 by g:actionnodes/cannery/actioncollapsedledge.hfs (1P?); 1 by g:actionnodes/cannery/actioncollapsedledge.hfs (1P?)
- **1P** `ACNODE_CAN_COLLAPSED_LEDGE_03` EnableActionNodePlayerAction: 0 by g:actionnodes/cannery/actioncollapsedledge.hfs (1P?); 1 by g:actionnodes/cannery/actioncollapsedledge.hfs (1P?)
- **1P** `ACNODE_CAN_COLLAPSED_LEDGE_04` EnableActionNodePlayerAction: 0 by g:actionnodes/cannery/actioncollapsedledge.hfs (1P?); 1 by g:actionnodes/cannery/actioncollapsedledge.hfs (1P?)

## Doors

- **1P** `CANNERY_BACK_DOOR_01` SetDoorLocked: 0 by g:fromscript/cannery/canhybridsstormcannerystore.hfs (1P?); 0 by g:skipcutscene/cannery/canneryskiphybridstormcannery.hfs (1P?); 1 by g:triggers/cannery/cannerypreventhybridsfromleavingcannery.hfs (1P?); 0 by g:triggers/cannery/canneryunlockbackdoor.hfs (1P?) (+1 more)
- **1P** `CANNERY_EXTERIOR_DOOR_01` SetDoorLocked: 0 by g:maxpickups/cannery/canneryactionlockeddoorwithkey.hfs (1P?); 0 by g:maxpickups/cannery/canneryunlockofficedoor.hfs (1P?)
- **1P** `CANNERY_INTERIOR_DOOR_04` SetDoorLocked: 0 by g:triggers/shoot/cannery/canneryaccesstorearcannery.hfs (1P)
- **1P** `CANNERY_BACK_DOOR_01` SetDoorOpen: 1 by g:fromscript/cannery/canhybridsstormcannerystore.hfs (1P?); 1 by g:skipcutscene/cannery/canneryskiphybridstormcannery.hfs (1P?); 0 by g:triggers/cannery/cannerypreventhybridsfromleavingcannery.hfs (1P?); 1 by s:gamepartsetup.hfs (all)
- **1P** `CANNERY_EXTERIOR_DOOR_01` SetDoorOpenPlayer: 1 by g:maxpickups/cannery/canneryactionlockeddoorwithkey.hfs (1P?)
- **1P** `CANNERY_BACK_DOOR_01` SetDoorOpeningSpeed: 0F by g:skipcutscene/cannery/canneryskiphybridstormcannery.hfs (1P?); 1F by g:skipcutscene/cannery/canneryskiphybridstormcannery.hfs (1P?)

## Geometry shown or hidden

- `$*PHYSICS_REP_GAS_BOTTLE_COLLISION_DETECT` CullGeometry: 1 by s:gameparts/gamepart0.hfs (all)
- **1P** `$STR3FCSRLOD[0]{0}` CullGeometry: 0 by g:triggers/exterior/extruthruntotruck.hfs (1P); 1 by s:gameparts/gamepart1.hfs (all); 1 by s:gamepartsetup.hfs (all)
- **1P** `$STR3FC_Larm` CullGeometry: 0 by g:actionnodes/exterior/exterioractionbrian.hfs (1P); 0 by g:skipcutscene/exterior/exteriorskipbrianruthdeadconversation.hfs (1P?); 0 by g:triggers/exterior/extruthruntotruck.hfs (1P); 1 by s:gameparts/gamepart1.hfs (all) (+1 more)
- **1P** `$STR3FC_Lhand` CullGeometry: 0 by g:actionnodes/exterior/exterioractionbrian.hfs (1P); 0 by g:skipcutscene/exterior/exteriorskipbrianruthdeadconversation.hfs (1P?); 0 by g:triggers/exterior/extruthruntotruck.hfs (1P); 1 by s:gameparts/gamepart1.hfs (all) (+1 more)
- **1P** `$STR3FC_Rarm` CullGeometry: 0 by g:actionnodes/exterior/exterioractionbrian.hfs (1P); 0 by g:skipcutscene/exterior/exteriorskipbrianruthdeadconversation.hfs (1P?); 0 by g:triggers/exterior/extruthruntotruck.hfs (1P); 1 by s:gameparts/gamepart1.hfs (all) (+1 more)
- **1P** `$STR3FC_Rhand` CullGeometry: 0 by g:actionnodes/exterior/exterioractionbrian.hfs (1P); 0 by g:skipcutscene/exterior/exteriorskipbrianruthdeadconversation.hfs (1P?); 0 by g:triggers/exterior/extruthruntotruck.hfs (1P); 1 by s:gameparts/gamepart1.hfs (all) (+1 more)
- **1P** `$TRUCK_ANIM_MAIN` CullGeometry: 1 by g:triggers/cannery/cannerymovetruck.hfs (1P)
- **1P** `$str3esa_LOD[0]{0}` CullGeometry: 1 by g:triggers/cannery/cannerymovetruck.hfs (1P)
- **1P** `$str3esa_LOD[0]{1}` CullGeometry: 1 by g:triggers/cannery/cannerymovetruck.hfs (1P)
- `*DOB(LIGHTCONE){CARLIGHT_01_ST03_END}` CullGeometry: 1 by s:gameparts/gamepart1.hfs (all); 1 by s:gameparts/gamepart2.hfs (all); 1 by s:gamepartsetup.hfs (all)
- `*DOB(LIGHTCONE){CARLIGHT_01_ST03_START}` CullGeometry: 1 by s:gameparts/gamepart0.hfs (all); 1 by s:gameparts/gamepart1.hfs (all); 1 by s:gameparts/gamepart2.hfs (all); 1 by s:gamepartsetup.hfs (all)
- `*DOB(LIGHTCONE){CARLIGHT_02_ST03_END}` CullGeometry: 1 by s:gameparts/gamepart1.hfs (all); 1 by s:gameparts/gamepart2.hfs (all); 1 by s:gamepartsetup.hfs (all)
- `*DOB(LIGHTCONE){CARLIGHT_02_ST03_START}` CullGeometry: 1 by s:gameparts/gamepart0.hfs (all); 1 by s:gameparts/gamepart1.hfs (all); 1 by s:gameparts/gamepart2.hfs (all); 1 by s:gamepartsetup.hfs (all)
- **1P** `*REMOVEINSTATIC_$BGANIM_REPLACEMENT_TRUCK` CullGeometry: 0 by g:triggers/shoot/coast/coastblowuphybridtruck.hfs (1P); 1 by s:gameparts/gamepart0.hfs (all); 1 by s:gamepartsetup.hfs (all)
- **1P** `*REMOVEINSTATIC_GAS_TRUCK_DRIVE` CullGeometry: 1 by g:triggers/shoot/coast/coastblowuphybridtruck.hfs (1P)
- **1P** `ROMANA1` CullGeometry: 0 by g:timers/trucktodocks/inittruckramonahullucination.hfs (1P); 1 by g:timers/trucktodocks/inittruckramonahullucination.hfs (1P); 1 by s:gameparts/gamepart0.hfs (all)
- **1P** `ROMANA2` CullGeometry: 0 by g:timers/trucktodocks/inittruckramonahullucination.hfs (1P); 1 by g:timers/trucktodocks/inittruckramonahullucination.hfs (1P); 1 by s:gameparts/gamepart0.hfs (all)
- **1P** `RUTH_MOUTH` CullGeometry: 0 by g:triggers/exterior/extruthruntotruck.hfs (1P); 1 by s:gameparts/gamepart1.hfs (all); 1 by s:gamepartsetup.hfs (all)
- `ST03_TRUCK_HYBRID_DUMMY` CullGeometry: 1 by s:hybrids/coast/hybridbackoftruck/hybridbackoftruckgetoutoftruck.hfs (all)
- **1P** `$GATE_ENT_GATES_CLOSED` TaggedGeomCull: 0 by g:triggers/cannery/cannerymovetruck.hfs (1P)
- `$GATE_ENT_GATES_OPEN` TaggedGeomCull: 1 by s:gameparts/gamepart2.hfs (all)
- **1P** `CANNERY_RUTH_DEAD` TaggedGeomCull: 0 by g:fromscript/cannery/cancheckforruthdeadbyledge.hfs (1P)
- **1P** `FALLEN_TUNNEL` TaggedGeomCull: 0 by g:triggers/docks/docksstartofseafrontroad.hfs (1P)

## Other world state (lights, particles, water, weather, insanity emitters)

- `BACKGROUND1` SetLightOn: 0 by g:$debug/custom/switchlightsstr3.hfs (dbg); 1 by g:$debug/custom/switchlightsstr3.hfs (dbg)
- `BACKGROUND2` SetLightOn: 0 by g:$debug/custom/switchlightsstr3.hfs (dbg); 1 by g:$debug/custom/switchlightsstr3.hfs (dbg)
- `BACKGROUND3` SetLightOn: 0 by g:$debug/custom/switchlightsstr3.hfs (dbg); 1 by g:$debug/custom/switchlightsstr3.hfs (dbg)
- `BACKGROUND4` SetLightOn: 0 by g:$debug/custom/switchlightsstr3.hfs (dbg); 1 by g:$debug/custom/switchlightsstr3.hfs (dbg)
- `TEST_CHARACTER_LIGHT` SetLightOn: 0 by g:$debug/custom/switchlightsstr3.hfs (dbg); 1 by g:$debug/custom/switchlightsstr3.hfs (dbg)
- **1P** `$szVar763` PsSetActive: 0 by g:timers/docks/docksdeactivatespecifiedwave.hfs (1P?)
- `$szVar769` PsSetActive: 0 by g:fromscript/docks/docksdeactivatespecifiedwave.hfs (?)
- **1P** `$szVar774` PsSetActive: 1 by g:fromscript/docks/docksgeneratewatereffects.hfs (all+1P)
- **1P** `CAR_ON_FIRE` PsSetActive: 0 by g:triggers/innsmouthstreets/innsmouthstreetshybridporchcanseeplayer.hfs (1P)
- **1P** `END_EXPLOSION` PsSetActive: 1 by s:jack/jackfinalcutscene.hfs (all+1P)
- **1P** `END_TRUCK_FIRE` PsSetActive: 1 by s:jack/jackfinalcutscene.hfs (all+1P)
- **1P** `TRUCK_DUST` PsSetActive: 1 by s:jack/jackdriventodocks.hfs (1P); 0 by s:jack/jackdriventodocks.hfs (1P); 1 by s:jack/jackrideinbackoftruck.hfs (all); 0 by s:jack/jackrideinbackoftruck.hfs (all)
- **1P** `TRUCK_EXHAUST` PsSetActive: 0 by g:triggers/cannery/cannerymovetruck.hfs (1P); 0 by s:jack/jackdriventodocks.hfs (1P); 1 by s:jack/jackdriventodocks.hfs (1P); 0 by s:jack/jackrideinbackoftruck.hfs (all) (+1 more)
- **1P** `TRUCK_EXPLODE` PsSetActive: 1 by g:triggers/shoot/coast/coastblowuphybridtruck.hfs (1P); 0 by g:triggers/shoot/coast/coastblowuphybridtruck.hfs (1P)
- **1P** `TRUCK_FIRE` PsSetActive: 1 by g:triggers/shoot/coast/coastblowuphybridtruck.hfs (1P)
- **1P** `SL_SCR_PT1_RAMONA_IN_TRUCK_HALLUCINATION` SmInsanityEmitterActivate: 1 by g:triggers/visibility/trucktodocks/inittruckramonaposinview.hfs (1P)
- `SL_SCR_PT1_TRUCK_CRASH_INTO_WALL` SmInsanityEmitterActivate: 1 by s:jack/jackrideinbackoftruck.hfs (all)
- **1P** `SL_SCR_PT2_RUTH_DYING` SmInsanityEmitterActivate: 1 by g:triggers/visibility/cannery/canseeruthdead.hfs (1P); 1 by s:ruth/ruthdeadaftercollapsingledge.hfs (1P)
- `0` EnableGroundFog: set by s:playerconstructor.hfs (all)

## Cutscenes and one-time world actions

- LoadLevel: **1P** `MISC03_ASYLUM_CUTSCENE_FEDS` in g:skipcutscene/outoftown/outoftownskiptruckscene.hfs (1P?); **1P** `MISC03_ASYLUM_CUTSCENE_FEDS` in s:jack/jackfinalcutscene.hfs (all+1P)
- LoadSubLevel: **1P** `05_STREETS_THREE_PT2` in s:jack/jackdriventodocks.hfs (1P)
- PlayDobCutScene: **1P** `CUT_CAN_SHOT_PADLOCK` in g:triggers/shoot/cannery/canneryaccesstorearcannery.hfs (1P); **1P** `TO_THE_DOCKS` in s:jack/jackdriventodocks.hfs (1P); `TO_THE_COAST` in s:jack/jackrideinbackoftruck.hfs (all)
- PlayKfAnimationMulti: **1P** `RUTH_LEDGE` in g:timers/cannery/canneryruthledgecollapse.hfs (1P); **1P** `HYBRID_TRUCK_EXPLOSION` in g:triggers/shoot/coast/coastblowuphybridtruck.hfs (1P); `HYBRID_TRUCK_DRIVE` in s:jack/jackrideinbackoftruck.hfs (all)
- SetNextCutScene: **1P** `BRIAN_TALK` in g:actionnodes/exterior/exterioractionbrian.hfs (1P); **1P** `BRIAN_PASSIVE` in g:actionnodes/exterior/exterioractionbrian.hfs (1P); **1P** `BRIAN_PASSIVE` in g:skipcutscene/exterior/exteriorskipbrianintruckconversation.hfs (1P?); **1P** `BRIAN_TALK` in g:skipcutscene/exterior/exteriorskipbrianintruckconversation.hfs (1P?); **1P** `BRIAN_PASSIVE` in s:jack/jackfinalcutscene.hfs (all+1P); **1P** `BRIAN_TALK` in s:jack/jackfinalcutscene.hfs (all+1P)
- SetSkipCutScene: **1P** `1` in g:actionnodes/exterior/exterioractionbrian.hfs (1P); **1P** `0` in g:actionnodes/exterior/exterioractionbrian.hfs (1P); **1P** `0` in g:skipcutscene/cannery/canneryskiphybridstormcannery.hfs (1P?); **1P** `0` in g:skipcutscene/cannery/canneryskipruthonledgeconversation.hfs (1P?); **1P** `0` in g:skipcutscene/exterior/exteriorskipbrianintruckconversation.hfs (1P?); **1P** `0` in g:skipcutscene/exterior/exteriorskipbrianruthdeadconversation.hfs (1P?); **1P** `0` in g:skipcutscene/outoftown/outoftownskiptruckscene.hfs (1P?); **1P** `0` in s:hybrids/exterior/hybridcanneryexterior4/hybridcanneryexterior4stormcannery.hfs (1P?); **1P** `1` in s:jack/jackfinalcutscene.hfs (all+1P); **1P** `0` in s:jack/jackfinalcutscene.hfs (all+1P); **1P** `1` in s:ruth/ruthreturntohiding.hfs (1P?); **1P** `1` in s:ruth/ruthshouttojackfull.hfs (1P?); **1P** `0` in s:ruth/ruthshouttojackfull.hfs (1P?)
- SkipDobCutScene: **1P** `BRIAN_PASSIVE` in s:jack/jackfinalcutscene.hfs (all+1P); **1P** `BRIAN_TALK` in s:jack/jackfinalcutscene.hfs (all+1P)
- StopDobCutScene: **1P** `CUT_INITCAR_END_BRIAN_LOOP` in g:triggers/cannery/cannerymovetruck.hfs (1P)

## Characters

- **1P** `$szVar768` model `$szVar773`, starts `$szVar771`, added by g:respawn/cannery/respawncanneryhybrid.hfs (1P?)
- `$szVar765` model `$szVar770`, starts `$szVar768`, added by g:respawn/coast/respawncoasthybrid.hfs (?)
- **1P** `$szVar771` model `$szVar777`, starts `$szVar774`, added by g:respawn/docks/respawndockhybrids.hfs (1P?)
- `HybridPorch` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridPorch/HybridPorchStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridFireEscape` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridFireEscape/HybridFireEscapeStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridCarCorner` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridCarCorner/HybridCarCornerStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridStorePlatform` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridStorePlatform/HybridStorePlatformStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridSouthStorage` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridSouthStorage/HybridSouthStorageStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridBarricadedEntrance` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridBarricadedEntrance/HybridBarricadedEntranceStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridStoreSideEntrance` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridStoreSideEntrance/HybridStoreSideEntranceStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridStreetCrate` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridStreetCrate/HybridStreetCrateStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridNWStationStreetCorner` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridNWStationStreetCorner/HybridNWStationStreetCornerStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridWestRailStreet` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridWestRailStreet/HybridWestRailStreetStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridWestRailNorthPillar` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridWestRailNorthPillar/HybridWestRailNorthPillarStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridMiddleTrack` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridMiddleTrack/HybridMiddleTrackStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridRailPlatformEEnd` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridRailPlatformEEnd/HybridRailPlatformEEndStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridStationAlley` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridStationAlley/HybridStationAlleyStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridRailPlatformWEnd` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/InnsmouthStreets/HybridRailPlatformWEnd/HybridRailPlatformWEndStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridChurchFront` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Coast/HybridChurchFront/HybridChurchFrontStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridChurchSide` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Coast/HybridChurchSide/HybridChurchSideStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridShed` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Coast/HybridShed/HybridShedStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridBrokenFence` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Coast/HybridBrokenFence/HybridBrokenFenceStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridTruckDriver` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Coast/HybridTruckDriver/HybridTruckDriverStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridBackOfTruck` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Coast/HybridBackOfTruck/HybridBackOfTruckStartup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridCoastRoad1` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Coast/HybridCoastRoad1/HybridCoastRoad1Startup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridCoastRoad2` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Coast/HybridCoastRoad2/HybridCoastRoad2Startup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridEastDock1` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridEastDock1/HybridEastDock1Startup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridEastDock2` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridEastDock2/HybridEastDock2Startup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridDockArea1` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridDockArea1/HybridDockArea1Startup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridDockArea2` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridDockArea2/HybridDockArea2Startup.hfs`, added by s:gameparts/gamepart0.hfs (all)
- `HybridEastDock1` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridEastDock1/HybridEastDock1Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridEastDock2` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridEastDock2/HybridEastDock2Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridEastDock3` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridEastDock3/HybridEastDock3Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridEastDock4` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridEastDock4/HybridEastDock4Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridDockArea1` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridDockArea1/HybridDockArea1Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridDockArea2` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridDockArea2/HybridDockArea2Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridDockArea3` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridDockArea3/HybridDockArea3Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridDockArea4` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Docks/HybridDockArea4/HybridDockArea4Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridRuthMindSwap1` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridRuthMindSwap1/HybridRuthMindSwap1Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridRuthMindSwap2` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridRuthMindSwap2/HybridRuthMindSwap2Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridRuthMindSwap3` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridRuthMindSwap3/HybridRuthMindSwap3Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridEastCannery1` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridEastCannery1/HybridEastCannery1Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridEastCannery2` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridEastCannery2/HybridEastCannery2Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridEastCannery3` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridEastCannery3/HybridEastCannery3Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridEastCannery4` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridEastCannery4/HybridEastCannery4Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridCanneryOffCor1` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridCanneryOffCor1/HybridCanneryOffCor1Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridCanneryOffCor2` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridCanneryOffCor2/HybridCanneryOffCor2Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridCanneryOffCor3` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridCanneryOffCor3/HybridCanneryOffCor3Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridCanneryOffCor4` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridCanneryOffCor4/HybridCanneryOffCor4Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridWestCannery1` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridWestCannery1/HybridWestCannery1Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridWestCannery2` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridWestCannery2/HybridWestCannery2Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridWestCannery3` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridWestCannery3/HybridWestCannery3Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridCanneryExterior1` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridCanneryExterior1/HybridCanneryExterior1Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridCanneryExterior2` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridCanneryExterior2/HybridCanneryExterior2Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridCanneryExterior3` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridCanneryExterior3/HybridCanneryExterior3Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridCanneryExterior4` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridCanneryExterior4/HybridCanneryExterior4Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridRoofWestCannery1` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridRoofWestCannery1/HybridRoofWestCannery1Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridRoofWestCannery2` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridRoofWestCannery2/HybridRoofWestCannery2Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridRoofWestCannery3` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridRoofWestCannery3/HybridRoofWestCannery3Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridRoofWestCannery4` model `$szVar766`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridRoofWestCannery4/HybridRoofWestCannery4Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `Ruth` model `RuthModel`, starts `05_STREETS_THREE/Ruth/RuthStartup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridKillBrian` model `Hybrid201`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridKillBrian/HybridKillBrianStartup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `FbiAgent1` model `Fbi1`, starts `05_STREETS_THREE/FbiAgent1/FbiAgent1Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `FbiAgent2` model `Fbi2`, starts `05_STREETS_THREE/FbiAgent2/FbiAgent2Startup.hfs`, added by s:gameparts/gamepart1.hfs (all)
- `HybridKillBrian` model `Hybrid201`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridKillBrian/HybridKillBrianStartup.hfs`, added by s:gameparts/gamepart2.hfs (all)
- `FbiAgent1` model `Fbi1`, starts `05_STREETS_THREE/FbiAgent1/FbiAgent1Startup.hfs`, added by s:gameparts/gamepart2.hfs (all)
- `FbiAgent2` model `Fbi2`, starts `05_STREETS_THREE/FbiAgent2/FbiAgent2Startup.hfs`, added by s:gameparts/gamepart2.hfs (all)
- `HybridEastDock1` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Docks/HybridEastDock1/HybridEastDock1Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridEastDock2` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Docks/HybridEastDock2/HybridEastDock2Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridEastDock3` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Docks/HybridEastDock3/HybridEastDock3Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridEastDock4` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Docks/HybridEastDock4/HybridEastDock4Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridDockArea1` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Docks/HybridDockArea1/HybridDockArea1Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridDockArea2` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Docks/HybridDockArea2/HybridDockArea2Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridDockArea3` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Docks/HybridDockArea3/HybridDockArea3Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridDockArea4` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Docks/HybridDockArea4/HybridDockArea4Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridRuthMindSwap1` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridRuthMindSwap1/HybridRuthMindSwap1Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridRuthMindSwap2` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridRuthMindSwap2/HybridRuthMindSwap2Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridRuthMindSwap3` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridRuthMindSwap3/HybridRuthMindSwap3Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridEastCannery1` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridEastCannery1/HybridEastCannery1Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridEastCannery2` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridEastCannery2/HybridEastCannery2Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridEastCannery3` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridEastCannery3/HybridEastCannery3Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridEastCannery4` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridEastCannery4/HybridEastCannery4Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridCanneryOffCor1` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridCanneryOffCor1/HybridCanneryOffCor1Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridCanneryOffCor2` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridCanneryOffCor2/HybridCanneryOffCor2Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridCanneryOffCor3` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridCanneryOffCor3/HybridCanneryOffCor3Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridCanneryOffCor4` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Cannery/HybridCanneryOffCor4/HybridCanneryOffCor4Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridWestCannery1` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridWestCannery1/HybridWestCannery1Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridWestCannery2` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridWestCannery2/HybridWestCannery2Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridWestCannery3` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridWestCannery3/HybridWestCannery3Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridCanneryExterior1` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridCanneryExterior1/HybridCanneryExterior1Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridCanneryExterior2` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridCanneryExterior2/HybridCanneryExterior2Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridCanneryExterior3` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridCanneryExterior3/HybridCanneryExterior3Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridCanneryExterior4` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridCanneryExterior4/HybridCanneryExterior4Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridRoofWestCannery1` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridRoofWestCannery1/HybridRoofWestCannery1Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridRoofWestCannery2` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridRoofWestCannery2/HybridRoofWestCannery2Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridRoofWestCannery3` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridRoofWestCannery3/HybridRoofWestCannery3Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridRoofWestCannery4` model `$szVar776`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridRoofWestCannery4/HybridRoofWestCannery4Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `Ruth` model `RuthModel`, starts `05_STREETS_THREE/Ruth/RuthStartup.hfs`, added by s:gamepartsetup.hfs (all)
- `HybridKillBrian` model `Hybrid201`, starts `05_STREETS_THREE/Hybrids/Exterior/HybridKillBrian/HybridKillBrianStartup.hfs`, added by s:gamepartsetup.hfs (all)
- `FbiAgent1` model `Fbi1`, starts `05_STREETS_THREE/FbiAgent1/FbiAgent1Startup.hfs`, added by s:gamepartsetup.hfs (all)
- `FbiAgent2` model `Fbi2`, starts `05_STREETS_THREE/FbiAgent2/FbiAgent2Startup.hfs`, added by s:gamepartsetup.hfs (all)

Models made with CreateModel(name, type, variant): `Fbi1` 31/0, `Fbi2` 31/1, `Hybrid104` 5/4, `Hybrid105` 5/5, `Hybrid110` 51/0, `Hybrid111` 51/1, `Hybrid112` 51/2, `Hybrid201` 6/1, `Hybrid202` 6/2, `Hybrid300` 7/0, `Hybrid301` 7/1, `Hybrid302` 7/2, `RuthModel` 39/0

Character changes made by one-player scripts: ActivateCharacter $cVar774 (x1), AddCharacter $szVar768 (x1), AddCharacter $szVar771 (x1), CullAllCharacters 1 (x1), DeactivateCharacter $cVar773 (x1), DeleteCharacter $Me (x1), DeleteCharacter Ruth (x1), Kill $Me (x2), TeleportToPositionEx HybridCanneryExterior1 (x4)

## Inventory, weapons and journal

- AddPlayerWeaponItem: `coltrevolver` (dbg), `coltsemi` (all), `coltsemi` (dbg), `crowbar` (all), `shotgundouble` (all), `shotgundouble` (dbg), `springfieldrifle` (dbg), `tommygun` (dbg)
- IncrementMythosScore: `3F` (1P), `5F` (all+1P), `5F` (1P), `5F` (1P?)
- RemoveAllOfItem: `COLD_ROOM_KEY` (all+1P), `COLD_ROOM_KEY` (1P?)
- RemovePlayerWeaponEx: `coltrevolver` (all+1P), `coltrevolver` (1P?), `coltsemi` (all+1P), `coltsemi` (1P?), `crowbar` (all+1P), `crowbar` (1P?), `shotgundouble` (all+1P), `shotgundouble` (1P?), `tommygun` (all+1P), `tommygun` (1P?)

## Events (D_GenerateEvent, D_GenerateAiEvent, SendEvent → SetEventResponse)

An answer runs in the game that raised the event.

- `ActionRuth` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:ruth/ruthgetjacktoopendoor.hfs
- `ContinueDrivingToCannery` runs in one player: raised by s:jack/jackdriventodocks.hfs → no answer found
- `ContinueHybridActivation` runs in one player: raised by g:fromscript/ruthmindswap.hfs → no answer found
- `ContinueHybridFireEscapeShootAtPlayer` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetshybridfireescapecanseeplayer.hfs → no answer found
- `ContinueHybridPorchShootAtPlayer` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetshybridporchcanseeplayer.hfs → no answer found
- `Death` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/coast/hybridcoastroaddeathscript.hfs, s:hybrids/innsmouthstreets/hybridnwstationstreetcorner/hybridnwstationstreetcornerdeathscript.hfs, s:ruth/ruthdeathscript.hfs
- `EnteringZone_ELDER_CanneryRoofElderSign` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/cannery/hybridcanneryeldersignfear.hfs
- `GeneralConversationRequest` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:general/behaviour/willingtotalk.hfs
- `HeardSuspiciousSound` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/hybridheardsuspicious.hfs
- `HeardUrgentSound` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/exterior/hybridexteriorlookatplayer.hfs, s:hybrids/hybridheardurgent.hfs
- `HybridBackOfTruckExplode` runs in one player: raised by g:triggers/shoot/coast/coastblowuphybridtruck.hfs → s:hybrids/coast/hybridbackoftruck/hybridbackoftruckexplode.hfs
- `HybridBackOfTruckGetOutOfTruck` runs in every game: raised by s:jack/jackrideinbackoftruck.hfs → s:hybrids/coast/hybridbackoftruck/hybridbackoftruckgetoutoftruck.hfs
- `HybridBarricadedEntranceAlertedToPlayer` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsexitforthstreet.hfs → s:hybrids/innsmouthstreets/hybridbarricadedentrance/hybridbarricadedentrancemovetoattackplayer.hfs
- `HybridBarricadedEntranceAttackPlayer` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsmiddleoffifthstreet.hfs → s:hybrids/innsmouthstreets/innsmouthstreetshybridattackplayer.hfs
- `HybridBarricadedEntranceToStation` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsentersixthstreet.hfs → s:hybrids/innsmouthstreets/hybridbarricadedentrance/hybridbarricadedentranceruntostation.hfs
- `HybridBrokenFenceAlertedToPlayer` runs in one player: raised by g:triggers/coast/coasttruckspotted.hfs → s:hybrids/coast/hybridbrokenfence/hybridbrokenfencemovetoattackplayer.hfs
- `HybridCanneryExterior2TeleportIntoCannery` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/exterior/hybridexteriorteleportintocannery.hfs
- `HybridCanneryExterior3TeleportIntoCannery` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/exterior/hybridexteriorteleportintocannery.hfs
- `HybridCanneryExterior4TeleportIntoCannery` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/exterior/hybridexteriorteleportintocannery.hfs
- `HybridCarCornerAdjustAttackPos` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsexitthirdstreet.hfs → s:hybrids/innsmouthstreets/hybridcarcorner/hybridcarcorneradjustattackpos.hfs
- `HybridCarCornerAlertedToPlayer` runs in one player: raised by g:timers/streets/streethybridcarcornerattack.hfs → s:hybrids/innsmouthstreets/hybridcarcorner/hybridcarcornermovetoattackplayer.hfs
- `HybridChurchFrontAlertCoastalHybrids` runs in every game: raised by s:jack/jackrideinbackoftruck.hfs → s:hybrids/coast/hybridchurchfront/hybridchurchfrontmovetoattackplayer.hfs
- `HybridChurchFrontAlertedToPlayer` runs in one player: raised by g:triggers/coast/coasthybridsalertedtoplayer.hfs → no answer found
- `HybridChurchSideAlertedToPlayer` runs in every game: raised by s:hybrids/coast/hybridchurchfront/hybridchurchfrontmovetoattackplayer.hfs → s:hybrids/coast/hybridchurchside/hybridchurchsidemovetoattackplayer.hfs
- `HybridChurchSideRunFromChurch` runs in one player: raised by g:triggers/coast/coasthybridchurchsiderunfromchurch.hfs → s:hybrids/coast/hybridchurchside/hybridchurchsiderunfromchurch.hfs
- `HybridCoastAlleyAlertedToPlayer` runs in one player: raised by g:fromscript/docks/dockshybridcoastraisealarm.hfs → no answer found
- `HybridFireEscapeAlertHybrids` runs in one player: raised by s:hybrids/innsmouthstreets/hybridporch/hybridporchraisealarm.hfs → s:hybrids/innsmouthstreets/hybridfireescape/hybridfireescapepassonalarm.hfs
- `HybridMiddleTrackMoveToRailBuffer` runs in every game: raised by s:jack/jackrideinbackoftruck.hfs → s:hybrids/innsmouthstreets/hybridmiddletrack/hybridmiddletrackmovetorailbuffer.hfs
- `HybridNWStationStreetCornerAlertedToPlayer` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsexitsixthstreet.hfs → s:hybrids/innsmouthstreets/innsmouthstreetshybridattackplayer.hfs
- `HybridPorchAlertHybridFireEscape` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsescapeesspotted.hfs → s:hybrids/innsmouthstreets/hybridporch/hybridporchraisealarm.hfs
- `HybridRailPlatformEEndMoveToStationEdge` runs in every game: raised by s:jack/jackrideinbackoftruck.hfs → s:hybrids/innsmouthstreets/hybridrailplatformeend/hybridrailplatformeendmovetostationedge.hfs
- `HybridRailPlatformWEndAlertedToPlayer` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetswestendofstationplatform.hfs → s:hybrids/innsmouthstreets/hybridrailplatformwend/hybridrailplatformwendpreparetoattackplayer.hfs
- `HybridRailPlatformWEndWatchMindSwapHybrid` runs in every game: raised by s:jack/jackrideinbackoftruck.hfs → s:hybrids/innsmouthstreets/hybridrailplatformwend/hybridrailplatformwendmindswappatrol.hfs
- `HybridRoofWestCannery1TeleportIntoCannery` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/exterior/hybridexteriorteleportintocannery.hfs
- `HybridRoofWestCannery2TeleportIntoCannery` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/exterior/hybridexteriorteleportintocannery.hfs
- `HybridRoofWestCannery3TeleportIntoCannery` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/exterior/hybridexteriorteleportintocannery.hfs
- `HybridRoofWestCannery4TeleportIntoCannery` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/exterior/hybridexteriorteleportintocannery.hfs
- `HybridShedAlertedToPlayer` runs in one player: raised by s:hybrids/coast/hybridbrokenfence/hybridbrokenfencemovetoattackplayer.hfs → s:hybrids/coast/hybridshed/hybridshedmovetoattackplayer.hfs
- `HybridSouthStorageAlertedToPlayer` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsexitthirdstreet.hfs → s:hybrids/innsmouthstreets/hybridsouthstorage/hybridsouthstoragemovetoattackplayer.hfs
- `HybridStorePlatformAlertedToPlayer` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsexitthirdstreet.hfs → s:hybrids/innsmouthstreets/hybridstoreplatform/hybridstoreplatformmovetoattackplayer.hfs
- `HybridStoreSideEntranceAlertedToPlayer` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsexitfifthstreet.hfs → s:hybrids/innsmouthstreets/hybridstoresideentrance/hybridstoresideentrancemovetoattackplayer.hfs
- `HybridStreetCrateAlertedToPlayer` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsexitfifthstreet.hfs → s:hybrids/innsmouthstreets/hybridstreetcrate/hybridstreetcratemovetoattackplayer.hfs
- `HybridTruckDriverExplode` runs in one player: raised by g:triggers/shoot/coast/coastblowuphybridtruck.hfs → s:hybrids/coast/hybridtruckdriver/hybridtruckdriverexplode.hfs
- `HybridTruckDriverGetOutOfTruck` runs in every game: raised by s:jack/jackrideinbackoftruck.hfs → s:hybrids/coast/hybridtruckdriver/hybridtruckdrivergetoutoftruck.hfs
- `HybridWestCannery1TeleportIntoCannery` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/exterior/hybridexteriorteleportintocannery.hfs
- `HybridWestCannery2TeleportIntoCannery` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/exterior/hybridexteriorteleportintocannery.hfs
- `HybridWestCannery3TeleportIntoCannery` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/exterior/hybridexteriorteleportintocannery.hfs
- `HybridWestRailNorthPillarAlertedToPlayer` runs in every game: raised by s:jack/jackrideinbackoftruck.hfs → s:hybrids/innsmouthstreets/hybridwestrailnorthpillar/hybridwestrailnorthpillarmovetoattackplayer.hfs
- `HybridWestRailStreetAlertedToPlayer` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsenterseventhstreet.hfs → s:hybrids/innsmouthstreets/hybridwestrailstreet/hybridwestrailstreetfaceplayer.hfs
- `LostTrackOfPlayer` runs in every game or one, depending on who started the raiser: raised by g:activation/deactivatecharacterex.hfs, s:hybrids/cannery/hybridcanneryeldersignfear.hfs → s:hybrids/cannery/hybridcanneryplayeroutofview.hfs, s:hybrids/coast/coasthybridplayeroutofview.hfs, s:hybrids/docks/hybriddockplayeroutofview.hfs, s:hybrids/exterior/hybridexteriorplayeroutofview.hfs
- `PlayerEnteredView` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:hybrids/cannery/hybridcanneryplayerenteredview.hfs, s:hybrids/coast/coasthybridmovetoattackplayer.hfs, s:hybrids/docks/hybriddockaftertruckplayerenteredview.hfs, s:hybrids/docks/hybriddockplayerenteredview.hfs
- `RemoveHybridBarricadedEntrance` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsenterseventhstreet.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridBrokenFence` runs in one player: raised by g:triggers/coast/coasthybridbrokenfenceoutofview.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridCarCorner` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsexitfifthstreet.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridChurchFront` runs in one player: raised by g:triggers/coast/coasthybridchurchfrontoutofview.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridChurchSide` runs in one player: raised by s:hybrids/coast/hybridchurchside/hybridchurchsiderunfromchurch.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridCoastRoad1` runs in one player: raised by g:triggers/coast/coasthybridshedoutofview.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridCoastRoad2` runs in one player: raised by g:triggers/coast/coasthybridshedoutofview.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridFireEscape` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsenterfifthstreet.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridMiddleTrack` runs in every game: raised by s:jack/jackrideinbackoftruck.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridNWStationStreetCorner` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetswestendofeastrailline.hfs → s:hybrids/innsmouthstreets/hybridnwstationstreetcorner/hybridnwstationstreetcornerremove.hfs
- `RemoveHybridPorch` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsenterforthstreet.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridRailPlatformEEnd` runs in every game: raised by s:jack/jackrideinbackoftruck.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridRailPlatformWEnd` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsentercoast.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridRuthMindSwap1` runs in one player: raised by g:fromscript/ruthmindswap.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridRuthMindSwap2` runs in one player: raised by g:fromscript/ruthmindswap.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridRuthMindSwap3` runs in one player: raised by g:fromscript/ruthmindswap.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridShed` runs in one player: raised by g:triggers/coast/coasthybridshedoutofview.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridSouthStorage` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsentersixthstreet.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridStationAlley` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsentercoast.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridStorePlatform` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsentersixthstreet.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridStoreSideEntrance` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsenterseventhstreet.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridStreetCrate` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsenterseventhstreet.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridWestRailNorthPillar` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetsentercoast.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `RemoveHybridWestRailStreet` runs in one player: raised by g:triggers/innsmouthstreets/innsmouthstreetswestendofeastrailline.hfs → s:hybrids/innsmouthstreets/removeinnsmouthstreetshybrid.hfs
- `ResumeEndMindSwap` runs in every game or one, depending on who started the raiser: raised by g:fromscript/ruthmindswap.hfs, g:timers/cannery/canneryruthledgecollapse.hfs, s:jack/jackrideinbackoftruck.hfs → no answer found
- `RuthClimbeOutOfWindow` runs in one player: raised by g:triggers/exterior/extcanruthclimbeoutofwindow.hfs → s:ruth/ruthclimbeoutofwindow.hfs
- `RuthLedgeCollapse` runs in one player: raised by g:timers/cannery/canneryruthledgecollapse.hfs → s:ruth/ruthdeadaftercollapsingledge.hfs
- `RuthLedgeDoorUnlocked` runs in one player: raised by g:triggers/shoot/cannery/canneryaccesstorearcannery.hfs → s:ruth/ruthrescuedfromroof.hfs
- `RuthShoutToJackFull` runs in one player: raised by g:maxpickups/cannery/canneryruthshouttojack.hfs → s:ruth/ruthshouttojackfull.hfs
- `RuthStopFollowingPlayer` runs in the game where the engine raises it (no script raises it): raised by nothing found → s:ruth/ruthstopfollowingplayer.hfs
- `StopForConversation` runs in every game: raised by g:fromscript/tryspecificconversationex.hfs → s:general/behaviour/stopforconversation.hfs
- `StormTheCannery` runs in one player: raised by g:fromscript/cannery/canhybridsstormcannerystore.hfs → s:hybrids/exterior/hybridcanneryexterior1/hybridcanneryexterior1stormcannery.hfs, s:hybrids/exterior/hybridcanneryexterior2/hybridcanneryexterior2stormcannery.hfs, s:hybrids/exterior/hybridcanneryexterior3/hybridcanneryexterior3stormcannery.hfs, s:hybrids/exterior/hybridcanneryexterior4/hybridcanneryexterior4stormcannery.hfs

## Globals that one player's scripts change and other scripts read

These are the candidates for sharing. Names that look per-player (speech, sound, camera, skip, sanity) probably stay local.

- `$szVar778` (array): set by one-player scripts 4 times, every-game scripts 0 times, read 1 times
- `bPlayingMusicHeavyInsanity`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `bPlayingMusicMain`: set by one-player scripts 2 times, every-game scripts 1 times, read 6 times; looks per-player
- `bPlayingMusicMildInsanity`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `bPlayingMusicTempo`: set by one-player scripts 3 times, every-game scripts 1 times, read 6 times; looks per-player
- `bStealthSectionsMusicTimerEnabled`: set by one-player scripts 4 times, every-game scripts 1 times, read 4 times; looks per-player
- `gbAttemptingToOpenRoofDoorAlready`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `gbBalconyHybridDirectionChange`: set by one-player scripts 1 times, every-game scripts 1 times, read 4 times
- `gbBrianCurrentlyActioned`: set by one-player scripts 3 times, every-game scripts 1 times, read 1 times
- `gbBrianToldJackToFindRuth`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `gbCanneryBackYardSafe`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `gbContinueHybridFireEscapeShootAtPlayer`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `gbContinueHybridPorchShootAtPlayer`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `gbExteriorHybridsTeleporting`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `gbFollowJack`: set by one-player scripts 6 times, every-game scripts 1 times, read 8 times
- `gbHybridModelsInUse` (array): set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `gbHybridTruckBlownUp`: set by one-player scripts 1 times, every-game scripts 1 times, read 5 times
- `gbHybridWestRailStreetKnelt`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `gbInitRuthMindSwapOccurred`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `gbJackBeenInStoreRoom`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `gbJackLookingAtLedgeAbove`: set by one-player scripts 5 times, every-game scripts 1 times, read 1 times
- `gbJackSeenRuthsBody`: set by one-player scripts 3 times, every-game scripts 1 times, read 2 times
- `gbJackSpotted`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `gbPlayerCanSeeWater`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `gbPlayerEnteredCanneryStoreStealthMusic`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `gbPlayerInCanneryStore`: set by one-player scripts 2 times, every-game scripts 2 times, read 1 times
- `gbPlayerInDockArea`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `gbPlayerInFrontExterior`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `gbPlayerOnRuthLedge`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `gbPlayerOnStorageRoof`: set by one-player scripts 3 times, every-game scripts 1 times, read 2 times
- `gbPlayerRunningTimerAlreadySet`: set by one-player scripts 3 times, every-game scripts 1 times, read 1 times
- `gbPlayingWaveSplashes`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times; looks per-player
- `gbRuthCanShout`: set by one-player scripts 5 times, every-game scripts 1 times, read 2 times
- `gbRuthClimbedOutOfWindow`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `gbRuthDead`: set by one-player scripts 1 times, every-game scripts 1 times, read 13 times
- `gbRuthDeadFromLedge`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `gbRuthFallen`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `gbRuthFinishedConversation`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `gbRuthLedgeDoorPadlockShot`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `gbRuthLeftLedge`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `gbRuthMindSwapCheckAlready`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `gbRuthRunToJack`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `gbRuthShoutingAlready`: set by one-player scripts 3 times, every-game scripts 1 times, read 1 times
- `gbSkipBrianInTruckConversation`: set by one-player scripts 1 times, every-game scripts 1 times, read 4 times; looks per-player
- `gbSkipBrianRuthDeadConversation`: set by one-player scripts 1 times, every-game scripts 1 times, read 5 times; looks per-player
- `gbStoreHybridsLowVision`: set by one-player scripts 3 times, every-game scripts 1 times, read 1 times
- `gbTalkedToBrianAlready`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `gbTempoMusicTimerEnabled`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times; looks per-player
- `gbTowardsRuth`: set by one-player scripts 2 times, every-game scripts 1 times, read 5 times
- `gbUnderUnstableLedge`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `gbWalkedOnRoofBeamsAlready`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `gfaActiveWavesTime` (array): set by one-player scripts 3 times, every-game scripts 0 times, read 1 times
- `gfLedgeToCollapseStartTime`: set by one-player scripts 4 times, every-game scripts 1 times, read 3 times
- `gfTimeToLedgeCollapse`: set by one-player scripts 4 times, every-game scripts 1 times, read 6 times
- `gnCurrentBrianSpeechCode`: set by one-player scripts 4 times, every-game scripts 1 times, read 1 times; looks per-player
- `gnCurrentRuthSpeechCode`: set by one-player scripts 8 times, every-game scripts 1 times, read 2 times; looks per-player
- `gnHybridRespawning`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times
- `gnHybridShoutStage`: set by one-player scripts 1 times, every-game scripts 6 times, read 1 times
- `gnHybridSouthStorageRetreatFromTruck`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `gnHybridStreetCrateChaseAfterTruck`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `gnNumberOfBreakingWaves`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `gnNumberOfExtraHybridsRequired`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `gnNumCharactersAttackingPlayer`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `gptaDodgePositions` (array): set by one-player scripts 5 times, every-game scripts 0 times, read 2 times
- `gszaActiveWaves` (array): set by one-player scripts 3 times, every-game scripts 0 times, read 1 times
- `gszaCharacterNames` (array): set by one-player scripts 8 times, every-game scripts 0 times, read 4 times
- `gszaHybridNames` (array): set by one-player scripts 4 times, every-game scripts 0 times, read 2 times
- `SH_nExplodingTruckFlames`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `SH_nHowlingWind`: set by one-player scripts 16 times, every-game scripts 1 times, read 8 times
- `SH_nWaves`: set by one-player scripts 16 times, every-game scripts 1 times, read 8 times
- `SH_nWind`: set by one-player scripts 16 times, every-game scripts 1 times, read 8 times

## Scripts started by a name made at run time

- AddCharacter with `szVar771` in g:respawn/cannery/respawncanneryhybrid.hfs
- AddCharacter with `szVar768` in g:respawn/coast/respawncoasthybrid.hfs
- AddCharacter with `szVar774` in g:respawn/docks/respawndockhybrids.hfs
- RunScript with `szVar768` in s:hybrids/cannery/hybridcanneryplayerenteredview.hfs
