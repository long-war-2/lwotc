//---------------------------------------------------------------------------------------
//  FILE:    LWPodRerollTest.uc
//  PURPOSE: Checks the pod changes made by PostEncounterCreation in X2DownloadableContentInfo_LongWarOfTheChosen.
//           Run with the LWOTC_TestPodRerolls console command. Builds pods with the native code, passes them
//           through PostEncounterCreation and compares the two. Doesn't change the campaign.
//---------------------------------------------------------------------------------------
class LWPodRerollTest extends Object;

const LOG_TAG = 'PodRerollTest';
const FAKE_UNIT = 'PodRerollTest_FakeUnit';
const EXTRA_UNIT = 'AdvMEC_M1';
const FILLER_UNIT = 'AdvTrooperM1';
const MAX_REPORTED_FAILURES = 15;

// Each encounter gets one pod of each kind
const VARIANT_NORMAL = 0;
const VARIANT_EXTRA_UNIT = 1;		// Another mod added a unit to the end of the pod
const VARIANT_BAD_FOLLOWERS = 2;	// A fixed follower and a random one are invalid
const VARIANT_BAD_LEADER = 3;
const VARIANT_LOCKED_FOLLOWERS = 4;	// Same as the last two, but with a Codex before it's unlocked instead of a unit that doesn't exist
const VARIANT_LOCKED_LEADER = 5;
const NUM_VARIANTS = 6;

const NUM_TEST_MISSIONS = 100;	// For each force level

var XComGameState_HeadquartersXCom XComHQ;
var X2CharacterTemplateManager TemplateManager;
var XComTacticalMissionManager MissionManager;

// The mission the pods are for, and what gets passed to PostEncounterCreation
var XComGameState_MissionSite MissionState;
var XComGameState_BaseObject SourceState;
var MissionDefinition MissionDef;
var MissionSchedule Schedule;
var bool bReinforcements;
var array<name> TempBannedUnits;

var int NumPods, NumFailures, NumTotalFailures, NumSkippedPods, NumEmptyPods, NumMissingLists;
var int NumRandomSlots, NumChangedSlots, NumKeptNative, NumFiller, NumOverLimit;
var int NumFixedSlots, NumBadFixedKept, NumBadReplaced, NumExtraKept, NumLeadersReplaced;
var int NumBannedReplaced, NumBannedFixedKept;

// Encounters the native code couldn't make a pod for, and at which force levels
var array<name> EmptyEncounters;
var array<string> EmptyForceLevels;

static function RunTest(int ForceLevel, int NumWeightPods)
{
	local LWPodRerollTest Test;

	Test = new class'LWPodRerollTest';
	Test.RunAll(ForceLevel, NumWeightPods);
}

static function Print(string Msg)
{
	// OutputMsg only shows up in the console
	class'Helpers'.static.OutputMsg(Msg);
	`Log(Msg,, LOG_TAG);
}

function RunAll(int ForceLevel, int NumWeightPods)
{
	local array<int> ForceLevels;
	local array<name> SavedBannedUnits, SavedRequiredGroups;
	local int SavedSeed, WeightForceLevel;
	local bool bSavedTrace, bSavedDiversityTrace, bReinforcementsTested;

	XComHQ = XComGameState_HeadquartersXCom(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (XComHQ == none)
	{
		Print("Load a campaign first");
		return;
	}

	if (class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.bDisableDiversitySystem || class'Helpers_LW'.default.bDABFLActive)
	{
		Print("The pod diversity system is turned off (bDisableDiversitySystem, or Diverse Aliens By Force Level is installed), nothing to test");
		return;
	}

	if (NumWeightPods < 100 || NumWeightPods > 5000)
	{
		Print("Number of pods for the weight checks must be 100 to 5000");
		return;
	}

	TemplateManager = class'X2CharacterTemplateManager'.static.GetCharacterTemplateManager();
	MissionManager = `TACTICALMISSIONMGR;

	if (ForceLevel > 0)
	{
		ForceLevels.AddItem(ForceLevel);
		WeightForceLevel = ForceLevel;
	}
	else
	{
		ForceLevels.AddItem(3);
		ForceLevels.AddItem(8);
		ForceLevels.AddItem(13);
		ForceLevels.AddItem(18);
		WeightForceLevel = 10;
	}

	// The test makes thousands of pods, so don't log every one of them. All of this is put back at the end.
	bSavedTrace = class'Helpers_LW'.default.EnableLWTrace;
	bSavedDiversityTrace = class'Helpers_LW'.default.EnableLWDiversityTrace;
	SavedBannedUnits = class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.NoReinforcementEnemies;
	SavedRequiredGroups = XComHQ.RequiredSpawnGroups;
	SavedSeed = class'Engine'.static.GetEngine().GetSyncSeed();
	class'Helpers_LW'.default.EnableLWTrace = false;
	class'Helpers_LW'.default.EnableLWDiversityTrace = false;

	// The current objective may need certain units, which changes the leaders. RunRequiredUnitCheck tests that separately.
	XComHQ.RequiredSpawnGroups.Length = 0;

	if (SetupNormalMission())
	{
		RunPodChecks("Normal pods", ForceLevels);
		RunWeightCheck('ADVx2_Standard_LW', WeightForceLevel, NumWeightPods);
		RunWeightCheck('OPNx2_Standard_LW', WeightForceLevel, NumWeightPods);
		RunRequiredChanceCheck('AdventCaptain', class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.OBJECTIVE_CAPTAIN_CHANCE);
		RunRequiredChanceCheck('Cyberus', class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.OBJECTIVE_CODEX_CHANCE);
		RunRequiredUnitCheck('AdventCaptain', ForceLevels);
		if (class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.IsValidPodFollower('Cyberus', XComHQ, false))
		{
			RunRequiredUnitCheck('Cyberus', ForceLevels);
		}
		else
		{
			Print("---- Required units, Cyberus: SKIPPED, Codices aren't unlocked in this campaign yet ----");
		}
	}
	else
	{
		Print("FAIL: couldn't find a mission and schedule to use");
		NumTotalFailures++;
	}

	if (SetupReinforcements())
	{
		RunPodChecks("Reinforcements", ForceLevels);
		bReinforcementsTested = true;
	}

	class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.NoReinforcementEnemies = SavedBannedUnits;
	XComHQ.RequiredSpawnGroups = SavedRequiredGroups;
	class'Helpers_LW'.default.EnableLWTrace = bSavedTrace;
	class'Helpers_LW'.default.EnableLWDiversityTrace = bSavedDiversityTrace;
	class'Engine'.static.GetEngine().SetRandomSeeds(SavedSeed);

	if (NumTotalFailures > 0)
	{
		Print("POD REROLL TEST: FAILED," @ NumTotalFailures @ "problems");
	}
	else if (bReinforcementsTested)
	{
		Print("POD REROLL TEST: PASSED");
	}
	else
	{
		Print("POD REROLL TEST: PASSED, but reinforcements were NOT tested");
	}
}

// Use a made up mission with no sitreps, so results don't depend on the campaign. It's never added to the history.
function bool SetupNormalMission()
{
	local int i;
	local bool bFoundMission;

	bReinforcements = false;
	MissionState = new class'XComGameState_MissionSite';
	SourceState = MissionState;

	for (i = 0; i < MissionManager.arrMissions.Length; i++)
	{
		if (!IsMissionSkipped(MissionManager.arrMissions[i].sType))
		{
			MissionDef = MissionManager.arrMissions[i];
			MissionState.GeneratedMission.Mission = MissionDef;
			bFoundMission = true;
			break;
		}
	}

	if (!bFoundMission)
		return false;

	for (i = 0; i < MissionManager.MissionSchedules.Length; i++)
	{
		if (MissionManager.MissionSchedules[i].DefaultEncounterLeaderSpawnList == 'DefaultLeaders_LW'
			&& HasSpawnList(MissionManager.MissionSchedules[i].DefaultEncounterLeaderSpawnList)
			&& HasSpawnList(MissionManager.MissionSchedules[i].DefaultEncounterFollowerSpawnList))
		{
			Schedule = MissionManager.MissionSchedules[i];
			MissionState.SelectedMissionData.SelectedMissionScheduleName = Schedule.ScheduleID;
			return true;
		}
	}

	return false;
}

// PostEncounterCreation gets the mission for reinforcements from the battle data, so these can only be tested during a mission
function bool SetupReinforcements()
{
	local XComGameState_BattleData BattleData;

	bReinforcements = true;
	SourceState = new class'XComGameState_AIReinforcementSpawner';
	MissionState = none;

	BattleData = XComGameState_BattleData(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_BattleData', true));
	if (BattleData != none)
	{
		MissionState = XComGameState_MissionSite(`XCOMHISTORY.GetGameStateForObjectID(BattleData.m_iMissionID));
	}

	if (MissionState == none)
	{
		Print("Reinforcements: SKIPPED, run this during a campaign mission to test them");
		return false;
	}

	MissionDef = MissionState.GeneratedMission.Mission;
	if (IsMissionSkipped(MissionDef.sType) || MissionState.Source == 'LWInfilListDummyMission')
	{
		Print("Reinforcements: SKIPPED, pods aren't changed on this mission type (" $ MissionDef.sType $ ")");
		return false;
	}

	if (MissionManager.MissionSchedules.Find('ScheduleID', MissionState.SelectedMissionData.SelectedMissionScheduleName) == INDEX_NONE)
	{
		Print("Reinforcements: SKIPPED, this mission has no schedule");
		return false;
	}

	MissionManager.GetMissionSchedule(MissionState.SelectedMissionData.SelectedMissionScheduleName, Schedule);
	return true;
}

function RunPodChecks(string Label, array<int> ForceLevels)
{
	local ConfigurableEncounter Encounter;
	local array<SpawnDistributionListEntry> FollowerList;
	local array<name> GoodUnits, BadUnits, OriginalBannedUnits;
	local int FLIndex, i, Variant, FL;

	NumPods = 0;
	NumFailures = 0;
	NumSkippedPods = 0;
	NumEmptyPods = 0;
	EmptyEncounters.Length = 0;
	EmptyForceLevels.Length = 0;
	NumMissingLists = 0;
	NumRandomSlots = 0;
	NumChangedSlots = 0;
	NumKeptNative = 0;
	NumFiller = 0;
	NumOverLimit = 0;
	NumFixedSlots = 0;
	NumBadFixedKept = 0;
	NumBadReplaced = 0;
	NumExtraKept = 0;
	NumLeadersReplaced = 0;
	NumBannedReplaced = 0;
	NumBannedFixedKept = 0;

	OriginalBannedUnits = class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.NoReinforcementEnemies;

	for (FLIndex = 0; FLIndex < ForceLevels.Length; FLIndex++)
	{
		FL = ForceLevels[FLIndex];

		if (bReinforcements)
		{
			// The real banned units may never come up, so also ban some that will
			class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.NoReinforcementEnemies = OriginalBannedUnits;
			PickTempBannedUnits(FL);
			for (i = 0; i < TempBannedUnits.Length; i++)
			{
				class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.NoReinforcementEnemies.AddItem(TempBannedUnits[i]);
			}
		}

		for (i = 0; i < MissionManager.ConfigurableEncounters.Length; i++)
		{
			Encounter = MissionManager.ConfigurableEncounters[i];

			// PostEncounterCreation only gets the name, so it always uses the first encounter with that name
			if (Encounter.EncounterID == '' || Encounter.MaxSpawnCount < 1
				|| MissionManager.ConfigurableEncounters.Find('EncounterID', Encounter.EncounterID) != i)
				continue;

			if (FL < Encounter.MinRequiredForceLevel || (Encounter.MaxRequiredForceLevel > 0 && FL > Encounter.MaxRequiredForceLevel))
				continue;

			if ((Encounter.EncounterLeaderSpawnList != '' && !HasSpawnList(Encounter.EncounterLeaderSpawnList))
				|| (Encounter.EncounterFollowerSpawnList != '' && !HasSpawnList(Encounter.EncounterFollowerSpawnList)))
			{
				NumMissingLists++;
				continue;
			}

			FollowerList.Length = 0;
			GoodUnits.Length = 0;
			BadUnits.Length = 0;
			class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.GetFollowerSpawnDistributionList(Encounter.EncounterID, MissionState, FL, FollowerList, GoodUnits, BadUnits);

			for (Variant = 0; Variant < NUM_VARIANTS; Variant++)
			{
				CheckPod(Encounter, FL, Variant, (i + Variant + FLIndex) % 2 == 0, FollowerList);
			}
		}
	}

	class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.NoReinforcementEnemies = OriginalBannedUnits;

	if (NumPods == 0 || NumChangedSlots == 0)
	{
		Fail("no random followers were rerolled at all");
	}

	NumTotalFailures += NumFailures;

	Print("----" @ Label $ ":" @ (NumFailures == 0 ? "PASS" : "FAIL") $ "," @ NumFailures @ "problems in" @ NumPods @ "pods ----");
	Print("  Random followers changed:" @ NumChangedSlots @ "of" @ NumRandomSlots $ ". Fixed followers checked:" @ NumFixedSlots $ ". Protected pods checked:" @ NumSkippedPods);
	Print("  Invalid units added by the test:" @ NumLeadersReplaced @ "leaders replaced," @ NumBadReplaced @ "random followers replaced," @ NumBadFixedKept @ "fixed followers kept. Extra units kept:" @ NumExtraKept);
	Print("  Info: kept native follower, nothing else fit:" @ NumKeptNative $ ". Filled with" @ FILLER_UNIT $ ":" @ NumFiller $ ". Pods over the same unit limit:" @ NumOverLimit);

	if (bReinforcements)
	{
		Print("  Banned units:" @ NumBannedReplaced @ "random ones replaced," @ NumBannedFixedKept @ "fixed ones kept");
		if (NumBannedReplaced == 0)
		{
			Print("  WARNING: no banned units came up, so the ban list wasn't really tested");
		}
	}

	if (XComHQ.GetObjectiveStatus('T1_M2_S3_SKULLJACKCaptain') == eObjectiveState_Completed)
	{
		Print("  Locked Codex checks: SKIPPED, Codices are already unlocked in this campaign");
	}

	if (NumEmptyPods > 0 || NumMissingLists > 0)
	{
		Print("  Not tested:" @ NumEmptyPods @ "pods the native code left empty," @ NumMissingLists @ "encounters with missing spawn lists");
	}

	for (i = 0; i < EmptyEncounters.Length; i++)
	{
		`Log("  Empty native pods:" @ EmptyEncounters[i] @ "at FL" $ EmptyForceLevels[i],, LOG_TAG);
	}
}

function CheckPod(ConfigurableEncounter Encounter, int FL, int Variant, bool bAliens, out array<SpawnDistributionListEntry> FollowerList)
{
	local PodSpawnInfo Before, After;
	local X2CharacterTemplate LeaderTemplate;
	local array<int> RandomSlots;
	local array<name> BannedUnits;
	local name EncounterName, OldUnit, NewUnit, BadUnit;
	local bool bSkipped, bLeaderMayChange, bOldValid;
	local int FirstRandom, EndRandom, ExpectedLength, i;
	local string Context;

	BadUnit = FAKE_UNIT;
	if (Variant == VARIANT_LOCKED_FOLLOWERS || Variant == VARIANT_LOCKED_LEADER)
	{
		// Codices are allowed once this is done, so there's nothing to test
		if (XComHQ.GetObjectiveStatus('T1_M2_S3_SKULLJACKCaptain') == eObjectiveState_Completed)
			return;

		BadUnit = 'Cyberus';
		Variant = (Variant == VARIANT_LOCKED_LEADER) ? VARIANT_BAD_LEADER : VARIANT_BAD_FOLLOWERS;
	}

	MakeNativePod(Encounter, FL, bAliens, Before);

	if (Before.SelectedCharacterTemplateNames.Length == 0)
	{
		NumEmptyPods++;
		AddEmptyEncounter(Encounter.EncounterID, FL);
		return;
	}

	EncounterName = Encounter.EncounterID;
	Context = EncounterName @ "FL" $ FL;
	FirstRandom = Max(1, Encounter.ForceSpawnTemplateNames.Length);
	EndRandom = Encounter.MaxSpawnCount;
	BannedUnits = class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.NoReinforcementEnemies;

	// We rely on the native code putting the fixed units first, in order
	for (i = 0; i < Min(Encounter.ForceSpawnTemplateNames.Length, Before.SelectedCharacterTemplateNames.Length); i++)
	{
		if (TemplateManager.FindCharacterTemplate(Encounter.ForceSpawnTemplateNames[i]) == none)
			break;

		if (Before.SelectedCharacterTemplateNames[i] != Encounter.ForceSpawnTemplateNames[i])
		{
			Fail(Context $ ": native pod has" @ Before.SelectedCharacterTemplateNames[i] @ "in slot" @ i @ "instead of fixed unit" @ Encounter.ForceSpawnTemplateNames[i]);
			return;
		}
	}

	switch (Variant)
	{
		case VARIANT_EXTRA_UNIT:
			// In an undersized pod this would just take one of the normal slots
			if (Before.SelectedCharacterTemplateNames.Length < EndRandom)
				return;
			Before.SelectedCharacterTemplateNames.AddItem(EXTRA_UNIT);
			break;
		case VARIANT_BAD_FOLLOWERS:
			if (Before.SelectedCharacterTemplateNames.Length < 2)
				return;
			if (FirstRandom > 1)
			{
				Before.SelectedCharacterTemplateNames[1] = BadUnit;
			}
			if (FirstRandom < Before.SelectedCharacterTemplateNames.Length)
			{
				Before.SelectedCharacterTemplateNames[Before.SelectedCharacterTemplateNames.Length - 1] = BadUnit;
			}
			break;
		case VARIANT_BAD_LEADER:
			Before.SelectedCharacterTemplateNames[0] = BadUnit;
			break;
		default:
			break;
	}

	After = Before;
	class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.PostEncounterCreation(EncounterName, After, FL, 2, SourceState);
	NumPods++;

	Context @= "[" $ PodToString(Before) $ "] -> [" $ PodToString(After) $ "]:";
	bSkipped = IsEncounterSkipped(EncounterName);

	// ---- Leader ----
	OldUnit = Before.SelectedCharacterTemplateNames[0];
	NewUnit = After.SelectedCharacterTemplateNames[0];
	LeaderTemplate = TemplateManager.FindCharacterTemplate(NewUnit);

	bLeaderMayChange = !bSkipped && CanLeaderChange(EncounterName, OldUnit);
	if (NewUnit != OldUnit)
	{
		if (!bLeaderMayChange)
		{
			Fail(Context @ "valid leader was changed");
		}
		else if (LeaderTemplate == none || !class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.IsValidPodFollower(NewUnit, XComHQ, bReinforcements))
		{
			Fail(Context @ "leader was replaced with an invalid one");
		}
		else if (Variant == VARIANT_BAD_LEADER)
		{
			NumLeadersReplaced++;
		}
	}
	else if (!bSkipped && (LeaderTemplate == none || (Variant == VARIANT_BAD_LEADER && bLeaderMayChange)
		|| (bReinforcements && BannedUnits.Find(NewUnit) != INDEX_NONE && !IsRulerOrTurret(LeaderTemplate))))
	{
		Fail(Context @ "invalid leader wasn't replaced");
	}

	// ---- Pods that should be left alone ----
	if (bSkipped || IsRulerOrTurret(LeaderTemplate))
	{
		NumSkippedPods++;
		if (After.SelectedCharacterTemplateNames.Length != Before.SelectedCharacterTemplateNames.Length)
		{
			Fail(Context @ "protected pod changed size");
			return;
		}
		for (i = 1; i < Before.SelectedCharacterTemplateNames.Length; i++)
		{
			if (After.SelectedCharacterTemplateNames[i] != Before.SelectedCharacterTemplateNames[i])
			{
				Fail(Context @ "protected pod was changed");
				return;
			}
		}
		return;
	}

	ExpectedLength = Max(Before.SelectedCharacterTemplateNames.Length, EndRandom);
	if (After.SelectedCharacterTemplateNames.Length != ExpectedLength)
	{
		Fail(Context @ "expected" @ ExpectedLength @ "units");
		return;
	}

	// ---- Followers ----
	for (i = 1; i < ExpectedLength; i++)
	{
		NewUnit = After.SelectedCharacterTemplateNames[i];
		OldUnit = '';
		if (i < Before.SelectedCharacterTemplateNames.Length)
		{
			OldUnit = Before.SelectedCharacterTemplateNames[i];
		}
		bOldValid = OldUnit != '' && class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.IsValidPodFollower(OldUnit, XComHQ, bReinforcements);

		// Fixed by the encounter, never changed even if invalid
		if (i < FirstRandom && OldUnit != '')
		{
			NumFixedSlots++;
			if (NewUnit != OldUnit)
			{
				Fail(Context @ "fixed follower in slot" @ i @ "was changed");
			}
			else if (Variant == VARIANT_BAD_FOLLOWERS && OldUnit == BadUnit)
			{
				NumBadFixedKept++;
			}
			else if (bReinforcements && BannedUnits.Find(OldUnit) != INDEX_NONE)
			{
				NumBannedFixedKept++;
			}
			continue;
		}

		// Extra units and ones that have to stay
		if (bOldValid && (i >= EndRandom || TemplateManager.FindCharacterTemplate(OldUnit).bIsTurret))
		{
			if (NewUnit != OldUnit)
			{
				Fail(Context @ "follower in slot" @ i @ "should have been kept");
			}
			else if (i >= EndRandom)
			{
				NumExtraKept++;
			}
			continue;
		}

		// Random followers
		RandomSlots.AddItem(i);

		if (!class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.IsValidPodFollower(NewUnit, XComHQ, bReinforcements)
			|| (bReinforcements && BannedUnits.Find(NewUnit) != INDEX_NONE))
		{
			Fail(Context @ "follower in slot" @ i @ "is invalid");
			continue;
		}

		if (GetFollowerWeight(NewUnit, LeaderTemplate, FL, FollowerList) <= 0.0)
		{
			if (bOldValid && NewUnit == OldUnit)
			{
				NumKeptNative++;
			}
			else if (NewUnit == FILLER_UNIT)
			{
				NumFiller++;
			}
			else
			{
				Fail(Context @ "follower in slot" @ i @ "isn't allowed for this leader and force level");
				continue;
			}
		}

		if (bOldValid)
		{
			NumRandomSlots++;
			if (NewUnit != OldUnit)
			{
				NumChangedSlots++;
			}
		}
		else if (Variant == VARIANT_BAD_FOLLOWERS && OldUnit == BadUnit)
		{
			NumBadReplaced++;
		}
		else if (bReinforcements && BannedUnits.Find(OldUnit) != INDEX_NONE)
		{
			NumBannedReplaced++;
		}
	}

	if (RandomSlots.Length > 0 && !class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.IsPodDiverseEnough(After.SelectedCharacterTemplateNames, RandomSlots))
	{
		NumOverLimit++;
	}
}

// Makes lots of two unit pods and compares the followers with the spawn weights. Bigger pods can't be compared this way,
// since the limits on how many of the same unit they can have also affect the results.
function RunWeightCheck(name EncounterName, int FL, int NumWeightPods)
{
	local ConfigurableEncounter Encounter;
	local PodSpawnInfo Before, After;
	local X2CharacterTemplate LeaderTemplate;
	local SpawnDistributionListEntry Entry;
	local array<SpawnDistributionListEntry> FollowerList;
	local array<name> GoodUnits, BadUnits, Units;
	local array<float> Expected, Variance;
	local array<int> NativeCounts, NewCounts;
	local name HookEncounterName;
	local float TotalWeight, Weight, Chance;
	local int i, Index, NumUsed, NumBad;
	local bool bOff;

	i = MissionManager.ConfigurableEncounters.Find('EncounterID', EncounterName);
	if (i == INDEX_NONE)
	{
		Print("---- Spawn weights," @ EncounterName $ ": SKIPPED, no such encounter ----");
		return;
	}

	if (class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.bNerfFrostLegion)
	{
		Print("---- Spawn weights," @ EncounterName $ ": SKIPPED, bNerfFrostLegion changes the results ----");
		return;
	}

	Encounter = MissionManager.ConfigurableEncounters[i];
	class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.GetFollowerSpawnDistributionList(EncounterName, MissionState, FL, FollowerList, GoodUnits, BadUnits);

	for (i = 0; i < NumWeightPods; i++)
	{
		MakeNativePod(Encounter, FL, i % 2 == 0, Before);
		if (Before.SelectedCharacterTemplateNames.Length != 2 || TemplateManager.FindCharacterTemplate(Before.SelectedCharacterTemplateNames[1]).bIsTurret)
			continue;

		After = Before;
		HookEncounterName = EncounterName;
		class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.PostEncounterCreation(HookEncounterName, After, FL, 2, SourceState);
		LeaderTemplate = TemplateManager.FindCharacterTemplate(After.SelectedCharacterTemplateNames[0]);

		TotalWeight = 0.0;
		foreach FollowerList(Entry)
		{
			TotalWeight += GetWeightWithLeader(Entry, LeaderTemplate, FL);
		}

		// Nothing to roll, so the native follower gets kept
		if (TotalWeight <= 0.0)
			continue;

		NumUsed++;
		foreach FollowerList(Entry)
		{
			Weight = GetWeightWithLeader(Entry, LeaderTemplate, FL);
			if (Weight > 0.0)
			{
				Chance = Weight / TotalWeight;
				Index = GetUnitIndex(Entry.Template, Units, Expected, Variance, NativeCounts, NewCounts);
				Expected[Index] += Chance;
				Variance[Index] += Chance * (1.0 - Chance);
			}
		}

		Index = GetUnitIndex(Before.SelectedCharacterTemplateNames[1], Units, Expected, Variance, NativeCounts, NewCounts);
		NativeCounts[Index] += 1;
		Index = GetUnitIndex(After.SelectedCharacterTemplateNames[1], Units, Expected, Variance, NativeCounts, NewCounts);
		NewCounts[Index] += 1;
	}

	if (NumUsed == 0)
	{
		Print("---- Spawn weights," @ EncounterName @ "FL" $ FL $ ": FAIL, no usable pods ----");
		NumTotalFailures++;
		return;
	}

	Print("---- Spawn weights," @ EncounterName @ "FL" $ FL $ "," @ NumUsed @ "pods (expected / after reroll / native) ----");
	for (i = 0; i < Units.Length; i++)
	{
		// Far enough out that it basically never happens by chance
		bOff = Abs(NewCounts[i] - Expected[i]) > 5.0 * Sqrt(Variance[i]) + 1.0;
		if (bOff)
		{
			NumBad++;
		}

		Print("  " $ Units[i] $ ":" @ (100.0 * Expected[i] / NumUsed) $ "% /" @ (100.0 * NewCounts[i] / NumUsed) $ "% /" @ (100.0 * NativeCounts[i] / NumUsed) $ "%" $ (bOff ? "  <-- FAIL" : ""));
	}

	NumTotalFailures += NumBad;
	Print("  " $ (NumBad == 0 ? "PASS" : "FAIL") $ "," @ NumBad @ "units don't match their spawn weights");
}

// Checks that the right percentage of missions get a unit needed by the current objective
function RunRequiredChanceCheck(name GroupName, int Chance)
{
	local int MissionID, NumPicked;
	local float Result;
	local bool bPassed;

	for (MissionID = 1; MissionID <= 10000; MissionID++)
	{
		if (class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.RollForRequiredGroup(GroupName, MissionID))
		{
			NumPicked++;
		}
	}

	Result = NumPicked / 100.0;
	bPassed = Abs(Result - Clamp(Chance, 0, 100)) <= 3.0;
	if (!bPassed)
	{
		NumTotalFailures++;
	}

	Print("---- Chance of a mission getting a needed" @ GroupName $ ":" @ (bPassed ? "PASS" : "FAIL") $ "," @ Result $ "%, should be about" @ Chance $ "% ----");
}

// Makes whole missions with and without the current objective needing a type of unit. Every mission that can have one should,
// without there being more than one extra.
function RunRequiredUnitCheck(name GroupName, array<int> ForceLevels)
{
	local MissionSchedule TestSchedule;
	local array<int> ScheduleIndices;
	local int FLIndex, FL, i, Needed, NumMissions, NumImpossible, Count, bCanHaveUnit;
	local int NumWith[2], Total[2], Most[2];
	local float ExtraUnits;
	local int SavedCaptainChance, SavedCodexChance;

	NumFailures = 0;

	// Every mission should get one for this test. RunRequiredChanceCheck checks the chances.
	SavedCaptainChance = class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.OBJECTIVE_CAPTAIN_CHANCE;
	SavedCodexChance = class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.OBJECTIVE_CODEX_CHANCE;
	class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.OBJECTIVE_CAPTAIN_CHANCE = 100;
	class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.OBJECTIVE_CODEX_CHANCE = 100;

	for (FLIndex = 0; FLIndex < ForceLevels.Length; FLIndex++)
	{
		FL = ForceLevels[FLIndex];

		ScheduleIndices.Length = 0;
		for (i = 0; i < MissionManager.MissionSchedules.Length; i++)
		{
			if (MissionManager.MissionSchedules[i].DefaultEncounterLeaderSpawnList == 'DefaultLeaders_LW'
				&& HasSpawnList(MissionManager.MissionSchedules[i].DefaultEncounterLeaderSpawnList)
				&& HasSpawnList(MissionManager.MissionSchedules[i].DefaultEncounterFollowerSpawnList)
				&& MissionManager.MissionSchedules[i].PrePlacedEncounters.Length > 2
				&& FL >= MissionManager.MissionSchedules[i].MinRequiredForceLevel
				&& FL <= MissionManager.MissionSchedules[i].MaxRequiredForceLevel)
			{
				ScheduleIndices.AddItem(i);
			}
		}

		if (ScheduleIndices.Length == 0)
			continue;

		for (i = 0; i < NUM_TEST_MISSIONS; i++)
		{
			TestSchedule = MissionManager.MissionSchedules[ScheduleIndices[`SYNC_RAND_STATIC(ScheduleIndices.Length)]];
			NumMissions++;

			for (Needed = 0; Needed < 2; Needed++)
			{
				XComHQ.RequiredSpawnGroups.Length = 0;
				if (Needed == 1)
				{
					XComHQ.RequiredSpawnGroups.AddItem(GroupName);
				}

				Count = MakeMission(TestSchedule, FL, GroupName, bCanHaveUnit);
				Total[Needed] += Count;
				Most[Needed] = Max(Most[Needed], Count);
				if (Count > 0)
				{
					NumWith[Needed]++;
				}
			}

			// The last one made was the one that needs the unit
			if (Count == 0)
			{
				if (bCanHaveUnit != 0)
				{
					Fail(TestSchedule.ScheduleID @ "FL" $ FL @ "needs a" @ GroupName @ "but doesn't have one");
				}
				else
				{
					NumImpossible++;
				}
			}
		}
	}

	XComHQ.RequiredSpawnGroups.Length = 0;
	class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.OBJECTIVE_CAPTAIN_CHANCE = SavedCaptainChance;
	class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.OBJECTIVE_CODEX_CHANCE = SavedCodexChance;

	if (NumMissions == 0)
	{
		Print("---- Required units," @ GroupName $ ": SKIPPED, no usable schedules ----");
		return;
	}

	// One extra at most, plus some room for chance
	ExtraUnits = float(Total[1] - Total[0]) / NumMissions;
	if (ExtraUnits > 1.25)
	{
		Fail("needing a" @ GroupName @ "adds" @ ExtraUnits @ "per mission");
	}

	NumTotalFailures += NumFailures;

	Print("---- Required units," @ GroupName $ ":" @ (NumFailures == 0 ? "PASS" : "FAIL") $ "," @ NumMissions @ "missions (needed / not needed) ----");
	Print("  Missions with at least one:" @ NumWith[1] @ "/" @ NumWith[0] $ ". No pods that could have one:" @ NumImpossible);
	Print("  Average per mission:" @ (float(Total[1]) / NumMissions) @ "/" @ (float(Total[0]) / NumMissions) $ ". Most in one mission:" @ Most[1] @ "/" @ Most[0]);
}

// Makes all the pods for a mission the same way as XComGameState_MissionSite.CacheSelectedMissionData, but without its effects on
// which schedules get picked later. Returns how many units from the group the mission has.
function int MakeMission(MissionSchedule TestSchedule, int FL, name GroupName, out int bCanHaveUnit)
{
	local XComGameState_MissionSite TestMission;
	local PrePlacedEncounterPair EncounterInfo;
	local ConfigurableEncounter Encounter, EmptyEncounter;
	local X2SelectedEncounterData NewEncounter, EmptyEncounterData;
	local array<X2CharacterTemplate> SelectedTemplates;
	local X2CharacterTemplate CharacterTemplate;
	local array<name> SitReps;
	local float AlienLeaderWeight, AlienFollowerWeight;
	local int AlertLevel, LeaderForceLevelMod, Count, i;

	bCanHaveUnit = 0;
	AlertLevel = TestSchedule.MinRequiredAlertLevel;
	LeaderForceLevelMod = `SPAWNMGR.GetLeaderForceLevelMod();

	TestMission = new class'XComGameState_MissionSite';
	TestMission.GeneratedMission.Mission = MissionDef;
	TestMission.SelectedMissionData.SelectedMissionScheduleName = TestSchedule.ScheduleID;

	foreach TestSchedule.PrePlacedEncounters(EncounterInfo)
	{
		if (EncounterInfo.IncludeTacticalTag != '')
			continue;

		Encounter = EmptyEncounter;
		MissionManager.GetConfigurableEncounter(EncounterInfo.EncounterID, Encounter, FL, AlertLevel, XComHQ);
		if (Encounter.EncounterID == ''
			|| (Encounter.EncounterLeaderSpawnList != '' && !HasSpawnList(Encounter.EncounterLeaderSpawnList))
			|| (Encounter.EncounterFollowerSpawnList != '' && !HasSpawnList(Encounter.EncounterFollowerSpawnList)))
			continue;

		NewEncounter = EmptyEncounterData;
		NewEncounter.SelectedEncounterName = Encounter.EncounterID;
		AlienLeaderWeight += TestSchedule.AlienToAdventLeaderRatio;
		AlienFollowerWeight += TestSchedule.AlienToAdventFollowerRatio;
		`SPAWNMGR.SelectSpawnGroup(NewEncounter.EncounterSpawnInfo, MissionDef, TestSchedule, SitReps, Encounter, FL, AlertLevel, SelectedTemplates, AlienLeaderWeight, AlienFollowerWeight, LeaderForceLevelMod);

		if (NewEncounter.EncounterSpawnInfo.SelectedCharacterTemplateNames.Length == 0)
			continue;

		if (CanLeadPod(GroupName, Encounter.EncounterID, TestMission, FL))
		{
			bCanHaveUnit = 1;
		}

		class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.PostEncounterCreation(NewEncounter.SelectedEncounterName, NewEncounter.EncounterSpawnInfo, FL, AlertLevel, TestMission);
		TestMission.SelectedMissionData.SelectedEncounters.AddItem(NewEncounter);

		for (i = 0; i < NewEncounter.EncounterSpawnInfo.SelectedCharacterTemplateNames.Length; i++)
		{
			CharacterTemplate = TemplateManager.FindCharacterTemplate(NewEncounter.EncounterSpawnInfo.SelectedCharacterTemplateNames[i]);
			if (CharacterTemplate != none && CharacterTemplate.CharacterGroupName == GroupName)
			{
				Count++;
			}
		}
	}

	return Count;
}

// Whether a unit from this group can be picked as the leader of an encounter
function bool CanLeadPod(name GroupName, name EncounterName, XComGameState_MissionSite TestMission, int FL)
{
	local array<SpawnDistributionListEntry> LeaderList;
	local SpawnDistributionListEntry Entry;
	local X2CharacterTemplate CharacterTemplate;
	local array<name> GoodUnits, BadUnits;
	local int i;

	i = MissionManager.ConfigurableEncounters.Find('EncounterID', EncounterName);
	if (i == INDEX_NONE || MissionManager.ConfigurableEncounters[i].ForceSpawnTemplateNames.Length > 0 || IsEncounterSkipped(EncounterName))
		return false;

	class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.GetLeaderSpawnDistributionList(EncounterName, TestMission, FL, LeaderList, GoodUnits, BadUnits);

	foreach LeaderList(Entry)
	{
		if (FL < Entry.MinForceLevel || FL > Entry.MaxForceLevel || Entry.SpawnWeight <= 0.0)
			continue;

		CharacterTemplate = TemplateManager.FindCharacterTemplate(Entry.Template);
		if (CharacterTemplate != none && CharacterTemplate.CharacterGroupName == GroupName
			&& class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.IsValidPodFollower(Entry.Template, XComHQ, false)
			&& XComHQ.MeetsTechRequirements(CharacterTemplate.SpawnRequirements.RequiredTechs))
			return true;
	}

	return false;
}

// Calls the native pod picker directly, so no mods have changed the pod yet
function MakeNativePod(ConfigurableEncounter Encounter, int FL, bool bAliens, out PodSpawnInfo SpawnInfo)
{
	local PodSpawnInfo NewSpawnInfo;
	local array<X2CharacterTemplate> SelectedTemplates;
	local array<name> SitReps;
	local float AlienLeaderWeight, AlienFollowerWeight;
	local int LeaderForceLevelMod;

	SitReps = MissionState.GeneratedMission.SitReps;
	AlienLeaderWeight = bAliens ? 1.0 : 0.0;
	AlienFollowerWeight = AlienLeaderWeight;

	`SPAWNMGR.SelectSpawnGroup(NewSpawnInfo, MissionDef, Schedule, SitReps, Encounter, FL, 2, SelectedTemplates, AlienLeaderWeight, AlienFollowerWeight, LeaderForceLevelMod);
	SpawnInfo = NewSpawnInfo;
}

// Bans the most common follower, and a unit that's a fixed follower in some encounter. Leaves out the units used as fallbacks.
function PickTempBannedUnits(int FL)
{
	local array<SpawnDistributionListEntry> FollowerList;
	local SpawnDistributionListEntry Entry;
	local ConfigurableEncounter Encounter;
	local array<name> GoodUnits, BadUnits;
	local name BestUnit, FixedUnit;
	local float BestWeight;

	TempBannedUnits.Length = 0;
	class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.GetFollowerSpawnDistributionList('ADVx2_Standard_LW', MissionState, FL, FollowerList, GoodUnits, BadUnits);

	foreach FollowerList(Entry)
	{
		if (Entry.SpawnWeight > BestWeight && CanTempBan(Entry.Template))
		{
			BestWeight = Entry.SpawnWeight;
			BestUnit = Entry.Template;
		}
	}

	if (BestUnit != '')
	{
		TempBannedUnits.AddItem(BestUnit);
	}

	foreach MissionManager.ConfigurableEncounters(Encounter)
	{
		if (Encounter.ForceSpawnTemplateNames.Length > 1 && !IsEncounterSkipped(Encounter.EncounterID)
			&& FL >= Encounter.MinRequiredForceLevel && (Encounter.MaxRequiredForceLevel <= 0 || FL <= Encounter.MaxRequiredForceLevel))
		{
			FixedUnit = Encounter.ForceSpawnTemplateNames[1];
			if (FixedUnit != BestUnit && CanTempBan(FixedUnit))
			{
				TempBannedUnits.AddItem(FixedUnit);
				break;
			}
		}
	}
}

function bool CanTempBan(name UnitName)
{
	return UnitName != FILLER_UNIT && UnitName != EXTRA_UNIT && UnitName != 'AdvCaptainM1' && TemplateManager.FindCharacterTemplate(UnitName) != none;
}

// The same rules as PostEncounterCreation, written separately so that a mistake there shows up here
static function bool IsMissionSkipped(string MissionType)
{
	switch (MissionType)
	{
		case "GP_Fortress":
		case "GP_Fortress_LW":
		case "GP_FortressShowdown_LW":
		case "AlienNest":
		case "LastGift":
		case "LastGiftB":
		case "LastGiftC":
			return true;
		default:
			return class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.MissionsToNotDiversify.Find(MissionType) != INDEX_NONE;
	}
}

static function bool IsEncounterSkipped(name EncounterName)
{
	local string EncounterString;

	EncounterString = string(EncounterName);

	return Left(EncounterString, 11) == "GP_Fortress"
		|| EncounterName == 'LoneAvatar'
		|| EncounterName == 'LoneCodex'
		|| InStr(EncounterString, "PROTECTED") != INDEX_NONE
		|| InStr(EncounterString, "Chryssalids") != INDEX_NONE
		|| (InStr(EncounterString, "LIST_BOSSx") != INDEX_NONE && InStr(EncounterString, "_LW") == INDEX_NONE)
		|| class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.EncountersToExclude.Find(EncounterName) != INDEX_NONE;
}

function bool IsRulerOrTurret(X2CharacterTemplate CharacterTemplate)
{
	return CharacterTemplate != none
		&& (CharacterTemplate.bIsTurret || class'LWDLCHelpers'.static.IsAlienRuler(CharacterTemplate.DataName, CharacterTemplate.bDontClearRemovedFromPlay));
}

// Whether PostEncounterCreation has a reason to replace this leader
function bool CanLeaderChange(name EncounterName, name LeaderName)
{
	local array<name> SitrepLeaderLists;

	if (TemplateManager.FindCharacterTemplate(LeaderName) == none)
		return true;

	if (LeaderName == 'Cyberus')
		return EncounterName != 'GP_PsiGate_CodexGuards';

	if (LeaderName == 'AdvPsiWitchM3' && XComHQ.GetObjectiveStatus('T1_M5_SKULLJACKCodex') != eObjectiveState_Completed)
		return true;

	if (bReinforcements)
	{
		if (class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.NoReinforcementEnemies.Find(LeaderName) != INDEX_NONE)
			return true;

		if (InStr(string(LeaderName), "Captain") != INDEX_NONE
			&& (XComHQ.GetObjectiveStatus('T1_M3_KillCodex') == eObjectiveState_InProgress
				|| XComHQ.GetObjectiveStatus('T1_M5_SKULLJACKCodex') == eObjectiveState_InProgress
				|| XComHQ.GetObjectiveStatus('T1_M6_KillAvatar') == eObjectiveState_InProgress
				|| XComHQ.GetObjectiveStatus('T1_M2_S3_SKULLJACKCaptain') == eObjectiveState_InProgress))
			return true;
	}

	// Open pods on missions with sitreps that have their own leader list
	if (InStr(string(EncounterName), "OPNx",, true) != INDEX_NONE && InStr(string(EncounterName), "LW",, true) != INDEX_NONE)
	{
		SitrepLeaderLists = class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.GetSitRepListLeaderNames(MissionState);
		return SitrepLeaderLists.Length > 0;
	}

	return false;
}

function bool HasSpawnList(name ListName)
{
	return MissionManager.SpawnDistributionLists.Find('ListID', ListName) != INDEX_NONE;
}

// The unit's weight at this force level, or 0 if this leader can't have it as a follower
function float GetFollowerWeight(name UnitName, X2CharacterTemplate LeaderTemplate, int FL, out array<SpawnDistributionListEntry> FollowerList)
{
	local SpawnDistributionListEntry Entry;
	local float Weight;

	if (LeaderTemplate == none || LeaderTemplate.SupportedFollowers.Find(UnitName) == INDEX_NONE)
		return 0.0;

	foreach FollowerList(Entry)
	{
		if (Entry.Template == UnitName && FL >= Entry.MinForceLevel && FL <= Entry.MaxForceLevel)
		{
			Weight += Entry.SpawnWeight;
		}
	}

	return Weight;
}

// Same, but for the only follower in a two unit pod, so also takes the leader and plot requirements into account
function float GetWeightWithLeader(SpawnDistributionListEntry Entry, X2CharacterTemplate LeaderTemplate, int FL)
{
	if (LeaderTemplate == none || LeaderTemplate.SupportedFollowers.Find(Entry.Template) == INDEX_NONE)
		return 0.0;

	if (FL < Entry.MinForceLevel || FL > Entry.MaxForceLevel || Entry.MaxCharactersPerGroup < 1)
		return 0.0;

	if (Entry.Template == LeaderTemplate.DataName && Entry.MaxCharactersPerGroup < 2)
		return 0.0;

	if (!class'X2DownloadableContentInfo_LongWarOfTheChosen'.static.IsValidPodFollower(Entry.Template, XComHQ, false))
		return 0.0;

	return FMax(Entry.SpawnWeight, 0.0);
}

static function int GetUnitIndex(name UnitName, out array<name> Units, out array<float> Expected, out array<float> Variance, out array<int> NativeCounts, out array<int> NewCounts)
{
	local int Index;

	Index = Units.Find(UnitName);
	if (Index == INDEX_NONE)
	{
		Index = Units.Length;
		Units.AddItem(UnitName);
		Expected.AddItem(0.0);
		Variance.AddItem(0.0);
		NativeCounts.AddItem(0);
		NewCounts.AddItem(0);
	}

	return Index;
}

static function string PodToString(PodSpawnInfo SpawnInfo)
{
	local string Result;
	local int i;

	for (i = 0; i < SpawnInfo.SelectedCharacterTemplateNames.Length; i++)
	{
		Result $= (i > 0 ? ", " : "") $ SpawnInfo.SelectedCharacterTemplateNames[i];
	}

	return Result;
}

function AddEmptyEncounter(name EncounterName, int FL)
{
	local int Index;

	Index = EmptyEncounters.Find(EncounterName);
	if (Index == INDEX_NONE)
	{
		EmptyEncounters.AddItem(EncounterName);
		EmptyForceLevels.AddItem(" " $ FL);
	}
	else if (InStr(EmptyForceLevels[Index] $ " ", " " $ FL $ " ") == INDEX_NONE)
	{
		EmptyForceLevels[Index] @= FL;
	}
}

function Fail(string Msg)
{
	NumFailures++;

	if (NumFailures <= MAX_REPORTED_FAILURES)
	{
		Print("FAIL:" @ (bReinforcements ? "reinforcements," : "") @ Msg);
	}
}
