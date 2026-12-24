function FmrckCLRP_UpdateOptions( ingameMenu : CR4IngameMenu, groupName : name, applyLocks : bool )
{
	ingameMenu.UpdatePresetOptions(groupName, applyLocks);
}

//NG
@addField(CR4IngameMenu) var mrckCLRP_OptionPresets : CmrckCLRP_OptionPresets;

//NG
@wrapMethod(CR4IngameMenu) function OnConfigUI()
{
	this.mrckCLRP_OptionPresets = new CmrckCLRP_OptionPresets in this;
	this.mrckCLRP_OptionPresets.Init(this);
	
	return wrappedMethod();
}

//NG
@wrapMethod(CR4IngameMenu) function OnPresetApplied(groupName:name, targetPresetIndex:int)
{
	var retval : bool;
	
	
	if( this.mrckCLRP_OptionPresets.PresetApplied_1(groupName, targetPresetIndex) )
	{
		retval = wrappedMethod(groupName, targetPresetIndex);
	}
	else
	{
		return false;
	}
	
	this.mrckCLRP_OptionPresets.PresetApplied_2(groupName, targetPresetIndex, false);
	
	return retval;
}