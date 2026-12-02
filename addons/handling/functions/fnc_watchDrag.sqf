#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * Every frame while the inventory is open: notes the ammunition the left button goes down on, and when it comes up over
 * another row of the same list, hands it to fnc_dropOnMagazine. The dragged row is the one the list itself selects on
 * the click, read a frame later so the list has done it. The row dropped on comes from the cursor's position
 * (fnc_listRowAt), shifted by as many rows as the position was off on the click, so a list drawn a little differently
 * from the vanilla one still hits the right row near where the drag began. A press the position puts past the last row
 * only drags when it selected that row itself: on the empty space below the rows the list keeps an older selection,
 * which must not be dragged. A drag that cannot load says so; a plain
 * click, and a drop on another list (the game moves the item there) or outside the lists, stay quiet.
 *
 * Arguments:
 * Per-frame handler arguments, unused
 *
 * Return Value:
 * None
 *
 * Example:
 * [] call gmr_handling_fnc_watchDrag;
 *
 * Public: No
 */

private _display = uiNamespace getVariable [QGVAR(dragDisplay), displayNull];

if (isNull _display) exitWith {
    [GVAR(dragWatch)] call CBA_fnc_removePerFrameHandler;
    GVAR(dragWatch) = -1;
};

if (!EGVAR(main,dragToLoad) || {!EGVAR(main,enabled)}) exitWith {};

private _down = inputMouse 0 > 0;
private _changed = _down isNotEqualTo GVAR(dragDown);

GVAR(dragDown) = _down;

// While the button is up: the row each list has selected, so that a press can tell whether it selected one itself. Read
// before the press, as the list may already have changed it in the frame the press is seen.
if (!_down) then {
    GVAR(dragSelected) = [IDC_LIST_UNIFORM, IDC_LIST_VEST, IDC_LIST_BACKPACK] apply {
        private _list = _display displayCtrl _x;

        if (isNull _list) then {-1} else {lbCurSel _list}
    };
};

GVAR(dragStart) params [
    ["_startList", controlNull], ["_startByPosition", -1], ["_startMouse", [0, 0]], ["_downFrame", -1], ["_startRow", -1],
    ["_item", ""], ["_selectedBefore", -1]
];

// The button stays as it was, and what is dragged is known already, or nothing is.
if (!_changed && {!_down || {isNull _startList} || {_startRow >= 0}}) exitWith {};

if (_down && {_changed}) exitWith {
    GVAR(dragStart) = [];

    private _mouse = getMousePosition;

    ([_display, _mouse] call FUNC(listRowAt)) params ["_list", "", "_byPosition"];

    if (!isNull _list) then {
        private _at = [IDC_LIST_UNIFORM, IDC_LIST_VEST, IDC_LIST_BACKPACK] find ctrlIDC _list;
        private _before = GVAR(dragSelected) param [_at max 0, -1];

        GVAR(dragStart) = [_list, _byPosition, _mouse, diag_frameNo, -1, "", _before];
    };
};

// The row the list selected on the click is the dragged one. A click below the last row may leave an older row
// selected, so a press the position puts well past the end drags nothing, and one just past it only a row it selected.
private _fnc_resolve = {
    private _row = lbCurSel _startList;
    private _size = lbSize _startList;

    if (
        _row < 0
        || {_startByPosition >= _size + DRAG_PAST_END}
        || {_startByPosition >= _size && {_row == _selectedBefore}}
    ) exitWith {
        // A press on a list that drags nothing, for when a drag does nothing (the RPT).
        INFO_3("Drag start ignored: selected row %1, row by position %2 of %3.",_row,_startByPosition,_size);
        GVAR(dragStart) = [];
    };

    private _class = _startList lbData _row;

    if (toLowerANSI _class find "gmr_" != 0 || {!((([_class] call EFUNC(main,itemInfo)) select ITEM_KIND) in ["round", "clip", "pack", "belt"])}) exitWith {
        GVAR(dragStart) = [];
    };

    _startRow = _row;
    _item = _class;
    GVAR(dragStart) set [4, _row];
    GVAR(dragStart) set [5, _class];
};

// Still held: a frame after the click, the list has selected its row.
if (_down) exitWith {
    if (diag_frameNo > _downFrame) then {
        call _fnc_resolve;
    };
};

// Let go.
if (isNull _startList) exitWith {};

if (_startRow < 0) then {
    call _fnc_resolve;
};

GVAR(dragStart) = [];

if (_item isEqualTo "") exitWith {};

private _mouse = getMousePosition;

([_display, _mouse] call FUNC(listRowAt)) params ["_list", "", "_byPosition"];

// Over another list or none: the game moves the item itself, or nothing happens.
if (_list isNotEqualTo _startList) exitWith {};

// A click, not a drag.
if (_mouse distance2D _startMouse < DRAG_MIN_MOVE * INVENTORY_ROW_HEIGHT) exitWith {};

// The row by position, off by as many rows as the click was.
private _row = _byPosition + _startRow - _startByPosition;
private _size = lbSize _list;
private _idc = ctrlIDC _list;

// Where the drag went, for when a drop does not do what it should (the RPT).
INFO_6("Drag in list %1: from row %2 (by position %3) to row %4 (by position %5) of %6.",_idc,_startRow,_startByPosition,_row,_byPosition,_size);

// Back on its own row: a drag that went half a row up or down meant another one, which the position missed; less was
// a slipped click.
if (_row == _startRow) exitWith {
    if (abs ((_mouse select 1) - (_startMouse select 1)) >= DRAG_ROW_MOVE * INVENTORY_ROW_HEIGHT) then {
        hintSilent LLSTRING(Hint_DropOnMagazine);
        PLAY_SOUND(denied);
    };
};

if (_row < 0 || {_row >= _size}) exitWith {
    hintSilent LLSTRING(Hint_DropOnMagazine);
    PLAY_SOUND(denied);
};

[_list, _row, _item] call FUNC(dropOnMagazine);

nil
