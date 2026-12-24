// ============================================================
// ACUI · 1B 规则引擎（算法层）
// 本批只做算法与常量，不接界面、不读工匠权限；1C 起接权限数据。
// 排序口径（功能规格「一级标签权重排序」）：
//   1) 权重小的在前；
//   2) 权重相同按标签 ID 升序（不区分大小写，与原生 ArraySortNames 一致）；
//   3) 权重表出现重复或越界时，按标签 ID 升序重新分配 1..N 的唯一权重。
// 差异说明：原生 ArraySortNamesByKey 的交换写法有缺陷（keys[start+1] 被覆盖），
//           这里不调用它，改用自写的稳定插入排序，避免排序结果错乱。
// 注意：out 是 WitcherScript 的输出参数修饰符，不能当变量名，本文件统一用 buf。
// ============================================================

// ---------- 基础比较 ----------

// 标签排序比较：先权重，后 ID（升序）；返回 <0 / 0 / >0
function ACUI_CompareTagOrder( weightA : int, idA : name, weightB : int, idB : name ) : int
{
	if ( weightA < weightB )
		return -1;
	if ( weightA > weightB )
		return 1;
	return StrCmp( StrLower( NameToString( idA ) ), StrLower( NameToString( idB ) ) );
}

// 档位比较：先档位，后 ID；档位值由下方 Rank 函数给出
function ACUI_CompareRankThenId( rankA : int, idA : name, rankB : int, idB : name ) : int
{
	if ( rankA < rankB )
		return -1;
	if ( rankA > rankB )
		return 1;
	return StrCmp( StrLower( NameToString( idA ) ), StrLower( NameToString( idB ) ) );
}

// ---------- 权重表兜底 ----------

// 默认权重：按传入顺序 1..N（长度不一致时的回退）
function ACUI_DefaultWeights( count : int ) : array<int>
{
	var buf : array<int>;
	var i : int;

	for ( i = 1; i <= count; i += 1 )
		buf.PushBack( i );
	return buf;
}

// 插入排序给出下标顺序，稳定；比较器负责权重与 ID 两级
function ACUI_SortTagIndices( ids : array<name>, weights : array<int> ) : array<int>
{
	var order : array<int>;
	var i : int;
	var j : int;
	var placed : bool;

	for ( i = 0; i < ids.Size(); i += 1 )
	{
		placed = false;
		for ( j = 0; j < order.Size(); j += 1 )
		{
			if ( ACUI_CompareTagOrder( weights[ i ], ids[ i ], weights[ order[ j ] ], ids[ order[ j ] ] ) < 0 )
			{
				order.Insert( j, i );
				placed = true;
				break;
			}
		}
		if ( !placed )
			order.PushBack( i );
	}
	return order;
}

// 只按 ID 升序给出下标顺序（权重全部设 0，交给比较器走 ID 分支）
function ACUI_SortIndicesById( ids : array<name> ) : array<int>
{
	var zeros : array<int>;
	var i : int;

	for ( i = 0; i < ids.Size(); i += 1 )
		zeros.PushBack( 0 );
	return ACUI_SortTagIndices( ids, zeros );
}

// 权重表校验：
//   长度不一致 → 按传入顺序 1..N；
//   重复或越界 → 按标签 ID 升序重新分配 1..N；
//   正常 → 原样返回。
function ACUI_NormalizeWeights( ids : array<name>, weights : array<int> ) : array<int>
{
	var buf : array<int>;
	var counts : array<int>;
	var order : array<int>;
	var i : int;
	var n : int;
	var w : int;
	var bad : bool;

	n = ids.Size();
	if ( n <= 0 )
		return buf;
	if ( weights.Size() != n )
		return ACUI_DefaultWeights( n );

	for ( i = 0; i <= n; i += 1 )
		counts.PushBack( 0 );

	bad = false;
	for ( i = 0; i < n; i += 1 )
	{
		w = weights[ i ];
		if ( w < 1 || w > n )
		{
			bad = true;
		}
		else
		{
			counts[ w ] = counts[ w ] + 1;
			if ( counts[ w ] > 1 )
				bad = true;
		}
	}

	if ( !bad )
	{
		for ( i = 0; i < n; i += 1 )
			buf.PushBack( weights[ i ] );
		return buf;
	}

	order = ACUI_SortIndicesById( ids );
	for ( i = 0; i < n; i += 1 )
		buf.PushBack( 0 );
	for ( i = 0; i < n; i += 1 )
		buf[ order[ i ] ] = i + 1;
	return buf;
}

// 对外主入口：给标签 ID 与权重，返回排序后的标签 ID
function ACUI_SortTagsByWeight( ids : array<name>, weights : array<int> ) : array<name>
{
	var norm : array<int>;
	var order : array<int>;
	var buf : array<name>;
	var i : int;

	norm = ACUI_NormalizeWeights( ids, weights );
	order = ACUI_SortTagIndices( ids, norm );
	for ( i = 0; i < order.Size(); i += 1 )
		buf.PushBack( ids[ order[ i ] ] );
	return buf;
}

// 1C 相对排序专用：不做 1..N 归一化，保留从全局权重表裁剪出来的稀疏权重。
// 前提是同一标签集合内权重唯一；若长度不符则回退到带兜底的版本。
function ACUI_SortTagsByWeightRaw( ids : array<name>, weights : array<int> ) : array<name>
{
	var order : array<int>;
	var buf : array<name>;
	var i : int;

	if ( weights.Size() != ids.Size() )
		return ACUI_SortTagsByWeight( ids, weights );

	order = ACUI_SortTagIndices( ids, weights );
	for ( i = 0; i < order.Size(); i += 1 )
		buf.PushBack( ids[ order[ i ] ] );
	return buf;
}

// 1D 体验版：允许重复权重，重复时按“默认标签顺序”排，
// 不再按标签 ID 字符串排。默认顺序即权重表 1..N 对应的规范标签次序。
function ACUI_TagRanks( ids : array<name>, order : array<name> ) : array<int>
{
	var buf : array<int>;
	var i : int;
	var j : int;
	var found : bool;

	for ( i = 0; i < ids.Size(); i += 1 )
	{
		found = false;
		for ( j = 0; j < order.Size(); j += 1 )
		{
			if ( ids[ i ] == order[ j ] )
			{
				buf.PushBack( j );
				found = true;
				break;
			}
		}
		if ( !found )
			buf.PushBack( order.Size() + 1 );
	}
	return buf;
}

function ACUI_CompareTagOrderRank( weightA : int, rankA : int, idA : name, weightB : int, rankB : int, idB : name ) : int
{
	if ( weightA < weightB )
		return -1;
	if ( weightA > weightB )
		return 1;
	if ( rankA < rankB )
		return -1;
	if ( rankA > rankB )
		return 1;
	return StrCmp( StrLower( NameToString( idA ) ), StrLower( NameToString( idB ) ) );
}

function ACUI_SortTagIndicesByRank( ids : array<name>, ranks : array<int>, weights : array<int> ) : array<int>
{
	var order : array<int>;
	var i : int;
	var j : int;
	var placed : bool;

	for ( i = 0; i < ids.Size(); i += 1 )
	{
		placed = false;
		for ( j = 0; j < order.Size(); j += 1 )
		{
			if ( ACUI_CompareTagOrderRank( weights[ i ], ranks[ i ], ids[ i ], weights[ order[ j ] ], ranks[ order[ j ] ], ids[ order[ j ] ] ) < 0 )
			{
				order.Insert( j, i );
				placed = true;
				break;
			}
		}
		if ( !placed )
			order.PushBack( i );
	}
	return order;
}

function ACUI_SortTagsByWeightRank( ids : array<name>, ranks : array<int>, weights : array<int> ) : array<name>
{
	var order : array<int>;
	var buf : array<name>;
	var i : int;

	if ( ranks.Size() != ids.Size() || weights.Size() != ids.Size() )
		return ACUI_SortTagsByWeightRaw( ids, weights );

	order = ACUI_SortTagIndicesByRank( ids, ranks, weights );
	for ( i = 0; i < order.Size(); i += 1 )
		buf.PushBack( ids[ order[ i ] ] );
	return buf;
}

// 交互改权重时用：从 desired 起向后找空位，越过 N 回到 1（首尾循环）
// 只保证“修改项顺延到空位”，不动其他项的权重；1D/1E 的权重编辑调用
function ACUI_FindFreeWeight( weights : array<int>, skipIndex : int, desired : int, count : int ) : int
{
	var used : array<int>;
	var i : int;
	var slot : int;

	if ( count <= 0 )
		return desired;

	for ( i = 0; i <= count; i += 1 )
		used.PushBack( 0 );

	for ( i = 0; i < weights.Size(); i += 1 )
	{
		if ( i == skipIndex )
			continue;
		if ( weights[ i ] >= 1 && weights[ i ] <= count )
			used[ weights[ i ] ] = 1;
	}

	slot = desired;
	if ( slot < 1 || slot > count )
		slot = 1;

	for ( i = 0; i < count; i += 1 )
	{
		if ( used[ slot ] == 0 )
			return slot;
		slot += 1;
		if ( slot > count )
			slot = 1;
	}
	return desired;
}

// ---------- 档位链常量 ----------
// 取值用内部记号，不依赖本地化文本；1D/1E 从原生数据映射到这些记号。

// 品质：白 < 蓝 < 黄 < 橙 < 绿（绿仅套装开关置左时用于护甲/武器）
function ACUI_QualityRank( q : name ) : int
{
	switch ( q )
	{
		case 'q_common':
			return 1;
		case 'q_magic':
			return 2;
		case 'q_rare':
			return 3;
		case 'q_relic':
			return 4;
		case 'q_set':
			return 5;
	}
	return 0;
}

// 炼金梯度：基础 < 强化 < 高等（剑油、魔药、炸弹）
function ACUI_GradientRank( g : name ) : int
{
	switch ( g )
	{
		case 'g_base':
			return 1;
		case 'g_enhanced':
			return 2;
		case 'g_superior':
			return 3;
	}
	return 0;
}

// 符记/符文石：次级 < 普通 < 高级
function ACUI_RuneTierRank( t : name ) : int
{
	switch ( t )
	{
		case 'r_lesser':
			return 1;
		case 'r_normal':
			return 2;
		case 'r_greater':
			return 3;
	}
	return 0;
}

// 工具：业余 < 资深 < 大师
function ACUI_ToolTierRank( t : name ) : int
{
	switch ( t )
	{
		case 't_amateur':
			return 1;
		case 't_journeyman':
			return 2;
		case 't_master':
			return 3;
	}
	return 0;
}

// 猎魔人套装品阶：普通 < 强化 < 高等 < 极品 < 宗师
function ACUI_SetTierRank( t : name ) : int
{
	switch ( t )
	{
		case 's_normal':
			return 1;
		case 's_enhanced':
			return 2;
		case 's_superior':
			return 3;
		case 's_master':
			return 4;
		case 's_grandmaster':
			return 5;
	}
	return 0;
}

// ---------- 1C 过滤工具 ----------

// 用“界面实际存在的标签”过滤权重表成员，保持权重表原顺序
function ACUI_FilterTagsByPresent( ids : array<name>, present : array<name> ) : array<name>
{
	var buf : array<name>;
	var i : int;
	var j : int;
	var found : bool;

	for ( i = 0; i < ids.Size(); i += 1 )
	{
		found = false;
		for ( j = 0; j < present.Size(); j += 1 )
		{
			if ( ids[ i ] == present[ j ] )
			{
				found = true;
				break;
			}
		}
		if ( found )
			buf.PushBack( ids[ i ] );
	}
	return buf;
}

// 1C 的权限扫描、标签重建与缓存见 scan.ws：
//   ACUI_BuildCraftTags / ACUI_BuildAlchemyTags
// 此处不再保留返回空数组的占位函数，避免 1D 误接到空集合。

// ---------- 1B 自检 ----------

// 打乱的测试标签，用来验证“同权重按 ID 升序”不是靠输入顺序蒙对
function ACUI_TestIdsShuffled() : array<name>
{
	var a : array<name>;

	a.PushBack( 'T_C' );
	a.PushBack( 'T_A' );
	a.PushBack( 'T_H' );
	a.PushBack( 'T_B' );
	a.PushBack( 'T_G' );
	a.PushBack( 'T_D' );
	a.PushBack( 'T_F' );
	a.PushBack( 'T_E' );
	return a;
}

// 升序的对照数组：T_A..T_H
function ACUI_TestIdsAsc() : array<name>
{
	var a : array<name>;

	a.PushBack( 'T_A' );
	a.PushBack( 'T_B' );
	a.PushBack( 'T_C' );
	a.PushBack( 'T_D' );
	a.PushBack( 'T_E' );
	a.PushBack( 'T_F' );
	a.PushBack( 'T_G' );
	a.PushBack( 'T_H' );
	return a;
}

function ACUI_TestIdsReversed( ids : array<name> ) : array<name>
{
	var a : array<name>;
	var i : int;

	for ( i = ids.Size() - 1; i >= 0; i -= 1 )
		a.PushBack( ids[ i ] );
	return a;
}

function ACUI_JoinNames( ids : array<name> ) : string
{
	var s : string;
	var i : int;

	for ( i = 0; i < ids.Size(); i += 1 )
	{
		if ( i > 0 )
			s += ">";
		s += NameToString( ids[ i ] );
	}
	return s;
}

function ACUI_PassText( ok : bool ) : string
{
	if ( ok )
		return "通过";
	return "失败";
}

function ACUI_CheckOrder( ids : array<name>, weights : array<int>, expected : array<name> ) : bool
{
	var got : array<name>;
	var i : int;

	got = ACUI_SortTagsByWeight( ids, weights );
	if ( got.Size() != expected.Size() )
		return false;
	for ( i = 0; i < got.Size(); i += 1 )
	{
		if ( got[ i ] != expected[ i ] )
			return false;
	}
	return true;
}

// 档位链单调性检查：每一组都必须由低到高严格递增
function ACUI_CheckTierChains() : bool
{
	if ( ACUI_QualityRank( 'q_common' ) != 1 )
		return false;
	if ( ACUI_QualityRank( 'q_magic' ) != 2 )
		return false;
	if ( ACUI_QualityRank( 'q_rare' ) != 3 )
		return false;
	if ( ACUI_QualityRank( 'q_relic' ) != 4 )
		return false;
	if ( ACUI_QualityRank( 'q_set' ) != 5 )
		return false;
	if ( ACUI_QualityRank( 'q_unknown' ) != 0 )
		return false;

	if ( ACUI_GradientRank( 'g_base' ) != 1 )
		return false;
	if ( ACUI_GradientRank( 'g_enhanced' ) != 2 )
		return false;
	if ( ACUI_GradientRank( 'g_superior' ) != 3 )
		return false;

	if ( ACUI_RuneTierRank( 'r_lesser' ) != 1 )
		return false;
	if ( ACUI_RuneTierRank( 'r_normal' ) != 2 )
		return false;
	if ( ACUI_RuneTierRank( 'r_greater' ) != 3 )
		return false;

	if ( ACUI_ToolTierRank( 't_amateur' ) != 1 )
		return false;
	if ( ACUI_ToolTierRank( 't_journeyman' ) != 2 )
		return false;
	if ( ACUI_ToolTierRank( 't_master' ) != 3 )
		return false;

	if ( ACUI_SetTierRank( 's_normal' ) != 1 )
		return false;
	if ( ACUI_SetTierRank( 's_enhanced' ) != 2 )
		return false;
	if ( ACUI_SetTierRank( 's_superior' ) != 3 )
		return false;
	if ( ACUI_SetTierRank( 's_master' ) != 4 )
		return false;
	if ( ACUI_SetTierRank( 's_grandmaster' ) != 5 )
		return false;

	return true;
}

// 返回逐条自检文本；最后一条是汇总
function ACUI_SelfTest1B() : array<string>
{
	var lines : array<string>;
	var ids : array<name>;
	var idsAsc : array<name>;
	var expected : array<name>;
	var w : array<int>;
	var i : int;
	var passed : int;
	var total : int;
	var ok : bool;

	passed = 0;
	total = 0;
	ids = ACUI_TestIdsShuffled();
	idsAsc = ACUI_TestIdsAsc();

	// A 基本权重：1..8 递增，结果应保持传入顺序
	w.Clear();
	for ( i = 1; i <= 8; i += 1 )
		w.PushBack( i );
	ok = ACUI_CheckOrder( ids, w, ids );
	lines.PushBack( "A 基本权重 " + ACUI_PassText( ok ) + " 实序 " + ACUI_JoinNames( ACUI_SortTagsByWeight( ids, w ) ) );
	if ( ok )
		passed += 1;
	total += 1;

	// B 倒序权重：8..1，结果应完全反转
	w.Clear();
	for ( i = 8; i >= 1; i -= 1 )
		w.PushBack( i );
	expected = ACUI_TestIdsReversed( ids );
	ok = ACUI_CheckOrder( ids, w, expected );
	lines.PushBack( "B 倒序权重 " + ACUI_PassText( ok ) + " 实序 " + ACUI_JoinNames( ACUI_SortTagsByWeight( ids, w ) ) );
	if ( ok )
		passed += 1;
	total += 1;

	// C 重复权重：1,1,2,2,3,3,4,4 → 兜底按 ID 升序重分配 → T_A..T_H
	w.Clear();
	w.PushBack( 1 );
	w.PushBack( 1 );
	w.PushBack( 2 );
	w.PushBack( 2 );
	w.PushBack( 3 );
	w.PushBack( 3 );
	w.PushBack( 4 );
	w.PushBack( 4 );
	ok = ACUI_CheckOrder( ids, w, idsAsc );
	lines.PushBack( "C 重复权重 " + ACUI_PassText( ok ) + " 实序 " + ACUI_JoinNames( ACUI_SortTagsByWeight( ids, w ) ) );
	if ( ok )
		passed += 1;
	total += 1;

	// D 同权重：全部 4 → 按 ID 升序 → T_A..T_H
	w.Clear();
	for ( i = 0; i < 8; i += 1 )
		w.PushBack( 4 );
	ok = ACUI_CheckOrder( ids, w, idsAsc );
	lines.PushBack( "D 同权重 " + ACUI_PassText( ok ) + " 实序 " + ACUI_JoinNames( ACUI_SortTagsByWeight( ids, w ) ) );
	if ( ok )
		passed += 1;
	total += 1;

	// E 越界权重：0/9 混排 → 兜底按 ID 升序 → T_A..T_H
	w.Clear();
	w.PushBack( 0 );
	w.PushBack( 9 );
	w.PushBack( 0 );
	w.PushBack( 9 );
	w.PushBack( 0 );
	w.PushBack( 9 );
	w.PushBack( 0 );
	w.PushBack( 9 );
	ok = ACUI_CheckOrder( ids, w, idsAsc );
	lines.PushBack( "E 越界权重 " + ACUI_PassText( ok ) + " 实序 " + ACUI_JoinNames( ACUI_SortTagsByWeight( ids, w ) ) );
	if ( ok )
		passed += 1;
	total += 1;

	// F 档位链：品质/梯度/符记/工具/套装五组常量的档位值必须严格递增
	ok = ACUI_CheckTierChains();
	lines.PushBack( "F 档位链 " + ACUI_PassText( ok ) );
	if ( ok )
		passed += 1;
	total += 1;

	lines.PushBack( "汇总 " + IntToString( passed ) + "/" + IntToString( total ) + " 通过" );
	return lines;
}

// 把自检结果逐条推到屏幕左上角通知，并同步写 ACUI 日志通道
function ACUI_ShowSelfTest1B() : void
{
	var lines : array<string>;
	var i : int;

	if ( !theGame || !theGame.GetGuiManager() )
		return;

	lines = ACUI_SelfTest1B();
	for ( i = 0; i < lines.Size(); i += 1 )
	{
		ACUI_Log( "1B " + lines[ i ] );
		theGame.GetGuiManager().ShowNotification( "1B " + lines[ i ], 4000, true );
	}
}

// ============================================================
// 1E 工艺界面：组标题、档位与比较
// 与 1D 一致：只算显示顺序，不改任何配方/物品数据。
// ============================================================

// 一级标签标题：一律走本地化查找，合并组用本模组自己的词条（18 种语言）。
function ACUI_UiCraftTitle( tag : name, cat : name ) : string
{
	var loc : string;

	if ( tag == 'craft_upgrade' )
	{
		loc = GetLocStringByKeyExt( "option_ACUI_W_Craft_Upgrade" );
		if ( loc != "" )
			return loc;
	}
	if ( tag == 'craft_runestone' )
	{
		loc = GetLocStringByKeyExt( "option_ACUI_W_Craft_RuneStone" );
		if ( loc != "" )
			return loc;
	}
	if ( tag == 'craft_glyph' )
	{
		loc = GetLocStringByKeyExt( "option_ACUI_W_Craft_Sign" );
		if ( loc != "" )
			return loc;
	}

	loc = GetLocStringByKeyExt( "item_category_" + cat );
	if ( loc != "" )
		return loc;

	// 兜底：原版分类词条查不到时，用本模组权重行自己的词条
	if ( cat == 'armor' )
		return GetLocStringByKeyExt( "option_ACUI_W_Craft_Armor" );
	if ( cat == 'gloves' )
		return GetLocStringByKeyExt( "option_ACUI_W_Craft_Gloves" );
	if ( cat == 'pants' || cat == 'trousers' )
		return GetLocStringByKeyExt( "option_ACUI_W_Craft_Trousers" );
	if ( cat == 'boots' )
		return GetLocStringByKeyExt( "option_ACUI_W_Craft_Boots" );
	if ( cat == 'steelsword' )
		return GetLocStringByKeyExt( "option_ACUI_W_Craft_SteelSword" );
	if ( cat == 'silversword' )
		return GetLocStringByKeyExt( "option_ACUI_W_Craft_SilverSword" );
	if ( cat == 'crossbow' )
		return GetLocStringByKeyExt( "option_ACUI_W_Craft_Crossbow" );
	if ( cat == 'bolt' )
		return GetLocStringByKeyExt( "option_ACUI_W_Craft_Bolt" );
	if ( cat == 'tool' )
		return GetLocStringByKeyExt( "option_ACUI_W_Craft_Tool" );
	if ( cat == 'junk' )
		return GetLocStringByKeyExt( "option_ACUI_W_Craft_Junk" );
	return GetLocStringByKeyExt( "option_ACUI_W_Craft_Component" );
}

// 符文石/符记梯度：次级(1) < 普通(2) < 高级(3)
function ACUI_UiCraftGradeFromName( item : name ) : int
{
	var s : string;

	s = StrLower( NameToString( item ) );
	if ( StrContains( s, "lesser" ) )
		return 1;
	if ( StrContains( s, "greater" ) )
		return 3;
	return 2;
}

// 工具类型：武器修理工具(1) 在护甲修理工具(2) 上面
function ACUI_UiCraftToolKind( item : name ) : int
{
	var s : string;

	s = StrLower( NameToString( item ) );
	if ( StrContains( s, "weapon" ) )
		return 1;
	if ( StrContains( s, "armor" ) )
		return 2;
	return 3;
}

// 工具分级：业余(1) < 资深(2) < 大师(3)；先认尾号，再认关键字
function ACUI_UiCraftToolTier( item : name ) : int
{
	var s : string;
	var n : int;

	s = StrLower( NameToString( item ) );
	n = ACUI_UiCraftSetSuffix( item );
	if ( n >= 1 && n <= 3 )
		return n;
	if ( StrContains( s, "amateur" ) )
		return 1;
	if ( StrContains( s, "journeyman" ) )
		return 2;
	if ( StrContains( s, "master" ) )
		return 3;
	return 0;
}

// 符文石/符记的基础名：去掉梯度后缀，让同一名称的三个梯度排在一起。
// 原生内部名形如 "Rune stribog lesser" / "Rune stribog" / "Rune stribog greater"。
function ACUI_UiCraftRuneBase( item : name ) : string
{
	var s : string;

	s = StrLower( NameToString( item ) );
	s = StrReplace( s, " lesser", "" );
	s = StrReplace( s, " greater", "" );
	return s;
}

// 套装内部名尾号：取最后一个数字后缀，没有则 0
function ACUI_UiCraftSetSuffix( item : name ) : int
{
	var s : string;

	s = StrLower( NameToString( item ) );
	if ( StrEndsWith( s, " 1" ) )
		return 1;
	if ( StrEndsWith( s, " 2" ) )
		return 2;
	if ( StrEndsWith( s, " 3" ) )
		return 3;
	if ( StrEndsWith( s, " 4" ) )
		return 4;
	if ( StrEndsWith( s, " 5" ) )
		return 5;
	return 0;
}

function ACUI_UiCraftTier( tag : name, item : name ) : int
{
	if ( tag == 'craft_runestone' || tag == 'craft_glyph' )
		return ACUI_UiCraftGradeFromName( item );
	if ( tag == 'craft_tool' )
		return ACUI_UiCraftToolTier( item );
	return 0;
}

// 升级组内的类别：符文石(1) 在符记(2) 上面，其它(3)最后
function ACUI_UiCraftUpgradeKind( item : name ) : int
{
	var s : string;

	s = StrLower( NameToString( item ) );
	if ( StrContains( s, "rune" ) && !StrContains( s, "runeword" ) )
		return 1;
	if ( StrContains( s, "glyph" ) && !StrContains( s, "glyphword" ) )
		return 2;
	return 3;
}

// 物品等级：照抄原生 PopulateData 的 NG+ 修正
function ACUI_UiCraftItemLevel( dm : CDefinitionsManagerAccessor, item : name ) : int
{
	var lvl : int;
	var diff : int;

	if ( !dm )
		return 0;
	lvl = dm.GetItemLevelFromName( item );
	if ( FactsQuerySum( "NewGamePlus" ) > 0 )
	{
		diff = theGame.params.NewGamePlusLevelDifference();
		if ( diff > 0 )
		{
			lvl += diff;
			if ( lvl > GetWitcherPlayer().GetMaxLevel() )
				lvl = GetWitcherPlayer().GetMaxLevel();
		}
	}
	return lvl;
}

// 等级字符串：颜色规则与原生一致（高于玩家等级红、-5 内白、更低灰）
function ACUI_UiCraftLevelString( dm : CDefinitionsManagerAccessor, item : name ) : string
{
	var lvl : int;
	var plev : int;
	var diff : int;
	var color : string;

	if ( !dm )
		return "";
	if ( !( dm.IsItemAnyArmor( item ) || dm.IsItemWeapon( item ) ) )
		return "";

	lvl = ACUI_UiCraftItemLevel( dm, item );
	plev = thePlayer.GetLevel();
	diff = lvl - plev;
	if ( diff > 0 )
		color = "<font color='#d61010'>";
	else if ( diff >= -5 )
		color = "<font color='#ffffff'>";
	else
		color = "<font color='#969696'>";
	return color + IntToString( lvl ) + "</font>";
}

// 组内排序开关：按规格表 7，弩箭始终按品质，不设独立开关
function ACUI_UiCraftGroupSortOn( tag : name ) : bool
{
	if ( tag == 'craft_armor' || tag == 'craft_gloves' || tag == 'craft_pants' || tag == 'craft_boots' )
		return ACUI_GetBool( 'ACUI_CraftRecipe', 'ACUI_Craft_ArmorSort' );
	if ( tag == 'craft_steelsword' || tag == 'craft_silversword' || tag == 'craft_crossbow' )
		return ACUI_GetBool( 'ACUI_CraftRecipe', 'ACUI_Craft_WeaponSort' );
	if ( tag == 'craft_component' )
		return ACUI_GetBool( 'ACUI_CraftRecipe', 'ACUI_Craft_CompSort' );
	if ( tag == 'craft_bolt' )
		return true;
	if ( tag == 'craft_tool' )
		return ACUI_GetBool( 'ACUI_CraftRecipe', 'ACUI_Craft_ToolSort' );
	if ( tag == 'craft_runestone' )
		return ACUI_GetBool( 'ACUI_CraftRecipe', 'ACUI_Craft_RuneSort' );
	if ( tag == 'craft_glyph' )
		return ACUI_GetBool( 'ACUI_CraftRecipe', 'ACUI_Craft_SignSort' );
	// 拆分关闭时符文石/符记都在升级组，固定按名称族+梯度排
	if ( tag == 'craft_upgrade' )
		return true;
	return false;
}

// 组内比较：先档位/品质，再等级，最后配方名
function ACUI_UiCraftCompare( a : SACUICraftRow, b : SACUICraftRow, tag : name ) : int
{
	var ta : int;
	var tb : int;
	var ba : string;
	var bb : string;
	var cmp : int;

	if ( tag == 'craft_armor' || tag == 'craft_gloves' || tag == 'craft_pants' || tag == 'craft_boots'
		|| tag == 'craft_steelsword' || tag == 'craft_silversword' || tag == 'craft_crossbow' )
	{
		// 默认倒序 b - a：高品质+高等级在前；开启升序选项时改为 a - b
		if ( ACUI_GetBool( 'ACUI_CraftRecipe', 'ACUI_Craft_SortAsc' ) )
		{
			if ( a.qual != b.qual )
				return a.qual - b.qual;
			if ( a.level != b.level )
				return a.level - b.level;
		}
		else
		{
			if ( a.qual != b.qual )
				return b.qual - a.qual;
			if ( a.level != b.level )
				return b.level - a.level;
		}
	}
	else if ( tag == 'craft_component' || tag == 'craft_bolt' )
	{
		if ( a.qual != b.qual )
			return a.qual - b.qual;
	}
	else if ( tag == 'craft_runestone' || tag == 'craft_glyph' )
	{
		// 同一符文/符记的梯度必须相邻：先按基础名分组，再按梯度由低到高
		ba = ACUI_UiCraftRuneBase( a.item );
		bb = ACUI_UiCraftRuneBase( b.item );
		cmp = StrCmp( ba, bb );
		if ( cmp != 0 )
			return cmp;
		ta = ACUI_UiCraftTier( tag, a.item );
		tb = ACUI_UiCraftTier( tag, b.item );
		if ( ta != tb )
			return ta - tb;
		if ( a.level != b.level )
			return a.level - b.level;
	}
	else if ( tag == 'craft_upgrade' )
	{
		// 拆分关闭时：所有符文石排在所有符记上面，各自内部再按名称族+梯度
		ta = ACUI_UiCraftUpgradeKind( a.item );
		tb = ACUI_UiCraftUpgradeKind( b.item );
		if ( ta != tb )
			return ta - tb;
		ba = ACUI_UiCraftRuneBase( a.item );
		bb = ACUI_UiCraftRuneBase( b.item );
		cmp = StrCmp( ba, bb );
		if ( cmp != 0 )
			return cmp;
		ta = ACUI_UiCraftGradeFromName( a.item );
		tb = ACUI_UiCraftGradeFromName( b.item );
		if ( ta != tb )
			return ta - tb;
		if ( a.level != b.level )
			return a.level - b.level;
	}
	else if ( tag == 'craft_tool' )
	{
		// 先武器工具、后护甲工具；同类内 业余→资深→大师
		ta = ACUI_UiCraftToolKind( a.item );
		tb = ACUI_UiCraftToolKind( b.item );
		if ( ta != tb )
			return ta - tb;
		ta = ACUI_UiCraftTier( tag, a.item );
		tb = ACUI_UiCraftTier( tag, b.item );
		if ( ta != tb )
			return ta - tb;
		if ( a.level != b.level )
			return a.level - b.level;
	}

	return StrCmp( NameToString( a.schem ), NameToString( b.schem ) );
}

// 组内下标插入排序（稳定）
function ACUI_UiCraftSortIdx( idxs : array<int>, rows : array<SACUICraftRow>, tag : name ) : array<int>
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
		while ( j >= 0 && ACUI_UiCraftCompare( rows[ work[ j ] ], rows[ cur ], tag ) > 0 )
		{
			work[ j + 1 ] = work[ j ];
			j -= 1;
		}
		work[ j + 1 ] = cur;
	}
	return work;
}
