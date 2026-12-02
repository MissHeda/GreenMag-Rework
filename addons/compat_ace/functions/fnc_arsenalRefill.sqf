#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * Fills this mod's ammunition tab of ACE Arsenal again, if one of the two is open: rows taken out cannot come back
 * otherwise. For a view picked in the sort list (fnc_arsenalViewPicked) and a count of the calibers in use that has
 * just finished (fnc_countCalibers). Not while ACE fills a panel: call it the next frame.
 *
 * Arguments:
 * 0: The arsenal display <DISPLAY> (default: the one an ammunition tab was last filled in)
 *
 * Return Value:
 * None
 *
 * Example:
 * [_display] call gmr_compat_ace_fnc_arsenalRefill;
 *
 * Public: No
 */

params [["_display", uiNamespace getVariable [QGVAR(arsenalDisplay), displayNull], [displayNull]]];

// A display that has been closed is null.
if (isNull _display) exitWith {};

private _button = missionNamespace getVariable ["ace_arsenal_currentRightPanel", -1];

if !(_button in [TAB_FITTING, TAB_ALL]) exitWith {};

GVAR(viewsBusy) = true;
[_display, _display displayCtrl _button, false] call ace_arsenal_fnc_fillRightPanel;
GVAR(viewsBusy) = false;

nil
