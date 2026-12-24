class CmrckCLRP_SU_MenuDescriptor_Super extends CmrckCLRP_SU_MenuDescriptor
{
	var cfg : CInGameConfigWrapper;
	var groupName : name;
	var og_groupName : name; //OG
	var menu : string;
	
	
	function ShowOptionDesc( optionName : name, optional optionValue : string  ) : string
	{
		var mergeAlchemy, ratioDesc : bool;
		var allUnlimitedSub, allLimitsSub, ediblesSub, alchemySub : bool;
		var text, displayType, uniquDescStr, left, right : string;


		displayType = this.cfg.GetVarDisplayType(this.groupName, optionName);

		if( displayType == "SEPARATOR" || displayType == "SUBTLE_SEPARATOR" )
		{
			return "";
		}

		text += "<u>" + GetLocStringByKeyExt(this.cfg.GetVarDisplayName(this.groupName, optionName)) + "</u>";
		uniquDescStr = GetLocStr_ReplaceCurlyTag((string)optionName + "__OptionDesc");
		if( uniquDescStr != "" )
		{
			text += "<br><br>" + uniquDescStr;
		}
		
		
		return text;
	}
	
	
	// Use this when you want to do something when an option setting is changed.
	/*function OnShowOptionSubmenu(actionType: int, menuTag: int, id: string, ingameMenu: CR4IngameMenu)
	{
		super.OnShowOptionSubmenu(actionType, menuTag, id, ingameMenu);
	}
	function OnOptionPanelNavigateBack()
	{
		super.OnOptionPanelNavigateBack();
	}*/
	
	
	
	public function build()
	{
		var i, size, idx, totalIds : int;
		var warning : bool;
		var optionName : name;
		var groupDesc, genericMsg : string;
		
		
		this.cfg = theGame.GetInGameConfigWrapper();
		
		if( this.menu == "" )
		{
			this.menu = this.menu_scope; //this.menu = mrckCLRP_GetMenuScope();
		}
		
		if( this.og_groupName == '' )
		{
			this.groupName = GetGroupNameByStr(this.menu);
		}
		else
		{
			this.groupName = this.og_groupName;
		}
		
		genericMsg = "<u><font color='#0c6300'>" + GetLocStringByKeyExt("panel_" + this.menu) + "</font></u>";
		groupDesc = GetLocStr_ReplaceCurlyTag(menu + "__GroupDesc");
		if( groupDesc != "" )
		{
			genericMsg += "<br><br>" + groupDesc;
		}
		
		
		this.withFallbackMessage( genericMsg );
		
		
		// It doesn't exist in the Old-Gen.
		//idx = this.cfg.GetGroupIdx(this.groupName);
		
		size = this.cfg.GetGroupsNum();
		for( i=0; i<size; i+=1 )
		{
			if( this.cfg.GetGroupName(i) == this.groupName )
			{
				idx = i;
				break;
			}
		}
		
		size = this.cfg.GetVarsNum(idx);
		for( i=0; i<size; i+=1 )
		{
			optionName = this.cfg.GetVarName(idx, i);
			
			this.onHoverDynamic(optionName);
		}
	}
	
	protected function dynamicDescription(menu: string, option: name, description: string, optional optionValue : string): string
	{
		if( optionValue == "" )
		{
			optionValue = this.cfg.GetVarValue(this.groupName, option);
		}
		
		description = ShowOptionDesc(option, optionValue);
		
		return description;
	}
	
	
	function Set_og_groupName(groupName, optionName : name)
	{
		var tempStr : string;
		
		if( groupName != '' )
		{
			this.og_groupName = groupName;
		}
		else
		{
			StrSplitFirst(optionName, '__', this.menu, tempStr);
		}
	}
	
	function GetGroupNameByStr( groupStr : string ) : name
	{
		var i, size : int;
		var groupName : name;
		
		
		size = this.cfg.GetGroupsNum();
		for( i=0; i<size; i+=1 )
		{
			groupName = this.cfg.GetGroupName(i);
			
			if( (string)groupName == groupStr )
			{
				return groupName;
			}
		}
		
		return '';
	}
	
	function GetLocString_RemoveFontTag( key : string, optional id : int ) : string
	{
		var text : string;
		
		
		if( key == "" )
		{
			text = GetLocStringById(id);
		}
		else
		{
			text = GetLocStringByKeyExt(key);
		}
		
		return RemoveFontTag(text);
	}
	
	function RemoveFontTag( right : string ) : string
	{
		var text, left : string;
		
		
		while( StrSplitFirst(right, "<font", left, right) )
		{
			text += left;
			StrSplitFirst(right, ">", left, right);
		}
		text += right;
		
		while( StrSplitFirst(text, "</font>", left, right) )
		{
			text = left + right;
		}
		
		return text;
	}
	
	function GetLocStr_ReplaceCurlyTag( originKey : string, optional originId : int ) : string
	{
		var unreplaced, notTag, tag, replace, retText : string;
		
		
		if( originKey == "" )
		{
			unreplaced = GetLocStringById(originId);
		}
		else
		{
			unreplaced = GetLocStringByKeyExt(originKey);
		}
		
		
		while( StrSplitFirst(unreplaced, "{{", notTag, unreplaced) )
		{
			retText += notTag;
			
			if( !StrSplitFirst(unreplaced, "}}", tag, unreplaced) )
			{
				retText += "{{error: }} is not found}}" + unreplaced;
				break;
			}
			
			if( StrBeginsWith(tag, "loc;") )
			{
				replace = ReplaceTag_Loc(tag);
			}
			/*else
			if( StrBeginsWith(tag, "img;") )
			{
				replace = ReplaceTag_Img(tag);
			}*/
			else
			{
				replace = "";
			}
			
			retText += replace;
		}
		retText += unreplaced;
		
		return retText;
	}
	
	function ReplaceTag_Loc( tag : string ) : string
	{
		var replace, left, right : string;
		var prefix, locKey : string;
		var locId : int;
		
		if( StrSplitFirst(tag, "id=", left, right) )
		{
			if( StrSplitFirst(right, ";", left, right) )
			{
				locId = (int)left;
			}
			else
			{
				locId = (int)right;
			}
			
			replace = GetLocStringById(locId);
		}
		else
		if( StrSplitFirst(tag, "key=", left, right) )
		{
			if( StrSplitFirst(right, ";", left, right) )
			{
				locKey = left;
			}
			else
			{
				locKey = right;
			}
			
			if( StrSplitFirst(tag, "prefix=", left, right) )
			{
				if( StrSplitFirst(right, ";", left, right) )
				{
					prefix = left;
				}
				else
				{
					prefix = right;
				}
				
				replace = GetLocStringByKeyExt(prefix + locKey);
			}
			
			if( replace == "" )
			{
				replace = GetLocStringByKeyExt(locKey);
			}
		}
		
		
		if( StrContains(tag, ";remove_font") )
		{
			replace = RemoveFontTag(replace);
		}
		
		if( StrContains(tag, ";upper") )
		{
			replace = StrUpperUTF(replace);
		}
		else
		if( StrContains(tag, ";lower") )
		{
			replace = StrLowerUTF(replace);
		}
		
		
		return replace;
	}
	
	// Use this when there is a custom function GetMerkerIcon that automatically adjusts the icon’s aspect ratio.
	/*function ReplaceTag_Img( tag : string ) : string
	{
		var replace, left, right : string;
		var iconName : string;
		var iconSize, vspace : int;
		
		
		if( StrSplitFirst(tag, "name=", left, right) )
		{
			if( StrSplitFirst(right, ";", left, right) )
			{
				iconName = left;
			}
			else
			{
				iconName = right;
			}
		}
		
		if( StrSplitFirst(tag, "size=", left, right) )
		{
			if( StrSplitFirst(right, ";", left, right) )
			{
				iconSize = (int)left;
			}
			else
			{
				iconSize = (int)right;
			}
		}
		
		if( StrSplitFirst(tag, "vspace=", left, right) )
		{
			if( StrSplitFirst(right, ";", left, right) )
			{
				vspace = (int)left;
			}
			else
			{
				vspace = (int)right;
			}
		}
		
		replace = GetMerkerIcon( iconName, iconSize, vspace );
		
		
		return replace;
	}*/
}