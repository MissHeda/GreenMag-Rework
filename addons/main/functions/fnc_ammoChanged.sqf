#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * A setting that decides which ammunition loads changed, here or by the server mid-mission: what is known about
 * magazines starts over, the ammunition settings are read again when next needed (fnc_ammoSettings), and the other parts
 * hear of it (gmr_main_ammoChanged: the arsenal counts its calibers again). Cheap: CBA runs it for every one of these
 * settings as the mission starts.
 *
 * Arguments:
 * None
 *
 * Return Value:
 * None
 *
 * Example:
 * call gmr_main_fnc_ammoChanged;
 *
 * Public: No
 */

GVAR(ammoChange) = GVAR(ammoChange) + 1;
GVAR(magazineCache) = createHashMap;

[QGVAR(ammoChanged), []] call CBA_fnc_localEvent;

nil
