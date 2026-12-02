#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * ACE Arsenal has filled the ammunition tab: takes out what the settings do not show, belts, packs or single rounds,
 * calibers the server turned off (GreenMag Rework - Ammunition), and of the calibers on Auto the ammunition no magazine of
 * the loaded mods takes, by caliber, kind and whether it is a belt. Calibers set to On always stay.
 *
 * Arguments:
 * 0: The arsenal display <DISPLAY>
 *
 * Return Value:
 * None
 *
 * Example:
 * [_display] call gmr_compat_ace_fnc_arsenalFilter;
 *
 * Public: No
 */

params [["_display", displayNull, [displayNull]]];

private _list = _display displayCtrl ARSENAL_ITEM_LIST;

if (isNull _list) exitWith {};

// In the editor no mission's start has set the count off, and after a change of settings it may not have started yet.
// A count kept from before with the same settings is taken at once.
[true] call FUNC(countCalibers);

private _hidden = [];

{
    _x params ["_shown", "_kind"];

    if (!_shown) then {
        _hidden pushBack _kind;
    };
} forEach [[EGVAR(main,arsenalBelts), "belt"], [EGVAR(main,arsenalPacks), "pack"], [EGVAR(main,arsenalRounds), "round"]];

// Until the background count (fnc_countCalibers) is through, nothing on Auto is hidden for it; calibers that are off
// (all but those on On in "Only calibers set to On") are. The tab is filled again once the count is through.
private _counted = !isNil QGVAR(usedCalibers);

for "_row" from ((lnbSize _list) select 0) - 1 to 0 step -1 do {
    private _item = _list lnbData [_row, 0];

    if (toLowerANSI _item find "gmr_" == 0) then {
        private _facts = [_item] call EFUNC(main,itemInfo);
        private _caliber = _facts select ITEM_CALIBER;
        private _state = [_caliber] call EFUNC(main,ammoState);
        private _key = format ["%1:%2:%3", ["round", "belt"] select ((_facts select ITEM_KIND) == "belt"), _caliber, _facts select ITEM_VARIANT];

        // Stripper clips go with the single rounds.
        if (([_facts select ITEM_KIND, "round"] select ((_facts select ITEM_KIND) == "clip")) in _hidden
            || {_state == AMMO_OFF}
            || {_state == AMMO_AUTO && {_counted} && {_caliber isNotEqualTo ""} && {!(_key in GVAR(usedCalibers))}}) then {
            _list lnbDeleteRow _row;
        };
    };
};

nil
