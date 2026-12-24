@wrapMethod(CR4LootPopup) function PopulateData()
{
	var i, j, length					: int;
	var l_lootItemsFlashArray			: CScriptedFlashArray;
	var l_lootItemsDataFlashObject 		: CScriptedFlashObject;
	var l_lootItemStatsFlashArray		: CScriptedFlashArray;
	var l_lootItemStatsDataFlashObject	: CScriptedFlashObject;
	
	var l_containerInv 					: CInventoryComponent; // = _container.GetInventory(); //modCLRP_MrCK
	var containerIdx, itemIdx, activeContainersSize : int; //modCLRP_MrCK
	var l_item 							: SItemUniqueId;
	var l_itemName						: string;
	var l_itemIconPath					: string;
	var l_itemQuantity					: int;
	var l_itemPrice						: float;
	var l_weight 						: float;
	var itemUIData						: SInventoryItemUIData;
	
	var l_name						    : name;
	var l_isBookRead					: bool;
	var l_isQuest	 					: bool;
	
	var l_allItems						: array<SItemUniqueId>;
	
	var l_primaryStatLabel   			: string;
	var l_primaryStatValue    			: float;
	
	var l_statsList						: CScriptedFlashArray;
	var l_itemStats 					: array<SAttributeTooltip>;
	var l_compareItem 					: SItemUniqueId;
	var l_compareItemStats				: array<SAttributeTooltip>;
	var l_itemTags 						: array<name>;
	var l_typeStr 						: string;
	var l_questTag						: string;
	var _value							: string;
	
	//modCLRP_MrCK ++
	length = this.mrckCLRP.GetContainerItemsCount();
	l_lootItemsFlashArray = m_flashValueStorage.CreateTempFlashArray();
	l_lootItemsFlashArray.SetLength(length);
	this.mrckCLRP.Clear_inventoryComponents();
	activeContainersSize = this.mrckCLRP.GetActiveContainersSize();
	for(containerIdx=0; containerIdx<activeContainersSize; containerIdx+=1)
	{ //not moved to make merging easier
	l_containerInv = this.mrckCLRP.GetActiveContainerInv(containerIdx); 
	//modCLRP_MrCK --
	l_containerInv.GetAllItems( l_allItems );
	
	
	for(i=l_allItems.Size()-1; i>=0; i-=1)
		if( l_containerInv.ItemHasTag(l_allItems[i], theGame.params.TAG_DONT_SHOW ) && !l_containerInv.ItemHasTag(l_allItems[i], 'Lootable' ) )
		//modCLRP_MrCK ++
		{
			l_allItems.Erase(i);
			length -= 1;
		}
		//modCLRP_MrCK --
	
	//length	= l_allItems.Size(); //modCLRP_MrCK
	if(length > 4)
	{
		m_fxResizeBackground.InvokeSelfOneArg(FlashArgBool(true));
	}
	else
	{
		m_fxResizeBackground.InvokeSelfOneArg(FlashArgBool(false));
	}

	//modCLRP_MrCK ++
	//l_lootItemsFlashArray = m_flashValueStorage.CreateTempFlashArray();
	//l_lootItemsFlashArray.SetLength( length );
	
	for	( i = 0 ; i < l_allItems.Size(); i+=1 )
	//modCLRP_MrCK --
	{
		l_item			= l_allItems[i];
		l_name			= l_containerInv.GetItemName(l_item);
		l_itemName 		= l_containerInv.GetItemLocalizedNameByUniqueID(l_item);
		
		l_itemName = GetLocStringByKeyExt(l_itemName);
		if ( l_itemName == "" )
		{
			l_itemName = " ";
		}

		if(l_containerInv.IsItemSingletonItem(l_item))
		{
			l_itemQuantity = l_containerInv.SingletonItemGetAmmo(l_item); // thePlayer.inv.SingletonItemGetAmmo(l_item);  //modCLRP_MrCK
		}
		else
		{
			l_itemQuantity = l_containerInv.GetItemQuantity( l_item );
		}
		
		
		l_itemIconPath	= l_containerInv.GetItemIconPathByUniqueID( l_item );
		
		if( l_containerInv.ItemHasTag(l_item, 'Quest') || l_containerInv.IsItemIngredient(l_item) || l_containerInv.IsItemAlchemyItem(l_item) ) 
		{
			l_weight = 0;
		}
		else
		{
			l_weight = l_containerInv.GetItemEncumbrance( l_item );
		}
		l_questTag = "";
		l_isQuest = false;
		if(l_containerInv.ItemHasTag(l_item, 'Quest'))
		{
			l_questTag = "Quest";
			l_isQuest = true;
		}
		
		if (l_containerInv.ItemHasTag(l_item, 'QuestEP1'))
		{
			l_questTag = "QuestEP1";
			l_isQuest = true;
		}
		
		if (l_containerInv.ItemHasTag(l_item, 'QuestEP2'))
		{
			l_questTag = "QuestEP2";
			l_isQuest = true;
		}
		
		

		
		l_lootItemsDataFlashObject = m_flashValueStorage.CreateTempFlashObject();
		l_isBookRead = l_containerInv.IsBookReadByName(l_name);
		
		l_lootItemsDataFlashObject.SetMemberFlashString ( "WeightValue", NoTrailZeros(l_weight));
		l_lootItemsDataFlashObject.SetMemberFlashString	( "label", l_itemName );
		l_lootItemsDataFlashObject.SetMemberFlashInt	( "quantity", l_itemQuantity );
		l_lootItemsDataFlashObject.SetMemberFlashNumber	( "PriceValue", l_itemPrice );
		l_lootItemsDataFlashObject.SetMemberFlashString ( "iconPath", l_itemIconPath );
		l_lootItemsDataFlashObject.SetMemberFlashInt	( "quality", l_containerInv.GetItemQuality( l_item ) );
		l_lootItemsDataFlashObject.SetMemberFlashBool	( "isRead", l_isBookRead );
		l_lootItemsDataFlashObject.SetMemberFlashBool   ( "isQuestItem", l_isQuest );
		l_lootItemsDataFlashObject.SetMemberFlashString ( "questTag", l_questTag );
		l_lootItemsDataFlashObject.SetMemberFlashInt 	( "cacheIndex", containerIdx ); //modCLRP_MrCK
		l_lootItemsDataFlashObject.SetMemberFlashString	( "id", ItemToFlashUInt(l_item) ); //modCLRP_MrCK
		
		l_containerInv.GetItemTags(l_item,l_itemTags);
		GetWitcherPlayer().GetItemEquippedOnSlot(GetSlotForItem(l_containerInv.GetItemCategory(l_item),l_itemTags, true), l_compareItem);
		
		l_compareItemStats.Clear();
		l_itemStats.Clear();
		if( l_containerInv.GetItemName(l_item) != GetWitcherPlayer().GetInventory().GetItemName(l_compareItem) ) 
		{
			GetWitcherPlayer().GetInventory().GetItemStats(l_compareItem, l_compareItemStats);
		}
		l_statsList = m_flashValueStorage.CreateTempFlashArray();
		l_containerInv.GetItemStats(l_item, l_itemStats);
		CompareItemsStats(l_itemStats, l_compareItemStats, l_statsList);
		
		l_lootItemsDataFlashObject.SetMemberFlashArray("StatsList", l_statsList);
		
		if( l_containerInv.IsItemWeapon( l_item ) || l_containerInv.IsItemAnyArmor( l_item ) )
		{
			l_typeStr = GetItemRarityDescription(l_item, l_containerInv);
		}
		else
		{
			l_typeStr = "";
		}
	
		l_lootItemsDataFlashObject.SetMemberFlashString("itemType", l_typeStr );
		
		if(l_containerInv.HasItemDurability(l_item))
		{
			l_lootItemsDataFlashObject.SetMemberFlashString("DurabilityValue", NoTrailZeros(l_containerInv.GetItemDurability(l_item)/l_containerInv.GetItemMaxDurability(l_item) * 100));
		}
		else
		{
			l_lootItemsDataFlashObject.SetMemberFlashString("DurabilityValue", "");
		}
		l_containerInv.GetItemPrimaryStat(l_item, l_primaryStatLabel, l_primaryStatValue);
		
		l_lootItemsDataFlashObject.SetMemberFlashString("PrimaryStatLabel", l_primaryStatLabel);
		l_lootItemsDataFlashObject.SetMemberFlashNumber("PrimaryStatValue", l_primaryStatValue);	
		
		//modCLRP_MrCK ++
		l_lootItemsFlashArray.SetElementFlashObject( itemIdx, l_lootItemsDataFlashObject ); // l_lootItemsFlashArray.SetElementFlashObject( i, l_lootItemsDataFlashObject );
		this.mrckCLRP.Push_inventoryComponents(l_containerInv);
		itemIdx += 1;
	}	//modCLRP_MrCK --
	}
	
	m_flashValueStorage.SetFlashArray( KEY_LOOT_ITEM_LIST, l_lootItemsFlashArray );
	
	m_fxSetWindowTitle.InvokeSelfOneArg( FlashArgString( _container.GetDisplayName() ) );		
	
	return;
	wrappedMethod();
}

@addMethod(CR4LootPopup) function CompareItemsStats(itemStats : array<SAttributeTooltip>, compareItemStats : array<SAttributeTooltip>, out compResult : CScriptedFlashArray)
{
	var l_flashObject	: CScriptedFlashObject;
	var attributeVal 	: SAbilityAttributeValue;
	var strDifference 	: string;		
	var percentDiff 	: float;
	var nDifference 	: float;
	var i, j, price 	: int;
	
	for( i = 0; i < itemStats.Size(); i += 1 ) 
	{
		strDifference = "none";
		l_flashObject = m_flashValueStorage.CreateTempFlashObject();
		l_flashObject.SetMemberFlashString("name",itemStats[i].attributeName);
		l_flashObject.SetMemberFlashString("color",itemStats[i].attributeColor);
		
		
		for( j = 0; j < compareItemStats.Size(); j += 1 )
		{
			if( itemStats[i].attributeName == compareItemStats[j].attributeName )
			{
				nDifference = itemStats[i].value - compareItemStats[j].value;
				if( itemStats[i].value == 0 )
					percentDiff = 0;
				else
					percentDiff = AbsF(nDifference/itemStats[i].value);
				
				
				if(nDifference > 0)
				{
					if(percentDiff < 0.25) 
						strDifference = "better";
					else if(percentDiff > 0.75) 
						strDifference = "wayBetter";
					else						
						strDifference = "reallyBetter";
				}
				
				else if(nDifference < 0)
				{
					if(percentDiff < 0.25) 
						strDifference = "worse";
					else if(percentDiff > 0.75) 
						strDifference = "wayWorse";
					else						
						strDifference = "reallyWorse";					
				}
				break;					
			}
		}
		l_flashObject.SetMemberFlashString("icon", strDifference);
		
		if( itemStats[i].percentageValue )
		{
			l_flashObject.SetMemberFlashString("value",NoTrailZeros(itemStats[i].value * 100 ) +" %");
		}
		else
		{
			if(itemStats[i].value < 0)
				l_flashObject.SetMemberFlashString("value",NoTrailZeros(itemStats[i].value));
			else
				l_flashObject.SetMemberFlashString("value","+" + NoTrailZeros(itemStats[i].value));				
		}
		compResult.PushBackFlashObject(l_flashObject);
	}	
}

@wrapMethod(CR4LootPopup) function ShowItemTooltip(item : SItemUniqueId, compareItemType : int, cacheIndex : int) : void
{
	var tooltipData : CScriptedFlashObject;
	var cachedItem : CLootPopupItemData;
	var l_containerInv 					: CInventoryComponent;
	
	l_containerInv = this.mrckCLRP.GetActiveContainerInv(cacheIndex); 
	if( l_containerInv )
	{
		_tooltipDataProvider.setCurrentInventory(l_containerInv);
		tooltipData = _tooltipDataProvider.GetTooltipData(item, false, true);
		m_flashValueStorage.SetFlashObject("context.tooltip.data", tooltipData);
	}
	
	return;
	wrappedMethod(item, compareItemType, cacheIndex);
}

@wrapMethod(CR4LootPopup) function ShowItemMouseTooltip(item : SItemUniqueId, compareItemType : int, cacheIndex : int) : void
{
	var tooltipData : CScriptedFlashObject;
	var cachedItem : CLootPopupItemData;
	var l_containerInv 					: CInventoryComponent;
	
	l_containerInv = this.mrckCLRP.GetActiveContainerInv(cacheIndex); 
	if( l_containerInv )
	{
		_tooltipDataProvider.setCurrentInventory(l_containerInv);
		tooltipData = _tooltipDataProvider.GetTooltipData(item, false, true);
		m_flashValueStorage.SetFlashObject("context.tooltip.data", tooltipData);
	}
	
	return;
	wrappedMethod(item, compareItemType, cacheIndex);
}

@wrapMethod(CR4LootPopup) function OnPopupTakeItem( Id : int ) : void
{
	var containerInv 		: CInventoryComponent;
	var playerInv 			: CInventoryComponent;
	var item 				: SItemUniqueId;
	var invalidatedItems 	: array< SItemUniqueId >;
	var itemName 			: name;
	var itemQuantity, i		: int;
	var category			: name;
	
	var l_allItems			: array<SItemUniqueId>;
	
	//SignalStealingReactionEvent(); //modCLRP_MrCK
	this.mrckCLRP.Set_takeContainerIdx(this.mrckCLRP.GetContainerIndexByInventory(Id)); //modCLRP_MrCK
	
	m_indexToSelect = Id;
	
	containerInv 	= this.mrckCLRP.GetinventoryComponent(Id); // _container.GetInventory(); //modCLRP_MrCK
	playerInv 		= GetWitcherPlayer().inv;
	containerInv.GetAllItems( l_allItems );
	
	for( i = l_allItems.Size() - 1; i >= 0; i -= 1 )
	{
		if( ( containerInv.ItemHasTag(l_allItems[i],theGame.params.TAG_DONT_SHOW) || containerInv.ItemHasTag(l_allItems[i],'NoDrop') ) && !containerInv.ItemHasTag(l_allItems[i], 'Lootable' ) )
		{
			l_allItems.Erase(i);
		}
	}
	
	item 			= l_allItems[ this.mrckCLRP.GetItemIndexByID(Id) ]; // l_allItems[ Id ]; //modCLRP_MrCK
	itemName 		= containerInv.GetItemName(item);
	if( containerInv.IsItemSingletonItem(item) ) { itemQuantity = containerInv.SingletonItemGetAmmo(item); } else //modCLRP_MrCK
	itemQuantity 	= containerInv.GetItemQuantity(item);
	if( containerInv.ItemHasTag(item, 'HerbGameplay') )
	{
		category	 	= 'herb';
	}
	else
	{
		category	 	= containerInv.GetItemCategory(item);
	}
	
	containerInv.NotifyItemLooted( item );
	containerInv.GiveItemTo( playerInv, item, itemQuantity, true, false, true );
	PlayItemEquipSound( category );
	
	containerInv.GetAllItems( l_allItems );
	for( i = l_allItems.Size() - 1; i >= 0; i -= 1 )
	{
		if( (containerInv.ItemHasTag(l_allItems[i],theGame.params.TAG_DONT_SHOW) || containerInv.ItemHasTag(l_allItems[i],'NoDrop') ) && !containerInv.ItemHasTag(l_allItems[i], 'Lootable' ) )
		{
			l_allItems.Erase(i);
		}
	}
	
	//modCLRP_MrCK ++
	this.mrckCLRP.SignalReactionEvent('StealingAction');
	this.mrckCLRP.EndPopupTakeItem(containerInv, l_allItems.Size(), m_indexToSelect, m_fxSetSelectionIndex);
	return true;
	//modCLRP_MrCK --
	if( _container )
	{
		_container.InformClueStash();
	}
	
	if( l_allItems.Size() == 0)
	{
		OnCloseLootWindow();
		_container.Enable( false);
	}
	else
	{
		m_fxSetSelectionIndex.InvokeSelfOneArg( FlashArgInt( m_indexToSelect ) );
		PopulateData();
	}
	
	return true;
	wrappedMethod(Id);
}