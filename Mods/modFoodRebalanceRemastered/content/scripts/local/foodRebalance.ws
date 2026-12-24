/***********************************************************************/
/**  Food Rebalance (Remastered 5.0)
/**
/**  Script side of the food tiers. Annotations only; no vanilla effect
/**  script is replaced.
/**
/**   - Food (WellFed) heals only out of combat. In combat the effect uses
/**     the ability's vitalityCombatRegen (none in the shipped XML = 0).
/**   - Gourmet (perk_41) ADDS 300 s per level to the meal duration instead
/**     of replacing it (vanilla sets duration = 300 * level, which would
/**     cut 20-60 min meals down to 5-15 min).
/**   - Eating a higher tier over a lower one refreshes the regen value
/**     (vanilla CumulateWith swaps the ability but keeps the old value).
/**   - Drinks (WellHydrated) compare tiers like food does: a weaker drink
/**     is denied by the default rules; ConsumeItem removes the old buff first
/**     so any food/drink eaten at any time fully replaces the active buff.
/**   - Dumplings enchantment (Runeword 6) bonus is a menu setting
/**     (100-400 %, vanilla 400 %). Applies to regen and duration, like vanilla.
/***********************************************************************/

// ---------------------------------------------------------------------
//  Settings (Options > Mods > Food Rebalance)
// ---------------------------------------------------------------------

// Menu groups: Options > Mods > Food Rebalance > General / Food / Drinks
function FR_Group(varName : name) : name
{
	var s : string;

	s = NameToString(varName);
	if(StrBeginsWith(s, "FRFood"))
		return 'FoodRebalanceFood';
	if(StrBeginsWith(s, "FRDrink"))
		return 'FoodRebalanceDrinks';
	return 'FoodRebalance';
}

// A slider the menu has never saved reads as "" or 0, which is outside every
// range below, so an empty or out-of-range value means "use the default".
function FR_CfgFloat(varName : name, defValue : string, lo : float, hi : float) : float
{
	var s : string;
	var v : float;

	s = theGame.GetInGameConfigWrapper().GetVarValue(FR_Group(varName), varName);
	v = StringToFloat(s, -1.f);
	if(s == "" || v < lo || v > hi)
		return StringToFloat(defValue);
	return v;
}

function FR_InitNum(cfg : CInGameConfigWrapper, varName : name, defValue : string, lo : float, hi : float) : bool
{
	var s : string;
	var v : float;

	s = cfg.GetVarValue(FR_Group(varName), varName);
	v = StringToFloat(s, -1.f);
	if(s == "" || v < lo || v > hi)
	{
		cfg.SetVarValue(FR_Group(varName), varName, defValue);
		return true;
	}
	return false;
}

// Write defaults for values the menu has never saved, so it shows the real numbers.
// Called on spawn and when the menu builds our group (main menu too).
function FR_InitDefaults()
{
	var cfg : CInGameConfigWrapper;
	var changed, fresh : bool;

	cfg = theGame.GetInGameConfigWrapper();

	// The Dumplings slider (100-400) can't read 0, so "unsaved" is certain there: a fresh config.
	// The % sliders accept 0 (1.78), so on a fresh config they are written unconditionally.
	fresh = FR_InitNum(cfg, 'FRDumplingsBonus', "400", 100.f, 400.f);
	if(fresh) changed = true;
	if(cfg.GetVarValue('FoodRebalance', 'FRDrunkenness') == "")
	{
		cfg.SetVarValue('FoodRebalance', 'FRDrunkenness', "true");
		changed = true;
	}
	if(FR_InitNum(cfg, 'FRFoodDur1', "10", 1.f, 60.f)) changed = true;
	if(FR_InitNum(cfg, 'FRFoodDur2', "20", 1.f, 60.f)) changed = true;
	if(FR_InitNum(cfg, 'FRFoodDur3', "30", 1.f, 60.f)) changed = true;
	if(FR_InitNum(cfg, 'FRFoodDur4', "60", 1.f, 60.f)) changed = true;
	if(FR_InitNum(cfg, 'FRDrinkDur1', "10", 1.f, 60.f)) changed = true;
	if(FR_InitNum(cfg, 'FRDrinkDur2', "20", 1.f, 60.f)) changed = true;
	if(FR_InitNum(cfg, 'FRDrinkDur3', "30", 1.f, 60.f)) changed = true;
	if(FR_InitNum(cfg, 'FRDrinkDur4', "60", 1.f, 60.f)) changed = true;
	if(FR_InitNum(cfg, 'FRGourmetMin', "5", 1.f, 20.f)) changed = true;
	if(fresh)
	{
		cfg.SetVarValue('FoodRebalanceFood', 'FRFoodHP', "100");
		cfg.SetVarValue('FoodRebalanceFood', 'FRFoodRegen', "100");
		cfg.SetVarValue('FoodRebalanceDrinks', 'FRDrinkStamina', "100");
		cfg.SetVarValue('FoodRebalanceDrinks', 'FRDrinkRegen', "100");
	}
	if(FR_InitNum(cfg, 'FRFoodHP', "100", 0.f, 200.f)) changed = true;
	if(FR_InitNum(cfg, 'FRFoodRegen', "100", 0.f, 200.f)) changed = true;
	if(FR_InitNum(cfg, 'FRDrinkStamina', "100", 0.f, 200.f)) changed = true;
	if(FR_InitNum(cfg, 'FRDrinkRegen', "100", 0.f, 200.f)) changed = true;
	if(cfg.GetVarValue('FoodRebalance', 'FRWeightOn') == "")
	{
		cfg.SetVarValue('FoodRebalance', 'FRWeightOn', "false");
		changed = true;
	}
	if(FR_InitNum(cfg, 'FRWeightMult', "100", 10.f, 300.f)) changed = true;
	if(cfg.GetVarValue('FoodRebalance', 'FRMeditationHeal') == "")
	{
		cfg.SetVarValue('FoodRebalance', 'FRMeditationHeal', "true");
		changed = true;
	}
	if(cfg.GetVarValue('FoodRebalanceFood', 'FRFoodCombatHeal') == "")
	{
		cfg.SetVarValue('FoodRebalanceFood', 'FRFoodCombatHeal', "false");
		changed = true;
	}

	if(changed)
		theGame.SaveUserSettings();
}

// Dumplings bonus as a fraction: 4.0 = +400 % (vanilla), 1.0 = +100 % (pre-4.0)
function FR_DumplingsBonus() : float
{
	return FR_CfgFloat('FRDumplingsBonus', "400", 100.f, 400.f) / 100.f;
}

// Buff duration in minutes for a tier (menu sliders; defaults = mod design)
function FR_TierMinutes(isFood : bool, level : int) : float
{
	if(isFood)
	{
		if(level <= 1) return FR_CfgFloat('FRFoodDur1', "10", 1.f, 60.f);
		if(level == 2) return FR_CfgFloat('FRFoodDur2', "20", 1.f, 60.f);
		if(level == 3) return FR_CfgFloat('FRFoodDur3', "30", 1.f, 60.f);
		return FR_CfgFloat('FRFoodDur4', "60", 1.f, 60.f);
	}
	if(level <= 1) return FR_CfgFloat('FRDrinkDur1', "10", 1.f, 60.f);
	if(level == 2) return FR_CfgFloat('FRDrinkDur2', "20", 1.f, 60.f);
	if(level == 3) return FR_CfgFloat('FRDrinkDur3', "30", 1.f, 60.f);
	return FR_CfgFloat('FRDrinkDur4', "60", 1.f, 60.f);
}

// Gourmet perk: minutes added per perk level (vanilla 5 -> 5/10/15)
function FR_GourmetMinutes() : float
{
	return FR_CfgFloat('FRGourmetMin', "5", 1.f, 20.f);
}

// Stat strength sliders, 0-200 % of the mod's values (tier ratios stay; 0 = that bonus off)
function FR_FoodHPPct() : float			{ return FR_CfgFloat('FRFoodHP', "100", 0.f, 200.f) / 100.f; }
function FR_FoodRegenPct() : float		{ return FR_CfgFloat('FRFoodRegen', "100", 0.f, 200.f) / 100.f; }
function FR_DrinkStaminaPct() : float	{ return FR_CfgFloat('FRDrinkStamina', "100", 0.f, 200.f) / 100.f; }
function FR_DrinkRegenPct() : float		{ return FR_CfgFloat('FRDrinkRegen', "100", 0.f, 200.f) / 100.f; }

// On (default) = vanilla: meditation restores Vitality on the difficulties where vanilla does it
// (not on Blood and Broken Bones / Death March). Off = meditation never restores Vitality.
function FR_MeditationHeals() : bool
{
	return theGame.GetInGameConfigWrapper().GetVarValue('FoodRebalance', 'FRMeditationHeal') != "false";
}

// Food and drink weight (1.78). Vanilla GetItemEncumbrance returns 0 for food, alcohol, alchemy
// items and books whatever their XML weight. With the option on, food and drinks weigh their XML
// weight like other items (x0.5, as vanilla does for misc items) times the menu %. The vanilla
// "Weightless items" accessibility option still wins (IsItemEncumbranceItem).
function FR_WeightOn() : bool
{
	return theGame.GetInGameConfigWrapper().GetVarValue('FoodRebalance', 'FRWeightOn') == "true";
}

function FR_WeightMult() : float
{
	return FR_CfgFloat('FRWeightMult', "100", 10.f, 300.f) / 100.f;
}

@wrapMethod(CInventoryComponent) function GetItemEncumbrance(item : SItemUniqueId) : float
{
	var w : float;

	w = wrappedMethod(item);
	if(w == 0.f && FR_WeightOn() && IsItemFood(item) && IsItemEncumbranceItem(item))
		w = 0.01f + GetItemWeight(item) * GetItemQuantity(item) * 0.5f * FR_WeightMult();
	return w;
}

@wrapMethod(W3PlayerWitcher) function MeditationRestoring(simulatedTime : float)
{
	var hp : float;

	hp = GetStat(BCS_Vitality);
	wrappedMethod(simulatedTime);
	if(!FR_MeditationHeals() && GetStat(BCS_Vitality) > hp)
		ForceSetStat(BCS_Vitality, hp);
}

// Off (default) = the mod's design: food heals only out of combat
function FR_FoodCombatHeal() : bool
{
	return theGame.GetInGameConfigWrapper().GetVarValue('FoodRebalanceFood', 'FRFoodCombatHeal') == "true";
}

// Drunkenness (blurry screen) after alcohol: on = vanilla, off = no blur (toxicity stays)
function FR_DrunkEnabled() : bool
{
	return theGame.GetInGameConfigWrapper().GetVarValue('FoodRebalance', 'FRDrunkenness') != "false";
}

// Bonus vanilla code just applied (read from the same data vanilla reads)
function FR_DumplingsVanillaBonus() : float
{
	var min, max : SAbilityAttributeValue;

	theGame.GetDefinitionsManager().GetAbilityAttributeValue('Runeword 6 _Stats', 'runeword6_duration_bonus', min, max);
	return min.valueMultiplicative;
}

// Factor that turns the vanilla Dumplings multiplier into ours
function FR_DumplingsRescale(vanillaBonus : float) : float
{
	if(1.f + vanillaBonus <= 0.f)
		return 1.f;

	return (1.f + FR_DumplingsBonus()) / (1.f + vanillaBonus);
}

function FR_HasDumplings() : bool
{
	var witcher : W3PlayerWitcher;

	witcher = GetWitcherPlayer();
	if(!witcher)
		return false;

	return witcher.HasRunewordActive('Runeword 6 _Stats');
}

// ---------------------------------------------------------------------
//  Dumplings: rescale vanilla multiplier to the menu value
// ---------------------------------------------------------------------

@wrapMethod(W3Effect_WellFed) function SetEffectValue()
{
	wrappedMethod();

	if(isOnPlayer && FR_HasDumplings())
		effectValue.valueAdditive *= FR_DumplingsRescale(FR_DumplingsVanillaBonus());
	if(isOnPlayer)
	{
		effectValue.valueAdditive *= FR_FoodRegenPct();
		// The game drops a regen buff whose value is 0 (W3RegenEffect.OnEffectAdded). With the regen
		// slider at 0 % the meal must still give its Max Vitality, so keep a negligible value.
		// Both sliders at 0 % = the meal gives nothing, and no buff is shown (same as drinks).
		if(effectValue.valueAdditive <= 0.f && effectValue.valueMultiplicative == 0.f && FR_FoodHPPct() > 0.f)
			effectValue.valueAdditive = 0.001f;
	}
}

// NOTE (verified in game): a wrap on a base-class method is NOT reached when a subclass
// overrides that method and calls super (W3Effect_WellHydrated.SetEffectValue/CalculateDuration,
// W3Effect_WellFed.OnEffectRemoved, ...). Hook methods the subclass does not override
// (Init for drinks, W3RegenEffect.OnUpdate) or wrap the subclass itself.

// ---------------------------------------------------------------------
//  Gourmet: add to the meal duration instead of replacing it
// ---------------------------------------------------------------------

// Buff duration from the menu: tier minutes, Dumplings (menu %), Gourmet (food only).
// Returns -1 for abilities without a tier level (not ours).
function FR_BuffDuration(isFood : bool, abilityName : name) : float
{
	var witcher : W3PlayerWitcher;
	var level : int;
	var d : float;

	level = FR_AbilityLevel(abilityName);
	if(level < 1)
		return -1.f;

	d = 60.f * FR_TierMinutes(isFood, level);
	if(FR_HasDumplings())
		d *= 1.f + FR_DumplingsBonus();

	witcher = GetWitcherPlayer();
	if(isFood && witcher && witcher.CanUseSkill(S_Perk_41))
		d += 60.f * FR_GourmetMinutes() * witcher.GetSkillLevel(S_Perk_41);
	return d;
}

// Set after vanilla Init, so it replaces the vanilla duration math (XML duration, vanilla Gourmet
// "= 5 min x level", vanilla Dumplings +400 %). Perk 15 keeps its vanilla behaviour.
@wrapMethod(W3Effect_WellFed) function Init(params : SEffectInitInfo)
{
	var witcher : W3PlayerWitcher;
	var d : float;

	wrappedMethod(params);

	witcher = GetWitcherPlayer();
	if(!isOnPlayer || (witcher && witcher.CanUseSkill(S_Perk_15)))
		return;
	d = FR_BuffDuration(true, abilityName);
	if(d > 0)
	{
		initialDuration = 60.f * FR_TierMinutes(true, FR_AbilityLevel(abilityName));
		duration = d;
		timeLeft = d;
	}
}

// Drinks: W3Effect_WellHydrated does not override Init, so the base wrap is reached
@wrapMethod(CBaseGameplayEffect) function Init(params : SEffectInitInfo)
{
	var d : float;
	var none : SAbilityAttributeValue;

	wrappedMethod(params);

	if((W3Effect_WellHydrated)this && isOnPlayer)
	{
		// Both drink sliders at 0 % = the drink gives nothing: an empty value makes the game
		// drop the buff (W3RegenEffect.OnEffectAdded), so no empty buff is shown (same as food)
		if(FR_DrinkRegenPct() <= 0.f && FR_DrinkStaminaPct() <= 0.f)
			effectValue = none;
		d = FR_BuffDuration(false, abilityName);
		if(d > 0)
		{
			initialDuration = 60.f * FR_TierMinutes(false, FR_AbilityLevel(abilityName));
			duration = d;
			timeLeft = d;
		}
	}
}

// ---------------------------------------------------------------------
//  Food heals only out of combat
// ---------------------------------------------------------------------

function FR_FoodCombatRegen(abilityName : name) : SAbilityAttributeValue
{
	var min, max, ret : SAbilityAttributeValue;

	theGame.GetDefinitionsManager().GetAbilityAttributeValue(abilityName, 'vitalityCombatRegen', min, max);
	ret = GetAttributeRandomizedValue(min, max);

	if(FR_HasDumplings())
		ret.valueAdditive *= 1.f + FR_DumplingsBonus();

	return ret;
}

// ---------------------------------------------------------------------
//  Drinks: max stamina bonus. The drink abilities carry it as 'fr_stamina'
//  (not 'stamina'), and the player gets that many 'FR_DrinkMaxStamina' (+1)
//  abilities, scaled by the menu option. Synced every update, so a slider
//  change or a save load fixes itself.
// ---------------------------------------------------------------------

// Food works the same way: 'fr_vitality' (mult) -> 'FR_FoodMaxVitality' (+1 % each).
@addField(CBaseGameplayEffect) var frStaminaUnits : int;

function FR_DrinkMaxStamina(abilityName : name) : int
{
	return RoundMath(FR_AttrAdd(abilityName, 'fr_stamina') * FR_DrinkStaminaPct());
}

// in whole percent
function FR_FoodMaxVitality(abilityName : name) : int
{
	return RoundMath(FR_AttrMult(abilityName, 'fr_vitality') * 100.f * FR_FoodHPPct());
}

function FR_SetUnits(actor : CActor, unit : name, units : int)
{
	actor.RemoveAbilityAll(unit);
	if(units > 0)
		actor.AddAbilityMultiple(unit, units);
}

function FR_SetDrinkStamina(actor : CActor, units : int)
{
	FR_SetUnits(actor, 'FR_DrinkMaxStamina', units);
}

// Drinks: W3Effect_WellHydrated does not override OnEffectRemoved, so the base wrap is reached.
@wrapMethod(CBaseGameplayEffect) function OnEffectRemoved()
{
	if((W3Effect_WellHydrated)this && isOnPlayer && target)
	{
		FR_ClearDrinkUnits(target);
		frSynced = false;
	}
	wrappedMethod();
}

// Food: W3Effect_WellFed overrides OnEffectRemoved, so it needs its own wrap.
@wrapMethod(W3Effect_WellFed) function OnEffectRemoved()
{
	if(isOnPlayer && target)
	{
		FR_ClearFoodUnits(target);
		frSynced = false;
	}
	wrappedMethod();
}

// The game applies a regen buff twice: the effect itself regenerates every second, and the
// effect's ability is added to Geralt, so his own auto-regeneration reads the same attribute
// again (the character screen shows only this second half). Vanilla does it for Swallow too,
// so the mod keeps it (the food : Swallow ratio stays), but the menu % must scale both halves:
// the effect is scaled in SetEffectValue, the attribute with +/- unit abilities here.
//   food:  FR_FoodRegenPlus/Minus (vitalityRegen +/-1), FR_FoodCombatRegen (vitalityCombatRegen +1,
//          only with "Food heals in combat"; the food abilities have vitalityCombatRegen 0)
//   drink: FR_DrinkRegenPlus/Minus (staminaRegen +/-0.1)
@addField(CBaseGameplayEffect) var frRegenUnits : int;
@addField(CBaseGameplayEffect) var frCombatUnits : int;
@addField(CBaseGameplayEffect) var frSynced : bool;

function FR_SetSigned(actor : CActor, plus : name, minus : name, units : int)
{
	actor.RemoveAbilityAll(plus);
	actor.RemoveAbilityAll(minus);
	if(units > 0)
		actor.AddAbilityMultiple(plus, units);
	else if(units < 0)
		actor.AddAbilityMultiple(minus, -units);
}

function FR_ClearFoodUnits(actor : CActor)
{
	actor.RemoveAbilityAll('FR_FoodMaxVitality');
	actor.RemoveAbilityAll('FR_FoodRegenPlus');
	actor.RemoveAbilityAll('FR_FoodRegenMinus');
	actor.RemoveAbilityAll('FR_FoodCombatRegen');
}

function FR_ClearDrinkUnits(actor : CActor)
{
	actor.RemoveAbilityAll('FR_DrinkMaxStamina');
	actor.RemoveAbilityAll('FR_DrinkRegenPlus');
	actor.RemoveAbilityAll('FR_DrinkRegenMinus');
}

// Give the player the unit abilities this buff should grant (no-op when already right).
// Called right after eating (effects don't update while a menu pauses the game) and every update.
@addField(CBaseGameplayEffect) var frEffVal : float;

@addMethod(CBaseGameplayEffect) function FRSyncUnits()
{
	var maxU, regenU, combatU : int;
	var r, drinkVal : float;

	if(!isOnPlayer || !target)
		return;

	if((W3Effect_WellHydrated)this)
	{
		// effect half of the drink regen, set directly (the vanilla SetEffectValue override of
		// W3Effect_WellHydrated can't be reached through a base wrap); readers of the effect value
		// (stat panels, other mods) then see the scaled number too
		// Same convention as food and Swallow: the stats screen shows the attribute half (= item value),
		// the effect half comes on top (vanilla). Note: base stamina regen is 10 % of Max Stamina per
		// second (geralt_stats: staminaRegen mult 0.1), so the Max Stamina bonus raises it as well.
		// Written only when it changes, not every tick: another mod's OnUpdate wrap may scale the value
		// for one tick and restore it (Primal Needs: thirst slows stamina regen), and a write every tick
		// would undo that scaling.
		drinkVal = FR_AttrAdd(abilityName, 'staminaRegen') * FR_DrinkRegenPct();
		if(FR_HasDumplings())
			drinkVal *= 1.f + FR_DumplingsBonus();
		if(!frSynced || drinkVal != frEffVal)
		{
			effectValue.valueAdditive = drinkVal;
			frEffVal = drinkVal;
		}

		maxU = FR_DrinkMaxStamina(abilityName);
		r = FR_AttrAdd(abilityName, 'staminaRegen');
		// attribute half: ability gives r, units bring it to r * pct
		regenU = RoundMath(r * (FR_DrinkRegenPct() - 1.f) * 10.f);
		combatU = 0;
		if(!frSynced || maxU != frStaminaUnits || regenU != frRegenUnits)
		{
			FR_SetUnits(target, 'FR_DrinkMaxStamina', maxU);
			FR_SetSigned(target, 'FR_DrinkRegenPlus', 'FR_DrinkRegenMinus', regenU);
		}
	}
	else if((W3Effect_WellFed)this)
	{
		maxU = FR_FoodMaxVitality(abilityName);
		r = FR_AttrAdd(abilityName, 'vitalityRegen');
		regenU = RoundMath(r * (FR_FoodRegenPct() - 1.f));
		combatU = 0;
		if(FR_FoodCombatHeal())
			combatU = RoundMath(r * FR_FoodRegenPct());
		if(!frSynced || maxU != frStaminaUnits || regenU != frRegenUnits || combatU != frCombatUnits)
		{
			FR_SetUnits(target, 'FR_FoodMaxVitality', maxU);
			FR_SetSigned(target, 'FR_FoodRegenPlus', 'FR_FoodRegenMinus', regenU);
			FR_SetUnits(target, 'FR_FoodCombatRegen', combatU);
		}
	}
	else
		return;

	// food: the regen % changed while the buff is active -> re-run SetEffectValue (our
	// W3Effect_WellFed wrap scales it). Not for drinks: their effect value is set directly above,
	// and UpdateEffectValue would reset it to the vanilla value (the v36 bug).
	if(frSynced && regenU != frRegenUnits && (W3Effect_WellFed)this)
		((W3RegenEffect)this).UpdateEffectValue();

	frStaminaUnits = maxU;
	frRegenUnits = regenU;
	frCombatUnits = combatU;
	frSynced = true;
}

// Sync the active food/drink buffs now (effects don't tick while a menu pauses the game,
// e.g. right after moving a slider in the options)
function FR_SyncPlayerBuffs()
{
	var w : W3PlayerWitcher;

	w = GetWitcherPlayer();
	if(!w)
		return;
	if(w.GetBuff(EET_WellFed))
		w.GetBuff(EET_WellFed).FRSyncUnits();
	if(w.GetBuff(EET_WellHydrated))
		w.GetBuff(EET_WellHydrated).FRSyncUnits();
}

// Player stats popup (inventory, C): show values that match the current settings
@wrapMethod
function GetPlayerStatsGFxData(parentFlashValueStorage : CScriptedFlashValueStorage) : CScriptedFlashObject
{
	FR_SyncPlayerBuffs();
	return wrappedMethod(parentFlashValueStorage);
}

@wrapMethod(W3RegenEffect) function OnUpdate(dt : float)
{
	var prevValue : SAbilityAttributeValue;
	var player : CR4Player;
	var swapped : bool;

	FRSyncUnits();

	// note: the script compiler allows only one wrappedMethod call per wrapper
	player = (CR4Player)target;
	swapped = false;

	// food in combat: use the ability's vitalityCombatRegen (0) unless "Food heals in combat" is on
	if(isOnPlayer && player && (W3Effect_WellFed)this)
	{
		if(player.IsInCombat() && !FR_FoodCombatHeal())
		{
			prevValue = effectValue;
			effectValue = FR_FoodCombatRegen(abilityName);
			swapped = true;
		}
	}

	wrappedMethod(dt);

	if(swapped)
		effectValue = prevValue;
}

// ---------------------------------------------------------------------
//  Drink buff on the HUD: vanilla gives WellHydrated the Vitality
//  regeneration name and icon. The effects table is matched first-come,
//  so an XML entry from a DLC cannot override it. The HUD reads these two
//  getters, so answer there: works for buffs loaded from a save too.
// ---------------------------------------------------------------------

@addField(CBaseGameplayEffect) var frIcon : string;
@addField(CBaseGameplayEffect) var frNameKey : string;

// Remember which item the buff came from (set after eating, see ConsumeItem)
function FR_TagBuff(actor : CActor, type : EEffectType, ability : name, itemName : name)
{
	var b : CBaseGameplayEffect;

	if(!IsNameValid(ability))
		return;
	b = actor.GetBuff(type);
	// a weaker meal is denied and leaves the stronger buff: keep its icon then
	if(b && b.GetAbilityName() == ability)
	{
		b.frIcon = thePlayer.inv.GetItemIconPathByName(itemName);
		b.frNameKey = theGame.GetDefinitionsManager().GetItemLocalisationKeyName(itemName);
		FR_RefreshBuffHud();
	}
}

// The HUD buff list redraws only when the set of effects changes. Eating over an active buff
// keeps the same effect object (CumulateWith), so ask the module to redraw icon and name.
function FR_RefreshBuffHud()
{
	var hud : CR4ScriptedHud;
	var buffs : CR4HudModuleBuffs;

	hud = (CR4ScriptedHud)theGame.GetHud();
	if(!hud)
		return;
	buffs = (CR4HudModuleBuffs)hud.GetHudModule("BuffsModule");
	if(buffs)
		buffs.ForceUpdate();
}

@wrapMethod(CBaseGameplayEffect) function GetIcon() : string
{
	// the eaten item's icon; generic item-style icons otherwise (e.g. after loading a save)
	if(((W3Effect_WellFed)this || (W3Effect_WellHydrated)this) && frIcon != "")
		return frIcon;

	// food and drink get item-style icons that match each other (Dumplings keeps its vanilla icon)
	if(!FR_HasDumplings())
	{
		if((W3Effect_WellHydrated)this)
			return "icons/inventory/food/food_apple_juice_64x64.png";
		if((W3Effect_WellFed)this)
			return "icons/inventory/food/food_chicken_roasted_64x64.png";
	}

	return wrappedMethod();
}

@wrapMethod(CBaseGameplayEffect) function GetEffectNameLocalisationKey() : string
{
	if(((W3Effect_WellFed)this || (W3Effect_WellHydrated)this) && frNameKey != "")
		return frNameKey;
	if((W3Effect_WellHydrated)this)
		return "fr_effect_stamina_regen";

	return wrappedMethod();
}

// ---------------------------------------------------------------------
//  Maribor Forest: vanilla lists WellHydratedEffect under its <overrides>
//  (left over from older versions; in 5.0 it only raises adrenaline gain),
//  so the potion removed the drink buff and blocked drinks while active.
//  The effects table can't be overridden from a DLC, so drop it here:
//  CacheSettings for new potions, OnLoad for one already active in a save.
// ---------------------------------------------------------------------

function FR_MariborFix(eff : CBaseGameplayEffect, out overrides : array<EEffectType>)
{
	if(eff.GetEffectType() == EET_MariborForest)
		overrides.Remove(EET_WellHydrated);
}

@wrapMethod(CBaseGameplayEffect) function CacheSettings()
{
	wrappedMethod();
	FR_MariborFix(this, override);
}

@wrapMethod(CBaseGameplayEffect) function OnLoad(t : CActor, eff : W3EffectManager)
{
	wrappedMethod(t, eff);
	FR_MariborFix(this, override);
}

// ---------------------------------------------------------------------
//  Tier upgrade: refresh regen value when a stronger meal/drink replaces
//  a weaker one
// ---------------------------------------------------------------------

@wrapMethod(CBaseGameplayEffect) function CumulateWith(effect : CBaseGameplayEffect)
{
	// drinks: a weaker drink does not overwrite a stronger buff
	// (vanilla WellHydrated reads 'level' from an empty node, so it always cumulates)
	if((W3Effect_WellHydrated)this && (W3Effect_WellHydrated)effect)
	{
		if(FR_AbilityLevel(effect.GetAbilityName()) < FR_AbilityLevel(abilityName))
			return;
	}

	wrappedMethod(effect);

	if((W3Effect_WellFed)this || (W3Effect_WellHydrated)this)
	{
		((W3RegenEffect)this).UpdateEffectValue();
		frSynced = false;   // vanilla value again: the next sync rewrites ours
	}
}

// ---------------------------------------------------------------------
//  Drinks: tier level from the ability 'level' attribute (as WellFed)
// ---------------------------------------------------------------------

function FR_AbilityLevel(abilityName : name) : int
{
	var min, max : SAbilityAttributeValue;

	theGame.GetDefinitionsManager().GetAbilityAttributeValue(abilityName, 'level', min, max);
	return RoundMath(CalculateAttributeValue(GetAttributeRandomizedValue(min, max)));
}


// ---------------------------------------------------------------------
//  Innkeepers: make sure the food recipes are on sale
// ---------------------------------------------------------------------
// The big inns sell every recipe from their loot lists (DLC XML); on top of that (1.74), when any
// innkeeper's shop opens, the recipes the player doesn't know yet are added by level, so the player
// doesn't have to travel to one specific inn:
// Common/Uncommon always, Rare from level FR_RecipeRareLevel, Relic from level FR_RecipeRelicLevel.
// Hooked on the shop menu (CR4InventoryMenu.OnConfigUI) before vanilla UpdateLoot/ClearKnownRecipes.
// Generated from the DLC shop lists (2 = small inns, 3 = medium inns, 4 = big inns); keep in sync
function FR_PushRecipe(out names : array<name>, out tiers : array<int>, n : name, t : int)
{
	names.PushBack(n);
	tiers.PushBack(t);
}

function FR_InnRecipes(out names : array<name>, out tiers : array<int>)
{
	FR_PushRecipe(names, tiers, 'Recipe for Baked apple', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Baked potato', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Chicken leg', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Gutted fish', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Roasted chicken', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Roasted chicken leg', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Chicken sandwich', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Grilled chicken sandwich', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Fried fish', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Fried meat', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Grilled pork', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Ham sandwich', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Apple juice', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Raspberry juice', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Fondue', 4);
	FR_PushRecipe(names, tiers, 'Recipe for Very good honey', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Mutton curry', 4);
	FR_PushRecipe(names, tiers, 'Recipe for Onion soup', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Ham roasted', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Chips', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Bun', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Brioche', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Crossaint honey', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Dumpling', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Dried fruit', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Herb toasts', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Cookies', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Chocolate souffle', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Pate chicken livers', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Confit de canard', 2);
	FR_PushRecipe(names, tiers, 'Recipe for Dried fruit and nuts', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Baguette camembert', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Baguette fish paste', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Fish tarte', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Rillettes porc', 3);
	FR_PushRecipe(names, tiers, 'Recipe for Flamiche', 4);
	FR_PushRecipe(names, tiers, 'Recipe for Tarte tatin', 4);
	FR_PushRecipe(names, tiers, 'Recipe for Ratatouille', 4);
	FR_PushRecipe(names, tiers, 'Recipe for Boeuf bourguignon', 4);
	FR_PushRecipe(names, tiers, 'Recipe for Jar of Honey', 2);
}
// END GENERATED

function FR_RecipeRareLevel() : int  { return 10; }
function FR_RecipeRelicLevel() : int { return 20; }

function FR_RecipeDebug() : bool { return false; }   // true: show what the top-up did when a shop opens

// Returns a short report (for the test build)
function FR_TopUpInnRecipes(npc : CNewNPC) : string
{
	var inv : CInventoryComponent;
	var merchant : W3MerchantComponent;
	var witcher : W3PlayerWitcher;
	var known, names : array<name>;
	var tiers : array<int>;
	var i, maxTier, lvl, added, had, learned : int;
	var pin : name;

	if(!npc)
		return "FR: no NPC";
	inv = npc.GetInventory();
	merchant = (W3MerchantComponent)npc.GetComponentByClassName('W3MerchantComponent');
	if(merchant)
		pin = merchant.GetMapPinType();
	if(pin != 'Innkeeper')
		return "FR: not an innkeeper (" + NameToString(pin) + ")";
	witcher = GetWitcherPlayer();
	if(!witcher || !inv)
		return "FR: no player/inventory";

	lvl = witcher.GetLevel();
	maxTier = 2;
	if(lvl >= FR_RecipeRareLevel())
		maxTier = 3;
	if(lvl >= FR_RecipeRelicLevel())
		maxTier = 4;

	known = witcher.GetAlchemyRecipes();
	FR_InnRecipes(names, tiers);
	for(i = 0; i < names.Size(); i += 1)
	{
		if(tiers[i] > maxTier)
			continue;
		if(known.Contains(names[i]))
		{
			learned += 1;
			continue;
		}
		if(inv.HasItem(names[i]))
		{
			had += 1;
			continue;
		}
		inv.AddAnItem(names[i], 1, true, true);
		if(inv.HasItem(names[i]))
			added += 1;
	}
	// butter for cooking (1.78): also in the innkeepers' loot lists, but a shop's stock is kept in
	// the save and may not pick up new entries, so an innkeeper without butter gets some
	if(!inv.HasItem('Butter Bandalura'))
		inv.AddAnItem('Butter Bandalura', 5, true, true);
	// no angle brackets: the notification is HTML text
	return "FR recipes: lvl " + lvl + ", max tier " + maxTier + ", known " + learned + ", in shop " + had + ", added " + added;
}

// test build: how many of our recipes the shop holds now
function FR_CountInnRecipes(npc : CNewNPC) : int
{
	var names : array<name>;
	var tiers : array<int>;
	var i, n : int;

	if(!npc || !npc.GetInventory())
		return -1;
	FR_InnRecipes(names, tiers);
	for(i = 0; i < names.Size(); i += 1)
		if(npc.GetInventory().HasItem(names[i]))
			n += 1;
	return n;
}

// The shop menu: add the recipes before vanilla builds the shop list (UpdateLoot, ClearKnownRecipes)
@wrapMethod(CR4InventoryMenu) function OnConfigUI()
{
	var obj : IScriptable;
	var npc : CNewNPC;
	var initData : W3InventoryInitData;
	var report : string;

	obj = GetMenuInitData();
	npc = (CNewNPC)obj;
	initData = (W3InventoryInitData)obj;
	if(initData)
		npc = (CNewNPC)initData.containerNPC;
	if(npc && npc.HasTag('Merchant'))
		report = FR_TopUpInnRecipes(npc);

	wrappedMethod();

	if(FR_RecipeDebug() && report != "")
		theGame.GetGuiManager().ShowNotification(report + ", after menu " + FR_CountInnRecipes(npc), 0, false);
}

// ---------------------------------------------------------------------
//  Write menu defaults on first launch
// ---------------------------------------------------------------------

@wrapMethod(W3PlayerWitcher) function OnSpawned(spawnData : SEntitySpawnData)
{
	wrappedMethod(spawnData);
	FR_InitDefaults();
	if(!HasBuff(EET_WellHydrated))
		FR_ClearDrinkUnits(this);
	if(!HasBuff(EET_WellFed))
		FR_ClearFoodUnits(this);
}

// ---------------------------------------------------------------------
//  Localization (RU / EN, no w3strings needed)
// ---------------------------------------------------------------------

// Game text language code, e.g. "EN", "RU", "ZH", "ESMX"
function FR_Lang() : string
{
	var audioLang, textLang : string;

	theGame.GetGameLanguageName(audioLang, textLang);
	return StrLower(textLang);
}

// Translations for the few labels the mod adds; everything else uses vanilla strings.
// Unknown languages fall back to English.
function FR_Loc(key : string) : string
{
	var l : string;

	l = FR_Lang();
	if(key == "group")
	{
		if(l == "cn" || l == "zh")
			return "食物重平衡";
		return "Food Rebalance";
	}
	switch(key)
	{
		case "fr_dumplings":
			if(l == "ru") return "Зачарование «Пельмени»: бонус еды (%)";
			if(l == "pl") return "Zaklęcie „Pierogi”: premia z jedzenia (%)";
			if(l == "de") return "Verzauberung „Teigtaschen“: Essensbonus (%)";
			if(l == "fr") return "Enchantement « Raviolis » : bonus de nourriture (%)";
			if(l == "it") return "Incantamento \"Ravioli\": bonus cibo (%)";
			if(l == "es") return "Encantamiento «Empanadillas»: bonificación de comida (%)";
			if(l == "esmx") return "Encantamiento \"Empanadas\": bonificación de comida (%)";
			if(l == "br") return "Encantamento \"Pastéis\": bônus de comida (%)";
			if(l == "cz") return "Očarování „Pirohy“: bonus jídla (%)";
			if(l == "hu") return "„Derelye” bűbáj: étel bónusz (%)";
			if(l == "jp") return "エンチャント「餃子」：食事ボーナス (%)";
			if(l == "kr") return "마법 부여 '만두': 음식 보너스 (%)";
			if(l == "cn") return "附魔“饺子”：食物加成（%）";
			if(l == "zh") return "附魔「餃子」：食物加成（%）";
			if(l == "tr") return "\"Mantı\" büyüsü: yiyecek bonusu (%)";
			if(l == "ar") return "سحر \"الفطائر\": مكافأة الطعام (%)";
			if(l == "ua") return "Зачарування «Вареники»: бонус їжі (%)";
			return "Dumplings enchantment: food bonus (%)";
		case "fr_weight":
			if(l == "ru") return "Еда и напитки имеют вес";
			if(l == "pl") return "Jedzenie i napoje mają wagę";
			if(l == "de") return "Essen und Getränke haben Gewicht";
			if(l == "fr") return "La nourriture et les boissons ont un poids";
			if(l == "it") return "Cibo e bevande hanno un peso";
			if(l == "es") return "La comida y las bebidas pesan";
			if(l == "esmx") return "La comida y las bebidas tienen peso";
			if(l == "br") return "Comida e bebidas têm peso";
			if(l == "cz") return "Jídlo a nápoje mají váhu";
			if(l == "hu") return "Az ételnek és italnak súlya van";
			if(l == "jp") return "食べ物と飲み物に重量がある";
			if(l == "kr") return "음식과 음료에 무게 적용";
			if(l == "cn") return "食物和饮品有重量";
			if(l == "zh") return "食物和飲品有重量";
			if(l == "tr") return "Yiyecek ve içeceklerin ağırlığı var";
			if(l == "ar") return "للطعام والشراب وزن";
			if(l == "ua") return "Їжа і напої мають вагу";
			return "Food and drinks have weight";
		case "fr_weight_mult":
			if(l == "ru") return "Вес еды и напитков (%)";
			if(l == "pl") return "Waga jedzenia i napojów (%)";
			if(l == "de") return "Gewicht von Essen und Getränken (%)";
			if(l == "fr") return "Poids de la nourriture et des boissons (%)";
			if(l == "it") return "Peso di cibo e bevande (%)";
			if(l == "es") return "Peso de comida y bebidas (%)";
			if(l == "esmx") return "Peso de comida y bebidas (%)";
			if(l == "br") return "Peso de comida e bebidas (%)";
			if(l == "cz") return "Váha jídla a nápojů (%)";
			if(l == "hu") return "Étel és ital súlya (%)";
			if(l == "jp") return "食べ物と飲み物の重量 (%)";
			if(l == "kr") return "음식과 음료 무게 (%)";
			if(l == "cn") return "食物和饮品重量（%）";
			if(l == "zh") return "食物和飲品重量（%）";
			if(l == "tr") return "Yiyecek ve içecek ağırlığı (%)";
			if(l == "ar") return "وزن الطعام والشراب (%)";
			if(l == "ua") return "Вага їжі і напоїв (%)";
			return "Food and drink weight (%)";
		case "fr_preset_default":
			if(l == "ru") return "По умолчанию";
			if(l == "pl") return "Domyślne";
			if(l == "de") return "Standard";
			if(l == "fr") return "Par défaut";
			if(l == "it") return "Predefinito";
			if(l == "es") return "Predeterminado";
			if(l == "esmx") return "Predeterminado";
			if(l == "br") return "Padrão";
			if(l == "cz") return "Výchozí";
			if(l == "hu") return "Alapértelmezett";
			if(l == "jp") return "デフォルト";
			if(l == "kr") return "기본값";
			if(l == "cn") return "默认";
			if(l == "zh") return "預設";
			if(l == "tr") return "Varsayılan";
			if(l == "ar") return "الافتراضي";
			if(l == "ua") return "За замовчуванням";
			return "Default";
		case "fr_meditation":
			if(l == "ru") return "Медитация восстанавливает здоровье";
			if(l == "pl") return "Medytacja przywraca żywotność";
			if(l == "de") return "Meditation stellt Lebenskraft wieder her";
			if(l == "fr") return "La méditation restaure la vitalité";
			if(l == "it") return "La meditazione ripristina la vitalità";
			if(l == "es") return "La meditación restaura la vitalidad";
			if(l == "esmx") return "La meditación restaura la vitalidad";
			if(l == "br") return "A meditação restaura a vitalidade";
			if(l == "cz") return "Meditace obnovuje vitalitu";
			if(l == "hu") return "A meditáció visszaállítja az életerőt";
			if(l == "jp") return "瞑想で体力が回復する";
			if(l == "kr") return "명상 시 체력 회복";
			if(l == "cn") return "冥想恢复生命值";
			if(l == "zh") return "冥想恢復生命值";
			if(l == "tr") return "Meditasyon canlılığı yeniler";
			if(l == "ar") return "التأمل يستعيد الحيوية";
			if(l == "ua") return "Медитація відновлює здоров'я";
			return "Meditation restores Vitality";
		case "fr_drunkenness":
			if(l == "ru") return "Эффект опьянения от алкоголя";
			if(l == "pl") return "Efekt upojenia alkoholem";
			if(l == "de") return "Rauscheffekt durch Alkohol";
			if(l == "fr") return "Effet d'ivresse de l'alcool";
			if(l == "it") return "Effetto ubriachezza da alcol";
			if(l == "es") return "Efecto de embriaguez del alcohol";
			if(l == "esmx") return "Efecto de embriaguez del alcohol";
			if(l == "br") return "Efeito de embriaguez do álcool";
			if(l == "cz") return "Efekt opilosti z alkoholu";
			if(l == "hu") return "Részegség hatás alkoholtól";
			if(l == "jp") return "アルコールによる酩酊効果";
			if(l == "kr") return "알코올 취기 효과";
			if(l == "cn") return "饮酒后的醉酒效果";
			if(l == "zh") return "飲酒後的醉酒效果";
			if(l == "tr") return "Alkol sarhoşluk efekti";
			if(l == "ar") return "تأثير السُّكر من الكحول";
			if(l == "ua") return "Ефект сп'яніння від алкоголю";
			return "Drunkenness effect from alcohol";
		case "food_dur":
			if(l == "ru") return "Еда, ранг %: длительность (мин)";
			if(l == "pl") return "Jedzenie, poziom %: czas trwania (min)";
			if(l == "de") return "Essen, Stufe %: Dauer (Min.)";
			if(l == "fr") return "Nourriture, rang % : durée (min)";
			if(l == "it") return "Cibo, livello %: durata (min)";
			if(l == "es") return "Comida, nivel %: duración (min)";
			if(l == "esmx") return "Comida, nivel %: duración (min)";
			if(l == "br") return "Comida, nível %: duração (min)";
			if(l == "cz") return "Jídlo, úroveň %: trvání (min)";
			if(l == "hu") return "Étel, %. szint: időtartam (perc)";
			if(l == "jp") return "食べ物 ランク%：持続時間（分）";
			if(l == "kr") return "음식 등급 %: 지속 시간(분)";
			if(l == "cn") return "食物等级 %：效果时间（分钟）";
			if(l == "zh") return "食物等級 %：效果時間（分鐘）";
			if(l == "tr") return "Yiyecek, seviye %: süre (dk)";
			if(l == "ar") return "الطعام، المستوى %: المدة (دقيقة)";
			if(l == "ua") return "Їжа, ранг %: тривалість (хв)";
			return "Food tier %: duration (min)";
		case "drink_dur":
			if(l == "ru") return "Напиток, ранг %: длительность (мин)";
			if(l == "pl") return "Napój, poziom %: czas trwania (min)";
			if(l == "de") return "Getränk, Stufe %: Dauer (Min.)";
			if(l == "fr") return "Boisson, rang % : durée (min)";
			if(l == "it") return "Bevanda, livello %: durata (min)";
			if(l == "es") return "Bebida, nivel %: duración (min)";
			if(l == "esmx") return "Bebida, nivel %: duración (min)";
			if(l == "br") return "Bebida, nível %: duração (min)";
			if(l == "cz") return "Nápoj, úroveň %: trvání (min)";
			if(l == "hu") return "Ital, %. szint: időtartam (perc)";
			if(l == "jp") return "飲み物 ランク%：持続時間（分）";
			if(l == "kr") return "음료 등급 %: 지속 시간(분)";
			if(l == "cn") return "饮品等级 %：效果时间（分钟）";
			if(l == "zh") return "飲品等級 %：效果時間（分鐘）";
			if(l == "tr") return "İçecek, seviye %: süre (dk)";
			if(l == "ar") return "المشروب، المستوى %: المدة (دقيقة)";
			if(l == "ua") return "Напій, ранг %: тривалість (хв)";
			return "Drink tier %: duration (min)";
		case "fr_gourmet":
			if(l == "ru") return "Гурман: минут за уровень перка";
			if(l == "pl") return "Smakosz: minut na poziom";
			if(l == "de") return "Feinschmecker: Minuten pro Stufe";
			if(l == "fr") return "Gourmet : minutes par niveau";
			if(l == "it") return "Buongustaio: minuti per livello";
			if(l == "es") return "Gourmet: minutos por nivel";
			if(l == "esmx") return "Gourmet: minutos por nivel";
			if(l == "br") return "Gourmet: minutos por nível";
			if(l == "cz") return "Labužník: minut za úroveň";
			if(l == "hu") return "Ínyenc: perc szintenként";
			if(l == "jp") return "美食家：レベルごとの分数";
			if(l == "kr") return "미식가: 레벨당 분";
			if(l == "cn") return "美食家：每级分钟数";
			if(l == "zh") return "美食家：每級分鐘數";
			if(l == "tr") return "Gurme: seviye başına dakika";
			if(l == "ar") return "الذوّاقة: دقائق لكل مستوى";
			if(l == "ua") return "Гурман: хвилин за рівень";
			return "Gourmet: minutes per perk level";
		case "grp_General":
			if(l == "ru") return "Общие";
			if(l == "pl") return "Ogólne";
			if(l == "de") return "Allgemein";
			if(l == "fr") return "Général";
			if(l == "it") return "Generale";
			if(l == "es") return "General";
			if(l == "esmx") return "General";
			if(l == "br") return "Geral";
			if(l == "cz") return "Obecné";
			if(l == "hu") return "Általános";
			if(l == "jp") return "全般";
			if(l == "kr") return "일반";
			if(l == "cn") return "常规";
			if(l == "zh") return "一般";
			if(l == "tr") return "Genel";
			if(l == "ar") return "عام";
			if(l == "ua") return "Загальні";
			return "General";
		case "grp_Food":
			if(l == "ru") return "Еда";
			if(l == "pl") return "Jedzenie";
			if(l == "de") return "Essen";
			if(l == "fr") return "Nourriture";
			if(l == "it") return "Cibo";
			if(l == "es") return "Comida";
			if(l == "esmx") return "Comida";
			if(l == "br") return "Comida";
			if(l == "cz") return "Jídlo";
			if(l == "hu") return "Étel";
			if(l == "jp") return "食べ物";
			if(l == "kr") return "음식";
			if(l == "cn") return "食物";
			if(l == "zh") return "食物";
			if(l == "tr") return "Yiyecek";
			if(l == "ar") return "الطعام";
			if(l == "ua") return "Їжа";
			return "Food";
		case "grp_Drinks":
			if(l == "ru") return "Напитки";
			if(l == "pl") return "Napoje";
			if(l == "de") return "Getränke";
			if(l == "fr") return "Boissons";
			if(l == "it") return "Bevande";
			if(l == "es") return "Bebidas";
			if(l == "esmx") return "Bebidas";
			if(l == "br") return "Bebidas";
			if(l == "cz") return "Nápoje";
			if(l == "hu") return "Italok";
			if(l == "jp") return "飲み物";
			if(l == "kr") return "음료";
			if(l == "cn") return "饮品";
			if(l == "zh") return "飲品";
			if(l == "tr") return "İçecekler";
			if(l == "ar") return "المشروبات";
			if(l == "ua") return "Напої";
			return "Drinks";
		case "fr_food_hp":
			if(l == "ru") return "Бонус к макс. здоровью (%)";
			if(l == "pl") return "Premia do maks. żywotności (%)";
			if(l == "de") return "Bonus auf max. Vitalität (%)";
			if(l == "fr") return "Bonus de vitalité max. (%)";
			if(l == "it") return "Bonus vitalità massima (%)";
			if(l == "es") return "Bonificación de vitalidad máx. (%)";
			if(l == "esmx") return "Bonificación de vitalidad máx. (%)";
			if(l == "br") return "Bônus de vitalidade máx. (%)";
			if(l == "cz") return "Bonus k max. vitalitě (%)";
			if(l == "hu") return "Max. életerő bónusz (%)";
			if(l == "jp") return "最大体力ボーナス（%）";
			if(l == "kr") return "최대 체력 보너스(%)";
			if(l == "cn") return "最大生命值加成（%）";
			if(l == "zh") return "最大生命值加成（%）";
			if(l == "tr") return "Maks. canlılık bonusu (%)";
			if(l == "ar") return "مكافأة الحيوية القصوى (%)";
			if(l == "ua") return "Бонус до макс. здоров'я (%)";
			return "Max Vitality bonus (%)";
		case "fr_food_regen":
			if(l == "ru") return "Регенерация здоровья (%)";
			if(l == "pl") return "Regeneracja żywotności (%)";
			if(l == "de") return "Vitalitätsregeneration (%)";
			if(l == "fr") return "Régénération de vitalité (%)";
			if(l == "it") return "Rigenerazione vitalità (%)";
			if(l == "es") return "Regeneración de vitalidad (%)";
			if(l == "esmx") return "Regeneración de vitalidad (%)";
			if(l == "br") return "Regeneração de vitalidade (%)";
			if(l == "cz") return "Regenerace vitality (%)";
			if(l == "hu") return "Életerő-regeneráció (%)";
			if(l == "jp") return "体力回復（%）";
			if(l == "kr") return "체력 재생(%)";
			if(l == "cn") return "生命值再生（%）";
			if(l == "zh") return "生命值再生（%）";
			if(l == "tr") return "Canlılık yenilenmesi (%)";
			if(l == "ar") return "تجديد الحيوية (%)";
			if(l == "ua") return "Відновлення здоров'я (%)";
			return "Vitality regeneration (%)";
		case "fr_food_combat":
			if(l == "ru") return "Еда лечит в бою";
			if(l == "pl") return "Jedzenie leczy w walce";
			if(l == "de") return "Essen heilt im Kampf";
			if(l == "fr") return "La nourriture soigne en combat";
			if(l == "it") return "Il cibo cura in combattimento";
			if(l == "es") return "La comida cura en combate";
			if(l == "esmx") return "La comida cura en combate";
			if(l == "br") return "Comida cura em combate";
			if(l == "cz") return "Jídlo léčí v boji";
			if(l == "hu") return "Az étel harcban is gyógyít";
			if(l == "jp") return "戦闘中も食べ物で回復";
			if(l == "kr") return "전투 중 음식 회복";
			if(l == "cn") return "食物在战斗中恢复生命值";
			if(l == "zh") return "食物在戰鬥中恢復生命值";
			if(l == "tr") return "Yiyecek savaşta iyileştirir";
			if(l == "ar") return "الطعام يشفي أثناء القتال";
			if(l == "ua") return "Їжа лікує в бою";
			return "Food heals in combat";
		case "fr_drink_stamina":
			if(l == "ru") return "Бонус к макс. выносливости (%)";
			if(l == "pl") return "Premia do maks. wytrzymałości (%)";
			if(l == "de") return "Bonus auf max. Ausdauer (%)";
			if(l == "fr") return "Bonus d'endurance max. (%)";
			if(l == "it") return "Bonus vigore massimo (%)";
			if(l == "es") return "Bonificación de aguante máx. (%)";
			if(l == "esmx") return "Bonificación de resistencia máx. (%)";
			if(l == "br") return "Bônus de vigor máx. (%)";
			if(l == "cz") return "Bonus k max. výdrži (%)";
			if(l == "hu") return "Max. állóképesség bónusz (%)";
			if(l == "jp") return "最大スタミナボーナス（%）";
			if(l == "kr") return "최대 스태미나 보너스(%)";
			if(l == "cn") return "最大活力加成（%）";
			if(l == "zh") return "最大活力加成（%）";
			if(l == "tr") return "Maks. dayanıklılık bonusu (%)";
			if(l == "ar") return "مكافأة القدرة القصوى على التحمل (%)";
			if(l == "ua") return "Бонус до макс. витривалості (%)";
			return "Max Stamina bonus (%)";
		case "fr_drink_regen":
			if(l == "ru") return "Регенерация выносливости (%)";
			if(l == "pl") return "Regeneracja wytrzymałości (%)";
			if(l == "de") return "Ausdauerregeneration (%)";
			if(l == "fr") return "Régénération de l'endurance (%)";
			if(l == "it") return "Rigenerazione vigore (%)";
			if(l == "es") return "Regeneración de aguante (%)";
			if(l == "esmx") return "Regeneración de resistencia (%)";
			if(l == "br") return "Regeneração de vigor (%)";
			if(l == "cz") return "Regenerace výdrže (%)";
			if(l == "hu") return "Állóképesség-regeneráció (%)";
			if(l == "jp") return "スタミナ回復（%）";
			if(l == "kr") return "스태미나 재생(%)";
			if(l == "cn") return "活力再生（%）";
			if(l == "zh") return "活力再生（%）";
			if(l == "tr") return "Dayanıklılık yenilenmesi (%)";
			if(l == "ar") return "تجديد القدرة على التحمل (%)";
			if(l == "ua") return "Відновлення витривалості (%)";
			return "Stamina regeneration (%)";
		case "max":
			if(l == "ru") return "Макс.";
			if(l == "pl") return "Maks.";
			if(l == "de") return "Max.";
			if(l == "fr") return "Max.";
			if(l == "it") return "Max";
			if(l == "es") return "Máx.";
			if(l == "esmx") return "Máx.";
			if(l == "br") return "Máx.";
			if(l == "cz") return "Max.";
			if(l == "hu") return "Max.";
			if(l == "jp") return "最大";
			if(l == "kr") return "최대";
			if(l == "cn") return "最大";
			if(l == "zh") return "最大";
			if(l == "tr") return "Maks.";
			if(l == "ar") return "الحد الأقصى";
			if(l == "ua") return "Макс.";
			return "Max";
		case "out_of_combat":
			if(l == "ru") return "вне боя";
			if(l == "pl") return "poza walką";
			if(l == "de") return "außerhalb des Kampfes";
			if(l == "fr") return "hors combat";
			if(l == "it") return "fuori combattimento";
			if(l == "es") return "fuera de combate";
			if(l == "esmx") return "fuera de combate";
			if(l == "br") return "fora de combate";
			if(l == "cz") return "mimo boj";
			if(l == "hu") return "harcon kívül";
			if(l == "jp") return "戦闘外";
			if(l == "kr") return "전투 외";
			if(l == "cn") return "非战斗";
			if(l == "zh") return "非戰鬥";
			if(l == "tr") return "savaş dışında";
			if(l == "ar") return "خارج القتال";
			if(l == "ua") return "поза боєм";
			return "out of combat";
		case "min":
			if(l == "ru") return "мин";
			if(l == "pl") return "min";
			if(l == "de") return "Min.";
			if(l == "fr") return "min";
			if(l == "it") return "min";
			if(l == "es") return "min";
			if(l == "esmx") return "min";
			if(l == "br") return "min";
			if(l == "cz") return "min";
			if(l == "hu") return "perc";
			if(l == "jp") return "分";
			if(l == "kr") return "분";
			if(l == "cn") return "分钟";
			if(l == "zh") return "分鐘";
			if(l == "tr") return "dk";
			if(l == "ar") return "دقيقة";
			if(l == "ua") return "хв";
			return "min";
		case "stamina_regen":
			if(l == "ru") return "Регенерация выносливости";
			if(l == "pl") return "Regeneracja wytrzymałości";
			if(l == "de") return "Ausdauerregeneration";
			if(l == "fr") return "Régénération de l'endurance";
			if(l == "it") return "Rigenerazione vigore";
			if(l == "es") return "Regeneración de aguante";
			if(l == "esmx") return "Regeneración de resistencia";
			if(l == "br") return "Regeneração de vigor";
			if(l == "cz") return "Regenerace výdrže";
			if(l == "hu") return "Állóképesség-regeneráció";
			if(l == "jp") return "スタミナ回復";
			if(l == "kr") return "스태미나 재생";
			if(l == "cn") return "活力再生";
			if(l == "zh") return "活力再生";
			if(l == "tr") return "Dayanıklılık yenilenmesi";
			if(l == "ar") return "تجديد القدرة على التحمل";
			if(l == "ua") return "Відновлення витривалості";
			return "Stamina regeneration";
	}
	return "";
}

@wrapMethod
function inGameMenu_TryLocalize(key : string) : string
{
	var i : int;

	if(key == "fr_dumplings" || key == "option_fr_dumplings")
		return FR_Loc("fr_dumplings");
	if(key == "fr_drunkenness" || key == "option_fr_drunkenness")
		return FR_Loc("fr_drunkenness");
	if(key == "fr_meditation" || key == "option_fr_meditation")
		return FR_Loc("fr_meditation");
	// menu preset (Reset to defaults); the exact key the menu asks for is not known, so match it loosely
	if(StrFindFirst(key, "fr_preset_default") >= 0)
		return FR_Loc("fr_preset_default");
	if(key == "fr_weight" || key == "option_fr_weight")
		return FR_Loc("fr_weight");
	if(key == "fr_weight_mult" || key == "option_fr_weight_mult")
		return FR_Loc("fr_weight_mult");
	if(key == "fr_gourmet" || key == "option_fr_gourmet")
		return FR_Loc("fr_gourmet");
	if(key == "fr_food_hp" || key == "fr_food_regen" || key == "fr_food_combat" || key == "fr_drink_stamina" || key == "fr_drink_regen")
		return FR_Loc(key);
	if(StrBeginsWith(key, "option_fr_"))
	{
		if(FR_Loc(StrAfterFirst(key, "option_")) != "")
			return FR_Loc(StrAfterFirst(key, "option_"));
	}
	for(i = 1; i <= 4; i += 1)
	{
		if(key == "fr_food_dur_" + i || key == "option_fr_food_dur_" + i)
			return StrReplace(FR_Loc("food_dur"), "%", IntToString(i));
		if(key == "fr_drink_dur_" + i || key == "option_fr_drink_dur_" + i)
			return StrReplace(FR_Loc("drink_dur"), "%", IntToString(i));
	}
	if(key == "FoodRebalance" || key == "panel_FoodRebalance" || key == "Mods.FoodRebalance")
		return FR_Loc("group");

	return wrappedMethod(key);
}

// Group label ("Mods > Food Rebalance"); the group id has no space, and the
// group name is not passed through inGameMenu_TryLocalize
@wrapMethod
function IngameMenu_FetchAndGenerateGroupMenuObject(flashStorageUtility : CScriptedFlashValueStorage, displayNamePrefix : string, groupDisplayName : string, rootFlashArray : CScriptedFlashArray, out optionParentArray : CScriptedFlashArray) : CScriptedFlashObject
{
	var res, modsObj, holder : CScriptedFlashObject;
	var sub : string;
	var ours : bool;

	ours = StrBeginsWith(groupDisplayName, "Mods.FoodRebalance.");
	if(ours)
		FR_InitDefaults();

	res = wrappedMethod(flashStorageUtility, displayNamePrefix, groupDisplayName, rootFlashArray, optionParentArray);

	if(ours && res)
	{
		sub = StrAfterFirst(groupDisplayName, "Mods.FoodRebalance.");
		res.SetMemberFlashString("label", FR_Loc("grp_" + sub));
		res.SetMemberFlashString("listTitle", FR_Loc("grp_" + sub));

		// the "FoodRebalance" holder in between gets its name from an unknown key
		if(GetObjectFromArrayWithLabel(rootFlashArray, "id", "Mods", modsObj))
		{
			if(GetObjectFromArrayWithLabel(modsObj.GetMemberFlashArray("subElements"), "id", "FoodRebalance", holder))
			{
				holder.SetMemberFlashString("label", FR_Loc("group"));
				holder.SetMemberFlashString("listTitle", FR_Loc("group"));
			}
		}
	}

	return res;
}

// Food recipes with several portions (Fish -> 4 Gutted fish, Herb toasts x2, ...):
// vanilla CookItem ignores cookedItemQuantity and always adds one item (its count
// comes from the 'ammo' attribute, meant for bombs and bolts). Top up the rest.
@wrapMethod(W3AlchemyManager) function CookItem(recipeName : name)
{
	var recipe : SAlchemyRecipe;
	var before, added : int;
	var isFood : bool;

	isFood = GetRecipe(recipeName, recipe) && recipe.cookedItemType == EACIT_Undefined && recipe.cookedItemQuantity > 1;
	if(isFood)
		before = thePlayer.inv.GetItemQuantityByName(recipe.cookedItemName);

	wrappedMethod(recipeName);

	if(isFood)
	{
		added = thePlayer.inv.GetItemQuantityByName(recipe.cookedItemName) - before;
		// only when vanilla actually cooked something (added > 0)
		if(added > 0 && added < recipe.cookedItemQuantity)
			thePlayer.inv.AddAnItem(recipe.cookedItemName, recipe.cookedItemQuantity - added);
	}
}

// Gourmet perk tooltip in the character menu: show the menu value (vanilla reads the perk XML)
@wrapMethod(CR4CharacterDupeMenu) function GetPerkTooltipDescription(targetSkill : SSkill, skillLevel : int, locKey : string) : string
{
	var argsInt : array<int>;

	if(targetSkill.skillType == S_Perk_41)
	{
		argsInt.PushBack(RoundMath(FR_GourmetMinutes() * skillLevel));
		return GetLocStringByKeyExtWithParams(locKey, argsInt);
	}

	return wrappedMethod(targetSkill, skillLevel, locKey);
}

// Alchemy menu group title for food recipes (cookedItemType="edibles" -> EACIT_Undefined)
@wrapMethod
function AlchemyCookedItemTypeToLocKey(type : EAlchemyCookedItemType) : string
{
	var ret : string;

	ret = wrappedMethod(type);
	if(type == EACIT_Undefined)
		return "item_category_edibles";
	return ret;
}

// ---------------------------------------------------------------------
//  Food / drink stat lines (inventory tooltip + alchemy panel)
// ---------------------------------------------------------------------

// Item's buff abilities: FoodEdibleQuality_N -> WellFedEffect_LevelN, BeverageQuality_N -> WellHydratedEffect_LevelN
function FR_GetFoodAbilities(itemName : name, out fed : name, out hyd : name) : bool
{
	var dm : CDefinitionsManagerAccessor;
	var abs : array<name>;
	var weights : array<float>;
	var i, tmpA, tmpB : int;

	fed = '';
	hyd = '';
	dm = theGame.GetDefinitionsManager();
	dm.GetItemAbilitiesWithWeights(itemName, true, abs, weights, tmpA, tmpB);

	for(i = 0; i < abs.Size(); i += 1)
	{
		switch(abs[i])
		{
			case 'FoodEdibleQuality_1':	fed = 'WellFedEffect_Level1'; break;
			case 'FoodEdibleQuality_2':	fed = 'WellFedEffect_Level2'; break;
			case 'FoodEdibleQuality_3':	fed = 'WellFedEffect_Level3'; break;
			case 'FoodEdibleQuality_4':	fed = 'WellFedEffect_Level4'; break;
			case 'BeverageQuality_1':	hyd = 'WellHydratedEffect_Level1'; break;
			case 'BeverageQuality_2':	hyd = 'WellHydratedEffect_Level2'; break;
			case 'BeverageQuality_3':	hyd = 'WellHydratedEffect_Level3'; break;
			case 'BeverageQuality_4':	hyd = 'WellHydratedEffect_Level4'; break;
			case 'BeverageQuality_GeraltDeRivia':	hyd = 'WellHydratedEffect_GeraltDeRivia'; break;
		}
	}

	return IsNameValid(fed) || IsNameValid(hyd);
}

// note: a struct returned by a function cannot be dereferenced directly (ret.field), so return floats
function FR_AttrAdd(abilityName : name, attr : name) : float
{
	var min, max : SAbilityAttributeValue;

	theGame.GetDefinitionsManager().GetAbilityAttributeValue(abilityName, attr, min, max);
	return min.valueAdditive;
}

function FR_AttrMult(abilityName : name, attr : name) : float
{
	var min, max : SAbilityAttributeValue;

	theGame.GetDefinitionsManager().GetAbilityAttributeValue(abilityName, attr, min, max);
	return min.valueMultiplicative;
}

// Duration the player would actually get, in seconds
function FR_ShownDuration(abilityName : name, isFood : bool) : float
{
	var dur : float;

	dur = FR_BuffDuration(isFood, abilityName);

	return dur;
}

function FR_FormatMinutes(seconds : float) : string
{
	return NoTrailZeros(RoundMath(seconds / 60.f)) + " " + FR_Loc("min");
}

function FR_Regen(abilityName : name, attr : name) : float
{
	var v : float;

	v = FR_AttrAdd(abilityName, attr);
	if(FR_HasDumplings())
		v *= 1.f + FR_DumplingsBonus();
	return v;
}

// CJK 语言“最大生命值/最大活力”中间不需要空格
function FR_IsCjk() : bool
{
	var l : string;

	l = FR_Lang();
	return l == "cn" || l == "zh" || l == "jp";
}

function FR_MaxLabel(attr : name) : string
{
	if(FR_IsCjk())
		return FR_Loc("max") + GetAttributeNameLocStr(attr, false);
	return FR_Loc("max") + " " + GetAttributeNameLocStr(attr, false);
}

// Fills parallel arrays of labels / values; one source for both UIs
function FR_FoodLines(itemName : name, out labels : array<string>, out values : array<string>) : bool
{
	var fed, hyd : name;
	var v : float;

	labels.Clear();
	values.Clear();

	if(!FR_GetFoodAbilities(itemName, fed, hyd))
		return false;

	if(IsNameValid(fed))
	{
		v = FR_FoodMaxVitality(fed);
		if(v > 0)
		{
			labels.PushBack(FR_MaxLabel('vitality'));
			values.PushBack("+" + NoTrailZeros(v) + "%");
		}
		if(FR_FoodCombatHeal())
			labels.PushBack(GetAttributeNameLocStr('vitalityRegen', false));
		else if(FR_IsCjk())
			labels.PushBack(GetAttributeNameLocStr('vitalityRegen', false) + "（" + FR_Loc("out_of_combat") + "）");
		else
			labels.PushBack(GetAttributeNameLocStr('vitalityRegen', false) + " (" + FR_Loc("out_of_combat") + ")");
		values.PushBack(NoTrailZeros(RoundMath(FR_Regen(fed, 'vitalityRegen') * FR_FoodRegenPct())));
	}

	if(IsNameValid(hyd))
	{
		v = FR_DrinkMaxStamina(hyd);
		if(v > 0)
		{
			labels.PushBack(FR_MaxLabel('stamina'));
			values.PushBack("+" + NoTrailZeros(RoundMath(v)));
		}
		// vanilla label for staminaRegen says "in combat", but the drink buff regenerates always
		labels.PushBack(FR_Loc("stamina_regen"));
		values.PushBack(NoTrailZeros((float)RoundMath(FR_Regen(hyd, 'staminaRegen') * FR_DrinkRegenPct() * 10.f) / 10.f));   // 0.5 steps
	}

	// longest of the two buffs
	v = 0;
	if(IsNameValid(fed))
		v = FR_ShownDuration(fed, true);
	if(IsNameValid(hyd))
		v = MaxF(v, FR_ShownDuration(hyd, false));
	labels.PushBack(GetAttributeNameLocStr('duration', false));
	values.PushBack(FR_FormatMinutes(v));

	return true;
}

// Inventory / shop tooltip: replace the raw buff stats with readable lines
@wrapMethod(W3TooltipComponent) function AddBuffStats(itemId : SItemUniqueId, itemInvComponent : CInventoryComponent, out resultGFxArray : CScriptedFlashArray, rootGFxObject : CScriptedFlashObject) : void
{
	var labels, values : array<string>;
	var obj : CScriptedFlashObject;
	var i : int;
	var id, label, durLabel : string;

	wrappedMethod(itemId, itemInvComponent, resultGFxArray, rootGFxObject);

	// any item whose definition carries a food/drink tier, not only the 'edibles' category:
	// other mods make alchemy alcohols (Cherry Cordial, ...) drinkable with BeverageQuality_N
	if(!FR_FoodLines(itemInvComponent.GetItemName(itemId), labels, values))
		return;

	durLabel = GetAttributeNameLocStr('duration', false);
	for(i = resultGFxArray.GetLength() - 1; i >= 0; i -= 1)
	{
		obj = resultGFxArray.GetElementFlashObject(i);
		id = obj.GetMemberFlashString("id");
		label = obj.GetMemberFlashString("name");
		// fr_vitality / fr_stamina are the mod's own attributes (no game name, shown as "#StatName");
		// any other unlocalized line is dropped too
		if(id == "vitality" || id == "vitalityRegen" || id == "vitalityCombatRegen" || id == "stamina" || id == "staminaRegen" || id == "duration"
			|| id == "fr_vitality" || id == "fr_stamina" || StrBeginsWith(label, "#") || StrFindFirst(label, durLabel) >= 0)
			resultGFxArray.RemoveElement(i);
	}

	for(i = 0; i < labels.Size(); i += 1)
	{
		obj = rootGFxObject.CreateFlashObject();
		obj.SetMemberFlashString("id", "fr_line" + i);
		obj.SetMemberFlashString("name", labels[i]);
		obj.SetMemberFlashString("value", values[i]);
		obj.SetMemberFlashString("valuePrefix", "");
		obj.SetMemberFlashBool("isPercentageValue", false);
		obj.SetMemberFlashNumber("floatValue", 0);
		resultGFxArray.PushBackFlashObject(obj);
	}
}

// 1 级食物/饮品引用了原版不存在的 "Common _Stats" 能力（原版仅有 Master/Magic/Relic/SetItem），
// 物品定义缺少 quality 属性；GetItemQualityFromName 找不到属性时不会写入 out 参数，
// 导致炼金菜单里既没有“一般物品”标记，又沿用默认颜色（看起来像魔法物品）。
// 与 GetItemQuality() 的保底逻辑一致：查不到 quality 时按 1（一般物品）返回。
@wrapMethod(CInventoryComponent) function GetItemQualityFromName(itemName : name, out min : int, out max : int) : void
{
	min = 1;
	max = 1;
	wrappedMethod(itemName, min, max);
}

// Alchemy menu: crafted food shows what it gives
@wrapMethod(W3GuiPlayerInventoryComponent) function GetCraftedItemInfo(craftedItemName : name, targetObject : CScriptedFlashObject) : void
{
	var labels, values : array<string>;
	var desc : string;
	var i : int;

	wrappedMethod(craftedItemName, targetObject);

	if(!FR_FoodLines(craftedItemName, labels, values))
		return;

	desc = targetObject.GetMemberFlashString("itemDescription");
	desc += "<br>";
	for(i = 0; i < labels.Size(); i += 1)
		desc += "<br>" + values[i] + "  " + labels[i];
	targetObject.SetMemberFlashString("itemDescription", desc);
}

// ---------------------------------------------------------------------
//  Quick slot refill: when the last item in a slot is used, refill it
//  with the same kind (food -> food, drink -> drink), highest tier first.
//  Vanilla mixes food and drinks, skips alcohol and does not know tier 4.
// ---------------------------------------------------------------------

// ---------------------------------------------------------------------
//  Old stacks: the game stores item abilities in the save when an item is
//  created, so food bought before the mod was installed keeps its vanilla
//  tier. On consume, take the food/drink buff from the current item
//  definition instead. Stateless: works for any old stack anywhere.
// ---------------------------------------------------------------------
@wrapMethod(CInventoryComponent) function GetItemBuffs(id : SItemUniqueId, out buffs : array<SEffectInfo>) : int
{
	var ret, i : int;
	var fed, hyd : name;
	var buff : SEffectInfo;

	ret = wrappedMethod(id, buffs);

	if(!IsIdValid(id))
		return ret;
	if(GetItemCategory(id) != 'edibles' && !ItemHasTag(id, 'Drinks'))
		return ret;
	if(!FR_GetFoodAbilities(GetItemName(id), fed, hyd))
		return ret;

	for(i = buffs.Size() - 1; i >= 0; i -= 1)
	{
		if(buffs[i].effectType == EET_WellFed || buffs[i].effectType == EET_WellHydrated)
			buffs.Erase(i);
	}

	buff.applyChance = 1;
	if(IsNameValid(fed))
	{
		buff.effectType = EET_WellFed;
		buff.effectAbilityName = fed;
		buffs.PushBack(buff);
	}
	if(IsNameValid(hyd))
	{
		buff.effectType = EET_WellHydrated;
		buff.effectAbilityName = hyd;
		buffs.PushBack(buff);
	}

	return buffs.Size();
}

// 0 = not food/drink, 1 = food, 2 = drink
// Tier comes from the item definition (same source as the tooltip), not from
// the abilities stored in the save: stacks picked up earlier can carry stale
// abilities. The stored abilities are only a fallback.
function FR_EdibleKind(inv : CInventoryComponent, item : SItemUniqueId, out tier : int) : int
{
	var dm : CDefinitionsManagerAccessor;
	var abs : array<name>;
	var weights : array<float>;
	var i, food, drink, tmpA, tmpB : int;

	food = 0;
	drink = 0;
	dm = theGame.GetDefinitionsManager();
	dm.GetItemAbilitiesWithWeights(inv.GetItemName(item), true, abs, weights, tmpA, tmpB);
	if(abs.Size() == 0)
		inv.GetItemAbilities(item, abs);

	for(i = 0; i < abs.Size(); i += 1)
	{
		switch(abs[i])
		{
			case 'FoodEdibleQuality_1':	if(food < 1) food = 1; break;
			case 'FoodEdibleQuality_2':	if(food < 2) food = 2; break;
			case 'FoodEdibleQuality_3':	if(food < 3) food = 3; break;
			case 'FoodEdibleQuality_4':	if(food < 4) food = 4; break;
			case 'BeverageQuality_1':	if(drink < 1) drink = 1; break;
			case 'BeverageQuality_2':	if(drink < 2) drink = 2; break;
			case 'BeverageQuality_3':	if(drink < 3) drink = 3; break;
			case 'BeverageQuality_4':	if(drink < 4) drink = 4; break;
			case 'BeverageQuality_GeraltDeRivia':	if(drink < 4) drink = 4; break;
		}
	}

	if(food > 0)
	{
		tier = food;
		return 1;
	}
	if(drink > 0)
	{
		tier = drink;
		return 2;
	}
	tier = 0;
	return 0;
}

@wrapMethod(W3PlayerWitcher) function ConsumeItem(itemId : SItemUniqueId) : bool
{
	var slot : EEquipmentSlots;
	var kind, tier, bestTier, i, k : int;
	var lastOne, ret, isAlco, wasDrunk : bool;
	var edibles : array<SItemUniqueId>;
	var best, current : SItemUniqueId;
	var itemName, eatenName, fed, hyd : name;

	kind = 0;
	lastOne = false;
	isAlco = inv.IsIdValid(itemId) && inv.ItemHasTag(itemId, 'Alcohol');
	wasDrunk = HasBuff(EET_Drunkenness);
	if(inv.IsIdValid(itemId))
	{
		eatenName = inv.GetItemName(itemId);
		FR_GetFoodAbilities(eatenName, fed, hyd);
		kind = FR_EdibleKind(inv, itemId, tier);
		slot = GetItemSlot(itemId);
		lastOne = kind > 0 && IsSlotPotionSlot(slot) && inv.GetItemQuantity(itemId) == 1 && !inv.ItemHasTag(itemId, 'InfiniteUse');
	}

	// 再次进食/饮用时先移除同类旧增益：避免低等级食物/饮品被等级比较拒绝或无法刷新，
	// 让任意时刻食用的新食物/饮品都能完整替换当前增益（新等级、新效果、满时长）
	if(kind > 0 && !IsFistFightMinigameEnabled() && !IsDiving())
	{
		if(kind == 1 && HasBuff(EET_WellFed))
			RemoveBuff(EET_WellFed);
		else if(kind == 2 && HasBuff(EET_WellHydrated))
			RemoveBuff(EET_WellHydrated);
	}

	ret = wrappedMethod(itemId);

	if(ret)
	{
		FR_TagBuff(this, EET_WellFed, fed, eatenName);
		FR_TagBuff(this, EET_WellHydrated, hyd, eatenName);
		// apply max vitality / stamina at once: eating from the inventory pauses effect updates
		if(GetBuff(EET_WellFed))
			GetBuff(EET_WellFed).FRSyncUnits();
		if(GetBuff(EET_WellHydrated))
			GetBuff(EET_WellHydrated).FRSyncUnits();
	}

	// menu option: no blurry screen from drinking (drunkenness from other sources is kept)
	if(ret && isAlco && !wasDrunk && !FR_DrunkEnabled())
		RemoveBuff(EET_Drunkenness);

	if(!ret || !lastOne)
		return ret;

	// pick the best item of the same kind that is not already in a slot
	bestTier = 0;
	edibles = inv.GetItemsByTag('Edibles');
	for(i = 0; i < edibles.Size(); i += 1)
	{
		if(IsItemEquipped(edibles[i]) || inv.ItemHasTag(edibles[i], 'Quest'))
			continue;
		itemName = inv.GetItemName(edibles[i]);
		if(itemName == 'Clearing Potion' || itemName == 'Wolf Hour')
			continue;

		k = FR_EdibleKind(inv, edibles[i], tier);
		if(k == kind && tier > bestTier)
		{
			bestTier = tier;
			best = edibles[i];
		}
	}

	// vanilla may already have put something (possibly of the other kind) into the slot
	GetItemEquippedOnSlot(slot, current);
	if(bestTier > 0)
	{
		if(current != best)
			EquipItemInGivenSlot(best, slot, true, false);
	}
	else if(inv.IsIdValid(current))
	{
		// nothing of the same kind left: keep the slot empty rather than mixing food and drinks
		k = FR_EdibleKind(inv, current, tier);
		if(k != kind)
			UnequipItemFromSlot(slot);
	}

	return ret;
}
