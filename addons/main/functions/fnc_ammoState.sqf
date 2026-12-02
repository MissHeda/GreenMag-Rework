#include "..\script_component.hpp"
/*
 * Author: Miss Heda
 * What the server allows of a caliber (GreenMag Rework - Ammunition): Auto, it loads and ACE Arsenal lists it while a
 * magazine of the loaded mods takes it; On, it loads and is always listed; Off, it neither loads nor is listed. Universal
 * ammunition is on or off by its own setting. No caliber (the mod's tools) counts as on.
 *
 * Arguments:
 * 0: Caliber <STRING>
 *
 * Return Value:
 * AMMO_AUTO, AMMO_ON or AMMO_OFF <NUMBER>
 *
 * Example:
 * ["556x45"] call gmr_main_fnc_ammoState;
 *
 * Public: No
 */

params [["_caliber", "", [""]]];

if (_caliber isEqualTo "") exitWith {AMMO_ON};

((call FUNC(ammoSettings)) select 1) getOrDefault [toLowerANSI _caliber, AMMO_ON]
