class CmrckCLRP_PresetConfrimBook extends TextPopupData
{
	var groupName, customGroupName : name;
	var varNames : array< name >;
	var preVarValues : array< string >;
	var cfg : CInGameConfigWrapper;
	var ingameMenu : CR4IngameMenu;
	var isCustomPreset : bool;
	var myPresetText : string;
	var optionPresets : CmrckCLRP_OptionPresets;
	
	
	protected  function DefineDefaultButtons():void
	{
		this.optionPresets.Set_isInPopupu(true);
		
		AddButtonDef("panel_button_common_accept", "enter-gamepad_A", IK_E);
		AddButtonDef("panel_button_common_exit", "escape-gamepad_B", IK_Escape);
		if( this.isCustomPreset )
		{
			AddButtonDef("TmrckCLRP_MOP_RegisterCustomPreset", "gamepad_Y", IK_Z);
		}
	}
	
	public function  OnUserFeedback( KeyCode:string ) : void
	{
		var title : string;
		var popupData	: CmrckCLRP_RegisterCustomPresetBook;
		var i, size : int;
		
		
		if (KeyCode == "enter-gamepad_A") 
		{
			theSound.SoundEvent("gui_inventory_other_attach");
			ClosePopup();
			this.optionPresets.Set_isInPopupu(false);
		}
		else 
		if (KeyCode == "escape-gamepad_B" || KeyCode == "gamepad_Y")
		{
			size = this.varNames.Size();
			for( i=0; i<size; i+=1 )
			{
				this.cfg.SetVarValue( this.groupName, this.varNames[i], this.preVarValues[i] );
			}
			theGame.SaveUserSettings();
			
			FmrckCLRP_UpdateOptions( this.ingameMenu, this.groupName, false );
			
			if( KeyCode == "escape-gamepad_B" )
			{
				ClosePopup();
				this.optionPresets.Set_isInPopupu(false);
			}
			else
			if( KeyCode == "gamepad_Y" )
			{
				title = "<font color='#0058bc'>" + GetLocStringByKeyExt("TmrckCLRP_MOP_ConfrimCustomPreset") + "</font>";
				
				popupData = new CmrckCLRP_RegisterCustomPresetBook in this;
				popupData.cfg = this.cfg;
				popupData.optionPresets = this.optionPresets;
				popupData.groupName = this.groupName;
				popupData.varNames = this.varNames;
				popupData.preVarValues = this.preVarValues;
				popupData.customGroupName = this.customGroupName;
				popupData.SetMessageTitle(title);
				popupData.SetMessageText(this.myPresetText);
				
				this.ingameMenu.RequestSubMenu( 'PopupMenu', popupData );
			}
		}
	}
	
	protected  function GetContentRef() : string 
	{
		return "BookPopupRef";
	}
}

class CmrckCLRP_RegisterCustomPresetBook extends TextPopupData
{
	var groupName, customGroupName : name;
	var varNames : array< name >;
	var preVarValues : array< string >;
	var cfg : CInGameConfigWrapper;
	var optionPresets : CmrckCLRP_OptionPresets;
	
	
	protected  function DefineDefaultButtons():void
	{
		AddButtonDef("panel_button_common_accept", "enter-gamepad_A", IK_E);
		AddButtonDef("panel_button_common_exit", "escape-gamepad_B", IK_Escape);
	}
	
	public function  OnUserFeedback( KeyCode:string ) : void
	{
		var i, size : int;
		
		if (KeyCode == "enter-gamepad_A") 
		{
			size = this.varNames.Size();
			for( i=0; i<size; i+=1 )
			{
				this.cfg.SetVarValue( this.customGroupName, this.varNames[i], this.preVarValues[i] );
			}
			theGame.SaveUserSettings();
			
			theSound.SoundEvent("gui_inventory_steelsword_attach");
			ClosePopup();
			this.optionPresets.Set_isInPopupu(false);
		}
		else 
		if (KeyCode == "escape-gamepad_B")
		{
			ClosePopup();
			this.optionPresets.Set_isInPopupu(false);
		}
	}
	
	protected  function GetContentRef() : string 
	{
		return "BookPopupRef";
	}
}

class CmrckCLRP_OptionPresets
{
	var cfg : CInGameConfigWrapper;
	var ingameMenu : CR4IngameMenu;
	var tutorial_system_is_running : int;
	var isMyMod : bool;
	var preVarValues, preValueStrs, preVarStrs : array< string >;
	var preVarNames : array< name >;
	var isInPopup : bool;
	
	
	function Init( ingameMenu : CR4IngameMenu )
	{
		this.cfg = theGame.GetInGameConfigWrapper();
		this.ingameMenu = ingameMenu;
		
		///// Edit Below /////
		if( !this.cfg.GetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__initialized') )
		{
			this.cfg.ApplyGroupPreset('OmrckCLRP_Main', 0);
			this.cfg.SetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__initialized', "true");
			theGame.SaveUserSettings();
		}
		///// Edit Above /////
	}
	
	function Set_isInPopupu( val : bool )
	{
		isInPopup = val;
	}
	
	function PresetApplied_1(groupName:name, targetPresetIndex:int) : bool
	{
		var displayType, tempStr, customNum : string;
		var varValue, valueStr, valueStrColored, preValueStrColored, preValue, preVarStr, preValueStr : string;
		var varStrs, varValues, valueStrs : array< string >;
		var varName, customGroupName : name;
		var varNames : array< name >;
		var i, size : int;
		var isCustomPreset : bool;
		
		
		if( targetPresetIndex < 0 || isInPopup ||this.cfg.GetGroupPresetDisplayName(groupName, targetPresetIndex) == "Tmrck_DummyPreset" )
		{
			return false;
		}
		
		this.isMyMod = StrBeginsWith(groupName, "OmrckCLRP_");
		
		if( this.isMyMod )
		{
			if( StrSplitFirst(this.cfg.GetGroupPresetDisplayName( groupName, targetPresetIndex ), "MOP_UserCustom_", tempStr, customNum) )
			{
				customGroupName = GetGroupNameByStr( (string)groupName + "_UserCustom_" + customNum );
				isCustomPreset = true;
			}
			
			size = this.cfg.GetVarsNumByGroupName( groupName );
			for( i=0; i<size; i+=1 )
			{
				varName = this.cfg.GetVarNameByGroupName( groupName, i );
				if( isCustomPreset )
				{
					if( this.cfg.GetVarDisplayType(customGroupName, varName) == ""
					 || this.cfg.DoVarHasTag(groupName, varName, 'mop_ignoreCustomPreset')
					 || this.cfg.DoVarHasTag(customGroupName, varName, 'mop_ignoreCustomPreset') )
					{
						continue;
					}
				}
				
				displayType = this.cfg.GetVarDisplayType(groupName, varName);
				if( IsNoValueOpotion(groupName, varName, displayType) )
				{
					continue;
				}
				
				varNames.PushBack( varName );
				
				if( this.cfg.DoVarHasTag(groupName, varName, 'customDisplayName') )
				{
					varStrs.PushBack( TryLocalize_RemoveFontTag(this.cfg.GetVarDisplayName(groupName, varName)) );
				}
				else
				{
					varStrs.PushBack( TryLocalize_RemoveFontTag("option_" + this.cfg.GetVarDisplayName(groupName, varName)) );
				}
				
				varValue = this.cfg.GetVarValue(groupName, varName);
				varValues.PushBack( varValue );
				
				switch( displayType )
				{
					case "TOGGLE" :
						if( (bool)varValue )
						{
							valueStr = GetLocStringByKeyExt("panel_mainmenu_option_value_on");
						}
						else
						{
							valueStr = GetLocStringByKeyExt("panel_mainmenu_option_value_off");
						}
					break;
					
					case "OPTIONS" :
						tempStr = this.cfg.GetVarOption( groupName, varName, (int)this.cfg.GetVarValue(groupName, varName) );
						if( this.cfg.DoVarHasTag(groupName, varName, 'customNames') )
						{
							valueStr = TryLocalize_RemoveFontTag( tempStr );
						}
						else
						{
							valueStr = TryLocalize_RemoveFontTag( "preset_value_" + tempStr );
						}
					break;
					
					default :
						valueStr = varValue;
					break;
				}
				
				valueStrs.PushBack( valueStr );
			}
			
			
			this.preVarValues = varValues;
			this.preValueStrs = valueStrs;
			this.preVarStrs = varStrs;
			this.preVarNames = varNames;
			
			if( isCustomPreset )
			{
				UserCustomApplied(groupName, customGroupName);
				PresetApplied_2(groupName, targetPresetIndex, true, customGroupName);
				return false;
			}
		}
		
		return true;
	}
	
	function PresetApplied_2(groupName:name, targetPresetIndex:int, isCustomPreset : bool, optional customGroupName : name ) : bool
	{
		var popupData	: CmrckCLRP_PresetConfrimBook;
		var title, myPresetText, text, displayType, tempStr, language : string;
		var varValue, valueStr, valueStrColored, preValueStrColored, preValue, preVarStr, preValueStr : string;
		var presetDisp, presetName, presetDesc : string;
		var varName : name;
		var i, size : int;
		
		
		if( !this.isMyMod )
		{
			return true;
		}
		
		theGame.GetGameLanguageName(tempStr, language);
		
		size = this.preVarNames.Size();
		for( i=0; i<size; i+=1 )
		{
			varName = this.preVarNames[i];
			varValue = this.cfg.GetVarValue(groupName, varName);
			
			displayType = this.cfg.GetVarDisplayType(groupName, varName);
			switch( displayType )
			{
				case "TOGGLE" :
					if( (bool)varValue )
					{
						valueStr = GetLocStringByKeyExt("panel_mainmenu_option_value_on");
					}
					else
					{
						valueStr = GetLocStringByKeyExt("panel_mainmenu_option_value_off");
					}
				break;
				
				case "OPTIONS" :
					tempStr = this.cfg.GetVarOption( groupName, varName, (int)this.cfg.GetVarValue(groupName, varName) );
					if( this.cfg.DoVarHasTag(groupName, varName, 'customNames') )
					{
						valueStr = TryLocalize_RemoveFontTag( tempStr );
					}
					else
					{
						valueStr = TryLocalize_RemoveFontTag( "preset_value_" + tempStr );
					}
				break;
				
				default :
					valueStr = varValue;
				break;
			}
			
			
			preVarStr = this.preVarStrs[i];
			preValueStr = this.preValueStrs[i];
			preValue = this.preVarValues[i];
			
			if( varValue != preValue )
			{
				preValueStrColored = "<font color='#FFFFFF'>" + preValueStr + "</font>";
				valueStrColored = "<font color='#1EFF00'>" + valueStr + "</font>";
				text += preVarStr + "<br>";
				
				if( language == "AR" )
				{
					if( StrBeginsASCII(valueStr) )
					{
						text += valueStrColored + " &lt;&lt; " + preValueStrColored;
					}
					else
					{
						text += preValueStrColored + " &lt;&lt; " + valueStrColored;
					}
				}
				else
				{
					text += preValueStrColored + " >> " + valueStrColored;
				}
				
				text += "<br><br>";
			}
			
			if( isCustomPreset )
			{
				if( varValue != preValue )
				{
					preValueStrColored = "<font color='#0077ff'>" + preValueStr + "</font>";
				}
				else
				{
					preValueStrColored = "<font color='#FFFFFF'>" + preValueStr + "</font>";
				}
				
				valueStrColored = "<font color='#FFFFFF'>" + valueStr + "</font>";
				myPresetText += preVarStr + "<br>";
				
				if( language == "AR" )
				{
					if( StrBeginsASCII(preValueStr) )
					{
						myPresetText += preValueStrColored + " &lt;&lt; " + valueStrColored;
					}
					else
					{
						myPresetText += valueStrColored + " &lt;&lt; " + preValueStrColored;
					}
				}
				else
				{
					myPresetText += valueStrColored + " >> " + preValueStrColored;
				}
				
				myPresetText += "<br><br>";
			}
		}
		
		if( text == "" && !isCustomPreset )
		{
			theGame.GetGuiManager().ShowNotification( GetLocStringByKeyExt("TmrckCLRP_MOP_NoChanges") );
		}
		else
		{
			title = "<font color='#1cbc07'>" + GetLocStringByKeyExt("message_text_confirm_option_changes") + "</font>";
			
			if( text == "" )
			{
				text = GetLocStringByKeyExt("TmrckCLRP_MOP_NoChanges");
			}
			
			presetDisp = this.cfg.GetGroupPresetDisplayName( groupName, targetPresetIndex );
			presetName = "<p align='center'><font color='#b59452'>" + StrUpperUTF( TryLocalize_RemoveFontTag("preset_value_" + presetDisp) ) + "</p>";
			presetDesc = GetLocStr_ReplaceCurlyTag(presetDisp + "__PresetDesc");
			if( presetDesc != "" )
			{
				presetName += "<font size='15'><br></font><p align='center'><font color='#b59452'>" + presetDesc + "</p>";
			}
			
			text = presetName + "<br>" + text;
			myPresetText = presetName + myPresetText;
			
			
			popupData = new CmrckCLRP_PresetConfrimBook in this;
			popupData.cfg = this.cfg;
			popupData.ingameMenu = this.ingameMenu;
			popupData.optionPresets = this;
			popupData.groupName = groupName;
			popupData.varNames = this.preVarNames;
			popupData.preVarValues = this.preVarValues;
			popupData.isCustomPreset = isCustomPreset;
			popupData.myPresetText = myPresetText;
			popupData.customGroupName = customGroupName;
			popupData.SetMessageTitle(title);
			popupData.SetMessageText(text);
			
			this.ingameMenu.RequestSubMenu( 'PopupMenu', popupData );
		}
		
		return true;
	}
	
	function UserCustomApplied( groupName, customGroupName : name ) : bool
	{
		var i, size : int;
		var varName : name;
		var displayType, varValue : string;
		
		
		size = this.preVarNames.Size();
		for( i=0; i<size; i+=1 )
		{
			varName = this.preVarNames[i];
			varValue = this.cfg.GetVarValue( customGroupName, varName );
			displayType = this.cfg.GetVarDisplayType(groupName, varName);
			
			if( (displayType != "BUTTON" && varValue == "") || (displayType == "OPTIONS" && varValue == "-1") )
			{
				if( displayType == "TOGGLE" )
				{
					varValue = "false";
				}
				else
				{
					varValue = "0";
				}
			}
			
			this.cfg.SetVarValue(groupName, varName, varValue);
		}
		
		theGame.SaveUserSettings();
		FmrckCLRP_UpdateOptions(this.ingameMenu, groupName, false);
		return true;
	}

	function IsNoValueOpotion( groupName, varName : name, optional displayType : string ) : bool
	{
		if( displayType == "" )
		{
			displayType = this.cfg.GetVarDisplayType(groupName, varName);
		}
		
		if( displayType == "SEPARATOR" || displayType == "SUBTLE_SEPARATOR" || !this.cfg.IsVarVisible( groupName, varName ) )
		{
			return true;
		}
		
		return false;
	}
	
	function TryLocalize_RemoveFontTag( key : string ) : string
	{
		return RemoveFontTag( inGameMenu_TryLocalize(key) );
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
	
	function StrBeginsASCII( str : string ) : bool
	{
		var i : int;
		
		for( i=0; i<=127; i+=1 )
		{
			if( StrBeginsWith(str, StrChar(i)) )
			{
				return true;
			}
		}
		
		return false;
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
			
			replace = GetLocStr_ReplaceCurlyTag("", locId);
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
				
				replace = GetLocStr_ReplaceCurlyTag(prefix + locKey);
			}
			
			if( replace == "" )
			{
				replace = GetLocStr_ReplaceCurlyTag(locKey);
			}
		}
		
		
		if( StrContains(tag, ";remove_font") )
		{
			replace = RemoveFontTag(replace);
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

