// ============================================================
// ACUI · 1C/1D 挂钩
// 只在炼金台/铁匠菜单配置完成、列表数据构建时触发；
// 不改写原生菜单数据，不写 mods.settings。
// ============================================================

// 合成完成后的刷新标记：CreateItem 里只包住 PopulateData 这一次，
// 让重建数组沿用上一屏的配方顺序，Flash 的选中下标才不会跳走。
@addField( CR4CraftingMenu )
public var m_ACUICraftRefresh : bool;

@addField( CR4CraftingMenu )
public var m_ACUICraftSeq : array<name>;

// 合成后按上一屏的 schematic 顺序重排：分组仍然连续，Flash 选中下标不变。
function ACUI_UiReorderRowsBySeq( rows : array<SACUICraftRow>, seq : array<name> ) : array<SACUICraftRow>
{
	var buf : array<SACUICraftRow>;
	var used : array<int>;
	var i : int;
	var q : int;

	for ( i = 0; i < rows.Size(); i += 1 )
		used.PushBack( 0 );

	for ( q = 0; q < seq.Size(); q += 1 )
	{
		for ( i = 0; i < rows.Size(); i += 1 )
		{
			if ( used[ i ] == 0 && NameToString( rows[ i ].schem ) == NameToString( seq[ q ] ) )
			{
				buf.PushBack( rows[ i ] );
				used[ i ] = 1;
				break;
			}
		}
	}
	for ( i = 0; i < rows.Size(); i += 1 )
	{
		if ( used[ i ] == 0 )
			buf.PushBack( rows[ i ] );
	}
	return buf;
}

@wrapMethod( CR4CraftingMenu )
function CreateItem( schematic : name )
{
	m_ACUICraftRefresh = true;
	wrappedMethod( schematic );
	m_ACUICraftRefresh = false;
}

// 锻造界面：PopulateData 在 OnConfigUI 末尾执行，此时 _craftsmanComponent、
// m_definitionsManager、m_craftingManager 都已初始化，避免在 HandleMenuLoaded
// 的 super.OnConfigUI 阶段拿到空/上一轮的工匠组件，也避免 GetItemCategory 过早调用。
@wrapMethod( CR4CraftingMenu )
function PopulateData()
{
	var craft : CR4CraftingMenu;
	var l_obj : IScriptable;
	var comp : W3CraftsmanComponent;
	var mgr : W3CraftingManager;

	// 1E 第一刀：工艺界面重建
	var sRows : array<SACUICraftRow>;
	var sRow : SACUICraftRow;
	var sSchem : SCraftingSchematic;
	var sTags : array<name>;
	var sOrder : array<name>;
	var sWeights : array<int>;
	var sAligned : array<int>;
	var sRanks : array<int>;
	var sPos : array<int>;
	var sSrt : array<int>;
	var sTag : name;
	var sFlashTag : name;
	var sCat : name;
	var sItem : name;
	var sIconPath : string;
	var sTitle : string;
	var sHead : string;
	var sLabel : string;
	var sMin : int;
	var sMax : int;
	var sGroupCount : int;
	var sGroupIdx : int;
	var sCook : int;
	var sPrefixOn : bool;
	var sTabSort : bool;
	var sJunk : bool;
	var sSplit : bool;
	var sData : CScriptedFlashArray;
	var sRowObj : CScriptedFlashObject;
	var sExpanded : array<name>;
	var sShow : bool;
	var sCan : ECraftingException;
	var sKeepOrder : bool;
	var sSeq : array<name>;
	var si : int;
	var sj : int;
	var sk : int;

	wrappedMethod();

	if ( !ACUI_IsMasterEnabled() )
		return;

	sTabSort = ACUI_GetBool( 'ACUI_CraftTab', 'ACUI_CraftTabSort' );
	sJunk = ACUI_GetBool( 'ACUI_CraftTab', 'ACUI_Craft_JunkTab' );
	sSplit = ACUI_GetBool( 'ACUI_CraftTab', 'ACUI_Craft_UpgradeSplit' );

	// 与 1D 相同的做法：原生 PopulateData 先跑完，再重建一张同结构数组。
	// 行取自 m_schematicList（原生数据源），因此不会丢掉“工匠等级/类型不符”的灰色条目。
	if ( m_schematicList.Size() > 0 && m_flashModule && m_flashValueStorage && m_craftingManager && m_definitionsManager )
	{
		for ( si = 0; si < m_schematicList.Size(); si += 1 )
		{
			if ( !m_craftingManager.GetSchematic( m_schematicList[ si ], sSchem ) )
				continue;

			sItem = sSchem.craftedItemName;
			// 品质必须在过滤前、按原生顺序逐条预算：没有品质记录的物品不会写 out 参数，
			// 原版靠“沿用上一行”的颜色，换序后现场读会漂移。
			thePlayer.inv.GetItemQualityFromName( sItem, sMin, sMax );
			sCat = m_definitionsManager.GetItemCategory( sItem );
			sTag = ACUI_CraftRowTag( sCat, sItem );
			if ( sTag == '' )
				continue;

			sRow.schem = m_schematicList[ si ];
			sRow.item = sItem;
			sRow.cat = sCat;
			sRow.tag = sTag;
			sRow.qual = sMin;
			sRow.level = ACUI_UiCraftItemLevel( m_definitionsManager, sItem );
			sRows.PushBack( sRow );
		}

		for ( si = 0; si < sRows.Size(); si += 1 )
			sTags = ACUI_AddTagUnique( sTags, sRows[ si ].tag );

		sWeights = ACUI_CraftWeights();
		sKeepOrder = m_ACUICraftRefresh && m_ACUICraftSeq.Size() > 0;
		if ( sKeepOrder )
		{
			// 合成完成：沿用上一屏的条目顺序，Flash 不会把选中项重置到套装组第一条
			sRows = ACUI_UiReorderRowsBySeq( sRows, m_ACUICraftSeq );
			sTags.Clear();
			for ( si = 0; si < sRows.Size(); si += 1 )
				sTags = ACUI_AddTagUnique( sTags, sRows[ si ].tag );
			sOrder = sTags;
		}
		else if ( sTabSort )
		{
			sAligned = ACUI_WeightsForTags( sTags, ACUI_CraftTagOrder(), sWeights );
			sRanks = ACUI_TagRanks( sTags, ACUI_CraftTagOrder() );
			sOrder = ACUI_SortTagsByWeightRank( sTags, sRanks, sAligned );
		}
		else
		{
			// 自定义排序关闭：沿用原版标签顺序
			sOrder = sTags;
		}

		if ( sWeights.Size() > 0 )
			ACUI_Log( "1E 权重 工艺品=" + IntToString( sWeights[ 0 ] ) + " 符文=" + IntToString( sWeights[ 1 ] )
				+ " 排序开关=" + ACUI_OnOff( sTabSort )
				+ " 实序=" + ACUI_JoinNamesComma( sOrder ) );

		// 只统计真正有行的组，前缀数量按实际组数算
		sGroupCount = 0;
		for ( sk = 0; sk < sOrder.Size(); sk += 1 )
		{
			for ( si = 0; si < sRows.Size(); si += 1 )
			{
				if ( sRows[ si ].tag == sOrder[ sk ] )
				{
					sGroupCount += 1;
					break;
				}
			}
		}

		sExpanded = GetWitcherPlayer().GetExpandedCraftingCategories();
		sShow = m_guiManager.GetShowItemNames();
		sData = m_flashValueStorage.CreateTempFlashArray();
		sGroupIdx = 0;
		sSeq.Clear();

		for ( sk = 0; sk < sOrder.Size(); sk += 1 )
		{
			sTag = sOrder[ sk ];
			sPos.Clear();
			for ( si = 0; si < sRows.Size(); si += 1 )
			{
				if ( sRows[ si ].tag == sTag )
					sPos.PushBack( si );
			}
			if ( sPos.Size() == 0 )
				continue;

			sPrefixOn = ACUI_UiCraftGroupSortOn( sTag );
			if ( sPrefixOn && !sKeepOrder )
				sSrt = ACUI_UiCraftSortIdx( sPos, sRows, sTag );
			else
				sSrt = sPos;

			sCook = 0;
			for ( sj = 0; sj < sSrt.Size(); sj += 1 )
			{
				if ( m_craftingManager.CanCraftSchematic( sRows[ sSrt[ sj ] ].schem, bCouldCraft ) == ECE_NoException )
					sCook += 1;
			}

			sTitle = ACUI_UiCraftTitle( sTag, sRows[ sSrt[ 0 ] ].cat );
			if ( sTabSort )
				sHead = ACUI_UiPrefix( sGroupCount - sGroupIdx ) + sTitle;
			else
				sHead = sTitle;
			// 同组统一 dropDownTag，保证展开/收起作用在整组上
			sFlashTag = sRows[ sSrt[ 0 ] ].cat;

			for ( sj = 0; sj < sSrt.Size(); sj += 1 )
			{
				if ( !m_craftingManager.GetSchematic( sRows[ sSrt[ sj ] ].schem, sSchem ) )
					continue;

				sSeq.PushBack( sRows[ sSrt[ sj ] ].schem );
				sRowObj = m_flashValueStorage.CreateTempFlashObject();

				if ( sCook > 0 )
					sRowObj.SetMemberFlashString( "categoryPostfix", " | " + IntToString( sCook ) + " |" );
				else
					sRowObj.SetMemberFlashString( "categoryPostfix", "" );

				sRowObj.SetMemberFlashUInt( "tag", NameToFlashUInt( sRows[ sSrt[ sj ] ].schem ) );
				sRowObj.SetMemberFlashString( "dropDownLabel", sHead );
				sRowObj.SetMemberFlashUInt( "dropDownTag", NameToFlashUInt( sFlashTag ) );
				sRowObj.SetMemberFlashBool( "dropDownOpened", sExpanded.Contains( sFlashTag ) );
				sIconPath = "icons/monsters/ICO_MonsterDefault.png";
				sRowObj.SetMemberFlashString( "dropDownIcon", sIconPath );
				sRowObj.SetMemberFlashBool( "isNew", false );

				sLabel = GetLocStringByKeyExt( m_definitionsManager.GetItemLocalisationKeyName( sRows[ sSrt[ sj ] ].item ) );
				if ( sShow )
					sLabel = sLabel + "<br><font color=\"#FFDB00\">'" + NameToString( sRows[ sSrt[ sj ] ].schem ) + "'</font>";
				if ( sPrefixOn )
					sLabel = ACUI_UiPrefix( sSrt.Size() - sj ) + sLabel;

				sRowObj.SetMemberFlashString( "label", sLabel );
				sRowObj.SetMemberFlashString( "iconPath", m_definitionsManager.GetItemIconPath( sRows[ sSrt[ sj ] ].item ) );
				sRowObj.SetMemberFlashInt( "rarity", sRows[ sSrt[ sj ] ].qual );
				sRowObj.SetMemberFlashString( "itemLevel", ACUI_UiCraftLevelString( m_definitionsManager, sRows[ sSrt[ sj ] ].item ) );

				sCan = m_craftingManager.CanCraftSchematic( sRows[ sSrt[ sj ] ].schem, bCouldCraft );
				if ( sCan != ECE_NoException )
					sRowObj.SetMemberFlashString( "cantCookReason", GetLocStringByKeyExt( CraftingExceptionToString( sCan ) ) );
				else
					sRowObj.SetMemberFlashString( "cantCookReason", "" );

				sRowObj.SetMemberFlashBool( "isSchematic", true );
				sRowObj.SetMemberFlashInt( "canCookStatus", sCan );

				sData.PushBackFlashObject( sRowObj );
			}
			sGroupIdx += 1;
		}

		if ( sData.GetLength() > 0 )
		{
			// 记住这一屏的真实顺序，下一次合成刷新时照它重建
			m_ACUICraftSeq.Clear();
			for ( si = 0; si < sSeq.Size(); si += 1 )
				m_ACUICraftSeq.PushBack( sSeq[ si ] );
			m_flashValueStorage.SetFlashArray( "crafting.list", sData );
			ACUI_Log( "1E 工艺 UI 计划 标签=[" + ACUI_JoinNamesComma( sOrder ) + "] 行=" + IntToString( sData.GetLength() )
				+ " 分组=" + IntToString( sGroupCount ) + " 标签排序=" + ACUI_OnOff( sTabSort ) );
			ACUI_Log( "1E 工艺 UI 已重建数组 行=" + IntToString( sData.GetLength() ) + " 分组=" + IntToString( sGroupCount ) );
		}
		else
		{
			ACUI_Log( "1E 工艺 UI 重建数组为空，保持原生" );
		}
	}

	// PopulateData 结束后清掉合成刷新标记，避免下一次正常打开菜单沿用旧的临时顺序
	m_ACUICraftRefresh = false;

	craft = (CR4CraftingMenu)this;
	if ( !craft )
		return;

	ACUI_EnsureEventBridge();

	l_obj = GetMenuInitData();
	comp = craft.GetCraftsmanComponent();
	if ( !comp )
	{
		ACUI_Log( "1C 工艺：未取到铁匠组件，跳过" );
		return;
	}

	mgr = new W3CraftingManager in this;
	mgr.Init( comp );
	ACUI_ReportCraftMenu( l_obj, comp, mgr );
}

// 炼金界面：原生 PopulateData 先把 alchemy.list 构建好并交给界面，
// 这里再按设置重建一张同结构数组（字段逐条照抄原生 PopulateData，
// rarity 仍取 GetItemQualityFromName 的 minQuality），只是换了顺序、
// 分组标题与条目前缀。界面只认最后一次交上去的那张数组。
@wrapMethod( CR4AlchemyMenu )
function PopulateData() : void
{
	var alch : CR4AlchemyMenu;
	var l_obj : IScriptable;
	var amgr : W3AlchemyManager;

	var aRecipes : array<SAlchemyRecipe>;
	var aDm : CDefinitionsManagerAccessor;
	var aTags : array<name>;
	var aRanks : array<int>;
	var aOrder : array<name>;
	var aWeights : array<int>;
	var aAligned : array<int>;
	var aIdx : array<int>;
	var aPlanIdx : array<int>;
	var aPlanRecipe : array<name>;
	var aPlanHead : array<string>;
	var aPlanPrefix : array<int>;
	var aPlanTag : array<name>;
	var aPlanOpened : array<bool>;
	var aPlanCook : array<int>;
	var aExpanded : array<name>;
	var aTag : name;
	var aTitle : string;
	var aHead : string;
	var aType : EAlchemyCookedItemType;
	var aMutagenTab : bool;
	var aTabSort : bool;
	var aSortOn : bool;
	var ai : int;
	var aj : int;
	var ak : int;
	var aGroups : int;
	var aGroupCook : int;

	// 重建数组用
	var aData : CScriptedFlashArray;
	var aRow : CScriptedFlashObject;
	var aR : SAlchemyRecipe;
	var aGroupTagNative : name;
	var aItemTitle : string;
	var aLabel : string;
	var aIcon : string;
	var aMinQ : int;
	var aMaxQ : int;
	var aCookRes : EAlchemyExceptions;
	var aCookResF : EAlchemyExceptions;
	var aCookCnt : int;
	var aQual : array<int>;

	wrappedMethod();

	// —— 1D：一级标签排序 + 组内梯度/品质/同色排序 ——
	if ( m_recipeList.Size() > 0 && m_definitionsManager && m_flashModule && m_flashValueStorage )
	{
		aRecipes = m_recipeList;
		aDm = m_definitionsManager;
		aMutagenTab = ACUI_GetBool( 'ACUI_AlcTab', 'ACUI_AlcMutagenTab' );
		aTabSort = ACUI_GetBool( 'ACUI_AlcTab', 'ACUI_AlcTabSort' );

		// 一级标签集合，按原生配方出现顺序
		for ( ai = 0; ai < aRecipes.Size(); ai += 1 )
			aTags = ACUI_AddTagUnique( aTags, ACUI_UiRecipeTag( aRecipes[ ai ], aDm, aMutagenTab ) );

		if ( aTabSort )
		{
			aWeights = ACUI_AlcWeights();
			aAligned = ACUI_WeightsForTags( aTags, ACUI_AlcTagOrder(), aWeights );
			// 允许重复权重：同权重时按默认标签顺序，不再按标签 ID
			aRanks = ACUI_TagRanks( aTags, ACUI_AlcTagOrder() );
			aOrder = ACUI_SortTagsByWeightRank( aTags, aRanks, aAligned );
		}
		else
		{
			aOrder = aTags;
		}

		aExpanded = GetWitcherPlayer().GetExpandedAlchemyCategories();

		aGroups = aOrder.Size();
		for ( ak = 0; ak < aGroups; ak += 1 )
		{
			aTag = aOrder[ ak ];
			aIdx.Clear();
			for ( ai = 0; ai < aRecipes.Size(); ai += 1 )
			{
				if ( ACUI_UiRecipeTag( aRecipes[ ai ], aDm, aMutagenTab ) == aTag )
					aIdx.PushBack( ai );
			}
			if ( aIdx.Size() == 0 )
				continue;

			aSortOn = ACUI_UiGroupSortOn( aTag, aTabSort );
			if ( aSortOn )
				aIdx = ACUI_UiSortIndices( aIdx, aRecipes, aTag, aDm );

			// 本组“当前可合成”的配方数：按本模组的分组算，而不是原生
			// 的 cookedItemType。突变诱发物独立成标签后要与炼金物质分开计数，
			// 否则两个标签都会拿到原生那个合并后的总数（实测都是 11）。
			aGroupCook = 0;
			for ( ai = 0; ai < aIdx.Size(); ai += 1 )
			{
				if ( m_alchemyManager.CanCookRecipe( aRecipes[ aIdx[ ai ] ].recipeName ) == EAE_NoException )
					aGroupCook += 1;
			}

			aType = aRecipes[ aIdx[ 0 ] ].cookedItemType;
			aTitle = ACUI_UiGroupTitle( aTag, aType );
			if ( aTabSort )
				aHead = ACUI_UiPrefix( aGroups - ak ) + aTitle;
			else
				aHead = aTitle;

			for ( aj = 0; aj < aIdx.Size(); aj += 1 )
			{
				aPlanIdx.PushBack( aIdx[ aj ] );
				aPlanRecipe.PushBack( aRecipes[ aIdx[ aj ] ].recipeName );
				aPlanHead.PushBack( aHead );
				aPlanTag.PushBack( aTag );
				aPlanOpened.PushBack( aExpanded.Contains( aTag ) );
				aPlanCook.PushBack( aGroupCook );
				if ( aSortOn )
					aPlanPrefix.PushBack( aIdx.Size() - aj );
				else
					aPlanPrefix.PushBack( 0 );
			}
		}

		ACUI_Log( "1D 炼金 UI 计划 一级=[" + ACUI_JoinNamesComma( aOrder ) + "] 行=" + IntToString( aPlanRecipe.Size() )
			+ " 标签排序=" + ACUI_OnOff( aTabSort ) + " 诱发物独立=" + ACUI_OnOff( aMutagenTab ) );

		// —— 品质值必须按原生顺序预先算好 ——
		// GetItemQualityFromName 对没有品质数据的物品不会写 out 参数，
		// 原版就是靠“沿用上一行的值”出颜色。若在重排后的顺序里现场调用，
		// 上一行变了颜色就跟着变。这里按原生配方顺序走一遍，把每行的
		// minQuality 记下来，重建时直接取用，颜色与原版逐行一致。
		for ( ai = 0; ai < aRecipes.Size(); ai += 1 )
		{
			thePlayer.inv.GetItemQualityFromName( aRecipes[ ai ].cookedItemName, aMinQ, aMaxQ );
			aQual.PushBack( aMinQ );
		}

		// —— 照抄原生字段，重建一张按本模组顺序排好的数组 ——
		aData = m_flashValueStorage.CreateTempFlashArray();
		for ( aj = 0; aj < aPlanIdx.Size(); aj += 1 )
		{
			aR = aRecipes[ aPlanIdx[ aj ] ];
			aCookCnt = aPlanCook[ aj ];
			aItemTitle = GetLocStringByKeyExt( m_definitionsManager.GetItemLocalisationKeyName( aR.cookedItemName ) );
			aIcon = m_definitionsManager.GetItemIconPath( aR.cookedItemName );
			aCookRes = m_alchemyManager.CanCookRecipe( aR.recipeName );
			aCookResF = m_alchemyManager.CanCookRecipe( aR.recipeName, true );

			aRow = m_flashValueStorage.CreateTempFlashObject();

			if ( aCookCnt > 0 )
				aRow.SetMemberFlashString( "categoryPostfix", " | " + aCookCnt + " |" );
			else
				aRow.SetMemberFlashString( "categoryPostfix", "" );

			aRow.SetMemberFlashUInt( "tag", NameToFlashUInt( aR.recipeName ) );
			aRow.SetMemberFlashString( "dropDownLabel", aPlanHead[ aj ] );
			aRow.SetMemberFlashUInt( "dropDownTag", NameToFlashUInt( aPlanTag[ aj ] ) );
			aRow.SetMemberFlashBool( "dropDownOpened", aPlanOpened[ aj ] );
			aRow.SetMemberFlashString( "dropDownIcon", "icons/monsters/ICO_MonsterDefault.png" );
			aRow.SetMemberFlashBool( "isNew", false );

			aLabel = aItemTitle;
			if ( m_guiManager && m_guiManager.GetShowItemNames() )
				aLabel = aLabel + "<br><font color=\"#FFDB00\">'" + NameToString( aR.recipeName ) + "'</font>";
			if ( aPlanPrefix[ aj ] > 0 )
				aLabel = ACUI_UiPrefix( aPlanPrefix[ aj ] ) + aLabel;

			aRow.SetMemberFlashString( "label", aLabel );
			aRow.SetMemberFlashString( "iconPath", aIcon );
			aRow.SetMemberFlashInt( "rarity", aQual[ aPlanIdx[ aj ] ] );

			if ( aCookRes != EAE_NoException )
				aRow.SetMemberFlashString( "cantCookReason", GetLocStringByKeyExt( AlchemyExceptionToString( aCookRes ) ) );
			else
				aRow.SetMemberFlashString( "cantCookReason", "" );

			aRow.SetMemberFlashBool( "isSchematic", false );
			aRow.SetMemberFlashInt( "canCookStatus", aCookRes );
			aRow.SetMemberFlashInt( "canCookStatusForFilter", aCookResF );

			aData.PushBackFlashObject( aRow );
		}

		if ( aData.GetLength() > 0 )
		{
			m_flashValueStorage.SetFlashArray( "alchemy.list", aData );
			ACUI_Log( "1D 炼金 UI 已重建数组 行=" + IntToString( aData.GetLength() ) + " 分组=" + IntToString( aGroups ) );
		}
		else
		{
			ACUI_Log( "1D 炼金 UI 重建数组为空，保持原生" );
		}
	}

	if ( !ACUI_IsMasterEnabled() )
		return;

	alch = (CR4AlchemyMenu)this;
	if ( !alch )
		return;

	ACUI_EnsureEventBridge();

	l_obj = GetMenuInitData();
	amgr = new W3AlchemyManager in this;
	amgr.Init();
	ACUI_ReportAlchemyMenu( l_obj, amgr );
}

// 读档完成：清空缓存，避免沿用上一存档/上一区域的权限结果
@wrapMethod( CR4Game )
function OnAfterLoadingScreenGameStart()
{
	wrappedMethod();
	ACUI_ClearCache( "读档完成" );
}
