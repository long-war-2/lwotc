//---------------------------------------------------------------------------------------
//  FILE:    UIDialogueBoxIcon.uc
//  PURPOSE: Icon pinned to the top right corner of the standard dialogue box.
//
//  The dialogue box lays itself out in Flash from the stage size and the length of its
//  text, so its bounds aren't known to script and vary with resolution, aspect ratio and
//  language. This reads the real bounds back from Flash and follows them.
//
//  There is only one dialogue box and it's shared by every popup, so the icon only shows
//  while its own dialog is on top, and removes itself once that dialog is dismissed.
//---------------------------------------------------------------------------------------
class UIDialogueBoxIcon extends UIImage;

// Offset of the icon's top left corner from the top right corner of the dialogue box
var float OffsetX, OffsetY;

var UIDialogueBox DialogueBox;
var string DialogText;

// Call after raising the dialog. InitDialogText must be the strText it was raised with.
simulated function UIDialogueBoxIcon InitDialogueBoxIcon(string InitDialogText, string InitImagePath, float InitScale)
{
	DialogueBox = UIDialogueBox(Owner);
	DialogText = InitDialogText;

	InitImage(, InitImagePath);
	SetScale(InitScale);

	// Shown once there's a position for it
	Hide();
	return self;
}

simulated event Tick(float DeltaTime)
{
	local int DialogIndex;

	super.Tick(DeltaTime);

	if (DialogueBox == none)
		return;

	DialogIndex = DialogueBox.m_arrData.Find('strText', DialogText);
	if (DialogIndex == INDEX_NONE)
	{
		DialogueBox = none;
		Remove();
		return;
	}

	// The last entry is the one being displayed
	if (DialogIndex == DialogueBox.m_arrData.Length - 1 && UpdatePosition())
		Show();
	else
		Hide();
}

simulated function bool UpdatePosition()
{
	local float BoxWidth, BoxHeight;

	BoxWidth = DialogueBox.MC.GetNum("bg.theBorder._width");
	BoxHeight = DialogueBox.MC.GetNum("bg.theBorder._height");

	if (BoxWidth <= 0 || BoxHeight <= 0)
		return false;

	// bg is positioned by its centre
	SetPosition(DialogueBox.MC.GetNum("bg._x") + 0.5 * BoxWidth + OffsetX,
				DialogueBox.MC.GetNum("bg._y") - 0.5 * BoxHeight + OffsetY);
	return true;
}

defaultproperties
{
	bAnimateOnInit = false;
	OffsetX = -82;
	OffsetY = 78;
}
