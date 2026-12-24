// ============================================================================
// Item Count Display - 纯数量显示
//
// 在物品提示框与炼金/工艺界面的品质行追加“背包 / 储物箱”持有数量（图标 + 数字）。
// 不覆盖任何原版脚本文件，不触碰拾取弹窗、容器与库存逻辑，
// 与 ConvenientLooting 等使用注解钩子的 MOD 无文件级冲突。
// ============================================================================

function IQD_IsOn(varName : name) : bool
{
	var raw : string;

	raw = theGame.GetInGameConfigWrapper().GetVarValue('ItemCountDisplay', varName);
	if(raw == "")
		return true;	// 未配置时默认开启
	if(raw == "false" || raw == "0")
		return false;
	return true;
}

function IQD_InvIcon() : string
{
	return "<img src='img://icons/mrck_iqm/inv_gray.png' height='20' width='20' vspace='-3'/>";
}

function IQD_StashIcon() : string
{
	return "<img src='img://icons/mrck_iqm/stash_gray.png' height='20' width='20' vspace='-3'/>";
}

// 统一的数量文本：图标 + 数字，不显示“持有/背包/储物箱”文字
function IQD_GetCountText(itemName : name) : string
{
	var player : W3PlayerWitcher;
	var horse : W3HorseManager;
	var horseInv : CInventoryComponent;
	var invQty, stashQty : int;
	var showStash : bool;
	var line : string;

	player = GetWitcherPlayer();
	if(!player || !player.inv || !IsNameValid(itemName))
		return "";

	invQty = player.inv.GetItemQuantityByName(itemName, false);
	showStash = IQD_IsOn('ShowStash');
	if(showStash)
	{
		horse = player.GetHorseManager();
		if(horse)
		{
			horseInv = horse.GetInventoryComponent();
			if(horseInv)
				stashQty = horseInv.GetItemQuantityByName(itemName, false);
		}
	}

	// 数量为 0 也照常显示；两组图标之间只留一个 &nbsp;
	if(showStash)
		line = IQD_InvIcon() + "&nbsp;" + invQty + "&nbsp;" + IQD_StashIcon() + "&nbsp;" + stashQty;
	else
		line = IQD_InvIcon() + "&nbsp;" + invQty;

	return line;
}

@wrapMethod(W3TooltipComponent) function GetBaseItemData(item : SItemUniqueId, itemInvComponent : CInventoryComponent, optional isShopItem : bool, optional compareWithItem : SItemUniqueId, optional compareItemInv : CInventoryComponent) : CScriptedFlashObject
{
	var data : CScriptedFlashObject;
	var itemName : name;
	var rarity, line : string;

	data = wrappedMethod(item, itemInvComponent, isShopItem, compareWithItem, compareItemInv);

	if(!data || !itemInvComponent || !itemInvComponent.IsIdValid(item))
		return data;
	if(!IQD_IsOn('ShowCount'))
		return data;

	itemName = itemInvComponent.GetItemName(item);
	if(!IsNameValid(itemName))
		return data;

	line = IQD_GetCountText(itemName);
	if(line == "")
		return data;

	// 显示在品质（如“遗物”）右侧：遗物 [背包图标] 16 [储物箱图标] 0
	rarity = data.GetMemberFlashString("ItemRarity");
	if(rarity == "")
		rarity = line;
	else
		rarity = rarity + "&nbsp;&nbsp;" + line;
	data.SetMemberFlashString("ItemRarity", rarity);

	return data;
}

// 炼金界面与工艺界面：同样追加在品质（rarity）右侧
@wrapMethod(W3GuiPlayerInventoryComponent) function GetCraftedItemInfo(craftedItemName : name, targetObject : CScriptedFlashObject) : void
{
	var rarity, line : string;

	wrappedMethod(craftedItemName, targetObject);

	if(!targetObject || !IQD_IsOn('ShowCount'))
		return;
	if(!IsNameValid(craftedItemName))
		return;

	line = IQD_GetCountText(craftedItemName);
	if(line == "")
		return;

	rarity = targetObject.GetMemberFlashString("rarity");
	if(rarity == "")
		rarity = line;
	else
		rarity = rarity + "&nbsp;&nbsp;" + line;

	targetObject.SetMemberFlashString("rarity", rarity);
}
