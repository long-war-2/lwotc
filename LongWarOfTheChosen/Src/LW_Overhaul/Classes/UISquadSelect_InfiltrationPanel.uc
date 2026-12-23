//---------------------------------------------------------------------------------------
//  FILE:    UISquadSelect_InfiltrationPanel
//  AUTHOR:  Amineri / Pavonis Interactive
//
//  PURPOSE: Panel/container for displaying Infiltration information about mission being selected
//--------------------------------------------------------------------------------------- 
class UISquadSelect_InfiltrationPanel extends UIPanel config(LW_Overhaul);

struct ExpectedActivityEntry
{
	var int AlertModifier;
	var string ActivityText;
};

var GeneratedMissionData MissionData;

var vector2d InitPos;

var UIMask InfiltrationMask;

var UISquadSelect_InfiltrationItem TitleText;
var UISquadSelect_InfiltrationItem OverallTime;

var UISquadSelect_InfiltrationItem BaseInfiltrationText;
var UISquadSelect_InfiltrationItem BaseInfiltrationTime;

var UISquadSelect_InfiltrationItem SquadSizeText;
var UISquadSelect_InfiltrationItem SquadSizeValue;

var UISquadSelect_InfiltrationItem CovertnessText;
var UISquadSelect_InfiltrationItem SquadCovertnessValue;

var UISquadSelect_InfiltrationItem LiberationText;
var UISquadSelect_InfiltrationItem LiberationValue;

var UISquadSelect_InfiltrationItem MissionTimeTitleText;
var UISquadSelect_InfiltrationItem MissionTimeText;

// LWOTC: From Show Infiltration Percentage mod
var UISquadSelect_InfiltrationItem BoostedInfiltrationText;
var UISquadSelect_InfiltrationItem BoostedInfiltrationTime;
var UISquadSelect_InfiltrationItem ExpectedActivityText;
var UISquadSelect_InfiltrationItem ExpectedActivity;
var UISquadSelect_InfiltrationItem BoostedExpectedActivityText;
var UISquadSelect_InfiltrationItem BoostedExpectedActivity;

var localized string UpToText;
var localized string ExpectedActivityTextStr;
var localized string BoostedActivityText;
var localized string BoostTextPre;
var localized string BoostTextPost;
// End Show Infiltration Percentage mod

var array<StateObjectReference> SquadSoldiers;

// activity-alert level pairs already calculated for this mission, for UI only
var array<ExpectedActivityEntry> CachedActivity;

var localized string strInfiltrationTitle;
var localized string strBaseInfiltrationTitle;
var localized string strSquadSizeTitle;
var localized string strCovertnessTitle;
var localized string strMissionTimeTitle;

var localized string strDaysAndHours;
var localized string strMinusDaysAndHours;
var localized string strPlusDaysAndHours;
var localized string strMissionIndefinite;

var localized string strLiberationTitle;

// New version stuff
var config bool USE_NEW_VERSION;
var config bool MULTI_LINE_INFIL;

var UISquadSelect_InfiltrationItem NewTitle;
var UISquadSelect_InfiltrationItem ActivityHeader;
var UISquadSelect_InfiltrationItem ModifierHeader;

var UISquadSelect_InfiltrationItem BaselineActivity;

var UISquadSelect_InfiltrationItem ExpectedInfiltrationPercent;
var UISquadSelect_InfiltrationItem BoostedInfiltrationPercent;

var localized string strInfilPanelTitle;
var localized string strActivityHeader;
var localized string strModifierHeader;
var localized string strMissionInfoTitle;

var localized string strBaseInfilShort;
var localized string strOverallInfilShort;
var localized string strSquadSizeShort;
var localized string strAbilitiesShort;
var localized string strExpirationShort;
var localized string strExpectedShort;
var localized string strBoostedShort;
var localized string strLiberationShort;

var localized string strMaxInfilText;
var localized string strMapTypeText;

var UISquadSelect_InfiltrationItem MissionBriefHeader;
var UISquadSelect_InfiltrationItem MissionTypeText;
var UISquadSelect_InfiltrationItem MissionTimerText;
var UISquadSelect_InfiltrationItem EvacTypeText;
var UISquadSelect_InfiltrationItem SweepObjectiveText;
var UISquadSelect_InfiltrationItem FullSalvageText;
var UISquadSelect_InfiltrationItem ConcealStatusText;
var UISquadSelect_InfiltrationItem PlotTypeText;


// do a timer-delayed initiation in order to allow other UI elements to settle
function DelayedInit(float Delay)
{
	SetTimer(Delay, false, nameof(StartDelayedInit));
}

function StartDelayedInit()
{
	if(default.USE_NEW_VERSION)
	{
		InitInfiltrationPanel('LWInfilPanel', ,-375, ,375);
	}
	else
	{
		InitInfiltrationPanel('LWInfilPanel');
	}
	
	MCName = 'SquadSelect_InfiltrationInfo_LW';
	Update(SquadSoldiers);
}

simulated function UISquadSelect_InfiltrationPanel InitInfiltrationPanel(optional name InitName,
										  optional name InitLibID = '',
										  optional int InitX = -375,
										  optional int InitY = 0,
										  optional int InitWidth = 375,
										  optional int InitHeight = 582)
{
	//local XComGameStateHistory History;
	//local XComGameState_ObjectivesList ObjectiveList;
	//local XComGameState_MissionSite MissionState;
	local int rollingY, yOffset, bigYOffset;
	local XComGameState_HeadquartersXCom XComHQ;

	InitPanel(InitName, InitLibID);

	yOffset = 25;
	bigYOffset = 30;
	
	Hide();

	AnchorTopRight();
	//OriginTopRight();

	SetSize(InitWidth, InitHeight);
	SetPosition(InitX, InitY);

	//Save out this info 
	InitPos = vect2d(X, Y);

	XComHQ = `XCOMHQ;

	XComHQ.PauseProjectsForFlight();
	XComHQ.ResumeProjectsPostFlight();

	XComHQ = `XCOMHQ;

	if(default.USE_NEW_VERSION)
	{
		rollingY = 5;
		NewTitle = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(0, rollingY);
		NewTitle.SetTitleTest(default.strInfilPanelTitle);
		rollingY += 40;

		MissionTimeText = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(10, rollingY);
		rollingY += YOffset;
		OverallTime = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(10, rollingY);
		rollingY += YOffset;

		if(default.MULTI_LINE_INFIL)
		{
			ExpectedInfiltrationPercent = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(35, rollingY);
			rollingY += YOffset;
		}

		BoostedInfiltrationTime = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(10, rollingY);

		if(default.MULTI_LINE_INFIL)
		{
			rollingY += YOffset;
			BoostedInfiltrationPercent = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(35, rollingY);
			rollingY += bigYOffset;
		}
		else
		{
			rollingY += bigYOffset;
		}
		
		
		ActivityHeader = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(0, rollingY);
		ActivityHeader.SetSubTitle(default.strActivityHeader);
		rollingY += YOffset;

		BaselineActivity = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(10, rollingY);
		rollingY += YOffset;
		ExpectedActivity = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(10, rollingY);
		rollingY += YOffset;
		BoostedExpectedActivity = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(10, rollingY);
		rollingY += bigYOffset;

		ModifierHeader = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(0, rollingY);
		ModifierHeader.SetSubtitle(default.strModifierHeader);
		rollingY += YOffset;

		BaseInfiltrationTime = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(10, rollingY);
		rollingY += YOffset;

		SquadSizeValue = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(10, rollingY);
		rollingY += YOffset;

		SquadCovertnessValue = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(10, rollingY);
		rollingY += YOffset;

		LiberationValue = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(10, rollingY);
		rollingY += bigYOffset;

		InfiltrationMask = Spawn(class'UIMask', self).InitMask('TacticalMask', self);
		InfiltrationMask.SetPosition(6, 0);
		InfiltrationMask.SetSize(InitWidth, InitHeight);
	}
	else
	{

	//Debug square to show location:
	//Spawn(class'UIPanel', self).InitPanel('BGBoxSimpleHit', class'UIUtilities_Controls'.const.MC_X2BackgroundShading).SetSize(InitWidth, InitHeight);

	MissionTimeText = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(0, 44);

	OverallTime = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(0, 123.5);
	BaseInfiltrationTime = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 196);
	SquadSizeValue = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 262);
	SquadCovertnessValue = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 328);

	MissionTimeTitleText = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(0, 16);
	MissionTimeTitleText.SetSubTitle(default.strMissionTimeTitle, "FAF0C8");

	TitleText = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(-29, 82);
	TitleText.SetTitleTest(default.strInfiltrationTitle);

	BaseInfiltrationText = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 168);
	BaseInfiltrationText.SetSubTitle(default.strBaseInfiltrationTitle);

	SquadSizeText = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 234);
	SquadSizeText.SetSubTitle(default.strSquadSizeTitle);

	CovertnessText = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 300);
	CovertnessText.SetSubTitle(default.strCovertnessTitle);

	LiberationValue = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 394);
	LiberationText = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 366);
	
	// TODO: UPDATE THIS IF LOC UPDATED

	if (GetLanguage() == "INT")
	{
		LiberationText.SetSubTitle(strLiberationTitle);
	}
	else
	{
		//LiberationText.SetSubTitle(class'UIResistance'.default.m_strResOps @ class'UIFacility_ProvingGround'.default.m_strProgress);
		LiberationText.SetSubTitle(class'UIX2SimpleScreen'.default.m_strResistanceStatus $ ":");
	}
	
	// m_strResistanceStatus=Resistance Status
	// m_strTitle=Resistance Operations
	// m_strControl=Advent Control
	// m_strResOps=Resistance Ops
	// m_strResistanceActivity=RESISTANCE ACTIVITY:
	// m_strAdvent=ADVENT
	// m_strStatusLabel=STATUS:
	// m_strProgress=PROGRESS:
	// m_strListTitle=Resistance

	InfiltrationMask = Spawn(class'UIMask', self).InitMask('TacticalMask', self);
	InfiltrationMask.SetPosition(6, 0);
	InfiltrationMask.SetSize(InitWidth, InitHeight);

	// Add extra infiltration information from Show Infiltration Percentage mod
	OverallTime.SetY(113.5);
	TitleText.SetY(72);
	ExpectedActivityText = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 139.5);
	ExpectedActivityText.SetSubTitle(default.ExpectedActivityTextStr);
	ExpectedActivity = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 165.5);
	BaseInfiltrationText.SetY(191);
	BaseInfiltrationTime.SetY(217);
	SquadSizeText.SetY(243);
	SquadSizeValue.SetY(269);
	CovertnessText.SetY(295);
	SquadCovertnessValue.SetY(321);

	BoostedInfiltrationText = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 480);
	BoostedInfiltrationText.SetSubTitle(default.BoostTextPre @ int((class'XComGameState_LWPersistentSquad'.default.DefaultBoostInfiltrationFactor[`STRATEGYDIFFICULTYSETTING] - 1) * 100) $ "%" @ default.BoostTextPost);
	BoostedInfiltrationTime = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 506);
	BoostedExpectedActivityText = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 532);
	BoostedExpectedActivityText.SetSubTitle(default.BoostedActivityText);
	BoostedExpectedActivity = Spawn(class'UISquadSelect_InfiltrationItem', self).InitObjectiveListItem(20, 558);

	}

	return self;
}

// Function from Show Infiltration Percentage mod
function string GetExpectedAlertness(XComGameState_MissionSite MissionState, float InfiltrationPct)
{
	local ExpectedActivityEntry NewEntry;
	local int i, CacheIndex;
	i = 0;
	while (i + 1 < class'XComGameState_LWPersistentSquad'.default.AlertModifierAtInfiltration.Length 
			&& class'XComGameState_LWPersistentSquad'.default.AlertModifierAtInfiltration[i + 1].Infiltration <= InfiltrationPct)
	{
		i++;
	}

	NewEntry.AlertModifier = class'XComGameState_LWPersistentSquad'.default.AlertModifierAtInfiltration[i].Modifier;
	CacheIndex = CachedActivity.Find('AlertModifier', NewEntry.AlertModifier);
	if (CacheIndex != INDEX_NONE)
	{
		return CachedActivity[CacheIndex].ActivityText;
	}

	NewEntry.ActivityText = class'UIUtilities_Text_LW'.static.GetDifficultyString(MissionState, NewEntry.AlertModifier);
	CachedActivity.AddItem(NewEntry);

	return NewEntry.ActivityText;
}

function string GetBaselineAlertness(XComGameState_MissionSite MissionState)
{
	return class'UIUtilities_Text_LW'.static.GetDifficultyString(MissionState);
}

simulated function Update(array<StateObjectReference> Soldiers)
{
	local XComGameState_MissionSite MissionState;
	local XComGameState_LWAlienActivity ActivityState;
	local float BaseTotalInfiltrationHours, TotalInfiltrationHours, TotalMissionHours, BoostedInfiltrationHours, InfiltratePct, BoostedInfiltratePct, InfiltrationBonusOnLiberation;
	local int SquadSizeHours, CovertnessHours, NumSoldiers, LiberationHours;
	local XComGameState_WorldRegion_LWStrategyAI RegionalAI;
	local XComGameState_WorldRegion RegionState;
	local string OverallTimeColor, BoostedTimeColor;
	local StateObjectReference Soldier;
	local bool bLiberatedRegion;
	
	MissionState = XComGameState_MissionSite(`XCOMHISTORY.GetGameStateForObjectID(MissionData.MissionID));

	BaseTotalInfiltrationHours = class'XComGameState_LWPersistentSquad'.static.GetHoursToFullInfiltration_Static(Soldiers, MissionState.GetReference(), SquadSizeHours, CovertnessHours, LiberationHours) + 0.5;

	TotalInfiltrationHours = BaseTotalInfiltrationHours;
	if(MissionState != none)
	{
		RegionState = MissionState.GetWorldRegion();
		if(RegionState != none)
		{
			RegionalAI = class'XComGameState_WorldRegion_LWStrategyAI'.static.GetRegionalAI(RegionState);
			if(RegionalAI.bLiberated)
			{
				bLiberatedRegion = true;
				InfiltrationBonusOnLiberation = class'X2StrategyElement_DefaultAlienActivities'.default.INFILTRATION_BONUS_ON_LIBERATION[`STRATEGYDIFFICULTYSETTING] / 100.0;
			}
		}
	}

	TotalMissionHours = 99999;
	if(MissionState.ExpirationDateTime.m_iYear < 2100)
	{
		ActivityState = class'XComGameState_LWAlienActivityManager'.static.FindAlienActivityByMission(MissionState);
		if(ActivityState != none)
			TotalMissionHours = int(ActivityState.SecondsRemainingCurrentMission() / 3600.0);
		else
			TotalMissionHours = class'X2StrategyGameRulesetDataStructures'.static.DifferenceInSeconds(MissionState.ExpirationDateTime, class'XComGameState_GeoscapeEntity'.static.GetCurrentTime()) / 3600.0;
	}

	foreach Soldiers (Soldier)
	{
		if (Soldier.ObjectID > 0)
			NumSoldiers++;
	}
	if(default.USE_NEW_VERSION)
	{
		BaseInfiltrationTime.SetNewText( default.strBaseInfilShort $ ":" @ GetDaysAndHoursString(Round(class'XComGameState_LWPersistentSquad'.static.GetBaselineHoursToInfiltration(MissionState.GetReference()))));
	}
	else
	{
		BaseInfiltrationTime.SetText(GetDaysAndHoursString(Round(class'XComGameState_LWPersistentSquad'.static.GetBaselineHoursToInfiltration(MissionState.GetReference()))));
	}
	if(TotalMissionHours < 4320) // 6 months
	{
		if(default.USE_NEW_VERSION)
		{
			MissionTimeText.SetNewText(default.strExpirationShort $ ":" @ GetDaysAndHoursString(TotalMissionHours));
		}
		else
		{
			MissionTimeText.SetText(GetDaysAndHoursString(TotalMissionHours));
		}
		
	}
	else
	{
		MissionTimeText.SetText(strMissionIndefinite);
	}

	if (NumSoldiers == 0)
	{
		TitleText.Hide();
		OverallTime.Hide();

		SquadSizeText.Hide();
		SquadSizeValue.Hide();

		CovertnessText.Hide();
		SquadCovertnessValue.Hide();

		ExpectedActivityText.Hide();
		ExpectedActivity.Hide();
		BoostedExpectedActivityText.Hide();
		BoostedExpectedActivity.Hide();
	}
	else
	{
		InfiltratePct = (TotalMissionHours / TotalInfiltrationHours) * 100;

		`LWTrace("TotalMissionHours:" @TotalMissionHours @"/ TotalInfiltrationHours:" @TotalInfiltrationHours @"/ Base %:" @InfiltratePct);

		if (bLiberatedRegion)
		{
			`LWTrace("Adding flat infil modifier for libbed region");
			InfiltratePct += (InfiltrationBonusOnLiberation * 100);
		}
		InfiltratePct = Clamp(InfiltratePct, 0, 200);


		BoostedInfiltrationHours = TotalInfiltrationHours / class'XComGameState_LWPersistentSquad'.default.DefaultBoostInfiltrationFactor[`STRATEGYDIFFICULTYSETTING];
		BoostedInfiltratePct = (TotalMissionHours / BoostedInfiltrationHours) * 100;

		if (bLiberatedRegion)
		{
			BoostedInfiltratePct += (InfiltrationBonusOnLiberation * 100) * class'XComGameState_LWPersistentSquad'.default.DefaultBoostInfiltrationFactor[`STRATEGYDIFFICULTYSETTING];
		}
		if (bLiberatedRegion)
		{
			TotalInfiltrationHours -= BaseTotalInfiltrationHours * (InfiltrationBonusOnLiberation);
			BoostedInfiltrationHours -= BaseTotalInfiltrationHours * (InfiltrationBonusOnLiberation);
			`LWTrace("Reducing total hours due to lib. New total:" @ TotalInfiltrationHours);
		}
		BoostedInfiltratePct = Clamp(BoostedInfiltratePct, 0, 200);

		if (InfiltratePct >= 125 || NumSoldiers == 0)
			OverallTimeColor = class'UIUtilities_Colors'.const.GOOD_HTML_COLOR;
		else if (InfiltratePct >= 100)
			OverallTimeColor = class'UIUtilities_Colors'.const.NORMAL_HTML_COLOR;
		else if (TotalMissionHours > TotalInfiltrationHours * (class'XComGameState_LWPersistentSquad'.static.GetRequiredPctInfiltrationToLaunch(MissionState) / 100.0))
			OverallTimeColor = class'UIUtilities_Colors'.const.WARNING2_HTML_COLOR;
		else
			OverallTimeColor = class'UIUtilities_Colors'.const.BAD_HTML_COLOR;

		if (BoostedInfiltratePct >= 125 || NumSoldiers == 0)
			BoostedTimeColor = class'UIUtilities_Colors'.const.GOOD_HTML_COLOR;
		else if (BoostedInfiltratePct >= 100)
			BoostedTimeColor = class'UIUtilities_Colors'.const.NORMAL_HTML_COLOR;
		else if (BoostedInfiltrationHours > BoostedInfiltrationHours * (class'XComGameState_LWPersistentSquad'.static.GetRequiredPctInfiltrationToLaunch(MissionState) / 100.0))
			BoostedTimeColor = class'UIUtilities_Colors'.const.WARNING2_HTML_COLOR;
		else
			BoostedTimeColor = class'UIUtilities_Colors'.const.BAD_HTML_COLOR;


		if(default.USE_NEW_VERSION)
		{
			if(default.MULTI_LINE_INFIL)
			{
				OverallTime.SetNewInfoValue(default.strOverallInfilShort, GetDaysAndHoursString(TotalInfiltrationHours), OverallTimeColor);
				BoostedInfiltrationTime.SetNewInfoValue(default.strBoostedShort, GetDaysAndHoursString(BoostedInfiltrationHours), BoostedTimeColor);
				if(TotalMissionHours < 4320)
				{
					ExpectedInfiltrationPercent.SetNewInfoValue(default.strMaxInfilText, int(InfiltratePct) $ "%", OverallTimeColor);
					BoostedInfiltrationPercent.SetNewInfoValue(default.strMaxInfilText,int(BoostedInfiltratePct) $ "%", BoostedTimeColor);
				}
			}
			else
			{
				OverallTime.SetNewInfoValue(default.strOverallInfilShort, GetDaysAndHoursString(TotalInfiltrationHours) @ TotalMissionHours < 4320 ? "(" $ default.UpToText @ int(InfiltratePct) $ "%)" : "", OverallTimeColor);
				BoostedInfiltrationTime.SetNewInfoValue(default.strBoostedShort, GetDaysAndHoursString(BoostedInfiltrationHours) @ TotalMissionHours < 4320 ? "(" $ default.UpToText @ int(BoostedInfiltratePct) $ "%)" : "", BoostedTimeColor);
			}
		}
		else
		{
			OverallTime.SetInfoValue(GetDaysAndHoursString(TotalInfiltrationHours) @ TotalMissionHours < 4320 ? "(" $ default.UpToText @ int(InfiltratePct) $ "%)" : "", OverallTimeColor);
			BoostedInfiltrationTime.SetInfoValue(GetDaysAndHoursString(BoostedInfiltrationHours) @ TotalMissionHours < 4320 ? "(" $ default.UpToText @ int(BoostedInfiltratePct) $ "%)" : "", BoostedTimeColor);
		}

		

		if (TotalMissionHours < 4320 && NumSoldiers > 0)
		{
			if(default.USE_NEW_VERSION)
			{
				BaselineActivity.SetNewText(default.strBaseInfilShort $":" @ GetBaselineAlertness(MissionState));
				ExpectedActivity.SetNewInfoValue(default.strExpectedShort, GetExpectedAlertness(MissionState, InfiltratePct / 100), OverallTimeColor);
				BoostedExpectedActivity.SetNewInfoValue(default.strBoostedShort, GetExpectedAlertness(MissionState, BoostedInfiltratePct / 100), BoostedTimeColor);
			}
			else
			{
				ExpectedActivity.SetInfoValue(GetExpectedAlertness(MissionState, InfiltratePct / 100), OverallTimeColor);
				BoostedExpectedActivity.SetInfoValue(GetExpectedAlertness(MissionState, BoostedInfiltratePct / 100), BoostedTimeColor);
			}
			
		}
		else
		{
			BaselineActivity.SetNewText(default.strBaseInfilShort $":" @ GetBaselineAlertness(MissionState));
			ExpectedActivityText.Hide();
			ExpectedActivity.Hide();
			BoostedExpectedActivityText.Hide();
			BoostedExpectedActivity.Hide();
		}

		if(SquadSizeHours < 0)
		{
			if(default.USE_NEW_VERSION)
			{
				SquadSizeValue.SetNewInfoValue(default.strSquadSizeShort, GetDaysAndHoursString(Abs(SquadSizeHours), default.strMinusDaysAndHours), GetColorForHours(SquadSizeHours));
			}
			else
			{
				SquadSizeValue.SetInfoValue(GetDaysAndHoursString(Abs(SquadSizeHours), default.strMinusDaysAndHours), GetColorForHours(SquadSizeHours));
			}
		}
		else
		{
			if(default.USE_NEW_VERSION)
			{
				SquadSizeValue.SetNewInfoValue(default.strSquadSizeShort, GetDaysAndHoursString(SquadSizeHours, default.strPlusDaysAndHours), GetColorForHours(SquadSizeHours));
			}
			else
			{
				SquadSizeValue.SetInfoValue(GetDaysAndHoursString(SquadSizeHours, default.strPlusDaysAndHours), GetColorForHours(SquadSizeHours));
			}
		}

		if(CovertnessHours < 0)
		{
			if(default.USE_NEW_VERSION)
			{
				SquadCovertnessValue.SetNewInfoValue(default.strAbilitiesShort, GetDaysAndHoursString(Abs(CovertnessHours), default.strMinusDaysAndHours), GetColorForHours(CovertnessHours));
			}
			else
			{
				SquadCovertnessValue.SetInfoValue(GetDaysAndHoursString(Abs(CovertnessHours), default.strMinusDaysAndHours), GetColorForHours(CovertnessHours));
			}
		}
		else
		{
			if(default.USE_NEW_VERSION)
			{
				SquadCovertnessValue.SetNewInfoValue(default.strAbilitiesShort, GetDaysAndHoursString(CovertnessHours, default.strPlusDaysAndHours), GetColorForHours(CovertnessHours));
			}
			else
			{
				SquadCovertnessValue.SetInfoValue(GetDaysAndHoursString(CovertnessHours, default.strPlusDaysAndHours), GetColorForHours(CovertnessHours));
			}
		}

		//CovertnessValue_Bad.SetText(GetDaysAndHoursString(`SYNC_RAND(100))); 
	}

	if (class'XComGameState_LWPersistentSquad'.default.MissionsAffectedByLiberationStatus.Find (MissionState.GeneratedMission.Mission.MissionName) == -1)
	{
		// If infiltration mission in liberated region
		if(bLiberatedRegion)
		{
			if(default.USE_NEW_VERSION)
			{
					LiberationValue.SetNewInfoValue(default.strLiberationShort, GetDaysAndHoursString(Abs(BaseTotalInfiltrationHours - (BaseTotalInfiltrationHours * (InfiltrationBonusOnLiberation))), default.strMinusDaysAndHours), GetColorForHours(LiberationHours));
			}
			else
			{
					LiberationValue.SetInfoValue(GetDaysAndHoursString(Abs(BaseTotalInfiltrationHours - (BaseTotalInfiltrationHours * (InfiltrationBonusOnLiberation))), default.strMinusDaysAndHours), GetColorForHours(LiberationHours));
			}
		}
		else
		{
			LiberationText.Hide();
			LiberationValue.Hide();
		}
	}
	else
	{
		if(default.USE_NEW_VERSION)
		{
			if(LiberationHours < 0)
				LiberationValue.SetNewInfoValue(default.strLiberationShort, GetDaysAndHoursString(Abs(LiberationHours), default.strMinusDaysAndHours), GetColorForHours(LiberationHours));
			else
				LiberationValue.SetNewInfoValue(default.strLiberationShort, GetDaysAndHoursString(LiberationHours, default.strPlusDaysAndHours), GetColorForHours(LiberationHours));
		}
		else
		{
			if(LiberationHours < 0)
				LiberationValue.SetInfoValue(GetDaysAndHoursString(Abs(LiberationHours), default.strMinusDaysAndHours), GetColorForHours(LiberationHours));
			else
				LiberationValue.SetInfoValue(GetDaysAndHoursString(LiberationHours, default.strPlusDaysAndHours), GetColorForHours(LiberationHours));
		}
	}

	Show();

}

simulated function string GetSubTitleHTML(string Text)
{
	return "<font face='$TitleFont' size='22' color='#a7a085'>" $ CAPS(Text) $ "</font>";
}

simulated function string GetTextHTML(string Text, string TextColor)
{
	return "<font face='$NormalFont' size='22' color='#" $ TextColor $ "'>" $ Text  $ "</font>";
}


function string GetColorForHours(int iHours)
{
	if(iHours <= 0)
	{
		if(iHours <= -24)
			return class'UIUtilities_Colors'.const.GOOD_HTML_COLOR;
		else
			return class'UIUtilities_Colors'.const.NORMAL_HTML_COLOR;
	}
	else
	{
		if(iHours >= 24)
			return class'UIUtilities_Colors'.const.BAD_HTML_COLOR;
		else
			return class'UIUtilities_Colors'.const.WARNING2_HTML_COLOR;
	}
}

static function string GetDaysAndHoursString(int iHours, optional string locString)
{
	local int ActualHours, ActualDays;
	local XGParamTag ParamTag;
	local string ReturnString;

	if(locString == "")
		locString = default.strDaysAndHours;

	ActualDays = iHours / 24;
	ActualHours = iHours - 24 * ActualDays;

	ParamTag = XGParamTag(`XEXPANDCONTEXT.FindTag("XGParam"));
	ParamTag.IntValue0 = ActualDays;
	ParamTag.IntValue1 = ActualHours;
	ReturnString = `XEXPAND.ExpandString(locString);
	return ReturnString;
}

//Defaults: ------------------------------------------------------------------------------
defaultproperties
{
	bIsNavigable = false; 
	bAnimateOnInit = false;
}