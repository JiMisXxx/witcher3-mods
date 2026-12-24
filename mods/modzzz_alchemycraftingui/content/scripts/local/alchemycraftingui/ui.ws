// ============================================================
// ACUI · 选项置灰层（1A / 1D）
// 原生 UserConfig 不能按条件禁用子项；这里借用原生通道
// "options.update_disabled"（{tag, disabled} 数组）在运行时把指定行
// 置灰并锁输入，做法与本机 modWearableLantern 相同。
// 规则（用户 2026-12-08 口径）：
//  · 一级标签自定义排序关闭 → 本页全部权重行置灰
//  · 突变诱发物独立标签关闭 → 突变诱发物权重置灰
//  · 炼金权重出现重复数字 → 只有重复的那两行可调，其余权重行置灰；
//    排序照常生效，重复项按默认标签顺序排（实现见 hooks.ws / sort.ws）
//  · 隐藏废品标签开启 → 废品权重置灰
//  · 拆分升级标签关闭 → 符文石/符记权重置灰；开启 → 升级权重置灰
// ============================================================

// 炼金权重行顺序必须与 XML 行序、默认值表一致
function ACUI_AlcWeightVars() : array<name>
{
	var a : array<name>;

	a.PushBack( 'ACUI_W_Alc_Quest' );
	a.PushBack( 'ACUI_W_Alc_Oil' );
	a.PushBack( 'ACUI_W_Alc_Bomb' );
	a.PushBack( 'ACUI_W_Alc_Mutagen' );
	a.PushBack( 'ACUI_W_Alc_Substance' );
	a.PushBack( 'ACUI_W_Alc_Decoction' );
	a.PushBack( 'ACUI_W_Alc_Alcohol' );
	a.PushBack( 'ACUI_W_Alc_Potion' );
	return a;
}

function ACUI_AlcWeightVals() : array<int>
{
	var a : array<int>;
	var ids : array<name>;
	var s : string;
	var i : int;

	ids = ACUI_AlcWeightVars();
	for ( i = 0; i < ids.Size(); i += 1 )
	{
		s = ACUI_GetRaw( 'ACUI_AlcTab', ids[ i ] );
		if ( s == "" )
			a.PushBack( i + 1 );
		else
			a.PushBack( StringToInt( s ) );
	}
	return a;
}

// 参与排序的行：突变诱发物独立标签关闭时该行不参与（本身已被置灰）
function ACUI_AlcWeightActive( mutagenTab : bool ) : array<int>
{
	var a : array<int>;
	var i : int;

	for ( i = 0; i < 8; i += 1 )
	{
		if ( i == 3 && !mutagenTab )
			a.PushBack( 0 );
		else
			a.PushBack( 1 );
	}
	return a;
}

// 标出“参与了重复”的行；重复项的权重相同，排序时按默认顺序处理
function ACUI_DupFlags( vals : array<int>, active : array<int> ) : array<int>
{
	var flags : array<int>;
	var i : int;
	var j : int;

	for ( i = 0; i < vals.Size(); i += 1 )
	{
		flags.PushBack( 0 );
		if ( active.Size() <= i || active[ i ] == 0 )
			continue;
		for ( j = 0; j < vals.Size(); j += 1 )
		{
			if ( j == i )
				continue;
			if ( active.Size() <= j || active[ j ] == 0 )
				continue;
			if ( vals[ j ] == vals[ i ] )
			{
				flags[ i ] = 1;
				break;
			}
		}
	}
	return flags;
}

function ACUI_AlcDupFlags( vals : array<int>, active : array<int> ) : array<int>
{
	return ACUI_DupFlags( vals, active );
}

// ---------- 工艺十四项权重 ----------

function ACUI_CraftWeightVars() : array<name>
{
	var a : array<name>;

	a.PushBack( 'ACUI_W_Craft_Crossbow' );
	a.PushBack( 'ACUI_W_Craft_Bolt' );
	a.PushBack( 'ACUI_W_Craft_Upgrade' );
	a.PushBack( 'ACUI_W_Craft_RuneStone' );
	a.PushBack( 'ACUI_W_Craft_Sign' );
	a.PushBack( 'ACUI_W_Craft_Tool' );
	a.PushBack( 'ACUI_W_Craft_Component' );
	a.PushBack( 'ACUI_W_Craft_Junk' );
	a.PushBack( 'ACUI_W_Craft_Gloves' );
	a.PushBack( 'ACUI_W_Craft_Armor' );
	a.PushBack( 'ACUI_W_Craft_Trousers' );
	a.PushBack( 'ACUI_W_Craft_Boots' );
	a.PushBack( 'ACUI_W_Craft_SteelSword' );
	a.PushBack( 'ACUI_W_Craft_SilverSword' );
	return a;
}

function ACUI_CraftWeightVals() : array<int>
{
	var a : array<int>;
	var ids : array<name>;
	var s : string;
	var i : int;

	ids = ACUI_CraftWeightVars();
	for ( i = 0; i < ids.Size(); i += 1 )
	{
		s = ACUI_GetRaw( 'ACUI_CraftTab', ids[ i ] );
		if ( s == "" )
			a.PushBack( i + 1 );
		else
			a.PushBack( StringToInt( s ) );
	}
	return a;
}

// 参与排序的行：拆分关闭时符文石/符记不参与，拆分开启时升级不参与；隐藏废品时废品不参与。
// 行顺序：十字弓、弩箭、升级、符文石、符记、工具、组件、废品、手套、胸甲、裤子、靴子、钢剑、银剑。
function ACUI_CraftWeightActive( junk : bool, split : bool ) : array<int>
{
	var a : array<int>;
	var i : int;

	for ( i = 0; i < 14; i += 1 )
	{
		if ( i == 2 && split )
			a.PushBack( 0 );
		else if ( ( i == 3 || i == 4 ) && !split )
			a.PushBack( 0 );
		else if ( i == 7 && junk )
			a.PushBack( 0 );
		else
			a.PushBack( 1 );
	}
	return a;
}

function ACUI_IsAffectingOption( optionName : name ) : bool
{
	// 炼金/工艺权重改动可能产生/解除重复，需要立刻重算置灰范围
	if ( StrStartsWith( NameToString( optionName ), "ACUI_W_Alc_" ) )
		return true;
	if ( StrStartsWith( NameToString( optionName ), "ACUI_W_Craft_" ) )
		return true;
	if ( optionName == 'ACUI_AlcTabSort' ) return true;
	if ( optionName == 'ACUI_AlcMutagenTab' ) return true;
	if ( optionName == 'ACUI_CraftTabSort' ) return true;
	if ( optionName == 'ACUI_Craft_JunkTab' ) return true;
	if ( optionName == 'ACUI_Craft_UpgradeSplit' ) return true;
	return false;
}

function ACUI_PushRowState( storage : CScriptedFlashValueStorage, arr : CScriptedFlashArray, varId : name, disabled : bool )
{
	var o : CScriptedFlashObject;

	o = storage.CreateTempFlashObject();
	o.SetMemberFlashUInt( "tag", NameToFlashUInt( varId ) );
	o.SetMemberFlashBool( "disabled", disabled );
	arr.PushBackFlashObject( o );
}

@addMethod( CR4IngameMenu )
function ACUI_RefreshOptionStates()
{
	var arr : CScriptedFlashArray;
	var alcSort, mutagenTab, craftSort, junkHidden, upgradeSplit : bool;
	var alcIds : array<name>;
	var alcVals, alcActive, alcDup : array<int>;
	var craftIds : array<name>;
	var craftVals, craftActive, craftDup : array<int>;
	var i, alcDupAny, craftDupAny : int;
	var lockByDup : bool;
	var craftLock : bool;

	if ( !theGame || !m_flashValueStorage )
		return;

	alcSort = ACUI_GetBool( 'ACUI_AlcTab', 'ACUI_AlcTabSort' );
	mutagenTab = ACUI_GetBool( 'ACUI_AlcTab', 'ACUI_AlcMutagenTab' );

	craftSort = ACUI_GetBool( 'ACUI_CraftTab', 'ACUI_CraftTabSort' );
	junkHidden = ACUI_GetBool( 'ACUI_CraftTab', 'ACUI_Craft_JunkTab' );
	upgradeSplit = ACUI_GetBool( 'ACUI_CraftTab', 'ACUI_Craft_UpgradeSplit' );

	arr = m_flashValueStorage.CreateTempFlashArray();

	// 炼金：标签排序 + 同权重锁定
	alcIds = ACUI_AlcWeightVars();
	alcVals = ACUI_AlcWeightVals();
	alcActive = ACUI_AlcWeightActive( mutagenTab );
	alcDup = ACUI_AlcDupFlags( alcVals, alcActive );

	alcDupAny = 0;
	for ( i = 0; i < alcDup.Size(); i += 1 )
	{
		if ( alcDup[ i ] == 1 )
			alcDupAny = 1;
	}

	for ( i = 0; i < alcIds.Size(); i += 1 )
	{
		lockByDup = false;
		if ( alcDupAny == 1 && alcDup[ i ] == 0 )
			lockByDup = true;
		ACUI_PushRowState( m_flashValueStorage, arr, alcIds[ i ], !alcSort || lockByDup || ( i == 3 && !mutagenTab ) );
	}

	// 工艺：标签排序 + 同权重锁定
	craftIds = ACUI_CraftWeightVars();
	craftVals = ACUI_CraftWeightVals();
	craftActive = ACUI_CraftWeightActive( junkHidden, upgradeSplit );
	craftDup = ACUI_DupFlags( craftVals, craftActive );

	craftDupAny = 0;
	for ( i = 0; i < craftDup.Size(); i += 1 )
	{
		if ( craftDup[ i ] == 1 )
			craftDupAny = 1;
	}

	for ( i = 0; i < craftIds.Size(); i += 1 )
	{
		craftLock = false;
		if ( craftDupAny == 1 && craftDup[ i ] == 0 )
			craftLock = true;
		ACUI_PushRowState( m_flashValueStorage, arr, craftIds[ i ], !craftSort || craftLock || craftActive[ i ] == 0 );
	}

	m_flashValueStorage.SetFlashArray( "options.update_disabled", arr );
	theGame.GetGuiManager().ForceProcessFlashStorage();
}
