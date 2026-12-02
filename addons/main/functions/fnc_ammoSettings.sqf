#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * The server's ammunition settings (GreenMag Rework - Ammunition) as data, worked out again only after one of them changed
 * (fnc_ammoChanged): what each caliber is allowed, and which other magazines take it. A weapon named in "also fits"
 * stands for all its magazines. A caliber that is off takes no other magazines.
 *
 * Arguments:
 * None
 *
 * Return Value:
 * [change it was worked out for, caliber -> AMMO_AUTO, AMMO_ON or AMMO_OFF <HASHMAP>,
 *  [[caliber, parts of magazine class names, magazine class -> true <HASHMAP>], ...]] <ARRAY>
 *
 * Example:
 * call gmr_main_fnc_ammoSettings;
 *
 * Public: No
 */

if ((GVAR(ammoData) select 0) == GVAR(ammoChange)) exitWith {GVAR(ammoData)};

// Taken first: a change while this runs (scheduled, the arsenal's count) makes the next call work it out again.
private _change = GVAR(ammoChange);
private _onlyOn = (missionNamespace getVariable [QGVAR(ammoMode), 0]) == 1;
private _states = createHashMap;
private _also = [];

{
    private _id = toLowerANSI (_x select 0);
    private _state = missionNamespace getVariable [format [QGVAR(ammo_%1), _id], -1];

    // Universal ammunition has its own switch; a caliber with no setting of its own (a name no setting can have) counts
    // as on in "Only calibers set to On", where it could not be picked.
    switch (true) do {
        case (_id == "universal"): {_state = [AMMO_OFF, AMMO_ON] select GVAR(universalAmmo)};
        case (_state < 0): {_state = [AMMO_AUTO, AMMO_ON] select _onlyOn};
        case (_state == AMMO_AUTO && {_onlyOn}): {_state = AMMO_OFF};
    };

    _states set [_id, _state];

    if (_state != AMMO_OFF && {_id != "universal"}) then {
        private _parts = [];
        private _magazines = createHashMap;

        {
            private _entry = trim _x;

            if (_entry isNotEqualTo "") then {
                if (isClass (configFile >> "CfgWeapons" >> _entry)) then {
                    {
                        _magazines set [toLowerANSI _x, true];
                    } forEach (compatibleMagazines _entry);
                } else {
                    _parts pushBack toLowerANSI _entry;
                };
            };
        } forEach ((missionNamespace getVariable [format [QGVAR(ammoAlso_%1), _id], ""]) splitString ",");

        if (_parts isNotEqualTo [] || {count _magazines > 0}) then {
            _also pushBack [_id, _parts, _magazines];
        };
    };
} forEach GVAR(calibers);

// One assignment: whoever reads it sees the old or the new data, never half of it.
GVAR(ammoData) = [_change, _states, _also];

GVAR(ammoData)
