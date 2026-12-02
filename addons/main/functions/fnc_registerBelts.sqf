#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * Declares magazines of other mods as belts, for those their name and size do not give away. Local: call it on every
 * machine, or give the magazine gmr_belt = 1 in its config instead. ACE Arsenal then counts its calibers in use again.
 *
 * Arguments:
 * 0: Magazine classes <ARRAY>
 *
 * Return Value:
 * None
 *
 * Example:
 * [["rhs_100Rnd_762x54mmR"]] call gmr_main_fnc_registerBelts;
 *
 * Public: Yes
 */

params [["_classes", [], [[]]]];

{
    GVAR(registeredBelts) set [toLowerANSI _x, true];
    GVAR(magazineCache) deleteAt toLowerANSI _x;
} forEach _classes;

// A belt takes other ammunition than a magazine of loose rounds: ACE Arsenal counts its calibers again.
if (_classes isNotEqualTo []) then {
    [QGVAR(ammoChanged), []] call CBA_fnc_localEvent;
};

nil
