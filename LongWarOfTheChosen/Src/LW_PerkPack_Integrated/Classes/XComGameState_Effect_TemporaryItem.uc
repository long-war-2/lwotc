//---------------------------------------------------------------------------------------
//  FILE:    XComGameState_Effect_TemporaryItem
//  AUTHOR:  Amineri (Pavonis Interactive)
//  PURPOSE: Persistent Effect for managing temp items
//--------------------------------------------------------------------------------------- 

class XComGameState_Effect_TemporaryItem extends XComGameState_Effect dependson(X2Effect_TemporaryItem);

// Temporary items granted only for the duration of the tactical mission.
// Normally holds at most one item, since each application of the effect creates one item.
var array<StateObjectReference> TemporaryItems;

defaultproperties
{
	bTacticalTransient=true;
}
