//---------------------------------------------------------------------------------------
//  FILE:   UISL Shell LWoTCVersion.uc                                    
//           
//	ORIGINAL CREATED BY SHIREMCT
//	BEGIN EDITS BY RUSTYDIOS    	    21/02/21	03:00
//	LAST EDITED BY RUSTYDIOS    	    30/04/23	21:00
//  MODIFIED FOR LWOTC BY TEDSTER       17/10/23    19:00 
// 
//		!!	DONT FORGET TO ACTUALLY UPDATE THE CONFIG NUMBER ON UPDATES	!!
//	EACH MOD SHOULD HAVE UNIQUE CLASS_NAME AND CONFIG FILE
//	ALSO A LOCALIZATION\MODNAME.INT WITH THE STRINGS UNDER THE HEADER [CLASS_NAME]
//
//---------------------------------------------------------------------------------------

class UISL_Shell_BetaPatchNotes extends UIScreenListener config(LWoTC_Version);

var config int			iVERSION;
var int					iVersion_Installed;
var bool 				bReleaseVersion;


var localized string	strMessage_Title, strMessage_Header, strMessage_Body, strDismiss_Button;

event OnInit(UIScreen Screen)
{
	// DO WE CREATE THIS OR NOT, YES TO FIRST WARNING = 0, YES TO TESTING = -1, YES TO EACH UPDATE = NEW > OLD
	if(ShouldShowWarningMsg())
	{
		class'UISL_Shell_LWoTCVersion'.static.RaisePatchNotesDialog(strMessage_Title, strMessage_Header, strMessage_Body, strDismiss_Button);
	}
}

// SHOULD WE DISPLAY THE POPUP BASED ON CONFIG NUMBER
static function bool ShouldShowWarningMsg()
{
	// toggle for disabling this on release versions
	if(default.bReleaseVersion)
		return false;

	// Show it because the version number is set to negative (testing)... 
	if (default.iVersion_Installed <= -1)
	{	
		return true; 
	}

	// Show it this first time because it's the first version that establishes the version numbers
	if (default.iVERSION == 0 )
	{	
		default.iVersion = default.iVersion_Installed;
		StaticSaveConfig();
		return true; 
	}

	// Older version detected - Show update warning
	if (default.iVERSION < default.iVersion_Installed)
	{	
		default.iVersion = default.iVersion_Installed;
		StaticSaveConfig();
		return true;
	}

	// Same version, backup config save - Don't display
	default.iVersion = default.iVersion_Installed;
	StaticSaveConfig();
	return false;
}




// DONT FORGET TO ACTUALLY UPDATE THE CONFIG NUMBER ON UPDATES
// DO THIS IS ONLY ON THE FINAL SHELL - MAIN MENU SCREEN IN REVIEW MODE
defaultproperties
{
	ScreenClass = UIFinalShell;
	iVersion_Installed = 27; // beta is on 27
	bReleaseVersion = true;
}
