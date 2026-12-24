// ============================================================
// ACUI · 1D 炼金界面（第六版）
//
// 第五版实机教训（已废弃的做法，留档）：
//   在 PopulateData 里调 ForceProcessFlashStorage 去“逼界面吃数据”，
//   结果界面列表整块变空，且 currentDataArrayRef 依旧是 null。
//   说明该接口对本菜单的绑定不起作用，反而把列表刷没了。
//
// 第六版做法：不再读界面数组，直接重建。
//   原生 PopulateData 先跑完（屏幕模块、数量统计等副作用都在），
//   随后在 hooks.ws 里按本模组顺序新建一张同结构数组，
//   逐条照抄原生字段（rarity 仍取 GetItemQualityFromName 的 minQuality），
//   再 SetFlashArray("alchemy.list", 新数组)。
//   引擎在帧末把最后交上去的那张数组推给界面，界面据此分组重排。
//
// 本文件只放纯函数：分类、组内排序键、标题与前缀。
// ============================================================

function ACUI_OnOff( v : bool ) : string
{
	if ( v )
		return "开";
	return "关";
}

function ACUI_UiUnit() : string
{
	return "<b></b>";
}

function ACUI_UiPrefix( count : int ) : string
{
	var s : string;
	var i : int;

	s = "";
	for ( i = 0; i < count; i += 1 )
		s = s + ACUI_UiUnit();
	return s;
}

// ---------- 分类 ----------

// 突变诱发物：成品类型不是煎药，且类型名以 Mutagen 开头或物品带 Mutagen 标签
function ACUI_UiIsMutagen( recipe : SAlchemyRecipe, dm : CDefinitionsManagerAccessor ) : bool
{
	var s : string;

	if ( !dm )
		return false;
	if ( recipe.cookedItemType == EACIT_MutagenPotion )
		return false;

	s = NameToString( recipe.typeName );
	if ( StrStartsWith( s, "Mutagen" ) )
		return true;

	if ( ( recipe.cookedItemType == EACIT_Substance || recipe.cookedItemType == EACIT_Potion ) && dm.ItemHasTag( recipe.cookedItemName, 'Mutagen' ) )
		return true;

	return false;
}

function ACUI_UiRecipeTag( recipe : SAlchemyRecipe, dm : CDefinitionsManagerAccessor, mutagenTab : bool ) : name
{
	if ( ACUI_UiIsMutagen( recipe, dm ) )
	{
		if ( mutagenTab )
			return 'alc_mutagen';
		return 'alc_substance';
	}

	if ( recipe.cookedItemType == EACIT_Quest )
		return 'alc_quest';
	if ( recipe.cookedItemType == EACIT_Oil )
		return 'alc_oil';
	if ( recipe.cookedItemType == EACIT_Bomb )
		return 'alc_bomb';
	if ( recipe.cookedItemType == EACIT_Alcohol )
		return 'alc_alcohol';
	if ( recipe.cookedItemType == EACIT_Potion )
		return 'alc_potion';
	if ( recipe.cookedItemType == EACIT_MutagenPotion )
		return 'alc_decoction';
	if ( recipe.cookedItemType == EACIT_Substance )
		return 'alc_substance';
	return 'alc_other';
}

// 组标题：一律走本地化查找，任何语言都不会出现方块。
// 独立标签名用本模组自己的词条（18 种语言），其余沿用原生分类标题。
function ACUI_UiGroupTitle( tag : name, type : EAlchemyCookedItemType ) : string
{
	var s : string;

	if ( tag == 'alc_mutagen' )
	{
		s = GetLocStringByKeyExt( "option_ACUI_W_Alc_Mutagen" );
		if ( s != "" )
			return s;
	}

	s = GetLocStringByKeyExt( AlchemyCookedItemTypeToLocKey( type ) );
	if ( s != "" )
		return s;

	// 兜底：原版分类词条，再没有就留空（原版在这种情形下也没有标题）
	s = GetLocStringByKeyExt( "item_category_other" );
	if ( s != "" )
		return s;

	if ( tag == 'alc_mutagen' )
		return "Mutagens";
	return "";
}

// ---------- 组内排序 ----------

function ACUI_UiGroupSortOn( tag : name, tabSort : bool ) : bool
{
	if ( !tabSort )
		return false;
	if ( tag == 'alc_quest' )
		return ACUI_GetBool( 'ACUI_AlcRecipe', 'ACUI_Alc_QuestQuality' );
	if ( tag == 'alc_oil' )
		return ACUI_GetBool( 'ACUI_AlcRecipe', 'ACUI_Alc_OilTier' );
	if ( tag == 'alc_bomb' )
		return ACUI_GetBool( 'ACUI_AlcRecipe', 'ACUI_Alc_BombTier' );
	if ( tag == 'alc_potion' )
		return ACUI_GetBool( 'ACUI_AlcRecipe', 'ACUI_Alc_PotionTier' );
	if ( tag == 'alc_mutagen' || tag == 'alc_substance' )
		return ACUI_GetBool( 'ACUI_AlcRecipe', 'ACUI_Alc_SubstanceColor' );
	return false;
}

// 任务物品：按成品品质（白 < 蓝 < 黄 < 橙 < 绿）
function ACUI_UiQualityRank( recipe : SAlchemyRecipe ) : int
{
	var minQ : int;
	var maxQ : int;

	minQ = 0;
	maxQ = 0;
	thePlayer.inv.GetItemQualityFromName( recipe.cookedItemName, minQ, maxQ );
	if ( minQ <= 0 )
		return 0;
	return minQ;
}

// 剑油 / 魔药 / 炸弹：基础(1) < 强化(2) < 高等(3)，配方 level 即梯度
function ACUI_UiTierRank( recipe : SAlchemyRecipe ) : int
{
	if ( recipe.level <= 1 )
		return 1;
	if ( recipe.level == 2 )
		return 2;
	return 3;
}

// 诱发物颜色：成品名含 red / blue / green
function ACUI_UiColorRank( itemName : name ) : int
{
	var s : string;

	s = StrLower( NameToString( itemName ) );
	if ( StrContains( s, "red" ) )
		return 1;
	if ( StrContains( s, "blue" ) )
		return 2;
	if ( StrContains( s, "green" ) )
		return 3;
	return 4;
}

// 诱发物效力：Lesser(1) < 普通(2) < Greater(3)，同色时普通与强效相邻
function ACUI_UiPotencyRank( itemName : name ) : int
{
	var s : string;

	s = StrLower( NameToString( itemName ) );
	if ( StrStartsWith( s, "lesser" ) )
		return 1;
	if ( StrStartsWith( s, "greater" ) )
		return 3;
	return 2;
}

function ACUI_UiNameCmp( a : name, b : name ) : int
{
	return StrCmp( NameToString( a ), NameToString( b ) );
}

function ACUI_UiCompareRecipes( a : SAlchemyRecipe, b : SAlchemyRecipe, tag : name, dm : CDefinitionsManagerAccessor ) : int
{
	var ra : int;
	var rb : int;

	if ( tag == 'alc_quest' )
	{
		ra = ACUI_UiQualityRank( a );
		rb = ACUI_UiQualityRank( b );
		if ( ra != rb )
			return ra - rb;
		return ACUI_UiNameCmp( a.recipeName, b.recipeName );
	}

	if ( tag == 'alc_oil' || tag == 'alc_bomb' || tag == 'alc_potion' )
	{
		ra = ACUI_UiTierRank( a );
		rb = ACUI_UiTierRank( b );
		if ( ra != rb )
			return ra - rb;
		return ACUI_UiNameCmp( a.recipeName, b.recipeName );
	}

	if ( tag == 'alc_mutagen' )
	{
		ra = ACUI_UiColorRank( a.cookedItemName );
		rb = ACUI_UiColorRank( b.cookedItemName );
		if ( ra != rb )
			return ra - rb;
		ra = ACUI_UiPotencyRank( a.cookedItemName );
		rb = ACUI_UiPotencyRank( b.cookedItemName );
		if ( ra != rb )
			return ra - rb;
		return ACUI_UiNameCmp( a.recipeName, b.recipeName );
	}

	if ( tag == 'alc_substance' )
	{
		// 组内突变诱发物排最前，其余按颜色/效力
		if ( ACUI_UiIsMutagen( a, dm ) && !ACUI_UiIsMutagen( b, dm ) )
			return -1;
		if ( !ACUI_UiIsMutagen( a, dm ) && ACUI_UiIsMutagen( b, dm ) )
			return 1;
		ra = ACUI_UiColorRank( a.cookedItemName );
		rb = ACUI_UiColorRank( b.cookedItemName );
		if ( ra != rb )
			return ra - rb;
		ra = ACUI_UiPotencyRank( a.cookedItemName );
		rb = ACUI_UiPotencyRank( b.cookedItemName );
		if ( ra != rb )
			return ra - rb;
		return ACUI_UiNameCmp( a.recipeName, b.recipeName );
	}

	return 0;
}

// 组内下标插入排序（稳定）
function ACUI_UiSortIndices( idxs : array<int>, recipes : array<SAlchemyRecipe>, tag : name, dm : CDefinitionsManagerAccessor ) : array<int>
{
	var work : array<int>;
	var i : int;
	var j : int;
	var cur : int;

	work = idxs;
	for ( i = 1; i < work.Size(); i += 1 )
	{
		cur = work[ i ];
		j = i - 1;
		while ( j >= 0 && ACUI_UiCompareRecipes( recipes[ work[ j ] ], recipes[ cur ], tag, dm ) > 0 )
		{
			work[ j + 1 ] = work[ j ];
			j -= 1;
		}
		work[ j + 1 ] = cur;
	}
	return work;
}

// ---------- 写回界面 ----------

// 只改 4 个显示/状态字段；rarity 等原生字段一律不碰
function ACUI_AlcRewriteFlash( planRecipe : array<name>, planHead : array<string>, planPrefix : array<int>, planTag : array<name>, planOpened : array<bool>, flashModule : CScriptedFlashObject, storage : CScriptedFlashValueStorage )
{
	var listModule : CScriptedFlashObject;
	var arr : CScriptedFlashArray;
	var row : CScriptedFlashObject;
	var tagU : int;
	var label : string;
	var cnt : int;
	var hit : int;
	var found : int;
	var i : int;
	var j : int;

	if ( !flashModule || !storage )
		return;
	if ( planRecipe.Size() == 0 )
		return;

	listModule = flashModule.GetMemberFlashObject( "mcMainListModule" );
	if ( !listModule )
	{
		ACUI_Log( "1D 炼金 UI 未找到列表模块" );
		return;
	}

	arr = listModule.GetMemberFlashArray( "currentDataArrayRef" );
	if ( !arr )
	{
		ACUI_Log( "1D 炼金 UI 仍未取得列表数组" );
		return;
	}

	cnt = arr.GetLength();
	found = 0;
	for ( i = 0; i < cnt; i += 1 )
	{
		row = arr.GetElementFlashObject( i );
		if ( !row )
			continue;

		tagU = row.GetMemberFlashUInt( "tag" );
		hit = -1;
		for ( j = 0; j < planRecipe.Size(); j += 1 )
		{
			if ( NameToFlashUInt( planRecipe[ j ] ) == tagU )
			{
				hit = j;
				break;
			}
		}
		if ( hit < 0 )
			continue;

		row.SetMemberFlashString( "dropDownLabel", planHead[ hit ] );
		label = row.GetMemberFlashString( "label" );
		if ( planPrefix[ hit ] > 0 )
			row.SetMemberFlashString( "label", ACUI_UiPrefix( planPrefix[ hit ] ) + label );
		row.SetMemberFlashUInt( "dropDownTag", NameToFlashUInt( planTag[ hit ] ) );
		row.SetMemberFlashBool( "dropDownOpened", planOpened[ hit ] );
		found += 1;
	}

	// 交还同一张数组并逼界面重排一次
	storage.SetFlashArray( "alchemy.list", arr );

	ACUI_Log( "1D 炼金 UI 已写入排序键 行=" + IntToString( cnt ) + " 命中=" + IntToString( found ) );
}
