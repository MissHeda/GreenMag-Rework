// GreenMag Rework - Ammunition: one category of its own, a setting per caliber. The names come from the calibers in the
// config alone, never from what is found at runtime, so every machine (server, clients, headless clients, the editor)
// has the same ones and the server's values reach them all. Registered here in preInit, as CBA wants it.

// Which ammunition loads, and which ACE Arsenal lists. It replaced "Only ammunition in use" (arsenalUsedCalibers).
[
    QGVAR(ammoMode), "LIST", [LLSTRING(Setting_AmmoMode), LLSTRING(Setting_AmmoMode_Desc)],
    CBA_SETTINGS_AMMO,
    [[0, 1], [LLSTRING(Setting_AmmoMode_Auto), LLSTRING(Setting_AmmoMode_OnOnly)], 0], 1, {call FUNC(ammoChanged)}
] call CBA_fnc_addSetting;

// Sorted by id, as configClasses gives them in the order the mods load. Universal ammunition keeps its own switch (Rules).
private _ammoCalibers = [];

{
    private _id = _x select 0;

    switch (true) do {
        case (_id == "universal"): {};
        // The id becomes part of a setting's name, in presets too: only lowercase letters, digits and underscores.
        case !(_id regexMatch "[a-z0-9_]+/"): {
            WARNING_1("Caliber %1 has no ammunition settings: its class name is not only lowercase letters, digits and underscores.",_id);
        };
        default {
            _ammoCalibers pushBack [_id, getText (configFile >> "gmr_calibers" >> _id >> "displayName")];
        };
    };
} forEach GVAR(calibers);

_ammoCalibers sort true;

{
    _x params ["_id", "_name"];

    if (_name isEqualTo "") then {
        _name = _id;
    };

    [
        format [QGVAR(ammo_%1), _id], "LIST", [_name, LLSTRING(Setting_Ammo_Desc)],
        CBA_SETTINGS_AMMO,
        [[AMMO_AUTO, AMMO_ON, AMMO_OFF], [LLSTRING(Setting_Ammo_Auto), LLSTRING(Setting_Ammo_On), LLSTRING(Setting_Ammo_Off)], 0], 1,
        {call FUNC(ammoChanged)}
    ] call CBA_fnc_addSetting;

    [
        format [QGVAR(ammoAlso_%1), _id], "EDITBOX", [format [LLSTRING(Setting_AmmoAlso), _name], LLSTRING(Setting_AmmoAlso_Desc)],
        CBA_SETTINGS_AMMO, "", 1, {call FUNC(ammoChanged)}
    ] call CBA_fnc_addSetting;
} forEach _ammoCalibers;
