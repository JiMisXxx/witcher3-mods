// ============================================================
// ACUI · 1C 权限扫描与缓存
// 职责：
//   1) 按当前交互实体（炼金台/铁匠）扫描玩家已知且该实体有权制作的配方；
//   2) 缓存只保存“配方 ID + 分类/派生标记 + 指纹”，不保存标签、排序、权重与开关；
//   3) 每次进入界面用当前开关从缓存记录重建标签，再做相对排序；
//   4) 学习配方、读档、任务事实变化、DLC 状态变化时清缓存。
// 说明：原生炼金/锻造菜单没有独立的一级标签数据，标签由配方分类派生；
//       本文件按规格“以界面是否渲染该标签为判据”建立派生标签集合。
// ============================================================

// 一条缓存记录：只描述“这个实体有权做这个配方”
struct SACUIRecord
{
	var key : string;
	var id : name;
	var item : name;
	var cat : name;
	var type : int;
	var isMutagen : bool;
};

// 每个缓存 Key 的指纹；命中时复用记录，不重新扫描
struct SACUICacheMeta
{
	var key : string;
	var fingerprint : int;
	var menuType : name;
	var recordCount : int;
};

// 1E：工艺界面重建用的行视图。只存必要字段，避免携带 ingredients 大数组
struct SACUICraftRow
{
	var schem : name;
	var item : name;
	var cat : name;
	var tag : name;
	var qual : int;
	var level : int;
};

// 全局状态不能直接写在脚本顶层，必须挂在原生类的 @addField 上。
// 这里挂到 CR4Game，缓存随游戏进程存活；读档只清内容，不重建对象。
class CACUIEventBridge extends IGlobalEventScriptedListener
{
	event OnGlobalEventString( eventCategory : EGlobalEventCategory, eventType : EGlobalEventType, eventParam : string )
	{
		if ( eventCategory == GEC_ScriptsCustom4 )
			ACUI_OnGameplayFactChanged( eventParam );
	}

	event OnGlobalEventName( eventCategory : EGlobalEventCategory, eventType : EGlobalEventType, eventParam : name )
	{
		if ( eventCategory == GEC_ScriptsCustom5 )
			ACUI_ClearCache( "学习炼金配方" );
		else if ( eventCategory == GEC_ScriptsCustom6 )
			ACUI_ClearCache( "学习锻造图纸" );
	}
}

@addField(CR4Game)
public var m_ACUIRecords : array<SACUIRecord>;

@addField(CR4Game)
public var m_ACUIMetas : array<SACUICacheMeta>;

@addField(CR4Game)
public var m_ACUIUnknownCats : array<name>;

@addField(CR4Game)
public var m_ACUIBridgeReady : array<bool>;

// 1D：炼金一级标签按当前开关/权重算出的顺序，供 UI 重建 alchemy.list 使用
@addField(CR4Game)
public var m_ACUIAlcSortedTags : array<name>;

// ---------- 基础工具 ----------

function ACUI_AddTagUnique( tags : array<name>, tag : name ) : array<name>
{
	var i : int;

	if ( tag == '' )
		return tags;
	for ( i = 0; i < tags.Size(); i += 1 )
	{
		if ( tags[ i ] == tag )
			return tags;
	}
	tags.PushBack( tag );
	return tags;
}

function ACUI_HasTag( tags : array<name>, tag : name ) : bool
{
	var i : int;

	for ( i = 0; i < tags.Size(); i += 1 )
	{
		if ( tags[ i ] == tag )
			return true;
	}
	return false;
}

function ACUI_OrderTagsCanonical( tags : array<name>, order : array<name> ) : array<name>
{
	var buf : array<name>;
	var i : int;
	var j : int;
	var found : bool;

	for ( i = 0; i < order.Size(); i += 1 )
	{
		if ( ACUI_HasTag( tags, order[ i ] ) )
			buf.PushBack( order[ i ] );
	}
	// 未列入规范表的派生标签保留在末尾，避免静默丢失
	for ( i = 0; i < tags.Size(); i += 1 )
	{
		found = false;
		for ( j = 0; j < order.Size(); j += 1 )
		{
			if ( tags[ i ] == order[ j ] )
			{
				found = true;
				break;
			}
		}
		if ( !found )
			buf.PushBack( tags[ i ] );
	}
	return buf;
}

function ACUI_JoinNamesComma( tags : array<name> ) : string
{
	var s : string;
	var i : int;

	for ( i = 0; i < tags.Size(); i += 1 )
	{
		if ( i > 0 )
			s += ",";
		s += NameToString( tags[ i ] );
	}
	return s;
}

// ---------- 规范标签表 ----------

function ACUI_AlcTagOrder() : array<name>
{
	var a : array<name>;

	a.PushBack( 'alc_quest' );
	a.PushBack( 'alc_oil' );
	a.PushBack( 'alc_bomb' );
	a.PushBack( 'alc_mutagen' );
	a.PushBack( 'alc_substance' );
	a.PushBack( 'alc_decoction' );
	a.PushBack( 'alc_alcohol' );
	a.PushBack( 'alc_potion' );
	return a;
}

function ACUI_CraftTagOrder() : array<name>
{
	var a : array<name>;

	// 2026-12-17 需求：工艺品→符文→符记→升级→十字弩→弩箭→钢剑→银剑→胸甲→手套→裤子→靴子→工具→组件
	a.PushBack( 'craft_junk' );
	a.PushBack( 'craft_runestone' );
	a.PushBack( 'craft_glyph' );
	a.PushBack( 'craft_upgrade' );
	a.PushBack( 'craft_crossbow' );
	a.PushBack( 'craft_bolt' );
	a.PushBack( 'craft_steelsword' );
	a.PushBack( 'craft_silversword' );
	a.PushBack( 'craft_armor' );
	a.PushBack( 'craft_gloves' );
	a.PushBack( 'craft_pants' );
	a.PushBack( 'craft_boots' );
	a.PushBack( 'craft_tool' );
	a.PushBack( 'craft_component' );
	return a;
}

// ---------- 权重读取与相对排序 ----------

function ACUI_AlcWeights() : array<int>
{
	var a : array<int>;

	a.PushBack( ACUI_GetInt( 'ACUI_AlcTab', 'ACUI_W_Alc_Quest', 1 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_AlcTab', 'ACUI_W_Alc_Oil', 2 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_AlcTab', 'ACUI_W_Alc_Bomb', 3 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_AlcTab', 'ACUI_W_Alc_Mutagen', 4 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_AlcTab', 'ACUI_W_Alc_Substance', 5 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_AlcTab', 'ACUI_W_Alc_Decoction', 6 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_AlcTab', 'ACUI_W_Alc_Alcohol', 7 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_AlcTab', 'ACUI_W_Alc_Potion', 8 ) );
	return a;
}

function ACUI_CraftWeights() : array<int>
{
	var a : array<int>;

	// 顺序必须与 ACUI_CraftTagOrder() 一一对齐，默认值 1..14 对应新标签顺序
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_Junk', 1 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_RuneStone', 2 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_Sign', 3 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_Upgrade', 4 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_Crossbow', 5 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_Bolt', 6 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_SteelSword', 7 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_SilverSword', 8 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_Armor', 9 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_Gloves', 10 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_Trousers', 11 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_Boots', 12 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_Tool', 13 ) );
	a.PushBack( ACUI_GetInt( 'ACUI_CraftTab', 'ACUI_W_Craft_Component', 14 ) );
	return a;
}

// 把全局权重表裁剪到“当前实际存在的标签”上；顺序与 tags 对齐
function ACUI_WeightsForTags( tags : array<name>, order : array<name>, weights : array<int> ) : array<int>
{
	var buf : array<int>;
	var i : int;
	var j : int;
	var found : bool;

	for ( i = 0; i < tags.Size(); i += 1 )
	{
		found = false;
		for ( j = 0; j < order.Size(); j += 1 )
		{
			if ( tags[ i ] == order[ j ] )
			{
				if ( j < weights.Size() )
					buf.PushBack( weights[ j ] );
				else
					buf.PushBack( 999 );
				found = true;
				break;
			}
		}
		if ( !found )
			buf.PushBack( 999 );
	}
	return buf;
}

// ---------- 分类到标签 ----------

function ACUI_CraftTagFromCategory( cat : name, item : name, dm : CDefinitionsManagerAccessor ) : name
{
	var s : string;
	var split : bool;
	var hideJunk : bool;

	split = ACUI_GetBool( 'ACUI_CraftTab', 'ACUI_Craft_UpgradeSplit' );
	hideJunk = ACUI_GetBool( 'ACUI_CraftTab', 'ACUI_Craft_JunkTab' );

	if ( cat == 'armor' )
		return 'craft_armor';
	if ( cat == 'gloves' )
		return 'craft_gloves';
	if ( cat == 'pants' || cat == 'trousers' )
		return 'craft_pants';
	if ( cat == 'boots' )
		return 'craft_boots';
	if ( cat == 'steelsword' )
		return 'craft_steelsword';
	if ( cat == 'silversword' )
		return 'craft_silversword';
	if ( cat == 'crossbow' )
		return 'craft_crossbow';
	if ( cat == 'bolt' )
		return 'craft_bolt';
	if ( cat == 'tool' )
		return 'craft_tool';

	if ( cat == 'junk' )
	{
		if ( hideJunk )
			return '';
		return 'craft_junk';
	}

	if ( cat == 'crafting' || cat == 'crafting_component' || cat == 'crafting_ingredient' || cat == 'component' || cat == 'ingredient' )
		return 'craft_component';

	if ( cat == 'runestone' )
	{
		if ( split )
			return 'craft_runestone';
		return 'craft_upgrade';
	}
	if ( cat == 'glyph' || cat == 'glyphword' )
	{
		if ( split )
			return 'craft_glyph';
		return 'craft_upgrade';
	}

	if ( cat == 'upgrade' )
	{
		if ( !split )
			return 'craft_upgrade';
		// 原生升级分类里的符文石内部名是 "Rune stribog" / "Rune stribog lesser"，
		// 符记是 "Glyph aard" / "Glyph aard greater"；不能用 Runestone 字样判断。
		s = StrLower( NameToString( item ) );
		if ( StrContains( s, "rune" ) && !StrContains( s, "runeword" ) )
			return 'craft_runestone';
		if ( StrContains( s, "glyph" ) && !StrContains( s, "glyphword" ) )
			return 'craft_glyph';
		return 'craft_upgrade';
	}

	// 分类名不稳定时的兜底：只按物品标签判断，不猜测未知分类
	if ( dm )
	{
		if ( dm.ItemHasTag( item, 'CraftingIngredient' ) )
			return 'craft_component';
		if ( dm.ItemHasTag( item, 'junk' ) )
		{
			if ( hideJunk )
				return '';
			return 'craft_junk';
		}
	}
	return '';
}

// 行归属：一律按原版分类派生标签（R3.23 起不再有猎魔人套装独立标签）。
// UI 与扫描共用同一套归属，避免标签和行对不上。
function ACUI_CraftRowTag( cat : name, item : name ) : name
{
	return ACUI_CraftTagFromCategory( cat, item, theGame.GetDefinitionsManager() );
}

function ACUI_LogUnknownCategory( cat : name, item : name ) : void
{
	var i : int;
	var unknownCats : array<name>;

	unknownCats = theGame.m_ACUIUnknownCats;
	for ( i = 0; i < unknownCats.Size(); i += 1 )
	{
		if ( unknownCats[ i ] == cat )
			return;
	}
	unknownCats.PushBack( cat );
	theGame.ACUI_SetUnknownCats( unknownCats );
	ACUI_Log( "1C 未识别工艺分类：" + NameToString( cat ) + "，示例物品：" + NameToString( item ) );
}

// ---------- 缓存 ----------

function ACUI_MetaFind( key : string, out idx : int ) : bool
{
	var i : int;

	idx = -1;
	for ( i = 0; i < theGame.m_ACUIMetas.Size(); i += 1 )
	{
		if ( theGame.m_ACUIMetas[ i ].key == key )
		{
			idx = i;
			return true;
		}
	}
	return false;
}

function ACUI_MetaStore( key : string, fp : int, menuType : name, recordCount : int ) : void
{
	var meta : SACUICacheMeta;
	var idx : int;
	var metas : array<SACUICacheMeta>;

	metas = theGame.m_ACUIMetas;
	meta.key = key;
	meta.fingerprint = fp;
	meta.menuType = menuType;
	meta.recordCount = recordCount;

	if ( ACUI_MetaFind( key, idx ) )
		metas[ idx ] = meta;
	else
		metas.PushBack( meta );
	theGame.ACUI_SetMetas( metas );
}

function ACUI_RecordsClearKey( key : string ) : void
{
	var i : int;
	var records : array<SACUIRecord>;

	records = theGame.m_ACUIRecords;
	i = records.Size() - 1;
	while ( i >= 0 )
	{
		if ( records[ i ].key == key )
			records.EraseFast( i );
		i -= 1;
	}
	theGame.ACUI_SetRecords( records );
}

function ACUI_RecordsCount( key : string ) : int
{
	var i : int;
	var n : int;

	n = 0;
	for ( i = 0; i < theGame.m_ACUIRecords.Size(); i += 1 )
	{
		if ( theGame.m_ACUIRecords[ i ].key == key )
			n += 1;
	}
	return n;
}

function ACUI_RecordAdd( key : string, id : name, item : name, cat : name, type : int, isMutagen : bool ) : void
{
	var r : SACUIRecord;
	var records : array<SACUIRecord>;

	records = theGame.m_ACUIRecords;
	r.key = key;
	r.id = id;
	r.item = item;
	r.cat = cat;
	r.type = type;
	r.isMutagen = isMutagen;
	records.PushBack( r );
	theGame.ACUI_SetRecords( records );
}

function ACUI_ClearCache( reason : string ) : void
{
	var metas : array<SACUICacheMeta>;
	var records : array<SACUIRecord>;
	var had : int;

	metas = theGame.m_ACUIMetas;
	records = theGame.m_ACUIRecords;
	had = metas.Size() + records.Size();
	metas.Clear();
	records.Clear();
	theGame.ACUI_SetMetas( metas );
	theGame.ACUI_SetRecords( records );
	if ( had > 0 )
		ACUI_Log( "1C 清空缓存：" + reason );
}

// ---------- 指纹 ----------

function ACUI_HashNames( names : array<name>, salt : int ) : int
{
	var h : int;
	var i : int;

	h = salt % 1000003;
	for ( i = 0; i < names.Size(); i += 1 )
	{
		h = ( h + NameToFlashUInt( names[ i ] ) % 100003 + ( i + 1 ) * 37 ) % 1000003;
	}
	h = ( h + names.Size() * 101 ) % 1000003;
	return h;
}

function ACUI_HashDlc( h : int ) : int
{
	var mgr : CDLCManager;
	var names : array<name>;
	var i : int;

	mgr = theGame.GetDLCManager();
	if ( !mgr )
		return h;

	mgr.GetDLCs( names );
	for ( i = 0; i < names.Size(); i += 1 )
	{
		if ( mgr.IsDLCEnabled( names[ i ] ) )
			h = ( h + NameToFlashUInt( names[ i ] ) % 100003 + ( i + 1 ) * 13 ) % 1000003;
	}
	return h;
}

function ACUI_FingerprintCraft( comp : W3CraftsmanComponent ) : int
{
	var names : array<name>;
	var h : int;

	names = GetWitcherPlayer().GetCraftingSchematicsNames();
	h = ACUI_HashNames( names, 17 );
	if ( comp )
	{
		h = ( h + (int)comp.GetCraftsmanLevel( ECT_Smith ) * 3 ) % 1000003;
		h = ( h + (int)comp.GetCraftsmanLevel( ECT_Armorer ) * 5 ) % 1000003;
		h = ( h + (int)comp.GetCraftsmanLevel( ECT_Crafter ) * 7 ) % 1000003;
		h = ( h + (int)comp.GetCraftsmanLevel( ECT_Enchanter ) * 11 ) % 1000003;
	}
	h = ACUI_HashDlc( h );
	return h;
}

function ACUI_FingerprintAlchemy() : int
{
	var names : array<name>;
	var h : int;

	names = GetWitcherPlayer().GetAlchemyRecipes();
	h = ACUI_HashNames( names, 29 );
	h = ACUI_HashDlc( h );
	return h;
}

// ---------- 扫描 ----------

function ACUI_CanCraftAt( comp : W3CraftsmanComponent, schem : SCraftingSchematic ) : bool
{
	if ( !comp )
		return false;
	if ( !comp.IsCraftsmanType( schem.requiredCraftsmanType ) )
		return false;
	if ( comp.GetCraftsmanLevel( schem.requiredCraftsmanType ) < schem.requiredCraftsmanLevel )
		return false;
	return true;
}

function ACUI_ScanCraftRecords( key : string, comp : W3CraftsmanComponent, mgr : W3CraftingManager ) : int
{
	var names : array<name>;
	var schem : SCraftingSchematic;
	var dm : CDefinitionsManagerAccessor;
	var cat : name;
	var i : int;
	var n : int;

	ACUI_RecordsClearKey( key );
	dm = theGame.GetDefinitionsManager();
	names = GetWitcherPlayer().GetCraftingSchematicsNames();

	n = 0;
	for ( i = 0; i < names.Size(); i += 1 )
	{
		if ( !mgr.GetSchematic( names[ i ], schem ) )
			continue;
		if ( !ACUI_CanCraftAt( comp, schem ) )
			continue;

		cat = dm.GetItemCategory( schem.craftedItemName );
		ACUI_RecordAdd( key, schem.schemName, schem.craftedItemName, cat, 0, false );
		n += 1;

		if ( cat == '' )
			ACUI_LogUnknownCategory( cat, schem.craftedItemName );
	}
	return n;
}

function ACUI_ScanAlchemyRecords( key : string, mgr : W3AlchemyManager ) : int
{
	var recipes : array<SAlchemyRecipe>;
	var dm : CDefinitionsManagerAccessor;
	var i : int;
	var n : int;
	var isMut : bool;
	var type : int;

	ACUI_RecordsClearKey( key );
	dm = theGame.GetDefinitionsManager();
	recipes = mgr.GetRecipes( false );

	n = 0;
	for ( i = 0; i < recipes.Size(); i += 1 )
	{
		type = (int)recipes[ i ].cookedItemType;
		isMut = StrStartsWith( NameToString( recipes[ i ].typeName ), "Mutagen" );
		if ( !isMut && ( type == (int)EACIT_Substance || type == (int)EACIT_Potion ) && dm.ItemHasTag( recipes[ i ].cookedItemName, 'Mutagen' ) )
			isMut = true;
		if ( type == (int)EACIT_MutagenPotion )
			isMut = false;

		ACUI_RecordAdd( key, recipes[ i ].recipeName, recipes[ i ].cookedItemName, '', type, isMut );
		n += 1;
	}
	return n;
}

// ---------- 从缓存记录重建标签（每次进入界面都按当前开关重算） ----------

function ACUI_BuildCraftTags( key : string ) : array<name>
{
	var tags : array<name>;
	var dm : CDefinitionsManagerAccessor;
	var tag : name;
	var cat : name;
	var item : name;
	var i : int;

	dm = theGame.GetDefinitionsManager();

	for ( i = 0; i < theGame.m_ACUIRecords.Size(); i += 1 )
	{
		if ( theGame.m_ACUIRecords[ i ].key != key )
			continue;

		cat = theGame.m_ACUIRecords[ i ].cat;
		item = theGame.m_ACUIRecords[ i ].item;

		tag = ACUI_CraftTagFromCategory( cat, item, dm );
		if ( tag != '' )
			tags = ACUI_AddTagUnique( tags, tag );
		else if ( cat != '' && cat != 'junk' )
			ACUI_LogUnknownCategory( cat, item );
	}
	return ACUI_OrderTagsCanonical( tags, ACUI_CraftTagOrder() );
}

function ACUI_BuildAlchemyTags( key : string ) : array<name>
{
	var tags : array<name>;
	var mutagenTab : bool;
	var type : int;
	var i : int;

	mutagenTab = ACUI_GetBool( 'ACUI_AlcTab', 'ACUI_AlcMutagenTab' );

	for ( i = 0; i < theGame.m_ACUIRecords.Size(); i += 1 )
	{
		if ( theGame.m_ACUIRecords[ i ].key != key )
			continue;

		type = theGame.m_ACUIRecords[ i ].type;
		if ( theGame.m_ACUIRecords[ i ].isMutagen )
		{
			// 突变诱发物：独立标签置右时单列；置左时归入炼金物质
			if ( mutagenTab )
				tags = ACUI_AddTagUnique( tags, 'alc_mutagen' );
			else
				tags = ACUI_AddTagUnique( tags, 'alc_substance' );
			continue;
		}

		if ( type == (int)EACIT_Quest )
			tags = ACUI_AddTagUnique( tags, 'alc_quest' );
		else if ( type == (int)EACIT_Oil )
			tags = ACUI_AddTagUnique( tags, 'alc_oil' );
		else if ( type == (int)EACIT_Bomb )
			tags = ACUI_AddTagUnique( tags, 'alc_bomb' );
		else if ( type == (int)EACIT_Alcohol )
			tags = ACUI_AddTagUnique( tags, 'alc_alcohol' );
		else if ( type == (int)EACIT_Potion )
			tags = ACUI_AddTagUnique( tags, 'alc_potion' );
		else if ( type == (int)EACIT_MutagenPotion )
			tags = ACUI_AddTagUnique( tags, 'alc_decoction' );
		else if ( type == (int)EACIT_Substance )
			tags = ACUI_AddTagUnique( tags, 'alc_substance' );
	}
	return ACUI_OrderTagsCanonical( tags, ACUI_AlcTagOrder() );
}

// ---------- 工匠描述 ----------

function ACUI_CraftsmanText( comp : W3CraftsmanComponent ) : string
{
	var smith : bool;
	var armorer : bool;
	var crafter : bool;

	smith = comp.IsCraftsmanType( ECT_Smith );
	armorer = comp.IsCraftsmanType( ECT_Armorer );
	crafter = comp.IsCraftsmanType( ECT_Crafter );

	if ( smith && armorer )
		return "全能铁匠";
	if ( armorer )
		return "护甲匠";
	if ( smith )
		return "铸剑匠";
	if ( crafter )
		return "全能铁匠";
	return "未知工匠";
}

function ACUI_LevelText( lvl : ECraftsmanLevel ) : string
{
	switch ( lvl )
	{
		case ECL_Journeyman:
			return "学徒";
		case ECL_Master:
			return "师傅";
		case ECL_Grand_Master:
			return "大师";
		case ECL_Arch_Master:
			return "宗师";
	}
	return "无";
}

// ---------- 界面入口 ----------

function ACUI_MenuKey( guid : int, menuType : string ) : string
{
	return IntToString( guid ) + "|" + menuType;
}


function ACUI_ReportCraftMenu( initObj : IScriptable, comp : W3CraftsmanComponent, mgr : W3CraftingManager ) : void
{
	var key : string;
	var fp : int;
	var tags : array<name>;
	var sorted : array<name>;
	var weights : array<int>;
	var aligned : array<int>;
	var metaIdx : int;
	var hit : bool;
	var records : int;
	var guid : int;
	var scanState : string;

	if ( !ACUI_IsMasterEnabled() )
		return;
	if ( !comp || !mgr )
	{
		ACUI_Log( "1C 工艺：未取到工匠组件或配方管理器，跳过" );
		return;
	}

	guid = ACUI_GuidFromInitData( initObj );
	key = ACUI_MenuKey( guid, "craft" );
	fp = ACUI_FingerprintCraft( comp );
	hit = false;
	records = 0;

	if ( ACUI_MetaFind( key, metaIdx ) )
	{
		if ( theGame.m_ACUIMetas[ metaIdx ].fingerprint == fp )
		{
			hit = true;
			records = ACUI_RecordsCount( key );
		}
	}

	if ( !hit )
	{
		records = ACUI_ScanCraftRecords( key, comp, mgr );
		ACUI_MetaStore( key, fp, 'CraftingMenu', records );
	}

	tags = ACUI_BuildCraftTags( key );
	if ( ACUI_GetBool( 'ACUI_CraftTab', 'ACUI_CraftTabSort' ) )
	{
		weights = ACUI_CraftWeights();
		aligned = ACUI_WeightsForTags( tags, ACUI_CraftTagOrder(), weights );
		sorted = ACUI_SortTagsByWeightRaw( tags, aligned );
	}
	else
	{
		sorted = tags;
	}

	if ( hit )
		scanState = "缓存";
	else
		scanState = "重扫";

	ACUI_Log( "1C 工艺 " + scanState + " key=" + key + " fp=" + IntToString( fp )
		+ " 工匠=" + ACUI_CraftsmanText( comp )
		+ " 等级=" + ACUI_LevelText( comp.GetCraftsmanLevel( ECT_Smith ) ) + "/" + ACUI_LevelText( comp.GetCraftsmanLevel( ECT_Armorer ) )
		+ " 记录=" + IntToString( records )
		+ " 标签=" + IntToString( tags.Size() ) + "[" + ACUI_JoinNamesComma( tags ) + "]"
		+ " 排序=[" + ACUI_JoinNamesComma( sorted ) + "]" );
}

function ACUI_ReportAlchemyMenu( initObj : IScriptable, mgr : W3AlchemyManager ) : void
{
	var key : string;
	var fp : int;
	var tags : array<name>;
	var sorted : array<name>;
	var weights : array<int>;
	var aligned : array<int>;
	var metaIdx : int;
	var hit : bool;
	var records : int;
	var guid : int;
	var scanState : string;
	var mut : string;

	if ( !ACUI_IsMasterEnabled() )
		return;
	if ( !mgr )
	{
		ACUI_Log( "1C 炼金：未取到炼金管理器，跳过" );
		return;
	}

	guid = ACUI_GuidFromInitData( initObj );
	key = ACUI_MenuKey( guid, "alchemy" );
	fp = ACUI_FingerprintAlchemy();
	hit = false;
	records = 0;

	if ( ACUI_MetaFind( key, metaIdx ) )
	{
		if ( theGame.m_ACUIMetas[ metaIdx ].fingerprint == fp )
		{
			hit = true;
			records = ACUI_RecordsCount( key );
		}
	}

	if ( !hit )
	{
		records = ACUI_ScanAlchemyRecords( key, mgr );
		ACUI_MetaStore( key, fp, 'AlchemyMenu', records );
	}

	tags = ACUI_BuildAlchemyTags( key );
	if ( ACUI_GetBool( 'ACUI_AlcTab', 'ACUI_AlcTabSort' ) )
	{
		weights = ACUI_AlcWeights();
		aligned = ACUI_WeightsForTags( tags, ACUI_AlcTagOrder(), weights );
		sorted = ACUI_SortTagsByWeightRaw( tags, aligned );
	}
	else
	{
		sorted = tags;
	}

	// 1D：把本轮一级标签顺序交给 alchemy_ui.ws 重建数据数组
	theGame.ACUI_SetAlcSortedTags( sorted );

	if ( hit )
		scanState = "缓存";
	else
		scanState = "重扫";

	if ( ACUI_GetBool( 'ACUI_AlcTab', 'ACUI_AlcMutagenTab' ) )
		mut = "开";
	else
		mut = "关";

	ACUI_Log( "1C 炼金 " + scanState + " key=" + key + " fp=" + IntToString( fp )
		+ " 突变独立=" + mut
		+ " 记录=" + IntToString( records )
		+ " 标签=" + IntToString( tags.Size() ) + "[" + ACUI_JoinNamesComma( tags ) + "]"
		+ " 排序=[" + ACUI_JoinNamesComma( sorted ) + "]" );
}

// ---------- 实体与菜单初始化数据 ----------

function ACUI_NpcFromInitData( initObj : IScriptable ) : CNewNPC
{
	var init : W3InventoryInitData;

	init = (W3InventoryInitData)initObj;
	if ( init )
		return (CNewNPC)init.containerNPC;
	return (CNewNPC)initObj;
}

function ACUI_GuidFromInitData( initObj : IScriptable ) : int
{
	var init : W3InventoryInitData;
	var ent : CEntity;

	init = (W3InventoryInitData)initObj;
	if ( init && init.containerNPC )
		return init.containerNPC.GetGuidHash();

	ent = (CEntity)initObj;
	if ( ent )
		return ent.GetGuidHash();
	return 0;
}

// ---------- 全局事件桥接 ----------
// 任务事实变化（SEC_GameplayFact）清缓存；
// 学炼金配方（SEC_AlchemyRecipe）与学锻造图纸（SEC_CraftingSchematics）也清缓存。

@addMethod( CR4Game )
function ACUI_SetRecords( v : array<SACUIRecord> ) : void
{
	m_ACUIRecords = v;
}

@addMethod( CR4Game )
function ACUI_SetMetas( v : array<SACUICacheMeta> ) : void
{
	m_ACUIMetas = v;
}

@addMethod( CR4Game )
function ACUI_SetUnknownCats( v : array<name> ) : void
{
	m_ACUIUnknownCats = v;
}

@addMethod( CR4Game )
function ACUI_SetBridgeReady( v : array<bool> ) : void
{
	m_ACUIBridgeReady = v;
}

@addMethod( CR4Game )
function ACUI_SetAlcSortedTags( v : array<name> ) : void
{
	m_ACUIAlcSortedTags = v;
}

function ACUI_EnsureEventBridge() : void
{
	var bridge : CACUIEventBridge;
	var mgr : CR4GlobalEventsScriptsDispatcher;
	var ready : array<bool>;

	if ( !theGame )
		return;
	ready = theGame.m_ACUIBridgeReady;
	if ( ready.Size() > 0 )
		return;

	mgr = theGame.GetGlobalEventsManager();
	if ( !mgr )
		return;

	bridge = new CACUIEventBridge in theGame;
	mgr.AddListener( GEC_ScriptsCustom4, bridge );
	mgr.AddListener( GEC_ScriptsCustom5, bridge );
	mgr.AddListener( GEC_ScriptsCustom6, bridge );
	ready.PushBack( true );
	theGame.ACUI_SetBridgeReady( ready );
}

function ACUI_OnGameplayFactChanged( factName : string ) : void
{
	var lower : string;

	if ( !theGame )
		return;
	if ( factName == "" )
		return;
	lower = StrLower( factName );
	// 教程事实（tut_ / tutorial_）不改变配方权限；炼金菜单每次打开都可能广播 tutorial_alch_has_ings / tutorial_mutations_unlocked_skill_slots，必须跳过，否则永远不命中缓存
	if ( StrStartsWith( lower, "tut_" ) || StrStartsWith( lower, "tutorial" ) )
		return;
	// GamePausedNotByUI 等暂停/恢复事实在打开菜单时也会广播；它不是配方变化，不能清空缓存
	if ( StrStartsWith( lower, "gamepaused" ) || StrStartsWith( lower, "gameunpaused" ) )
		return;
	if ( theGame.m_ACUIMetas.Size() > 0 || theGame.m_ACUIRecords.Size() > 0 )
		ACUI_ClearCache( "任务事实变化：" + factName );
}




