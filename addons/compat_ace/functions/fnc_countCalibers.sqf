#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * Counts which ammunition the loaded mods' magazines take, for the arsenal: loose rounds or belts, of which caliber and
 * kind. Thousands of classes, so in the background: it would be a noticeable hang on the arsenal's first opening.
 * Universal ammunition is there for the magazines nothing else fits, and a caliber the server lets a magazine take as
 * well ("also fits") in all its kinds. Once only: further calls do nothing, until a setting that decides which ammunition
 * loads changes (gmr_main_ammoChanged): then the next call counts again, and a count still running is thrown away.
 *
 * Arguments:
 * None
 *
 * Return Value:
 * None
 *
 * Example:
 * call gmr_compat_ace_fnc_countCalibers;
 *
 * Public: No
 */

if (GVAR(countingCalibers)) exitWith {};

GVAR(countingCalibers) = true;

[GVAR(countChange)] spawn {
    params ["_change"];

    private _used = createHashMapFromArray [["round:universal:basic", true], ["belt:universal:basic", true]];

    {
        private _facts = [configName _x] call EFUNC(main,magazineInfo);

        if (_facts select MAG_OK) then {
            private _kind = ["round", "belt"] select (_facts select MAG_BELT);

            // Basic ammunition fills any magazine of its caliber, so it is there as soon as one of its kinds is.
            {
                _used set [format ["%1:%2:%3", _kind, _facts select MAG_CALIBER, _x], true];
            } forEach ["basic", _facts select MAG_TYPE];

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

    // Settings changed while it counted: that count is out of date, the next call starts a new one.
    if (_change == GVAR(countChange)) then {
        GVAR(usedCalibers) = _used;
    };
};

nil
