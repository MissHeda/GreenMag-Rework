// Settings are ordered by topic, and within a topic numbers, then switches, then lists, then text boxes.

private _timing = LLSTRING(Topic_Timing);
private _rules = LLSTRING(Topic_Rules);
private _magazines = LLSTRING(Topic_Magazines);
private _menu = LLSTRING(Topic_Menu);
private _arsenal = LLSTRING(Topic_Arsenal);
private _minigame = LLSTRING(Topic_Minigame);

// What a magazine or belt counts as and which ammunition loads depend on some of these (beltsEnabled, advancedAmmo,
// ammoRules, excludedMagazines, universalAmmo): their change scripts call fnc_ammoChanged, so what is known about
// magazines starts over and ACE Arsenal counts its calibers again.

// The most important one, above every topic: CBA puts the settings without a sub-category first.
[
    QGVAR(enabled), "CHECKBOX", [LLSTRING(Setting_Enabled), LLSTRING(Setting_Enabled_Desc)],
    CBA_SETTINGS_SERVER, true, 1
] call CBA_fnc_addSetting;

// ----- Server: timing -----
// Numbers
[
    QGVAR(timePerRound), "SLIDER", [LLSTRING(Setting_TimePerRound), LLSTRING(Setting_TimePerRound_Desc)],
    [CBA_SETTINGS_SERVER, _timing], [0.05, 3, 1, 2], 1
] call CBA_fnc_addSetting;

[
    QGVAR(beltTimeFactor), "SLIDER", [LLSTRING(Setting_BeltTimeFactor), LLSTRING(Setting_BeltTimeFactor_Desc)],
    [CBA_SETTINGS_SERVER, _timing], [0.1, 3, 1, 2], 1
] call CBA_fnc_addSetting;

[
    QGVAR(speedloaderFactor), "SLIDER", [LLSTRING(Setting_SpeedloaderFactor), LLSTRING(Setting_SpeedloaderFactor_Desc)],
    [CBA_SETTINGS_SERVER, _timing], [0.1, 1, 0.4, 2], 1
] call CBA_fnc_addSetting;

[
    QGVAR(speedloaderLooseFactor), "SLIDER", [LLSTRING(Setting_SpeedloaderLooseFactor), LLSTRING(Setting_SpeedloaderLooseFactor_Desc)],
    [CBA_SETTINGS_SERVER, _timing], [0.1, 1, 0.5, 2], 1
] call CBA_fnc_addSetting;

// Lists
[
    QGVAR(speedloaderMode), "LIST", [LLSTRING(Setting_SpeedloaderMode), LLSTRING(Setting_SpeedloaderMode_Desc)],
    [CBA_SETTINGS_SERVER, _timing],
    [[0, 1, 2], [LLSTRING(Setting_SpeedloaderMode_Clips), LLSTRING(Setting_SpeedloaderMode_Loose), LLSTRING(Setting_SpeedloaderMode_Both)], 2], 1
] call CBA_fnc_addSetting;

// ----- Server: rules -----
// Switches
[
    QGVAR(beltsEnabled), "CHECKBOX", [LLSTRING(Setting_BeltsEnabled), LLSTRING(Setting_BeltsEnabled_Desc)],
    [CBA_SETTINGS_SERVER, _rules], true, 1, {call FUNC(ammoChanged)}
] call CBA_fnc_addSetting;

[
    QGVAR(freeRefill), "CHECKBOX", [LLSTRING(Setting_FreeRefill), LLSTRING(Setting_FreeRefill_Desc)],
    [CBA_SETTINGS_SERVER, _rules], false, 1
] call CBA_fnc_addSetting;

[
    QGVAR(allowPacking), "CHECKBOX", [LLSTRING(Setting_AllowPacking), LLSTRING(Setting_AllowPacking_Desc)],
    [CBA_SETTINGS_SERVER, _rules], true, 1
] call CBA_fnc_addSetting;

[
    QGVAR(packsMustOpen), "CHECKBOX", [LLSTRING(Setting_PacksMustOpen), LLSTRING(Setting_PacksMustOpen_Desc)],
    [CBA_SETTINGS_SERVER, _rules], true, 1
] call CBA_fnc_addSetting;

[
    QGVAR(disableAceRepack), "CHECKBOX", [LLSTRING(Setting_DisableAceRepack), LLSTRING(Setting_DisableAceRepack_Desc)],
    [CBA_SETTINGS_SERVER, _rules], true, 1
] call CBA_fnc_addSetting;

[
    QGVAR(universalAmmo), "CHECKBOX", [LLSTRING(Setting_UniversalAmmo), LLSTRING(Setting_UniversalAmmo_Desc)],
    [CBA_SETTINGS_SERVER, _rules], true, 1, {call FUNC(ammoChanged)}
] call CBA_fnc_addSetting;

// Lists
[
    QGVAR(advancedAmmo), "LIST", [LLSTRING(Setting_AmmoSystem), LLSTRING(Setting_AmmoSystem_Desc)],
    [CBA_SETTINGS_SERVER, _rules],
    [[false, true], [LLSTRING(Setting_AmmoSystem_Simple), LLSTRING(Setting_AmmoSystem_Advanced)], 0], 1, {call FUNC(ammoChanged)}
] call CBA_fnc_addSetting;

// Text boxes
[
    QGVAR(ammoRules), "EDITBOX", [LLSTRING(Setting_AmmoRules), LLSTRING(Setting_AmmoRules_Desc)],
    [CBA_SETTINGS_SERVER, _rules], "", 1, {
        call FUNC(parseAmmoRules);
        call FUNC(ammoChanged);
    }
] call CBA_fnc_addSetting;

// Magazines that hold no rounds to take out: flamethrower tanks, batteries, energy cells. "flame" by default, as
// flamethrower tanks are named in every mod seen so far (Flamethrower, FlameProjector, flamefuel, Flamer).
[
    QGVAR(excludedMagazines), "EDITBOX", [LLSTRING(Setting_ExcludedMagazines), LLSTRING(Setting_ExcludedMagazines_Desc)],
    [CBA_SETTINGS_SERVER, _rules], "flame", 1, {
        params ["_value"];
        GVAR(excludedList) = ((_value splitString ",") apply {toLowerANSI trim _x}) select {_x isNotEqualTo ""};
        call FUNC(ammoChanged);
    }
] call CBA_fnc_addSetting;

// ----- Server: magazines -----
// Switches
[
    QGVAR(keepEmpties), "CHECKBOX", [LLSTRING(Setting_KeepEmpties), LLSTRING(Setting_KeepEmpties_Desc)],
    [CBA_SETTINGS_SERVER, _magazines], true, 1
] call CBA_fnc_addSetting;

[
    QGVAR(emptiesForAI), "CHECKBOX", [LLSTRING(Setting_EmptiesForAI), LLSTRING(Setting_EmptiesForAI_Desc)],
    [CBA_SETTINGS_SERVER, _magazines], false, 1
] call CBA_fnc_addSetting;

[
    QGVAR(reloadGuard), "CHECKBOX", [LLSTRING(Setting_ReloadGuard), LLSTRING(Setting_ReloadGuard_Desc)],
    [CBA_SETTINGS_SERVER, _magazines], true, 1
] call CBA_fnc_addSetting;

// Lists
[
    QGVAR(emptyContainer), "LIST", [LLSTRING(Setting_EmptyContainer), LLSTRING(Setting_EmptyContainer_Desc)],
    [CBA_SETTINGS_SERVER, _magazines],
    [
        [0, 1, 2, 3],
        [LLSTRING(Setting_Container_Auto), LLSTRING(Setting_Container_Uniform), LLSTRING(Setting_Container_Vest), LLSTRING(Setting_Container_Backpack)],
        0
    ], 1
] call CBA_fnc_addSetting;

// ----- Server: minigame -----
// Numbers
[
    QGVAR(gameRewardStart), "SLIDER", [LLSTRING(Setting_GameRewardStart), LLSTRING(Setting_GameRewardStart_Desc)],
    [CBA_SETTINGS_SERVER, _minigame], [2, 30, 5, 0], 1
] call CBA_fnc_addSetting;

[
    QGVAR(gameRewardStep), "SLIDER", [LLSTRING(Setting_GameRewardStep), LLSTRING(Setting_GameRewardStep_Desc)],
    [CBA_SETTINGS_SERVER, _minigame], [1, 10, 2, 0], 1
] call CBA_fnc_addSetting;

[
    QGVAR(gameRewardMaxRounds), "SLIDER", [LLSTRING(Setting_GameRewardMaxRounds), LLSTRING(Setting_GameRewardMaxRounds_Desc)],
    [CBA_SETTINGS_SERVER, _minigame], [1, 10, 3, 0], 1
] call CBA_fnc_addSetting;

[
    QGVAR(gameRewardJackpot), "SLIDER", [LLSTRING(Setting_GameRewardJackpot), LLSTRING(Setting_GameRewardJackpot_Desc)],
    [CBA_SETTINGS_SERVER, _minigame], [0, 50, 15, 0], 1
] call CBA_fnc_addSetting;

// Switches
[
    QGVAR(loadGame), "CHECKBOX", [LLSTRING(Setting_LoadGame), LLSTRING(Setting_LoadGame_Desc)],
    [CBA_SETTINGS_SERVER, _minigame], true, 1
] call CBA_fnc_addSetting;

[
    QGVAR(gameRewards), "CHECKBOX", [LLSTRING(Setting_GameRewards), LLSTRING(Setting_GameRewards_Desc)],
    [CBA_SETTINGS_SERVER, _minigame], true, 1
] call CBA_fnc_addSetting;

// Lists
[
    QGVAR(gameMustHit), "LIST", [LLSTRING(Setting_GameMustHit), LLSTRING(Setting_GameMustHit_Desc)],
    [CBA_SETTINGS_SERVER, _minigame],
    [[false, true], [LLSTRING(Setting_GameMustHit_No), LLSTRING(Setting_GameMustHit_Yes)], 0], 1
] call CBA_fnc_addSetting;

// ----- Server: what ACE Arsenal shows -----
// Switches
[
    QGVAR(arsenalBelts), "CHECKBOX", [LLSTRING(Setting_ArsenalBelts), LLSTRING(Setting_ArsenalBelts_Desc)],
    [CBA_SETTINGS_SERVER, _arsenal], true, 1
] call CBA_fnc_addSetting;

[
    QGVAR(arsenalPacks), "CHECKBOX", [LLSTRING(Setting_ArsenalPacks), LLSTRING(Setting_ArsenalPacks_Desc)],
    [CBA_SETTINGS_SERVER, _arsenal], true, 1
] call CBA_fnc_addSetting;

[
    QGVAR(arsenalRounds), "CHECKBOX", [LLSTRING(Setting_ArsenalRounds), LLSTRING(Setting_ArsenalRounds_Desc)],
    [CBA_SETTINGS_SERVER, _arsenal], false, 1
] call CBA_fnc_addSetting;

// ----- Client: menu -----
// Numbers
[
    QGVAR(maxMagazines), "SLIDER", [LLSTRING(Setting_MaxMagazines), LLSTRING(Setting_MaxMagazines_Desc)],
    [CBA_SETTINGS_CLIENT, _menu], [0, 10, 0, 0], 0
] call CBA_fnc_addSetting;

// Switches
[
    QGVAR(arsenalHighlight), "CHECKBOX", [LLSTRING(Setting_ArsenalHighlight), LLSTRING(Setting_ArsenalHighlight_Desc)],
    [CBA_SETTINGS_CLIENT, _menu], true, 0
] call CBA_fnc_addSetting;

[
    QGVAR(dragToLoad), "CHECKBOX", [LLSTRING(Setting_DragToLoad), LLSTRING(Setting_DragToLoad_Desc)],
    [CBA_SETTINGS_CLIENT, _menu], true, 0
] call CBA_fnc_addSetting;

[
    QGVAR(holdToLoad), "CHECKBOX", [LLSTRING(Setting_HoldToLoad), LLSTRING(Setting_HoldToLoad_Desc)],
    [CBA_SETTINGS_CLIENT, _menu], true, 0
] call CBA_fnc_addSetting;

[
    QGVAR(loadAnimation), "CHECKBOX", [LLSTRING(Setting_LoadAnimation), LLSTRING(Setting_LoadAnimation_Desc)],
    [CBA_SETTINGS_CLIENT, _menu], true, 0
] call CBA_fnc_addSetting;

[
    QGVAR(roundCounter), "CHECKBOX", [LLSTRING(Setting_RoundCounter), LLSTRING(Setting_RoundCounter_Desc)],
    [CBA_SETTINGS_CLIENT, _menu], true, 0
] call CBA_fnc_addSetting;

[
    QGVAR(sounds), "CHECKBOX", [LLSTRING(Setting_Sounds), LLSTRING(Setting_Sounds_Desc)],
    [CBA_SETTINGS_CLIENT, _menu], true, 0
] call CBA_fnc_addSetting;

[
    QGVAR(guardNotice), "CHECKBOX", [LLSTRING(Setting_GuardNotice), LLSTRING(Setting_GuardNotice_Desc)],
    [CBA_SETTINGS_CLIENT, _menu], false, 0
] call CBA_fnc_addSetting;

// Lists
[
    QGVAR(loadDisplay), "LIST", [LLSTRING(Setting_LoadDisplay), LLSTRING(Setting_LoadDisplay_Desc)],
    [CBA_SETTINGS_CLIENT, _menu],
    [[0, 1], [LLSTRING(Setting_LoadDisplay_Panel), LLSTRING(Setting_LoadDisplay_Classic)], 0], 0
] call CBA_fnc_addSetting;
