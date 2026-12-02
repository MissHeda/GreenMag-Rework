#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * What a magazine is refilled from when nothing was chosen (the menus). Loose rounds and rounds on stripper clips count
 * alike. Its own kind of round if the unit has any, else whichever kind of the same caliber it has most of that the
 * magazines take (fnc_loadRule). Universal ammunition (setting) when there is none of the caliber, or when it holds more
 * than the caliber does while that is too little to fill the magazines. For a belt magazine, the same among the belts.
 * When nothing loadable is carried but a sealed pack or a carton of clips of it is, that pack is named. Calibers the
 * server lets the magazine take as well ("also fits") count as its own; ammunition it turned off counts as none.
 *
 * Arguments:
 * 0: Unit <OBJECT>
 * 1: Magazine class <STRING>
 * 2: The rounds of each magazine to refill; [] takes any amount and any kind of the caliber (optional, default: []) <ARRAY>
 *
 * Return Value:
 * [Round class or belt type, "" when nothing loadable is carried,
 *  a pack or carton of clips that would give some, else "",
 *  reason in words when nothing loadable is carried, else ""] <ARRAY>
 *
 * Example:
 * [player, "30Rnd_556x45_Stanag", [12]] call gmr_handling_fnc_ammoSource;
 *
 * Public: No
 */

params [["_unit", objNull, [objNull]], ["_class", "", [""]], ["_amounts", [], [[]]]];

private _magazine = [_class] call EFUNC(main,magazineInfo);
private _belt = _magazine select MAG_BELT;
private _caliber = _magazine select MAG_CALIBER;
// Its own caliber and those it takes as well; none of them is turned off (fnc_magazineInfo).
private _calibers = ([_caliber] + (_magazine select MAG_ACCEPTS)) select {_x isNotEqualTo ""};
// Its own caliber when the server turned it off, to say so when that is all the unit carries.
private _disabled = _magazine select MAG_DISABLED;
private _disabledCarried = false;
private _capacity = _magazine select MAG_CAPACITY;
private _own = [_magazine select MAG_ROUND, _magazine select MAG_BELT_TYPE] select _belt;
private _universal = [UNIVERSAL_ROUND, UNIVERSAL_BELT] select _belt;
private _universalOn = EGVAR(main,universalAmmo);
private _found = createHashMap;
private _universalRounds = 0;
private _universalCarried = false;
private _pack = "";
private _packOwn = false;
private _need = 0;

{_need = _need + (_capacity - _x)} forEach _amounts;

// Whether at least one of the magazines takes this kind (fnc_loadRule); with no magazines named, any kind does.
private _fnc_usable = {
    params ["_ammunition"];

    _amounts isEqualTo [] || {_amounts findIf {(([_class, _x, _ammunition] call FUNC(loadRule)) select 0) isNotEqualTo ""} >= 0}
};

{
    private _facts = [_x] call EFUNC(main,itemInfo);
    private _kind = _facts select ITEM_KIND;
    private _itemCaliber = _facts select ITEM_CALIBER;

    if (_itemCaliber == "universal") then {
        _universalCarried = true;
    };

    if (_disabled isNotEqualTo "" && {_itemCaliber == _disabled}) then {
        _disabledCarried = true;
    };

    // Rounds on stripper clips count as their kind of round, universal ones as universal ammunition.
    if (!_belt && {_kind == "clip"}) then {
        private _key = _facts select ITEM_ROUND;
        private _rounds = _y * (_facts select ITEM_ROUNDS);

        if (_key == _universal) then {
            _universalRounds = _universalRounds + _rounds;
        } else {
            if (_itemCaliber in _calibers) then {
                _found set [_key, (_found getOrDefault [_key, 0]) + _rounds];
            };
        };
    };

    if (_kind == (["round", "belt"] select _belt)) then {
        private _key = [_x, _facts select ITEM_BELT_TYPE] select _belt;
        private _rounds = [_y, _y * (_facts select ITEM_ROUNDS)] select _belt;

        if (_key == _universal) then {
            _universalRounds = _universalRounds + _rounds;
        } else {
            if (_itemCaliber in _calibers) then {
                _found set [_key, (_found getOrDefault [_key, 0]) + _rounds];
            };
        };
    };

    // A sealed pack or a carton of clips: what is inside, the rounds on the clips for a carton. One of the magazine's
    // own kind of round comes first.
    if (!_belt && {_kind == "pack"} && {!_packOwn}) then {
        private _round = _facts select ITEM_ROUND;
        private _inside = [_round] call EFUNC(main,itemInfo);

        if ((_inside select ITEM_KIND) == "clip") then {
            _round = _inside select ITEM_ROUND;
        };

        if (
            (_round == _universal && {_universalOn})
            || {_itemCaliber in _calibers && {_round != _universal} && {[_round] call _fnc_usable}}
        ) then {
            if (_pack isEqualTo "" || {_round == _own}) then {
                _pack = _x;
                _packOwn = _round == _own;
            };
        };
    };
} forEach ([_unit] call EFUNC(main,itemCounts));

if (!_universalOn) then {
    _universalRounds = 0;
};

// Its own kind first, else the kind of the caliber there is most of that goes in.
private _best = "";
private _most = 0;

if (_own in _found) then {
    _best = _own;
    _most = _found get _own;
} else {
    {
        if (_y > _most && {[_x] call _fnc_usable}) then {
            _best = _x;
            _most = _y;
        };
    } forEach _found;
};

// Universal ammunition when there is none of the caliber that goes in, or when the caliber is too little and universal
// is more.
if (_universalRounds > 0 && {_best isEqualTo "" || {_most < _need && {_universalRounds > _most}}}) exitWith {[_universal, "", ""]};

if (_best isNotEqualTo "") exitWith {[_best, "", ""]};

// Only kinds no magazine takes: the one there is most of, so that fnc_loadRule says why.
{
    if (_y > _most) then {
        _best = _x;
        _most = _y;
    };
} forEach _found;

if (_best isNotEqualTo "") exitWith {[_best, "", ""]};

if (_pack isNotEqualTo "") exitWith {["", _pack, ""]};

private _why = switch (true) do {
    case (_disabledCarried): {LLSTRING(Hint_AmmoDisabled)};
    case (_universalCarried && {!_universalOn}): {LLSTRING(Hint_UniversalOff)};
    default {LLSTRING(Hint_NoAmmo)};
};

["", "", _why]
