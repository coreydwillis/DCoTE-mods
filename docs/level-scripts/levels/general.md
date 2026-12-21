# General (shared by every level) level scripts

Bundle `Scripts\general.bat`. Made by the level script survey on 2026-12-16 from the GOG game files. `dcotemod level logic` gives the same facts for tools.

Sub-levels named here: none named by D_SetLevelName.

## Who runs what

121 scripts: 13 run in every game (level start and everything it starts), 69 run only in the game of the player who set them off (13 confirmed from the level file, 56 likely), 22 run in both ways, 17 nothing starts by name, 0 debug.

"1P" below marks a change made by a one-player script: in co-op it happens only in that player's game unless the multiplayer layer shares it. "all" means every game does it by itself.

## What co-op has to share in this level

130 changes are made by one-player scripts: 47 world state changes, 83 one-time world actions (cutscenes, animations, level changes), 0 character changes. Each is listed in the sections below with **1P**.

## Collision barriers (static physics)

- **1P** `ASYLUM_CELL_DOOR_PHYSICS_CLOSED` SetStaticPhysicsCollidable: 1/0 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0/0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `ASYLUM_CELL_DOOR_PHYSICS_OPEN` SetStaticPhysicsCollidable: 0/0 by g:insanity/startsanitycellsequenceex.hfs (1P?); 1/0 by g:insanity/startsanitycellsequenceex.hfs (1P?)

## Triggers

- **1P** `SC_VIS_END_LIGHT` EnableVisibilityTrigger: 1 by g:insanity/sanitycell/trigjackcelldoorbtor.hfs (1P?); 0 by g:insanity/sanitycell/trigjackcelldoorrtob.hfs (1P?)
- `$nVar772` EnableTriggers: set by s:generalprelevelsetup.hfs (all)

## Action nodes (things the player can use)

- **1P** `$szVar766` EnableActionNodePlayerAction: 0 by g:playerspeech/sayactionnodearrayex.hfs (1P); 1 by g:playerspeech/sayactionnodearrayex.hfs (1P)

## Geometry shown or hidden

- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_01}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_02}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_03}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_04}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_05}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_06}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_07}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_08}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_09}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_10}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_11}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_12}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `*DOB(LIGHTBEAM){ASYLUM_CELL_DOOR_LIGHTRAY_13}` CullGeometry: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `JACK_ASYLUM_DOOR_01` TaggedGeomCull: 0 by g:insanity/startsanitycellsequenceex.hfs (1P?); 1 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `JACK_ASYLUM_DOOR_OPEN` TaggedGeomCull: 1 by g:insanity/startsanitycellsequenceex.hfs (1P?); 0 by g:insanity/startsanitycellsequenceex.hfs (1P?)
- **1P** `SANITY_CELL_DOOR_HATCHES_01` TaggedGeomCull: 0 by g:insanity/startsanitycellsequenceex.hfs (1P?); 1 by g:insanity/startsanitycellsequenceex.hfs (1P?)

## Other world state (lights, particles, water, weather, insanity emitters)

- **1P** `*NDLRM_ASYLUM_COR` SetRoomFogData: -2000F/100F/0.5F/1F/1F/1F/1 by g:insanity/sanitycell/scene6/climax.hfs (1P?)
- **1P** `$szVar765` SmInsanityEmitterActivate: 1 by g:insanity/scaryareaenterex.hfs (1P?)
- **1P** `$szVar766` SmInsanityEmitterActivate: 0 by g:insanity/scaryarealeave.hfs (1P?)

## Cutscenes and one-time world actions

- AutoSave: `None` in s:generalprelevelsetup.hfs (all)
- CullCutScene: **1P** `ROOM_BUGS` in g:insanity/sanitycell/scene2/crushingroom.hfs (1P?); **1P** `CELL_JACK_SILHOUETTE_WALK_OUT` in g:insanity/sanitycell/scene3/silhouettejackwalkout.hfs (1P?); **1P** `CELL_GRABBING_ARMS_START` in g:insanity/sanitycell/scene3/silhouettejackwalkout.hfs (1P?); **1P** `CELL_TENTACLES` in g:insanity/sanitycell/scene6/showtentacles.hfs (1P?); **1P** `CELL_BLOOD` in g:insanity/sanitycell/scene6/showtentacles.hfs (1P?); **1P** `CELL_GRABBING_ARMS_LOOP` in g:insanity/sanitycell/scene6/showtentacles.hfs (1P?); **1P** `CELL_JACK_SILHOUETTE_WALK_OUT` in g:insanity/sanitycell/scene6/showtentacles.hfs (1P?); **1P** `CELL_JACK_SILHOUETTE_WALK_IN` in g:insanity/sanitycell/trigcorridorpillarsbtor.hfs (1P?); **1P** `WHEELCHAIR_JACK` in g:insanity/sanitycell/trigwheelchairbtor.hfs (1P?); **1P** `WHEELCHAIR_JACK_BUGS` in g:insanity/sanitycell/trigwheelchairbtor.hfs (1P?); **1P** `CELL_BLOOD` in g:insanity/sanitycell/trigwheelchairbtor.hfs (1P?); **1P** `ROOM_DOOR_OPEN` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `ROOM_BUGS` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_BLOOD` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `WHEELCHAIR_JACK` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `WHEELCHAIR_JACK_BUGS` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_JACK_SILHOUETTE_WALK_OUT` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_TENTACLES` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_GRABBING_ARMS_LOOP` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_GRABBING_ARMS_START` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_SPINNING_WHEEL` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_JACK_SILHOUETTE_WALK_IN` in g:insanity/startsanitycellsequenceex.hfs (1P?)
- PlayDobCutScene: **1P** `ROOM_BUGS` in g:insanity/sanitycell/scene2/crushingroom.hfs (1P?); **1P** `CELL_JACK_SILHOUETTE_WALK_OUT` in g:insanity/sanitycell/scene3/silhouettejackwalkout.hfs (1P?); **1P** `CELL_GRABBING_ARMS_START` in g:insanity/sanitycell/scene3/silhouettejackwalkout.hfs (1P?); **1P** `CELL_JACK_SILHOUETTE_WALK_IN` in g:insanity/sanitycell/scene6/showtentacles.hfs (1P?); **1P** `CELL_TENTACLES` in g:insanity/sanitycell/scene6/showtentacles.hfs (1P?); **1P** `CELL_JACK_SILHOUETTE_WALK_IN` in g:insanity/sanitycell/trigcorridorpillarsbtor.hfs (1P?); **1P** `WHEELCHAIR_JACK` in g:insanity/sanitycell/trigwheelchairbtor.hfs (1P?); **1P** `WHEELCHAIR_JACK_BUGS` in g:insanity/sanitycell/trigwheelchairbtor.hfs (1P?); **1P** `CELL_BLOOD` in g:insanity/sanitycell/trigwheelchairbtor.hfs (1P?); **1P** `$szVar808` in g:insanity/startmindswapex.hfs (all+1P); **1P** `CELL_SPINNING_WHEEL` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `ROOM_DOOR_OPEN` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_TENTACLES` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_BLOOD` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `ROOM_BUGS` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `WHEELCHAIR_JACK` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `WHEELCHAIR_JACK_BUGS` in g:insanity/startsanitycellsequenceex.hfs (1P?)
- StopDobCutScene: **1P** `CELL_BLOOD` in g:insanity/sanitycell/scene6/showtentacles.hfs (1P?); **1P** `CELL_GRABBING_ARMS_LOOP` in g:insanity/sanitycell/scene6/showtentacles.hfs (1P?); **1P** `CELL_JACK_SILHOUETTE_WALK_OUT` in g:insanity/sanitycell/scene6/showtentacles.hfs (1P?); **1P** `WHEELCHAIR_JACK` in g:insanity/sanitycell/trigwheelchairbtor.hfs (1P?); **1P** `WHEELCHAIR_JACK_BUGS` in g:insanity/sanitycell/trigwheelchairbtor.hfs (1P?); **1P** `CELL_SPINNING_WHEEL` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `ROOM_BUGS` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `ROOM_DOOR_OPEN` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_JACK_SILHOUETTE_WALK_IN` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_JACK_SILHOUETTE_WALK_OUT` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_TENTACLES` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_BLOOD` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `WHEELCHAIR_JACK` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `WHEELCHAIR_JACK_BUGS` in g:insanity/startsanitycellsequenceex.hfs (1P?); **1P** `CELL_GRABBING_ARMS_LOOP` in g:insanity/startsanitycellsequenceex.hfs (1P?)
- UnlockContent: `0` in s:generalprelevelsetup.hfs (all); `1` in s:generalprelevelsetup.hfs (all); `2` in s:generalprelevelsetup.hfs (all)

## Inventory, weapons and journal

- AddPlayerWeaponItem: `coltrevolver` (all), `coltsemi` (all), `crowbar` (all), `knife` (all), `lightninggun` (all), `shotgundouble` (all), `springfieldrifle` (all), `tommygun` (all)
- JournalAddEntry: `0` (all), `1` (all), `2` (all)

## Events (D_GenerateEvent, D_GenerateAiEvent, SendEvent → SetEventResponse)

An answer runs in the game that raised the event.

- `EndPlayerCameraAnim` runs in one player: raised by g:endplayercameraanim.hfs → no answer found
- `ResumeFromCameraAnim` runs in one player: raised by g:resumeplayercameraanim.hfs → no answer found
- `ResumeFromSayActionNodeArray` runs in one player: raised by g:playerspeech/sayactionnodearrayex.hfs → no answer found
- `ResumeInsanitySetup` runs in every game: raised by g:insanity/setupsanityeffectpercentagechanceandseverity.hfs → no answer found
- `ResumeSanityCellScene2` runs in one player: raised by g:insanity/sanitycell/scene2/crushingroom.hfs → no answer found
- `ResumeSanityCellScene3` runs in one player: raised by g:insanity/sanitycell/generictimeout.hfs, g:insanity/sanitycell/trigcorridorpillarsbtor.hfs → no answer found
- `ResumeSanityCellScene4` runs in one player: raised by g:insanity/sanitycell/scene4/sequence4finished.hfs → no answer found
- `ResumeSanityCellScene5` runs in one player: raised by g:insanity/sanitycell/generictimeout.hfs, g:insanity/sanitycell/scene5/sequence5finished.hfs → no answer found
- `ResumeSanityCellScene6` runs in one player: raised by g:insanity/sanitycell/generictimeout.hfs, g:insanity/sanitycell/scene6/climax.hfs → no answer found
- `ResumeScriptAfterSanityCell` runs in one player: raised by g:insanity/startsanitycellsequenceex.hfs → no answer found
- `ResumeStartMindSwap` runs in every game or one, depending on who started the raiser: raised by g:insanity/startmindswapex.hfs → no answer found
- `StopForConversation` runs in every game or one, depending on who started the raiser: raised by g:tryspecificconversationex.hfs → no answer found

## Globals that one player's scripts change and other scripts read

These are the candidates for sharing. Names that look per-player (speech, sound, camera, skip, sanity) probably stay local.

- `$szVar765` (array): set by one-player scripts 1 times, every-game scripts 0 times, read 2 times
- `anDebugActiveEffects` (array): set by one-player scripts 13 times, every-game scripts 0 times, read 1 times; looks per-player
- `aszSanityEmitterList` (array): set by one-player scripts 1 times, every-game scripts 2 times, read 1 times; looks per-player
- `bAICallTimerRunning`: set by one-player scripts 1 times, every-game scripts 2 times, read 1 times
- `bLastInsanityLevelStatus`: set by one-player scripts 1 times, every-game scripts 0 times, read 1 times; looks per-player
- `bPlayerInScaryAreaSanityLossZone`: set by one-player scripts 2 times, every-game scripts 0 times, read 2 times; looks per-player
- `bPlayingMusicHeavyInsanity`: set by one-player scripts 2 times, every-game scripts 0 times, read 5 times; looks per-player
- `bPlayingMusicMain`: set by one-player scripts 2 times, every-game scripts 0 times, read 5 times; looks per-player
- `bPlayingMusicMildInsanity`: set by one-player scripts 2 times, every-game scripts 0 times, read 5 times; looks per-player
- `bPlayingMusicTempo`: set by one-player scripts 2 times, every-game scripts 0 times, read 5 times; looks per-player
- `fTimeLastPhraseWillFinish`: set by one-player scripts 6 times, every-game scripts 1 times, read 2 times; looks per-player
- `GS_afInmateScreamTimes` (array): set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_aszMetalDoorBashWavNames` (array): set by one-player scripts 6 times, every-game scripts 0 times, read 1 times
- `GS_bFranticSceneTimerEndWhenDurationExpires`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bFranticSceneTimerRunning`: set by one-player scripts 2 times, every-game scripts 1 times, read 3 times
- `GS_bGeneralConversationInProgress`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bGenericActionBoltedDoorRunning`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bGenericActionFakeDoorRunning`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bGenericActionLockedDoorRunning`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bGenericSafeIsDisabledRunning`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bGenericSafeWrongCombinationRunning`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bGenericUseIncorrectKeyRunning`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bGenericUseKeyFakeDoorOption1Running`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bGenericUseKeyFakeDoorOption2Running`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bGenericUseKeyFakeDoorOption3Running`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bNpcBlockingDoorRunning`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bNpcBlockingRigidBodyRunning`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bPlayMindswapFootsteps`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bSanityCellPlayerInCell`: set by one-player scripts 5 times, every-game scripts 1 times, read 1 times; looks per-player
- `GS_bScFiveFinishing`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `GS_bScFiveJackDisplayed`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bScFourFinishing`: set by one-player scripts 3 times, every-game scripts 1 times, read 2 times
- `GS_bScFourInBloodDripArea`: set by one-player scripts 3 times, every-game scripts 1 times, read 1 times
- `GS_bScSixClimaxTriggered`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bScSixInmateArmsTriggered`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bScSixStopBlood`: set by one-player scripts 3 times, every-game scripts 1 times, read 2 times
- `GS_bScSixTentaclesFlashTriggered`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bScThreeJackLeavesCellFirstTime`: set by one-player scripts 2 times, every-game scripts 1 times, read 1 times
- `GS_bScThreeSilhouetteJackWalkedInFinished`: set by one-player scripts 4 times, every-game scripts 1 times, read 2 times
- `GS_bScThreeSilhouetteJackWalkedOut`: set by one-player scripts 3 times, every-game scripts 1 times, read 1 times
- `GS_bScThreeSilhouetteJackWalkedOutFinished`: set by one-player scripts 3 times, every-game scripts 1 times, read 3 times
- `GS_bScThreeSilhouetteJackWalkIn`: set by one-player scripts 3 times, every-game scripts 1 times, read 3 times
- `GS_bSpecificConversationInProgress`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `GS_fFranticSceneTimerEndTime`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_fFranticSceneTimerSanLossMagnitudeScale`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_fHeartRateIncreaseFactorCurrent`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times; looks per-player
- `GS_fLastTimeCompressionValue`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_fRangeOfLastFakeSuspiciousSound`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times; looks per-player
- `GS_fScInmateScreamMaxVolume`: set by one-player scripts 5 times, every-game scripts 1 times, read 1 times; looks per-player
- `GS_fScStopInmateScreams`: set by one-player scripts 4 times, every-game scripts 1 times, read 2 times
- `GS_fTimeLastFakeSuspiciousSoundGenerated`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times; looks per-player
- `GS_fTimeLastFakeUrgentSoundGenerated`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times; looks per-player
- `GS_fTimeLastMindswapFinished`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_LastSpeechCodeSaidInConversation`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times; looks per-player
- `GS_nFoundCharacterWillingToTalk`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `GS_nInsanityLevelStatus`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times; looks per-player
- `GS_nNumMindswapScriptsRunning`: set by one-player scripts 2 times, every-game scripts 1 times, read 3 times
- `GS_nSanityCellSequence`: set by one-player scripts 1 times, every-game scripts 0 times, read 13 times; looks per-player
- `GS_nSpeechArrayConstructionResult`: set by one-player scripts 5 times, every-game scripts 1 times, read 1 times; looks per-player
- `GS_ptLastFakeSuspiciousSoundPos`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times; looks per-player
- `GS_ptLastFakeUrgentSoundPos`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times; looks per-player
- `GS_SH_anInmateScreams` (array): set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `GS_SH_nInsaneInmateSpecific1`: set by one-player scripts 3 times, every-game scripts 1 times, read 4 times; looks per-player
- `GS_SH_nInsaneInmateSpecific2`: set by one-player scripts 3 times, every-game scripts 1 times, read 4 times; looks per-player
- `GS_SH_nInsaneVoicesLeftSide`: set by one-player scripts 3 times, every-game scripts 1 times, read 3 times; looks per-player
- `GS_SH_nInsaneVoicesRightSide`: set by one-player scripts 3 times, every-game scripts 1 times, read 3 times; looks per-player
- `GS_SH_nInsectSwarmAmbientBuzzing`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `GS_SH_nInsectSwarmAmbientFlapping`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `GS_SH_nInsectSwarmAmbientZipping`: set by one-player scripts 1 times, every-game scripts 1 times, read 2 times
- `GS_SH_nInsectSwarmPositionalBuzzing`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_SH_nInsectSwarmPositionalFlapping`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_SH_nRamonaGloriannaSong`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_SH_nWallsOfBlood`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_SH_nWheelchairBugsBuzzing`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_SH_nWheelchairBugsFlapping`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_SH_nWheelchairJackHeadMovement`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_SH_nWheelchairJackHeadVoice`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_SH_nWheelchairRocking`: set by one-player scripts 1 times, every-game scripts 1 times, read 1 times
- `GS_SH_nWheelchairWheel`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
- `nNumTimesAICallTimerRepeated`: set by one-player scripts 2 times, every-game scripts 1 times, read 2 times
