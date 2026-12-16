// DCoTE-mods - what each of the game's script commands does, by kind, for dcotemod level logic. The kinds come from a
// survey of every level's scripts (each command sorted by what it changes and who sees it):
//   world    sets the state of a named thing in the level (a trigger, action node, door, ladder, geometry, pickup,
//            particle); setting it again changes nothing, so the last value is what counts
//   oneshot  a one-time action in the world (an explosion, a cutscene, an event, a level load, a save)
//   char     changes a character (adds, moves, arms, kills, animates one)
//   player   only the player's own business (camera, input, player moves and locks, screen effects, speech)
//   item     the player's inventory, weapons and journal
//   sound    plays or stops a sound
//   global   sets a global
//   flow     script flow (waits, timers, running other scripts, event answers)
//   query    reads something and changes nothing
//   debug    for testing only
// Only the command names are here.
using System;
using System.Collections.Generic;

namespace DCoTEMods
{
    internal static class CommandKinds
    {
        internal static readonly Dictionary<string, string> Kinds = Build();

        private static Dictionary<string, string> Build()
        {
            var d = new Dictionary<string, string>(StringComparer.Ordinal);
            void Add(string kind, params string[] names) { foreach (var n in names) d[n] = kind; }
            Add("world",
                "D_AddItemToBonusDob", "D_AnimatedPhysicsEnableCollision", "D_AnimatedPhysicsEnableScript",
                "D_AnimatedUVEnable", "D_BreakDoorOpen", "D_CullGeometry", "D_DOBCoronaEnable", "D_DOBParticleSystemEnable",
                "D_DobPickUpEnable", "D_DobPickUpShow", "D_EnableActionNode", "D_EnableActionNodePlayerAction",
                "D_EnableAnimatedReachTarget", "D_EnableAnimatedReachTargetMulti", "D_EnableBonusPickup",
                "D_EnableClingTarget", "D_EnableCylinderTrigger", "D_EnableElderSign", "D_EnableGroundFog",
                "D_EnableLaserBeam", "D_EnableLightCone", "D_EnableMovingObjectForce", "D_EnablePhysics",
                "D_EnablePlanarTrigger", "D_EnableSafeDOB", "D_EnableShootTrigger", "D_EnableTriggers",
                "D_EnableVisibilityTrigger", "D_FadeSnow", "D_ForceDoorOpen", "D_InitaliseInventoryUseDOB", "D_LitterEnable",
                "D_LockRigidBody", "D_PsSetActive", "D_PsSetLookAtPosition", "D_PsSetParticleSystemTrackNode",
                "D_PsSetParticleSystemTrackNodeById", "D_PsSetStartPosition", "D_PsSetVisibility", "D_RainEnable",
                "D_RainReset", "D_RattleBreakableDoor", "D_RigidBodyShow", "D_SceneryMorphEnable", "D_SetDoorAutoClose",
                "D_SetDoorBoltEnable", "D_SetDoorBoltLock", "D_SetDoorBreakStage", "D_SetDoorDegreesToOpen",
                "D_SetDoorIotOpen", "D_SetDoorIotPassive", "D_SetDoorLocked", "D_SetDoorNextBreakStage", "D_SetDoorOpen",
                "D_SetDoorOpenPlayer", "D_SetDoorOpeningSpeed", "D_SetDoorPhysicsEnabled", "D_SetDoorReachTargetsEnabled",
                "D_SetInsanityEmitterTrackNodeById", "D_SetLadderEnable", "D_SetLightOn", "D_SetRoomFogData",
                "D_SetShadowCastingNode", "D_SetSkyDomeEnabled", "D_SetSnowLimit", "D_SetStarfishActive",
                "D_SetStaticPhysicsCollidable", "D_SetStaticPhysicsVisible", "D_SetWaterPatchEnabled", "D_SetWaterPatchHeight",
                "D_SmInsanityEmitterActivate", "D_SmInsanityEmitterEnableTrigger", "D_SmInsanityEmitterReset",
                "D_TaggedGeomCull");
            Add("oneshot",
                "D_AddEvent", "D_AnimatedPhysicsPlay", "D_AnimatedReachTargetMultiPlayIndex",
                "D_AnimatedReachTargetMultiSetNextIndex", "D_AnimatedReachTargetMultiSimulateAction", "D_AnimatedUVResetTime",
                "D_AnimatedUVSetStartTime", "D_AutoSave", "D_CompleteGame", "D_CreateTidalWave", "D_CullCutScene",
                "D_EnableAttractMode", "D_FireBullet", "D_FireBulletNoNPC", "D_FireTracerBullet", "D_FireTracerBulletNoNPC",
                "D_GenerateAiEvent", "D_GenerateAiEventInRange", "D_GenerateEvent", "D_LoadLevel", "D_LoadSubLevel",
                "D_PlayDobCutScene", "D_PlayKfAnimation", "D_PlayKfAnimationMulti", "D_PolypWindEffectPlay",
                "D_PolypWindEffectPlayScenery", "D_PolypWindEffectSetMaxOpacity", "D_PolypWindEffectStop",
                "D_QuitToGameCompleteDisplay", "D_RemoveEvent", "D_ResetRigidBody", "D_RigidBodyApplyImpulse", "D_SaveMenu",
                "D_SceneMotionControllerSetFrequencyMultiplier", "D_SceneMotionControllerSetMagnitudeMultiplier",
                "D_SceneryMorphResetTime", "D_SceneryMorphSetEndTime", "D_SceneryMorphSetFrequencyMultiplier",
                "D_SceneryMorphSetStartTime", "D_SetLevelName", "D_SetNextCutScene", "D_SetSkipCutScene", "D_SkipDobCutScene",
                "D_StopDobCutScene", "D_StopKfAnimation", "D_StopKfAnimationMulti", "D_TriggerMuzzleFlashEx",
                "D_UnlockContent", "SendEvent");
            Add("char",
                "ActivateCharacter", "AddCharacter", "AddToWatchList", "AddWeapon", "Aim", "ApplyDamageTexture", "Attack",
                "AttackEnemies", "ChooseDeathAnimation", "ClearExcludeZones", "ClearViewMemory", "ClearZones",
                "CreateGlancePoint", "CreateModel", "CullAllCharacters", "CullCharacter", "D_AiCharacterCloseEyes",
                "D_CannonEnd", "D_CannonReloaded", "D_CannonStart", "D_CutsceneCharacterBlink", "D_EnableAiListener",
                "D_FlockMakeStaticRCBoid", "D_SetCannonMode", "D_SetStarfishParams", "D_StopSay", "Damage",
                "DeactivateCharacter", "DeleteCharacter", "EnableCrustaceans", "EnableSanityEffectsEx", "ExcludeZone",
                "FireWeaponAtCharacter", "FireWeaponAtLocation", "FireWeaponAtPoint", "Follow", "FollowAtDistance",
                "ForceSeeingCharacter", "Investigate", "Kill", "ListenToSoundGroup", "ListenToTeam", "LocationSay",
                "LocationSayOverrideSubtitles", "LocationSayWithoutSuspend", "LocationSayWithoutSuspendOverrideSubtitles",
                "LockCharacter", "MoveToPosition", "MoveToPositionEx", "MoveToPositionExWithoutSuspend",
                "MoveToPositionForPreCannedAnimation", "MoveToPositionWithoutSuspend", "PauseAllEnemies", "PlayAnim",
                "PlayAnimEx", "PlayPreCannedAnimation", "PlayPreCannedAnimationWithoutSuspend", "Reload", "RestrictToRadius",
                "ResumeAllEnemies", "Say", "SayAmbient", "SayCutsceneCharacter", "SayCutsceneCharacterWithoutSuspend",
                "SayOverrideSubtitles", "SayWithoutSuspend", "SayWithoutSuspendOverrideSubtitles", "Search", "SearchZone",
                "SelectWeapon", "SetActionableRange", "SetAlertStatus", "SetAutoGlance", "SetCharacterPhysicsEnabled",
                "SetCharacterPhysicsRadius", "SetDebug", "SetExperience", "SetExperienceInt", "SetExperienceString",
                "SetHiding", "SetMovementAnimation", "SetPolypParam", "SetStatus", "SetStatusInt", "SetStatusString",
                "SetViewAngle", "SetVisibility", "SetVoiceRange", "SetZone", "ShowTorch", "StartDeathFade",
                "StartSanityCellSequenceEx", "StopAllAnimations", "TeleportToPosition", "TeleportToPositionEx",
                "TerminateMotion");
            Add("player",
                "D_AbortHealing", "D_AddScreenDrop", "D_AddScreenDrops", "D_BeginFogOverride", "D_CloseLoadingScreen",
                "D_DisableInjuryMovementEffects", "D_DisableInterface", "D_DisplayLoadingScreen", "D_DisplayTip",
                "D_EnableEffect", "D_EnableFallingDamage", "D_EnableInsanityShock", "D_EnableMorphine", "D_EnablePlayerAction",
                "D_EnablePlayerCrouch", "D_EnablePlayerDamage", "D_EnablePlayerFootsteps", "D_EnablePlayerJump",
                "D_EnablePlayerMirror", "D_EnablePlayerShiver", "D_EnablePlayerSneak", "D_EnablePlayerSoundsSuspicious",
                "D_EnablePlayerSoundsUrgent", "D_EnableSanityLoss", "D_EnableScreenRain", "D_EnableShockEffect",
                "D_EnableStaminaLoss", "D_EnableVertigo", "D_EndFogOverride", "D_FadeScreen", "D_ForceEffect",
                "D_GammaFlashWhite", "D_HeartEnable", "D_HeartRelease", "D_HeartSetRate", "D_HidePoisonScreenEffect",
                "D_InitaliseScreenRain", "D_PlayCameraShake", "D_PlayScreenRippleEffect", "D_PlayStandardCameraAnimation",
                "D_PlayerApplyDamage", "D_PlayerApplyForce", "D_PlayerApplyImpulse", "D_PlayerApplyTimedForce",
                "D_PlayerArmsAndCameraPlay", "D_PlayerArmsAndCameraSkip", "D_PlayerCrouch", "D_PlayerCrouchImmediate",
                "D_PlayerEmptyHands", "D_PlayerForceSetDirection", "D_PlayerForceSetMagnitude", "D_PlayerForceSetPosition",
                "D_PlayerForceStart", "D_PlayerForceStop", "D_PlayerGlideNoPhysicsXb", "D_PlayerGlideNoRotate",
                "D_PlayerGlideXb", "D_PlayerHealthGet", "D_PlayerInterpolateCancel", "D_PlayerKill", "D_PlayerLockMove",
                "D_PlayerLockMoveAndRotate", "D_PlayerLockToNode", "D_PlayerLookAtPoint", "D_PlayerMoveExt",
                "D_PlayerReleaseClingTarget", "D_PlayerReleaseWatch", "D_PlayerRotateExt", "D_PlayerStand",
                "D_PlayerStandImmediate", "D_PlayerTeleport", "D_PlayerTeleportXb", "D_PlayerUnlock", "D_PlayerWatchNpc",
                "D_PlayerWatchObject", "D_PoisonPlayer", "D_RainSetPlayerInside", "D_ReleaseEffect",
                "D_ReleaseViewRestriction", "D_RemoveAllBloodFromScreen", "D_RestorePlayerCamera", "D_RestrictViewAngle",
                "D_SetCameraShakeMagnitudeMultiplier", "D_SetCameraShakeOrigin", "D_SetCameraShakeTrackNodeID",
                "D_SetCameraYonderDist", "D_SetClearBackbuffer", "D_SetConstrainPlayerToPlaneEnable",
                "D_SetConstrainPlayerToPlaneEnablePlane", "D_SetDeathScreenTitle", "D_SetFogInterpolateTime",
                "D_SetFovOverride", "D_SetInputMode", "D_SetNextFallFatal", "D_SetNextPlayerArmsAndCamera",
                "D_SetPlayerDeepOneMode", "D_SetPlayerForceTrackNodeID", "D_SetPlayerHealthLossMultiplier",
                "D_SetPlayerMovementSpeedMultiplier", "D_SetPlayerVisionMode", "D_SetSanityLossScale", "D_SetScreenColour",
                "D_SetStaminaRateOfChangeModifier", "D_SetTimeCompression", "D_SetVertigoSeverity", "D_SetWeaponHand",
                "D_SetYithEffectEyesFocus", "D_SmAddMarker", "D_SmEnableEffectInManager", "D_SmEnableSanityLoss",
                "D_SmGetSanity", "D_SmReduceSanity", "D_SmSetEffectDurationAtMaxSanity", "D_SmSetEffectDurationAtMinSanity",
                "D_SmSetMinSanity", "D_SmSetSanity", "D_SmStopAllEffects", "D_SmSuspendAllEffects", "D_StartTimeCompression",
                "D_StopCameraShake", "D_StopTimeCompression", "D_SuspendInsanityIndicatorEffects",
                "D_SuspendMorphineVisualEffect", "D_WatchAction", "D_WatchActionStop", "D_WoundPlayer", "PlayerSay",
                "PlayerSayWithoutSuspend");
            Add("item",
                "D_AddPlayerWeaponItem", "D_AddToInventory", "D_IncrementMythosScore", "D_JournalAddEntry",
                "D_JournalEntryDisplaySuspend", "D_JournalEntryRead", "D_RemoveAllOfItem", "D_RemovePlayerWeaponEx");
            Add("sound",
                "D_AddMutteringVoice", "D_AddWhisperingVoice", "D_ChangeSoundVolume", "D_ClearMutteringVoices",
                "D_ClearSoundGroup", "D_ClearWhisperingVoices", "D_EnableRoomSounds", "D_EnableRoomSoundsImmediate",
                "D_EndSoundGroup", "D_FadeSound", "D_MusicChangeBank", "D_MusicPlayBase", "D_MusicPlayOverlayIndex",
                "D_PlaySoundAmbient", "D_PlaySoundAmbientFade", "D_PlaySoundAmbientFadeWait", "D_PlaySoundAmbientWait",
                "D_PlaySoundFadeObject", "D_PlaySoundFadeObjectWait", "D_PlaySoundObject", "D_PlaySoundObjectById",
                "D_PlaySoundObjectWait", "D_PlaySoundPositional", "D_PlaySoundPositionalFade", "D_PlaySoundPositionalFadeWait",
                "D_PlaySoundPositionalWait", "D_StartSoundGroup", "D_StopSound", "D_StopSoundsInGroup");
            Add("global",
                "D_CreateGlobalFloatArray", "D_CreateGlobalIntArray", "D_CreateGlobalPointArray", "D_CreateGlobalStringArray",
                "D_DeleteAllGlobalsPersistent", "D_DeleteGlobalIntArray", "D_DeleteGlobalPointArray",
                "D_DeleteGlobalStringArray", "D_GetNextItemGlobalIntArray", "D_PopulateGlobalIntArray",
                "D_RandomizeGlobalIntArray", "D_ResetIndexGlobalIntArray", "D_SetAllGlobalFloatArrayEntries",
                "D_SetAllGlobalIntArrayEntries", "D_SetAllGlobalStringArrayEntries", "D_SetGlobalFloat",
                "D_SetGlobalFloatArrayEntry", "D_SetGlobalFloatPersistent", "D_SetGlobalInt", "D_SetGlobalIntArrayEntry",
                "D_SetGlobalIntPersistent", "D_SetGlobalPoint", "D_SetGlobalPointArrayEntry", "D_SetGlobalPointPersistent",
                "D_SetGlobalStringArrayEntry");
            Add("flow",
                "AlreadyRunning", "BeginSafeBlock", "DOB", "D_AddResumeEvent", "D_KillAllScriptTimers", "D_KillScriptTimer",
                "D_RemoveResumeEvent", "D_RunGameScript", "D_SetScriptTimer", "D_StopAllGameScripts", "D_StopGameScript",
                "D_WaitForResume", "D_WaitUntilCutSceneFrame", "EndSafeBlock", "Exit", "RemoveEventResponse",
                "RemoveEventResponseEx", "RunGameScript", "RunGameScriptEx", "RunScript", "RunScriptEx", "SetEventResponse",
                "SetEventResponseEx", "StopAllScripts", "StopScript", "StopScriptEx", "Wait");
            Add("query",
                "CanPlayerSeeEnemies", "ConvertFloatToInt", "ConvertIntToFloat", "D_AppendToString", "D_CancelArmReach",
                "D_CancelSubtitle", "D_CannonGetInUse", "D_CannonGetLastDeepOneKilled", "D_CannonGetNumberOfSorcerers",
                "D_DagonGetLastLocationHit", "D_DotProduct", "D_FindGroundUnderPoint", "D_GetAngleForCameraToFacePoint",
                "D_GetCameraFacingVector", "D_GetCameraLocationVector", "D_GetCameraRightVector", "D_GetCameraRotation",
                "D_GetCurrentLevel", "D_GetCurrentPlayerNoiseLevel", "D_GetDifficultyLevel", "D_GetDoorBreakStage",
                "D_GetDoorJammed", "D_GetDoorLocked", "D_GetDoorOpen", "D_GetDoorWillJam", "D_GetGameTime",
                "D_GetGameTipsEnabled", "D_GetGlobalFloat", "D_GetGlobalFloatArrayEntry", "D_GetGlobalFloatPersistent",
                "D_GetGlobalInt", "D_GetGlobalIntArrayEntry", "D_GetGlobalIntArrayExists", "D_GetGlobalIntPersistent",
                "D_GetGlobalPoint", "D_GetGlobalPointArrayEntry", "D_GetGlobalPointPersistent", "D_GetGlobalStringArrayEntry",
                "D_GetIndexGlobalIntArray", "D_GetInputMode", "D_GetInsanityShockTriggered", "D_GetInventoryItem",
                "D_GetLastActionedActionNodeDobName", "D_GetLastLoadMode", "D_GetLightningGunPower", "D_GetNodeID",
                "D_GetPlayerAmmoAvailableForWeapon", "D_GetPlayerCrouch", "D_GetPlayerHoldingClingTarget",
                "D_GetPlayerMovementSpeed", "D_GetPlayerWeaponAvailable", "D_GetPlayerWeaponHeld", "D_GetPositionOfObject",
                "D_GetRigidBodyPosition", "D_GetScreenPositionOfPoint", "D_GetTimeCompression", "D_GetViewAngleToPoint",
                "D_IsEven", "D_IsPlayerInLadderZone", "D_IsPlayerOnGround", "D_IsPointWithinViewAngle",
                "D_MakeAnimatedReachTargetMultiIndexDummy", "D_MakeVectorWithLength", "D_PointAdd", "D_PointGetX",
                "D_PointGetY", "D_PointGetZ", "D_PointSetX", "D_PointSetY", "D_PointSetZ", "D_PointSubtract",
                "D_QuaternionGetComponent", "D_ReturnPlayerLockedStatus", "D_ToStringFloat", "D_ToStringInt",
                "D_ToStringPoint", "D_ToStringQuaternion", "DoesCharacterExist", "DoesCharacterExistEx",
                "DoesCharacterExistIncInactiveEx", "DoesCharacterHaveTarget", "GetActionableRange", "GetArgCharacter",
                "GetArgFloat", "GetArgInt", "GetArgPoint", "GetArgString", "GetCharacterByName", "GetCharacterName",
                "GetCharacterOrientation", "GetClosestPointTo", "GetDistanceFromCharacterToCharacter", "GetExperience",
                "GetExperienceInt", "GetExperienceString", "GetFreeModelOfType", "GetLastPointPlayerInViewMemory",
                "GetLastReturned", "GetLoudestSuspiciousSound", "GetLoudestUrgentSound", "GetMode", "GetMuzzleLocation",
                "GetNodeIDFromName", "GetNumEnemiesAttacking", "GetNumFriendliesInRange", "GetPositionOfCharacter",
                "GetPositionOfCharacterHead", "GetPositionOfObject", "GetRandomPointInZone", "GetRoomWithin", "GetStatus",
                "GetStatusString", "GetTarget", "GetnextActiveCharacter", "IsCharInView", "IsCharacterAliveAndActive",
                "IsCharacterDead", "IsCharacterInZone", "IsCharacterMoving", "IsFullRelease", "IsModelInUse", "IsPlayerSafe",
                "MakePoint", "MakeQuaternion", "MakeQuaternionXb", "PlayerInView", "PointAtAngle", "PointAtCharacter",
                "PointAtLocation", "PointInView", "PointLength", "Random", "RandomInt", "RandomlyAffectPosition", "ScalePoint",
                "UsingTorch", "time");
            Add("debug",
                "D_DebugMessage", "D_EnableDebugger", "D_Message", "D_OutputToDebugRadio", "D_Print", "D_RegisterIoModule",
                "D_ReportRunningGameScripts", "D_ReportRunningGamescripts", "D_SetDebugRadioFrequency",
                "D_SetDebugRadioOnScreenMode", "D_SetNifPriority", "D_Unknown", "Debug_SetCustomText", "Print",
                "ReportRunningScriptsEx");
            return d;
        }
    }
}
