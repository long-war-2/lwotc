//---------------------------------------------------------------------------------------
//  FILE:    LWDLCHelpers
//  AUTHOR:  amineri / Pavonis Interactive
//
//  PURPOSE: Helpers for interfacing with Firaxis DLC
//--------------------------------------------------------------------------------------- 

class LWDLCHelpers extends object config(LW_Overhaul);

var config array<name> AlienRulerTags;

// Unit value set by SetOnMissionStatus when it pauses a running heal project, so only that pause gets undone later
const HEAL_PAUSED_FOR_MISSION_VALUE = 'LW_HealPausedForMission';

static function bool IsAlienHuntersNarrativeEnabled()
{
    local XComGameStateHistory History;
    local XComGameState_CampaignSettings CampaignSettings;

    History = class'XComGameStateHistory'.static.GetGameStateHistory();
    CampaignSettings = XComGameState_CampaignSettings(History.GetSingleGameStateObjectForClass(class'XComGameState_CampaignSettings'));
	if (CampaignSettings != none)
	    return CampaignSettings.HasOptionalNarrativeDLCEnabled('DLC_2');
	return false;
}

static function bool IsAlienHuntersNarrativeContentComplete()
{
    if(IsAlienHuntersNarrativeEnabled())
    {
        if(class'XComGameState_HeadquartersXCom'.static.IsObjectiveCompleted('DLC_HunterWeapons') && class'XComGameState_HeadquartersXCom'.static.IsObjectiveCompleted('DLC_AlienNestMissionComplete'))
        {
            return true;
        }
    }
    return false;
}

static function GetAlienHunterWeaponSpecialRequirementFunction(out delegate<X2StrategyGameRulesetDataStructures.SpecialRequirementsDelegate> ReturnRn, name ItemTemplateName)
{
	switch (ItemTemplateName)
	{
		case 'HunterRifle_MG_Schematic':
			ReturnRn = IsHunterRifleCVAvailableForUpgrade;
			break;
		case 'HunterRifle_BM_Schematic':
			ReturnRn = IsHunterRifleMGAvailableForUpgrade;
			break;
		case 'HunterPistol_MG_Schematic':
			ReturnRn = IsHunterPistolCVAvailableForUpgrade;
			break;
		case 'HunterPistol_BM_Schematic':
			ReturnRn = IsHunterPistolMGAvailableForUpgrade;
			break;
		case 'HunterAxe_MG_Schematic':
			ReturnRn = IsHunterAxeCVAvailableForUpgrade;
			break;
		case 'HunterAxe_BM_Schematic':
			ReturnRn = IsHunterAxeMGAvailableForUpgrade;
			break;
		default: 
			ReturnRn = none;
	}
}

static function bool IsHunterRifleCVAvailableForUpgrade()
{
	return IsAlienHunterWeaponAvailableForUpgrade('AlienHunterRifle_CV');
}

static function bool IsHunterRifleMGAvailableForUpgrade()
{
	return IsAlienHunterWeaponAvailableForUpgrade('AlienHunterRifle_MG');
}

static function bool IsHunterAxeCVAvailableForUpgrade()
{
	return IsAlienHunterWeaponAvailableForUpgrade('AlienHunterAxe_CV');
}

static function bool IsHunterAxeMGAvailableForUpgrade()
{
	return IsAlienHunterWeaponAvailableForUpgrade('AlienHunterAxe_MG');
}

static function bool IsHunterPistolCVAvailableForUpgrade()
{
	return IsAlienHunterWeaponAvailableForUpgrade('AlienHunterPistol_CV');
}

static function bool IsHunterPistolMGAvailableForUpgrade()
{
	return IsAlienHunterWeaponAvailableForUpgrade('AlienHunterPistol_MG');
}

static function bool IsAlienHunterWeaponAvailableForUpgrade(name ItemTemplateName)
{
	local XComGameState_Item ItemState;
	local XComGameState_Unit OwningUnit;

	ItemState = FindItem(ItemTemplateName);
	if  (ItemState == none)
		return false; // no item, so can't upgrade

	if (ItemState.OwnerStateObject.ObjectID == 0)
		return true; // no owner, so can upgrade

	OwningUnit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(ItemState.OwnerStateObject.ObjectID));
	if (OwningUnit == none)
		return true; // no owner, so can upgrade

	if (class'LWDLCHelpers'.static.IsUnitOnMission(OwningUnit))
		return false; // owner is on mission (infiltrating or liaison), so can't upgrade

	return true; // owner is at base, so can upgrade
}

static function XComGameState_Item FindItem(name ItemTemplateName)
{
	local XComGameState_Item ItemState;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Item', ItemState)
	{
		if(ItemState.GetMyTemplateName() == ItemTemplateName)
		{
			return ItemState;
		}
	}
	return none;
}


static function bool IsLostTowersNarrativeEnabled()
{
    local XComGameStateHistory History;
    local XComGameState_CampaignSettings CampaignSettings;

    History = class'XComGameStateHistory'.static.GetGameStateHistory();
    CampaignSettings = XComGameState_CampaignSettings(History.GetSingleGameStateObjectForClass(class'XComGameState_CampaignSettings'));
	if (CampaignSettings != none)
	    return CampaignSettings.HasOptionalNarrativeDLCEnabled('DLC_3');
	return false;
}

// Replaces X2StrategyElement_DLC_Day90Techs.static.IsMechanizedWarfareAvailable()
static function bool IsMechanizedWarfareAvailable()
{
    // We need MechanizedWarfare to be available in Integrated DLC mode. This function replaces the
	// default SpecialRequirementsFn for MechanizedWarfare from WOTC with our own, making the tree
	// function in the expected LW2 style. See also LWTemplateMods.uc for the actual replacement.
	local XComGameState_CampaignSettings CampaignSettings;

	CampaignSettings = XComGameState_CampaignSettings(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_CampaignSettings'));

	if (CampaignSettings != none)
		return (!CampaignSettings.HasOptionalNarrativeDLCEnabled(name(class'X2DownloadableContentInfo_DLC_Day90'.default.DLCIdentifier)));
	return false;
}

static function bool IsLostTowersNarrativeContentComplete()
{
    if(IsLostTowersNarrativeEnabled())
    {
        if(class'XComGameState_HeadquartersXCom'.static.IsObjectiveCompleted('DLC_LostTowersMissionComplete'))
        {
            return true;
        }
    }
    return false;
}

static function bool IsAlienRuler(name CharacterTemplateName, bool HasRulerOnlyBool)
{
    switch (CharacterTemplateName)
    {
        case 'ArchonKing':
        case 'BerserkerQueen':
        case 'ViperKing':
        case 'CXQueen':
            return true;
        default:
            return HasRulerOnlyBool;
    }
}

// Checks the given mission's tactical gameplay tags to see whether
// they include one of the Alien Ruler "active" tags.
static function bool IsAlienRulerOnMission(XComGameState_MissionSite MissionState)
{
	return TagArrayHasActiveRulerTag(MissionState.TacticalGameplayTags);
}

static function bool TagArrayHasActiveRulerTag(const out array<name> TacticalGameplayTags)
{
	local name GameplayTag;

	foreach TacticalGameplayTags(GameplayTag)
	{
		if (default.AlienRulerTags.Find(GameplayTag) != INDEX_NONE)
		{
			return true;
		}
	}

	return false;
}

// Returns the unit state for whatever alien ruler is on the given
// mission. If there is no alien ruler on the mission, then this
// returns `none`.
static function XComGameState_Unit GetAlienRulerForMission(XComGameState_MissionSite MissionState)
{
	local name GameplayTag, FoundRulerTag;

	foreach MissionState.TacticalGameplayTags(GameplayTag)
	{
		if (default.AlienRulerTags.Find(GameplayTag) != INDEX_NONE)
		{
			FoundRulerTag = GameplayTag;
		}
	}

	if (FoundRulerTag == '') return none;
	else return GetAlienRulerForTacticalTag(FoundRulerTag);
}

static function XComGameState_Unit GetAlienRulerForTacticalTag(name RulerActiveTacticalTag)
{
	local XComGameState_AlienRulerManager RulerMgr;
	local XComGameState_Unit RulerState;
	local XComGameStateHistory History;
	local StateObjectReference RulerRef;
	local name RulerTemplateName;
	local int i;

	// *WARNING* Don't declare a variable of type AlienRulerData for this loop, because
	// that will crash the game if Alien Rulers DLC is not installed.
	for (i = 0; i < class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates.Length; i++)
	{
		if (class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[i].ActiveTacticalTag == RulerActiveTacticalTag)
		{
			RulerTemplateName = class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[i].AlienRulerTemplateName;
			break;
		}
	}

	History = `XCOMHISTORY;
	RulerMgr = XComGameState_AlienRulerManager(History.GetSingleGameStateObjectForClass(class'XComGameState_AlienRulerManager'));
	foreach RulerMgr.AllAlienRulers(RulerRef)
	{
		RulerState = XComGameState_Unit(History.GetGameStateForObjectID(RulerRef.ObjectID));
		if (RulerState.GetMyTemplateName() == RulerTemplateName)
			break;
		else
			RulerState = none;
	}

	return RulerState;
}

// Copy of the private function SetRulerOnCurrentMission() in XCGS_AlienRulerManager
//
// Note that XComHQ and RulerMgr must both be modifiable.
//
// *WARNING* Do not call this function unless you have verified that the Alien Ruler
// DLC is installed.
static function PutRulerOnCurrentMission(XComGameState NewGameState, XComGameState_Unit UnitState, XComGameState_HeadquartersXCom XComHQ, optional XComGameState_MissionSite MissionState)
{
	local XComGameState_AlienRulerManager RulerMgr;
	local int RulerIndex, idx, NumAppearances, MaxNumAppearances, MaxAppearanceIndex;

	RulerMgr = XComGameState_AlienRulerManager(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_AlienRulerManager'));
	RulerMgr = XComGameState_AlienRulerManager(NewGameState.ModifyStateObject(class'XComGameState_AlienRulerManager', RulerMgr.ObjectID));

	RulerMgr.RulerOnCurrentMission = UnitState.GetReference();

	RulerIndex = class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates.Find('AlienRulerTemplateName', UnitState.GetMyTemplateName());
	XComHQ.TacticalGameplayTags.AddItem(class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[RulerIndex].ActiveTacticalTag);

	// *WARNING* Don't declare a variable of type AlienRulerData for this code, because
	// that will crash the game if Alien Rulers DLC is not installed.
	//
	// Code below is slightly modified copy of XCGS_AlienRulerManager.AddRulerAdditionalTacticalTags()
	if (class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[RulerIndex].AdditionalTags.Length == 0)
	{
		return;
	}

	if(MissionState != None)
	AddRulerAdditionalTags(MissionState,XComHQ, class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[RulerIndex].ActiveTacticalTag);


else
	{

	NumAppearances = class'X2Helpers_DLC_Day60'.static.GetRulerNumAppearances(UnitState) + 1;
	MaxNumAppearances = 0;
	MaxAppearanceIndex = 0;

	for (idx = 0; idx < class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[RulerIndex].AdditionalTags.Length; idx++)
	{
		if (NumAppearances == class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[RulerIndex].AdditionalTags[idx].NumTimesAppeared)
		{
			XComHQ.TacticalGameplayTags.AddItem(class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[RulerIndex].AdditionalTags[idx].TacticalTag);
			return;
		}

		if (class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[RulerIndex].AdditionalTags[idx].NumTimesAppeared > MaxNumAppearances)
		{
			MaxNumAppearances = class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[RulerIndex].AdditionalTags[idx].NumTimesAppeared;
			MaxAppearanceIndex = idx;
		}
	}

	if (NumAppearances >= MaxNumAppearances)
	{
		XComHQ.TacticalGameplayTags.AddItem(class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[RulerIndex].AdditionalTags[MaxAppearanceIndex].TacticalTag);
	}
}
}

static function AddRulerAdditionalTags(
	XComGameState_MissionSite MissionState,
	XComGameState_HeadquartersXCom XComHQ,
	name RulerActiveTacticalTag)
{
	local int i, RulerIndex;

	for (i = 0; i < class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates.Length; i++)
	{
		if (class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[i].ActiveTacticalTag == RulerActiveTacticalTag)
		{
			RulerIndex = i;
			break;
		}
	}

	// Check the mission alert level against the thresholds for Alien Ruler
	// pod size. If the alert level is below the first threshold, then we
	// don't add any additional tags. Otherwise we pull the required additional
	// tag from the Alien Ruler template config.
	for (i = 0; i < class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.RULER_POD_SIZE_ALERT_THRESHOLDS.Length; i++)
	{
		if (MissionState.SelectedMissionData.AlertLevel < class'X2DownloadableContentInfo_LongWarOfTheChosen'.default.RULER_POD_SIZE_ALERT_THRESHOLDS[i])
		{
			if (i > 0)
			{
				XComHQ.TacticalGameplayTags.AddItem(
						class'XComGameState_AlienRulerManager'.default.AlienRulerTemplates[RulerIndex].AdditionalTags[i - 1].TacticalTag);
			}
			break;
		}
	}
}

//class'LWDLCHelpers'.static.IsUnitOnMission(UnitState)
// helper for sparks to resolve if a wounded spark is on a mission, since that status can override the OnMission one
static function bool IsUnitOnMission(XComGameState_Unit UnitState)
{
	if (UnitState.GetStatus() == eStatus_CovertAction)
	{
		return true;
	}
	if (`LWSQUADMGR.UnitIsOnMission(UnitState.GetReference()))
	{
		return true;
	}
	if (`LWOUTPOSTMGR.IsUnitAHavenLiaison(UnitState.GetReference()))
	{
		return true;
	}

	/*switch (UnitState.GetMyTemplateName())
	{
		case 'SparkSoldier':
		case 'LostTowersSpark':
			//sparks can be wounded and on a mission, so instead we have to do a more brute force check of existing squads and havens
			if (UnitState.GetStatus() == eStatus_CovertAction)
			{
				return true;
			}
			if (`LWSQUADMGR.UnitIsOnMission(UnitState.GetReference()))
			{
				return true;
			}
			if (`LWOUTPOSTMGR.IsUnitAHavenLiaison(UnitState.GetReference()))
			{
				return true;
			}
			break;
		default:
			return UnitState.GetStatus() == eStatus_CovertAction;
			break;
	}*/
	return false;
}

//class'LWDLCHelpers'.static.SetOnMissionStatus(UnitState, NewGameState)
// helper for sparks to update healing project and staffslot
static function SetOnMissionStatus(XComGameState_Unit UnitState, XComGameState NewGameState, optional bool bClearSlot = true)
{
	local XComGameState_StaffSlot StaffSlotState;
	local XComGameState_HeadquartersProjectHealSoldier HealProject;
	local XComGameState_HeadquartersProjectPsiTraining PsiProjectState;
	local XComGameState_HeadquartersXCom XComHQ;

	if(bClearSlot)
	{//If we're here, I'm going to assume you're allowed to be on the mission already, meaning that if you're in a slot you should be removed from it.
		StaffSlotState = UnitState.GetStaffSlot();
		if(StaffSlotState != none)
		{
			StaffSlotState = XComGameState_StaffSlot(NewGameState.ModifyStateObject(class'XComGameState_StaffSlot', StaffSlotState.ObjectID));
			
			XComHQ = XComGameState_HeadquartersXCom(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom'));

			PsiProjectState = XComHQ.GetPsiTrainingProject(UnitState.GetReference());
			if (PsiProjectState != none) // A Psi Training project was found for the unit
			{
				// Pause the training project.
				// Don't need to empty the psi slot, since the soldier is already staffed on the Action
				PsiProjectState = XComGameState_HeadquartersProjectPsiTraining(NewGameState.ModifyStateObject(class'XComGameState_HeadquartersProjectPsiTraining', PsiProjectState.ObjectID));
				PsiProjectState.bForcePaused = true;
			}
			
			StaffSlotState.EmptySlot(NewGameState);
		}

	}
	// Tedster - see if commenting out this if check to always check for and pause heal projects fixes things.
	//if (UnitState.GetStatus() == eStatus_Healing)
//	{
		//and pause any healing project
		HealProject = GetHealProject(UnitState.GetReference());
		if (HealProject != none)
		{
			// Check the NewGameState copy: emptying a liaison slot above may have just resumed it.
			HealProject = XComGameState_HeadquartersProjectHealSoldier(NewGameState.ModifyStateObject(class'XComGameState_HeadquartersProjectHealSoldier', HealProject.ObjectID));

			// Only flag projects that were actually running, so ResumeHealProjectPausedForMission never resumes
			// a heal project that something else (e.g. another mod) had paused.
			if (HealProject.CompletionDateTime.m_iYear != 9999)
			{
				UnitState.SetUnitFloatValue(HEAL_PAUSED_FOR_MISSION_VALUE, 1, eCleanup_Never);
			}
			HealProject.PauseProject();
		}
//	}

	UnitState.SetStatus(eStatus_CovertAction);
	class'Helpers_LW'.static.UpdateUnitWillRecoveryProject(UnitState);
}

// Undoes the heal project pause from SetOnMissionStatus when a unit comes back from a mission or stops being a liaison.
// Only resumes the project if SetOnMissionStatus paused a running project, so heal projects that other mods
// deliberately keep paused are left alone. UnitState must be the copy in NewGameState.
// Returns true if the unit has a heal project (the caller decides what status to set).
static function bool ResumeHealProjectPausedForMission(XComGameState_Unit UnitState, XComGameState NewGameState)
{
	local XComGameState_HeadquartersProjectHealSoldier HealProject;
	local UnitValue PausedValue;

	HealProject = GetHealProject(UnitState.GetReference());

	if (UnitState.GetUnitValue(HEAL_PAUSED_FOR_MISSION_VALUE, PausedValue))
	{
		UnitState.ClearUnitValue(HEAL_PAUSED_FOR_MISSION_VALUE);

		if (HealProject != none)
		{
			HealProject = XComGameState_HeadquartersProjectHealSoldier(NewGameState.ModifyStateObject(class'XComGameState_HeadquartersProjectHealSoldier', HealProject.ObjectID));
			// Post-mission healing may have already restarted it if the unit was wounded again
			if (HealProject.CompletionDateTime.m_iYear == 9999)
			{
				HealProject.ResumeProject();
			}
		}
	}

	return HealProject != none;
}

// Fixes soldiers stuck in a Psi Lab slot without training. The Psi Lab slot UI only offers to remove a soldier whose
// status is PsiTesting or PsiTraining, and vanilla's EmptyStopProjectFn also needs a psi training project. A soldier
// left in the slot with any other status, or without a project, is not training and can't be removed.
// Pauses their psi project (if any), empties the slot and restores a sensible status. Logs each fix so the
// underlying cause can be tracked down.
static function RepairStuckPsiLabSlots()
{
	local XComGameState NewGameState;
	local XComGameState_HeadquartersXCom XComHQ;
	local XComGameState_FacilityXCom FacilityState;
	local XComGameState_StaffSlot SlotState;
	local XComGameState_Unit UnitState;
	local XComGameState_HeadquartersProjectPsiTraining PsiProjectState;
	local ESoldierStatus Status;
	local int SlotIndex;

	XComHQ = `XCOMHQ;
	FacilityState = XComHQ.GetFacilityByName('PsiChamber');
	if (FacilityState == none)
	{
		return;
	}

	for (SlotIndex = 0; SlotIndex < FacilityState.StaffSlots.Length; ++SlotIndex)
	{
		SlotState = FacilityState.GetStaffSlot(SlotIndex);
		if (SlotState == none || !SlotState.IsSoldierSlot() || SlotState.IsSlotEmpty())
		{
			continue;
		}

		UnitState = SlotState.GetAssignedStaff();
		if (UnitState == none)
		{
			continue;
		}

		Status = UnitState.GetStatus();
		PsiProjectState = XComHQ.GetPsiTrainingProject(UnitState.GetReference());
		if ((Status == eStatus_PsiTesting || Status == eStatus_PsiTraining) && PsiProjectState != none)
		{
			continue; // Training normally (or paused in a way the UI can handle)
		}

		`LOG("RepairStuckPsiLabSlots: removing" @ UnitState.GetFullName() @ "from Psi Lab slot" @ SlotIndex
			@ "- status:" @ GetEnum(Enum'ESoldierStatus', Status) @ "- has psi project:" @ string(PsiProjectState != none), , 'LWOTC');

		if (NewGameState == none)
		{
			NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("Repair stuck Psi Lab slots");
		}

		if (PsiProjectState != none)
		{
			PsiProjectState = XComGameState_HeadquartersProjectPsiTraining(NewGameState.ModifyStateObject(class'XComGameState_HeadquartersProjectPsiTraining', PsiProjectState.ObjectID));
			PsiProjectState.bForcePaused = true;
		}

		SlotState = XComGameState_StaffSlot(NewGameState.ModifyStateObject(class'XComGameState_StaffSlot', SlotState.ObjectID));
		SlotState.EmptySlot(NewGameState); // Sets the unit's status to Active

		// Keep statuses that EmptySlot shouldn't overwrite
		UnitState = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', UnitState.ObjectID));
		if (Status == eStatus_CovertAction || Status == eStatus_Healing)
		{
			UnitState.SetStatus(Status);
		}
		else if (UnitState.IsInjured() && UnitState.HasHealingProject())
		{
			UnitState.SetStatus(eStatus_Healing);
		}
	}

	if (NewGameState != none)
	{
		// Update project rates for the staffing change
		XComHQ.HandlePowerOrStaffingChange(NewGameState);
		`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
	}
}

//helper to retrieve spark heal project -- note that we can't retrieve the proper project, since it is in the DLC3.u
// so instead we retrieve the parent heal project class and check using IsA
static function XComGameState_HeadquartersProjectHealSoldier GetHealProject(StateObjectReference UnitRef)
{
    local XComGameStateHistory History;
    local XComGameState_HeadquartersXCom XCOMHQ;
    local XComGameState_HeadquartersProjectHealSoldier HealProject;
    local int Idx;

    History = `XCOMHISTORY;
    XCOMHQ = `XCOMHQ;
    for(Idx = 0; Idx < XCOMHQ.Projects.Length; ++ Idx)
    {
        HealProject = XComGameState_HeadquartersProjectHealSoldier(History.GetGameStateForObjectID(XCOMHQ.Projects[Idx].ObjectID));
        if(HealProject != none && ClassIsChildOf(HealProject.Class,class'XComGameState_HeadquartersProjectHealSoldier'))
        {
            if(UnitRef == HealProject.ProjectFocus)
            {
                return HealProject;
            }
        }
    }
    return none;
}
