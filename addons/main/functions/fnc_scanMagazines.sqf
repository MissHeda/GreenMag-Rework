#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * Looks through every magazine of the loaded mods and lists the ones that fire bullets but have no caliber this mod
 * recognises. Where another, recognised magazine fires the same ammo, its caliber is suggested. The result is a ready
 * "Ammo rules" line: written to the RPT, and in singleplayer or on the host also copied to the clipboard, to paste into
 * the server setting.
 * Also writes to the RPT, for each caliber ACE Arsenal counts as in use (gmr_compat_ace_fnc_countCalibers, same test),
 * the first magazine that made it so and how it got that caliber: from its config (gmr_caliber), from the Ammo rules,
 * from "also fits", or by a name part of the caliber found in its names (then the part), which is where a magazine of
 * another era can be taken for one of the Second World War.
 *
 * Arguments:
 * None
 *
 * Return Value:
 * [ammo rules with a suggestion <STRING>, magazines without one <ARRAY of STRING>] <ARRAY>
 *
 * Example:
 * call gmr_main_fnc_scanMagazines;
 *
 * Public: Yes
 */

private _bullets = [];

{
    private _class = configName _x;
    private _ammoConfig = configFile >> "CfgAmmo" >> getText (_x >> "ammo");

    if (
        getNumber (_x >> "scope") >= 1
        && {getNumber (_x >> "count") > 0}
        && {(toLowerANSI _class select [0, 4]) != "gmr_"}
        && {getNumber (_x >> "gmr_disabled") != 1}
        && {private _key = toLowerANSI _class; (GVAR(excludedList) findIf {_x in _key}) < 0}
        && {(toLowerANSI getText (_ammoConfig >> "simulation")) in ["shotbullet", "shotspread"]}
    ) then {
        // A caliber the server turned off still counts as the magazine's: it is known, only not loaded.
        private _facts = [_class] call FUNC(magazineInfo);
        private _caliber = [_facts select MAG_CALIBER, _facts select MAG_DISABLED] select ((_facts select MAG_DISABLED) isNotEqualTo "");

        _bullets pushBack [_class, toLowerANSI getText (_x >> "ammo"), _caliber];
    };
} forEach ("true" configClasses (configFile >> "CfgMagazines"));

// The caliber recognised magazines give each ammo class.
private _byAmmo = createHashMap;

{
    _x params ["", "_ammo", "_caliber"];

    if (_caliber isNotEqualTo "" && {_caliber != "universal"}) then {
        _byAmmo set [_ammo, _caliber, true];
    };
} forEach _bullets;

private _rules = [];
private _unknown = [];
private _lines = [];

{
    _x params ["_class", "_ammo", "_caliber"];

    if (_caliber isEqualTo "") then {
        private _guess = _byAmmo getOrDefault [_ammo, ""];
        private _source = configSourceMod (configFile >> "CfgMagazines" >> _class);

        if (_guess isEqualTo "") then {
            _unknown pushBack _class;
            _lines pushBack format ["    %1: ?   (ammo %2, mod %3)", _class, _ammo, _source];
        } else {
            _rules pushBack format ["%1: %2", _class, _guess];
            _lines pushBack format ["    %1: %2   (same ammo as a known magazine, mod %3)", _class, _guess, _source];
        };
    };
} forEach _bullets;

private _ruleText = _rules joinString ", ";

INFO_3("Magazine scan: %1 magazines fire bullets, %2 without a caliber, %3 of them with a suggestion.",count _bullets,count _rules + count _unknown,count _rules);
{diag_log text _x} forEach _lines;
diag_log text "Ammo rules line:";
diag_log text _ruleText;

// Which magazine made each caliber count as in use, the way ACE Arsenal counts them.
private _fnc_clean = {((toLowerANSI _this) splitString ".,- ") joinString ""};
private _firstUse = createHashMap;

{
    private _class = configName _x;
    private _facts = [_class] call FUNC(magazineInfo);

    if (_facts select MAG_OK) then {
        private _caliber = _facts select MAG_CALIBER;

        if (_caliber isNotEqualTo "" && {!(_caliber in _firstUse)}) then {
            private _key = toLowerANSI _class;
            private _ammoConfig = configFile >> "CfgAmmo" >> getText (_x >> "ammo");
            private _how = switch (true) do {
                case ((GVAR(ammoRuleList) findIf {(_x select 0) in _key}) >= 0): {"Ammo rules"};
                case (getText (_x >> "gmr_caliber") isNotEqualTo ""): {"gmr_caliber"};
                default {
                    // The same names fnc_magazineInfo looks in, with and without underscores.
                    private _texts = [_class, getText (_x >> "ammo"), getText (_x >> "descriptionShort"), getText (_x >> "displayName")]
                        + ((configHierarchy _ammoConfig) apply {configName _x});
                    _texts = _texts apply {_x call _fnc_clean};
                    _texts append (_texts apply {(_x splitString "_") joinString ""});

                    private _at = GVAR(calibers) findIf {(_x select 0) == _caliber};
                    private _tokens = if (_at < 0) then {[]} else {(GVAR(calibers) select _at) select 1};
                    private _token = _tokens findIf {private _part = _x; (_texts findIf {_part in _x}) >= 0};

                    format ["name part ""%1""", if (_token < 0) then {"?"} else {_tokens select _token}]
                };
            };

            _firstUse set [_caliber, format ["%1: %2   (ammo %3, mod %4, by %5)", _caliber, _class, getText (_x >> "ammo"), configSourceMod _x, _how]];
        };

        {
            if !(_x in _firstUse) then {
                _firstUse set [_x, format ["%1: %2   (mod %3, by also fits)", _x, _class, configSourceMod (configFile >> "CfgMagazines" >> _class)]];
            };
        } forEach (_facts select MAG_ACCEPTS);
    };
} forEach ("getNumber (_x >> 'scope') > 0" configClasses (configFile >> "CfgMagazines"));

private _usedCalibers = keys _firstUse;
_usedCalibers sort true;

diag_log text format ["Calibers in use (%1), each with the first magazine that uses it:", count _usedCalibers];
{diag_log text ("    " + (_firstUse get _x))} forEach _usedCalibers;

private _copied = false;

if (isServer) then {
    private _clip = _ruleText;

    if (_unknown isNotEqualTo []) then {
        _clip = _clip + endl + endl + "// No suggestion, set a caliber from addons/items/cfg/calibers.hpp:" + endl
            + ((_unknown apply {format ["%1: ?", _x]}) joinString endl);
    };

    copyToClipboard _clip;
    _copied = true;
};

if (hasInterface) then {
    hint format [
        LLSTRING(Scan_Result),
        count _bullets,
        count _rules + count _unknown,
        count _rules,
        [LLSTRING(Scan_ToRpt), LLSTRING(Scan_ToClipboard)] select _copied
    ];
};

[_ruleText, _unknown]
