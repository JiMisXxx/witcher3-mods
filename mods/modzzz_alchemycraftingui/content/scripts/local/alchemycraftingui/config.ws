// ============================================================
// ACUI · 配置读取层（1A 骨架）
// 职责：统一封装 UserConfig 读写；首次运行补齐默认值；
//       提供总启用开关查询与异常回退。
// 说明：原生 UserConfig 不具备按条件置灰子项的能力（规格第二节能力边界），
//       1A 的其余分组只建结构，取值不参与任何逻辑，
//       待对应批次接入后才被读取。
// ============================================================

function ACUI_Cfg() : CInGameConfigWrapper
{
	return theGame.GetInGameConfigWrapper();
}

// 读原始字符串；接口为空、键不存在时返回空串，由调用方决定回退
function ACUI_GetRaw( group : name, varId : name ) : string
{
	var cfg : CInGameConfigWrapper;
	cfg = ACUI_Cfg();
	if ( !cfg )
	{
		ACUI_LogError( "ACUI_GetRaw", "GetInGameConfigWrapper() 返回空，按原版回退" );
		return "";
	}
	return cfg.GetVarValue( group, varId );
}

function ACUI_GetBool( group : name, varId : name ) : bool
{
	return ACUI_GetRaw( group, varId ) == "true";
}

// 带默认值的布尔读取：配置项还没写入时返回 fallback
function ACUI_GetBoolDef( group : name, varId : name, fallback : bool ) : bool
{
	var s : string;

	s = ACUI_GetRaw( group, varId );
	if ( s == "" )
		return fallback;
	return s == "true";
}

function ACUI_GetInt( group : name, varId : name, fallback : int ) : int
{
	var s : string;
	s = ACUI_GetRaw( group, varId );
	if ( s == "" )
		return fallback;
	return StringToInt( s );
}

// 供界面内切换写入；只改本模组自己的配置项
function ACUI_SetInt( group : name, varId : name, value : int )
{
	var cfg : CInGameConfigWrapper;
	cfg = ACUI_Cfg();
	if ( cfg )
		cfg.SetVarValue( group, varId, IntToString( value ) );
}

// 总启用开关：唯一在 1A 生效的配置项
function ACUI_IsMasterEnabled() : bool
{
	return ACUI_GetBool( 'ACUI_Main', 'ACUI_MasterEnabled' );
}

// ---- 默认值表：ACUI_Main ----
function ACUI_DefIds_Main() : array<name>
{
	var a : array<name>;
	a.PushBack('ACUI_MasterEnabled');
	return a;
}

function ACUI_DefVals_Main() : array<string>
{
	var a : array<string>;
	a.PushBack("false");
	return a;
}

// ---- 默认值表：ACUI_AlcTab ----
function ACUI_DefIds_AlcTab() : array<name>
{
	var a : array<name>;
	a.PushBack('ACUI_AlcMutagenTab');
	a.PushBack('ACUI_AlcTabSort');
	a.PushBack('ACUI_W_Alc_Quest');
	a.PushBack('ACUI_W_Alc_Oil');
	a.PushBack('ACUI_W_Alc_Bomb');
	a.PushBack('ACUI_W_Alc_Mutagen');
	a.PushBack('ACUI_W_Alc_Substance');
	a.PushBack('ACUI_W_Alc_Decoction');
	a.PushBack('ACUI_W_Alc_Alcohol');
	a.PushBack('ACUI_W_Alc_Potion');
	return a;
}

function ACUI_DefVals_AlcTab() : array<string>
{
	var a : array<string>;
	a.PushBack("false");
	a.PushBack("false");
	a.PushBack("1");
	a.PushBack("2");
	a.PushBack("3");
	a.PushBack("4");
	a.PushBack("5");
	a.PushBack("6");
	a.PushBack("7");
	a.PushBack("8");
	return a;
}

// ---- 默认值表：ACUI_AlcRecipe ----
function ACUI_DefIds_AlcRecipe() : array<name>
{
	var a : array<name>;
	a.PushBack('ACUI_Alc_QuestQuality');
	a.PushBack('ACUI_Alc_SubstanceColor');
	a.PushBack('ACUI_Alc_OilTier');
	a.PushBack('ACUI_Alc_BombTier');
	a.PushBack('ACUI_Alc_PotionTier');
	return a;
}

function ACUI_DefVals_AlcRecipe() : array<string>
{
	var a : array<string>;
	a.PushBack("false");
	a.PushBack("false");
	a.PushBack("false");
	a.PushBack("false");
	a.PushBack("false");
	return a;
}

// ---- 默认值表：ACUI_CraftTab ----
function ACUI_DefIds_CraftTab() : array<name>
{
	var a : array<name>;
	a.PushBack('ACUI_Craft_JunkTab');
	a.PushBack('ACUI_Craft_UpgradeSplit');
	a.PushBack('ACUI_CraftTabSort');
	a.PushBack('ACUI_W_Craft_Crossbow');
	a.PushBack('ACUI_W_Craft_Bolt');
	a.PushBack('ACUI_W_Craft_Upgrade');
	a.PushBack('ACUI_W_Craft_RuneStone');
	a.PushBack('ACUI_W_Craft_Sign');
	a.PushBack('ACUI_W_Craft_Tool');
	a.PushBack('ACUI_W_Craft_Component');
	a.PushBack('ACUI_W_Craft_Junk');
	a.PushBack('ACUI_W_Craft_Gloves');
	a.PushBack('ACUI_W_Craft_Armor');
	a.PushBack('ACUI_W_Craft_Trousers');
	a.PushBack('ACUI_W_Craft_Boots');
	a.PushBack('ACUI_W_Craft_SteelSword');
	a.PushBack('ACUI_W_Craft_SilverSword');
	return a;
}

function ACUI_DefVals_CraftTab() : array<string>
{
	var a : array<string>;
	a.PushBack("false");
	a.PushBack("false");
	a.PushBack("false");
	// 权重默认值按新标签顺序：工艺品1 符文2 符记3 升级4 十字弩5 弩箭6 钢剑7 银剑8 胸甲9 手套10 裤子11 靴子12 工具13 组件14
	a.PushBack("5");
	a.PushBack("6");
	a.PushBack("4");
	a.PushBack("2");
	a.PushBack("3");
	a.PushBack("13");
	a.PushBack("14");
	a.PushBack("1");
	a.PushBack("10");
	a.PushBack("9");
	a.PushBack("11");
	a.PushBack("12");
	a.PushBack("7");
	a.PushBack("8");
	return a;
}

// ---- 默认值表：ACUI_CraftRecipe ----
function ACUI_DefIds_CraftRecipe() : array<name>
{
	var a : array<name>;
	a.PushBack('ACUI_Craft_RuneSort');
	a.PushBack('ACUI_Craft_SignSort');
	a.PushBack('ACUI_Craft_ToolSort');
	a.PushBack('ACUI_Craft_CompSort');
	a.PushBack('ACUI_Craft_ArmorSort');
	a.PushBack('ACUI_Craft_WeaponSort');
	a.PushBack('ACUI_Craft_SortAsc');
	return a;
}

function ACUI_DefVals_CraftRecipe() : array<string>
{
	var a : array<string>;
	a.PushBack("false");
	a.PushBack("false");
	a.PushBack("false");
	a.PushBack("false");
	a.PushBack("false");
	a.PushBack("false");
	a.PushBack("false");
	return a;
}

// 逐组补齐空值：只写从未保存过的键，不动玩家已保存的取值
function ACUI_InitGroup( group : name, ids : array<name>, defs : array<string> ) : int
{
	var cfg : CInGameConfigWrapper;
	var n, i, changed : int;
	cfg = ACUI_Cfg();
	if ( !cfg )
	{
		ACUI_LogError( "ACUI_InitGroup", "配置接口为空，跳过默认值" );
		return 0;
	}
	n = ids.Size();
	if ( defs.Size() != n )
	{
		ACUI_LogError( "ACUI_InitGroup", "默认值表长度不一致，跳过" );
		return 0;
	}
	changed = 0;
	for ( i = 0; i < n; i += 1 )
	{
		if ( cfg.GetVarValue( group, ids[ i ] ) == "" )
		{
			cfg.SetVarValue( group, ids[ i ], defs[ i ] );
			changed += 1;
		}
	}
	return changed;
}

// 默认值补齐：只写“键还不存在”的项，玩家已经存过的值一律不动。
function ACUI_InitDefaults()
{
	var changed : int;
	changed = 0;
	changed += ACUI_InitGroup( 'ACUI_Main', ACUI_DefIds_Main(), ACUI_DefVals_Main() );
	changed += ACUI_InitGroup( 'ACUI_AlcTab', ACUI_DefIds_AlcTab(), ACUI_DefVals_AlcTab() );
	changed += ACUI_InitGroup( 'ACUI_AlcRecipe', ACUI_DefIds_AlcRecipe(), ACUI_DefVals_AlcRecipe() );
	changed += ACUI_InitGroup( 'ACUI_CraftTab', ACUI_DefIds_CraftTab(), ACUI_DefVals_CraftTab() );
	changed += ACUI_InitGroup( 'ACUI_CraftRecipe', ACUI_DefIds_CraftRecipe(), ACUI_DefVals_CraftRecipe() );
	if ( changed > 0 )
	{
		theGame.SaveUserSettings();
		ACUI_Log( "已补齐默认值 " + changed + " 项" );
	}
}

