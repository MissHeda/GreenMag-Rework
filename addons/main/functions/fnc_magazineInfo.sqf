#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * What this mod knows about a magazine class, worked out once on first use. gmr_disabled = 1 in its config or a match
 * in the server's "Excluded magazines" leaves it alone (no fuel tanks or batteries to unload). A magazine's own gmr_* config entries
 * win, and the server's rules (fnc_parseAmmoRules) over those; otherwise the caliber is looked for in its class name, then its ammo's, then its description, and whether it
 * is a belt follows from its name and size. A caliber the server turned off (GreenMag Rework - Ammunition) counts as none:
 * the magazine then takes universal ammunition, or is left alone while that is off too and it takes no other caliber.
 * The server's "also fits" adds the calibers it takes besides its own.
 *
 * Arguments:
 * 0: Magazine class <STRING>
 *
 * Return Value:
 * Facts, see the MAG_* macros <ARRAY>
 *
 * Example:
 * ["30Rnd_556x45_Stanag"] call gmr_main_fnc_magazineInfo;
 *
 * Public: No
 */

params [["_class", "", [""]]];

private _key = toLowerANSI _class;
// The cache as it is now: if a setting starts it over meanwhile (the arsenal's count runs scheduled), what is worked out
// here goes into the old one and is not taken for new.
private _cache = GVAR(magazineCache);
private _known = _cache getOrDefault [_key, []];

if (_known isNotEqualTo []) exitWith {_known};

private _config = configFile >> "CfgMagazines" >> _class;
private _ammo = getText (_config >> "ammo");
private _ammoConfig = configFile >> "CfgAmmo" >> _ammo;
private _capacity = getNumber (_config >> "count");
private _simulation = toLowerANSI getText (_ammoConfig >> "simulation");

private _ok = isClass _config
    && {_capacity > 0}
    && {_simulation in ["shotbullet", "shotspread"]}
    && {(GVAR(excludedList) findIf {_x in _key}) < 0}
    && {getNumber (_config >> "gmr_disabled") != 1};

// Lowercase, without dots, commas and spaces: "Caliber: 5,56x45 mm" reads caliber:556x45mm.
private _fnc_clean = {((toLowerANSI _this) splitString ".,- ") joinString ""};
private _sources = [_class call _fnc_clean, _ammo call _fnc_clean, getText (_config >> "descriptionShort") call _fnc_clean];

// Looked at last: the names once more without underscores (csa38_7_92_250x reads 792250x), the display name, and the
// ammo's parent classes. Variants are still only read from the first two.
private _searchIn = +_sources;
_searchIn pushBack ((_sources select 0) splitString "_" joinString "");
_searchIn pushBack ((_sources select 1) splitString "_" joinString "");
_searchIn pushBack (getText (_config >> "displayName") call _fnc_clean);
_searchIn append ((configHierarchy _ammoConfig) apply {configName _x call _fnc_clean});

private _caliber = getText (_config >> "gmr_caliber");

if (_ok && {_caliber isEqualTo ""}) then {
    {
        private _text = _x;
        private _at = GVAR(calibers) findIf {((_x select 1) findIf {_x in _text}) >= 0};

        if (_at >= 0) exitWith {
            _caliber = (GVAR(calibers) select _at) select 0;
        };
    } forEach _searchIn;
};

private _ruleBelt = -1;

{
    if ((_x select 0) in _key) exitWith {
        _caliber = _x select 1;
        _ruleBelt = _x select 2;
    };
} forEach GVAR(ammoRuleList);

private _caliberAt = GVAR(calibers) findIf {(_x select 0) == _caliber};

// As the config spells it: items and settings name it so, and in and hashmaps tell case apart.
_caliber = if (_caliberAt < 0) then {""} else {(GVAR(calibers) select _caliberAt) select 0};

(call FUNC(ammoSettings)) params ["", "_ammoStates", "_ammoAlso"];

// Turned off by the server: as a magazine of no known caliber. Whether it is a belt is still told by its real caliber,
// and whether that caliber has belts at all (below).
private _named = _caliber;
private _disabled = "";

if (_caliber isNotEqualTo "" && {(_ammoStates getOrDefault [toLowerANSI _caliber, AMMO_ON]) == AMMO_OFF}) then {
    _disabled = _caliber;
    _caliber = "";
    _caliberAt = -1;
};

// Other calibers it takes as well (only those not turned off are in the list).
private _accepts = [];

{
    _x params ["_id", "_parts", "_magazines"];

    if (_id != _caliber && {_key in _magazines || {(_parts findIf {_x in _key}) >= 0}}) then {
        _accepts pushBack _id;
    };
} forEach _ammoAlso;

// Of a caliber turned off, with universal ammunition off too and no other caliber it takes: nothing can go in, left alone.
if (_disabled isNotEqualTo "" && {!GVAR(universalAmmo)} && {_accepts isEqualTo []}) then {
    _ok = false;
};

// The kind of round it really holds. Only the advanced system has its refills depend on it.
private _type = "basic";

if (_caliber isNotEqualTo "") then {
    private _variants = (GVAR(calibers) select _caliberAt) select 2;
    private _ids = _variants apply {_x select 0};
    // "_notracers" (RHS SmE belts) names a belt without tracers, so it must not read as "tracer". Only as a word of its
    // own: "cannon_tracer" stays a tracer.
    private _names = ((_sources select 0) + "|" + (_sources select 1)) regexReplace ["(^|[_|])no_?tracers?/g", "$1"];
    private _wanted = getText (_config >> "gmr_variant");

    if (_wanted isEqualTo "") then {
        private _at = _variants findIf {((_x select 1) findIf {_x in _names}) >= 0};

        _wanted = switch (true) do {
            case (_at >= 0): {(_variants select _at) select 0};
            case (getNumber (_ammoConfig >> "nvgOnly") == 1): {"irtracer"};
            case (getNumber (_config >> "tracersEvery") == 1): {"tracer"};
            default {"basic"};
        };
    };

    if (_wanted in _ids) then {
        _type = _wanted;
    };
};

private _variant = ["basic", _type] select GVAR(advancedAmmo);

// A belt: stated by the server's rules or its config, declared at runtime, or by its name and size.
private _belt = switch (true) do {
    case (_ruleBelt >= 0): {_ruleBelt == 1};
    case (isNumber (_config >> "gmr_belt")): {getNumber (_config >> "gmr_belt") == 1};
    default {
        _key in GVAR(registeredBelts)
        || {_capacity >= 130}
        // No rifle of a full-power caliber holds 100 rounds: those are machine gun belts (RHS M240, PKM, M1919).
        || {_capacity >= 100 && {_named in ["762x51", "762x54", "792x57", "762x63"]}}
        || {((["belt", "_box", "pouch", "_saw"]) findIf {_x in _key}) >= 0}
    };
};

// Only a caliber with belts can be refilled from them; a magazine of another one takes loose rounds. Its real caliber
// tells, also when the server turned it off: such a belt then takes universal belts, or the belts of a caliber it takes
// as well.
private _beltType = "";

if (_belt && {_named isNotEqualTo ""}) then {
    {
        if (isClass (configFile >> "CfgWeapons" >> format ["gmr_belt_%1_%2_1", _named, _x])) exitWith {
            _beltType = format ["gmr_belt_%1_%2_", _named, _x];
        };
    } forEach [_variant, "basic"];

    if (_beltType isEqualTo "") then {
        _belt = false;
    };

    if (_disabled isNotEqualTo "") then {
        _beltType = "";
    };
};

if (_belt && {!GVAR(beltsEnabled)}) then {
    _ok = false;
};

private _roundClass = format ["gmr_round_%1_%2", _caliber, _variant];

if (_caliber isEqualTo "" || {!isClass (configFile >> "CfgWeapons" >> _roundClass)}) then {
    _roundClass = "";
};

private _speedload = if (isNumber (_config >> "gmr_speedload")) then {
    getNumber (_config >> "gmr_speedload") == 1
} else {
    !_belt && {_capacity >= 5} && {_capacity <= 60}
};

private _facts = [];

_facts set [MAG_OK, _ok];
_facts set [MAG_CALIBER, _caliber];
_facts set [MAG_VARIANT, _variant];
_facts set [MAG_BELT, _belt];
_facts set [MAG_CAPACITY, _capacity];
_facts set [MAG_SPEEDLOAD, _speedload];
_facts set [MAG_ROUND, _roundClass];
_facts set [MAG_BELT_TYPE, _beltType];
_facts set [MAG_NAME, getText (_config >> "displayName")];
_facts set [MAG_PICTURE, getText (_config >> "picture")];
_facts set [MAG_TYPE, _type];
_facts set [MAG_ACCEPTS, _accepts];
_facts set [MAG_DISABLED, _disabled];

_cache set [_key, _facts];

_facts
