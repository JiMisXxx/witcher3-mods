// ============================================================================
//               Keep Buffs Through Meditation by YoungThaddeus
//
//    BuffBehavior   0 = Default (base game: meditation removes all timed buffs)
//                   1 = Keep weapon/armor enhancement buffs, remove all other timed buffs
//                   2 = Buffs tick down by game time passed while meditating
//                   3 = Buffs tick down by real time passed while meditating
//                   4 = Keep all buffs (nothing is removed or ticked down)
//    HealBehavior   0 = Default (base game: heal unless Hard/Hardcore difficulty)
//                   1 = Always heal when meditating
//                   2 = Never heal when meditating
//    KeepEnhancementsOnUnequip
//                   0 = Off (base game: enhancement buffs removed on unequip)
//                   1 = On  (enhancement buffs are kept when unequipping weapons/armor)
//
// ============================================================================



// ============================================================================
//
//                               Config helpers
//
// ============================================================================
@addMethod(W3PlayerWitcher)
function KBTM_GetOption(key : name, optionCount : int) : int
{
	var raw : string;
	var value : int;

	raw = theGame.GetInGameConfigWrapper().GetVarValue('KeepBuffsThroughMeditation', key);
	value = StringToInt(raw, -1);

	if(value < 0 || value >= optionCount)
		return 0;

	return value;
}

@addMethod(W3PlayerWitcher)
function KBTM_GetBuffMode() : int
{
	return KBTM_GetOption('kbtmBuffMode', 3);
}

@addMethod(W3PlayerWitcher)
function KBTM_GetDurationBehavior() : int
{
	return KBTM_GetOption('kbtmDurationBehavior', 3);
}

@addMethod(W3PlayerWitcher)
function KBTM_GetHealMode() : int
{
	return KBTM_GetOption('kbtmHealMode', 3);
}

// 开关型配置：未配置或值非法时默认返回 1（开启），保证新增功能默认生效
@addMethod(W3PlayerWitcher)
function KBTM_GetToggle(key : name) : int
{
	var raw : string;
	var value : int;

	raw = theGame.GetInGameConfigWrapper().GetVarValue('KeepBuffsThroughMeditation', key);
	value = StringToInt(raw, -1);

	if(value < 0 || value > 1)
		return 1;

	return value;
}

@addMethod(W3PlayerWitcher)
function KBTM_GetKeepFood() : int
{
	return KBTM_GetToggle('kbtmKeepFood');
}

@addMethod(W3PlayerWitcher)
function KBTM_GetKeepDrink() : int
{
	return KBTM_GetToggle('kbtmKeepDrink');
}

@addMethod(W3PlayerWitcher)
function KBTM_GetKeepSigns() : int
{
	return KBTM_GetToggle('kbtmKeepSigns');
}

// 兼容妓院余韵（BrothelAfterglow）：冥想时保留其三项限时增益
@addMethod(W3PlayerWitcher)
function KBTM_GetKeepAfterglow() : int
{
	return KBTM_GetToggle('kbtmKeepAfterglow');
}


// ============================================================================ //
//                                                                              //
//                         Hook for buff behaviors                              //
//                                                                              //
// ============================================================================ //
@replaceMethod( W3EffectManager )
function SimulateBuffTimePassing(simulatedTime : float)
{
	var i, mode, behavior : int;
	var effectType : EEffectType;
	var isEnhancement : bool;
	var leftoverTime, passedTime : float;
	var player : W3PlayerWitcher;

	player = GetWitcherPlayer();
	mode = 0;

	if(player && owner == player)
	{
		mode = player.KBTM_GetBuffMode();
		behavior = player.KBTM_GetDurationBehavior();
	}

	// ============================================================================ //
	//          Buff Mode = 0: Vanilla (lose all buffs after meditation)            //
	// ============================================================================ //
	if(mode == 0)
	{
		for(i=effects.Size()-1; i>=0; i-=1)
		{
			
			if(player && owner == player && player.KBTM_IsProtectedBuff(effects[i].GetEffectType()))
				continue;
			if(owner == player && (W3RepairObjectEnhancement)effects[i] && player.HasRunewordActive('Runeword 5 _Stats'))
			{
				effects[i].OnTimeUpdated(simulatedTime);
				continue;
			}

			if(effects[i].GetTimeLeft() != -1)
			{
				RemoveEffectOnIndex(i, true);
			}
		}
		return;
	}
	
	// ============================================================================ //
	//            Buff Mode = 1: Keep all buffs through meditation                  //
	// ============================================================================ //
	if(mode == 1)
	{
		// --------------------------------- Duration Behavior = 0: Buff duration not affected by meditation length ---------------------------------
	    if(behavior == 0)
	    {
		    for(i=effects.Size()-1; i>=0; i-=1)
		    {
			    if(player && owner == player && player.KBTM_IsProtectedBuff(effects[i].GetEffectType()))
			    	continue;
			    if(owner == player && (W3RepairObjectEnhancement)effects[i] && player.HasRunewordActive('Runeword 5 _Stats'))
			    {
				    effects[i].OnTimeUpdated(simulatedTime);
				    continue;
			    }
		    }
			return;
		}
		
		// ------------------- Duration Behavior = 1: Game Time duration decrease (decrease by 4 mins for every 1 hour meditated) -------------------
		if(behavior == 1)
		{
		    for(i=effects.Size()-1; i>=0; i-=1)
		    {
			    if(player && owner == player && player.KBTM_IsProtectedBuff(effects[i].GetEffectType()))
			    	continue;
			    leftoverTime = effects[i].GetTimeLeft() - simulatedTime;	// Calculate leftover time by subtracting meditation length (in native game time) from starting buff duration

			    if((W3RepairObjectEnhancement)effects[i] && player.HasRunewordActive('Runeword 5 _Stats'))
			    {
				    effects[i].OnTimeUpdated(simulatedTime);
				    continue;
			    }
				
			    if(leftoverTime > 0)
			    {
				    effects[i].SetTimeLeft(leftoverTime);			// Buffs that have time left after subtracting meditation length are set to that remaining time
			    }
			    else
			    {
				    RemoveEffectOnIndex(i, true);					// All other buffs (less duration than time spent meditating) are removed
			    }
		    }
		    return;
		}
		
		// ---------------- Duration Behavior = 2: Real Time duration decrease (buffs decrease by 1 hour for every 1 hour meditated) ----------------
		if(behavior == 2)
		{
		    passedTime = ConvertRealTimeSecondsToGameSeconds(simulatedTime);		// Use an existing function to calculate equivalent real time spent meditating from the game's faster internal time
		
		    for(i=effects.Size()-1; i>=0; i-=1)
		    {
			    if(player && owner == player && player.KBTM_IsProtectedBuff(effects[i].GetEffectType()))
			    	continue;
			    leftoverTime = effects[i].GetTimeLeft() - passedTime;		// Calculate leftover time by subtracting meditation length (in calculated real time) from starting buff duration

			    if((W3RepairObjectEnhancement)effects[i] && player.HasRunewordActive('Runeword 5 _Stats'))
			    {
				    effects[i].OnTimeUpdated(simulatedTime);
				    continue;
			    }
				
			    if(leftoverTime > 0)
			    {
				    effects[i].SetTimeLeft(leftoverTime);			// Buffs that have time left after subtracting meditation length are set to that remaining time
			    }
			    else
			    {
				    RemoveEffectOnIndex(i, true);					// All other buffs (less duration than time spent meditating) are removed
			    }
		    }
		    return;
		}
	}
	
	// ============================================================================ //
	//            Buff Mode = 2: Keep only armor and weapon enhancements            //
	// ============================================================================ //
	if(mode == 2)
	{
		if(behavior == 0)		// --------------------------------- Duration Behavior = 0: Buff duration not affected by meditation length ----------------------------------
		{
			for(i=effects.Size()-1; i>=0; i-=1)
			{
				if(player && owner == player && player.KBTM_IsProtectedBuff(effects[i].GetEffectType()))
					continue;
				effectType = effects[i].GetEffectType();
				isEnhancement = (effectType == EET_EnhancedArmor || effectType == EET_EnhancedWeapon);

				if((W3RepairObjectEnhancement)effects[i] && player.HasRunewordActive('Runeword 5 _Stats') && !isEnhancement)
				{
					effects[i].OnTimeUpdated(simulatedTime);
					continue;
				}

				if(!isEnhancement && effects[i].GetTimeLeft() != -1)		// Filter out all buffs that are not weapon/armor enhancements and remove them
				{
					RemoveEffectOnIndex(i, true);
				}
			}
			return;
		}
		
		if(behavior == 1)		// ------------------- Duration Behavior = 1: Game Time duration decrease (decrease by 4 mins for every 1 hour meditated) -------------------
		{
			for(i=effects.Size()-1; i>=0; i-=1)
			{
				if(player && owner == player && player.KBTM_IsProtectedBuff(effects[i].GetEffectType()))
					continue;
				effectType = effects[i].GetEffectType();
				isEnhancement = (effectType == EET_EnhancedArmor || effectType == EET_EnhancedWeapon);
				
				leftoverTime = effects[i].GetTimeLeft() - simulatedTime;		// Calculate leftover time by subtracting meditation length (in native game time) from starting buff duration

				if((W3RepairObjectEnhancement)effects[i] && player.HasRunewordActive('Runeword 5 _Stats') && !isEnhancement)
				{
					effects[i].OnTimeUpdated(simulatedTime);
					continue;
				}
				
				if(isEnhancement && leftoverTime > 0)
				{
					effects[i].SetTimeLeft(leftoverTime);			// Enhancement buffs that have time left after subtracting meditation length are set to that remaining time
				}
				else
				{
					RemoveEffectOnIndex(i, true);					// All other buffs and enhancement buffs that ran out of time are removed
				}
			}
			return;
		}
		
		// ---------------- Duration Behavior = 2: Real Time duration decrease (buffs decrease by 1 hour for every 1 hour meditated) ----------------
		if(behavior == 2)
		{
			passedTime = ConvertRealTimeSecondsToGameSeconds(simulatedTime);		// Use an existing function to calculate equivalent real time spent meditating from the game's faster internal time
			
			for(i=effects.Size()-1; i>=0; i-=1)
			{
				if(player && owner == player && player.KBTM_IsProtectedBuff(effects[i].GetEffectType()))
					continue;
				effectType = effects[i].GetEffectType();
				isEnhancement = (effectType == EET_EnhancedArmor || effectType == EET_EnhancedWeapon);
				
				leftoverTime = effects[i].GetTimeLeft() - passedTime;		// Calculate leftover time by subtracting meditation length (in calculated real time) from starting buff duration

				if((W3RepairObjectEnhancement)effects[i] && player.HasRunewordActive('Runeword 5 _Stats') && !isEnhancement)
				{
					effects[i].OnTimeUpdated(simulatedTime);
					continue;
				}
				
				if(isEnhancement && leftoverTime > 0)
				{
					effects[i].SetTimeLeft(leftoverTime);			// Enhancement buffs that have time left after subtracting meditation length are set to that remaining time
				}
				else
				{
					RemoveEffectOnIndex(i, true);					// All other buffs and enhancement buffs that ran out of time are removed
				}
			}
			return;
		}
	}
}


// ============================================================================ //
//                                                                              //
//                         Hook for heal behaviors                              //
//                                                                              //
// ============================================================================ //

@replaceMethod( W3PlayerWitcher )
function MeditationRestoring(simulatedTime : float)
{
	var healMode : int;

	// Heal mode: 0 = Vanilla (depends on difficulty level), 1 = Force healing from meditation, 2 = Prevent healing from meditation
	healMode = KBTM_GetHealMode();
	if ( healMode == 1 || ( healMode == 0 && theGame.GetDifficultyMode() != EDM_Hard && theGame.GetDifficultyMode() != EDM_Hardcore ) )
	{
		Heal(GetStatMax(BCS_Vitality));
	}


	abilityManager.DrainToxicity( abilityManager.GetStat( BCS_Toxicity ) );
	abilityManager.DrainFocus( abilityManager.GetStat( BCS_Focus ) );


	inv.SingletonItemsRefillAmmo();


	SimulateBuffTimePassing(simulatedTime);


	ApplyWitcherHouseBuffs();
}


// ============================================================================
//         Keep Places of Power (shrine) sign-intensity buffs through meditation
// ============================================================================
// 法印增印（Places of Power）是否保留：受“保留法印增印”开关控制
@addMethod(W3PlayerWitcher)
function KBTM_IsShrineBuff(effectType : EEffectType) : bool
{
	if(KBTM_GetKeepSigns() != 1)
		return false;

	if(effectType == EET_ShrineAard || effectType == EET_ShrineAxii || effectType == EET_ShrineIgni || effectType == EET_ShrineQuen || effectType == EET_ShrineYrden)
		return true;

	return false;
}

// 冥想中应完全保留（不扣时间、不清除）的 buff：法印增印 / 食物 / 饮品，各自受独立开关控制
@addMethod(W3PlayerWitcher)
function KBTM_IsProtectedBuff(effectType : EEffectType) : bool
{
	if(KBTM_IsShrineBuff(effectType))
		return true;

	if(KBTM_GetKeepFood() == 1 && effectType == EET_WellFed)
		return true;

	if(KBTM_GetKeepDrink() == 1 && effectType == EET_WellHydrated)
		return true;

	// 妓院余韵的三项增益（占位 EET 效果）受“保留妓院余韵增益”开关控制
	if(KBTM_GetKeepAfterglow() == 1 && (effectType == EET_Placeholder_001 || effectType == EET_Placeholder_002 || effectType == EET_Placeholder_003))
		return true;

	return false;
}