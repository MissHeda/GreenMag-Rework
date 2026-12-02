#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * Ammunition was dropped on a row of a list: if that row is a magazine of its caliber that takes this kind of round
 * (fnc_loadRule), loading starts; loose rounds, stripper clips and packs go into magazines, belts into belt magazines. The list
 * only says the magazine's class, so its rounds come from the cargo, by its place among the rows of that class; when
 * that one is full, the fullest one with room takes its place. The inventory closes and loading starts at once, without
 * "Hold to load": the drop already was the choice. A drop that cannot load says why.
 *
 * Arguments:
 * 0: The list <CONTROL>
 * 1: The row dropped on <NUMBER>
 * 2: The dragged item <STRING>
 *
 * Return Value:
 * Whether loading starts <BOOL>
 *
 * Example:
 * [_list, 4, "gmr_round_556x45_basic"] call gmr_handling_fnc_dropOnMagazine;
 *
 * Public: No
 */

params [["_list", controlNull, [controlNull]], ["_row", -1, [0]], ["_item", "", [""]]];

private _class = _list lbData _row;
private _config = configFile >> "CfgMagazines" >> _class;
private _unit = PLAYER_UNIT;
private _container = switch (ctrlIDC _list) do {
    case IDC_LIST_UNIFORM: {uniformContainer _unit};
    case IDC_LIST_VEST: {vestContainer _unit};
    default {backpackContainer _unit};
};

// Rounds or clips dropped on a belt item go onto that belt.
if (!isClass _config) exitWith {
    if ((([_class] call EFUNC(main,itemInfo)) select ITEM_KIND) != "belt") exitWith {
        hintSilent LLSTRING(Hint_DropOnMagazine);
        PLAY_SOUND(denied);
        false
    };

    [_unit, _class, _item, _container] call FUNC(dropOnBelt)
};

EGVAR(main,preferContainer) = _container;
private _magazine = [_class] call EFUNC(main,magazineInfo);
private _facts = [_item] call EFUNC(main,itemInfo);
private _capacity = _magazine select MAG_CAPACITY;

private _isBelt = (_facts select ITEM_KIND) == "belt";
private _itemCaliber = _facts select ITEM_CALIBER;

// Ammunition the server turned off loads nowhere, whatever it was dropped on.
if (([_itemCaliber] call EFUNC(main,ammoState)) == AMMO_OFF) exitWith {
    hintSilent ([LLSTRING(Hint_AmmoDisabled), LLSTRING(Hint_UniversalOff)] select (_itemCaliber == "universal"));
    PLAY_SOUND(denied);
    false
};

// Its own caliber, universal ammunition, or a caliber the server lets it take as well.
private _fits = (_magazine select MAG_OK)
    && {_itemCaliber isNotEqualTo ""}
    && {_itemCaliber in ([_magazine select MAG_CALIBER, "universal"] + (_magazine select MAG_ACCEPTS))}
    && {_isBelt isEqualTo (_magazine select MAG_BELT)};

if (!_fits) exitWith {
    hintSilent LLSTRING(Hint_WrongAmmo);
    PLAY_SOUND(denied);
    false
};

private _rounds = ((magazinesAmmoCargo _container) select {(_x select 0) == _class}) apply {_x select 1};
private _place = 0;

for "_i" from 0 to (_row - 1) do {
    if ((_list lbData _i) == _class) then {
        _place = _place + 1;
    };
};

private _amount = _rounds param [_place, _capacity];

if (_amount >= _capacity) then {
    private _open = _rounds select {_x < _capacity};

    _open sort false;
    _amount = _open param [0, _capacity];
};

// Which magazine the drop took, for when it is not the one expected (the RPT).
INFO_7("Drop %1 on %2, row %3: number %4 of its kind in the list, rounds in the container %5, takes the one with %6 of %7.",_item,_class,_row,_place,_rounds,_amount,_capacity);

if (_amount >= _capacity) exitWith {
    hintSilent LLSTRING(Hint_MagazinesFull);
    PLAY_SOUND(denied);
    false
};

private _closed = false;
private _ammunition = [_facts select ITEM_ROUND, _facts select ITEM_BELT_TYPE] select _isBelt;

// What was dragged is what loads: loose rounds (and packs of them) only loose rounds, a clip or a carton of clips only
// rounds on clips. A carton of clips holds clips, so it loads their rounds.
private _from = ["loose", "clips"] select ((_facts select ITEM_KIND) == "clip");
private _inside = [_ammunition] call EFUNC(main,itemInfo);

if (!_isBelt && {(_inside select ITEM_KIND) == "clip"}) then {
    _ammunition = _inside select ITEM_ROUND;
    _from = "clips";
};

if (_isBelt) then {
    _from = "auto";
};

private _why = ([_class, _amount, _ammunition] call FUNC(loadRule)) select 1;

if (_why isNotEqualTo "") exitWith {
    hintSilent _why;
    PLAY_SOUND(denied);
    false
};

if ((_facts select ITEM_KIND) == "pack") then {
    if (EGVAR(main,packsMustOpen)) exitWith {
        _closed = true;
    };

    [_unit, _item, true] call FUNC(unpack);
};

if (_closed) exitWith {
    hintSilent LLSTRING(Hint_OpenPack);
    PLAY_SOUND(denied);
    false
};

PLAY_SOUND(drop_item);
closeDialog 0;

[
    {
        params ["_unit", "_class", "_amount", "_ammunition", "_from"];

        [_unit, "fill", _class, [_amount], _ammunition, _from, true] call FUNC(start);
    },
    [_unit, _class, _amount, _ammunition, _from]
] call CBA_fnc_execNextFrame;

true
