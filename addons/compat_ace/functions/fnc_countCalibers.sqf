#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * Counts which ammunition the loaded mods' magazines take, for the arsenal: loose rounds or belts, of which caliber and
 * kind. Thousands of classes, so in the background: it would be a noticeable hang on the arsenal's first opening.
 * Universal ammunition is there for the magazines nothing else fits, and a caliber the server lets a magazine take as
 * well ("also fits") in all its kinds. Once only: further calls do nothing, until a setting that decides which ammunition
 * loads changes (gmr_main_ammoChanged): then it counts again, and a count still running is thrown away.
 *
 * When the count is through, an open ammunition tab is filled again, as it was filled without it. The last count is kept
 * in uiNamespace for as long as the game runs, with the settings it was made with: the next mission with the same ones
 * (or the editor's preview) takes it from there at once. The game's config cannot change without a restart.
 *
 * Arguments:
 * 0: Called while ACE fills the ammunition tab, which then takes a count kept from before as it is <BOOL> (default: false)
 *
 * Return Value:
 * None
 *
 * Example:
 * call gmr_compat_ace_fnc_countCalibers;
 *
 * Public: No
 */

params [["_filling", false, [false]]];

if (GVAR(countingCalibers)) exitWith {};

GVAR(countingCalibers) = true;

// What the count depends on besides the config: the settings that decide what a magazine takes, in a fixed order.
private _belts = keys EGVAR(main,registeredBelts);
_belts sort true;

private _key = [
    EGVAR(main,ammoMode), EGVAR(main,universalAmmo), EGVAR(main,beltsEnabled), EGVAR(main,advancedAmmo),
    EGVAR(main,ammoRules), EGVAR(main,excludedMagazines), _belts
];

{
    private _id = toLowerANSI (_x select 0);

    _key pushBack [
        _id,
        missionNamespace getVariable [format [QEGVAR(main,ammo_%1), _id], -1],
        missionNamespace getVariable [format [QEGVAR(main,ammoAlso_%1), _id], ""]
    ];
} forEach EGVAR(main,calibers);

_key = str _key;

(uiNamespace getVariable [QGVAR(countKept), ["", createHashMap]]) params ["_keptKey", "_keptUsed"];

if (_keptKey isEqualTo _key) exitWith {
    GVAR(usedCalibers) = _keptUsed;

    // The tab ACE is filling now takes it as it is; one filled before is filled again.
    if (!_filling) then {
        [FUNC(arsenalRefill), []] call FUNC(nextFrame);
    };
};

[GVAR(countChange), _key] spawn {
    params ["_change", "_key"];

    private _used = createHashMapFromArray [["round:universal:basic", true], ["belt:universal:basic", true]];

    {
        private _facts = [configName _x] call EFUNC(main,magazineInfo);

        if (_facts select MAG_OK) then {
            private _kind = ["round", "belt"] select (_facts select MAG_BELT);

            // Basic ammunition fills any magazine of its caliber, so it is there as soon as one of its kinds is. A magazine
            // of no known caliber (or of one turned off) has no ammunition of its own to count.
            if ((_facts select MAG_CALIBER) isNotEqualTo "") then {
                {
                    _used set [format ["%1:%2:%3", _kind, _facts select MAG_CALIBER, _x], true];
                } forEach ["basic", _facts select MAG_TYPE];
            };

            // Any kind of a caliber taken as well fits, as universal ammunition does.
            {
                private _caliber = _x;
                private _at = EGVAR(main,calibers) findIf {(_x select 0) == _caliber};

                if (_at >= 0) then {
                    {
                        _used set [format ["%1:%2:%3", _kind, _caliber, _x select 0], true];
                    } forEach ((EGVAR(main,calibers) select _at) select 2);
                };
            } forEach (_facts select MAG_ACCEPTS);
        };

        if (_change != GVAR(countChange)) exitWith {};
    } forEach ("getNumber (_x >> 'scope') > 0" configClasses (configFile >> "CfgMagazines"));

    // Taken over unscheduled, in one go: settings changed while it counted make it out of date, and the next count is
    // already on its way (compat_ace XEH_preInit).
    [{
        params ["_change", "_key", "_used"];

        if (_change != GVAR(countChange)) exitWith {};

        GVAR(usedCalibers) = _used;
        uiNamespace setVariable [QGVAR(countKept), [_key, _used]];

        [] call FUNC(arsenalRefill);
    }, [_change, _key, _used]] call FUNC(nextFrame);
};

nil
