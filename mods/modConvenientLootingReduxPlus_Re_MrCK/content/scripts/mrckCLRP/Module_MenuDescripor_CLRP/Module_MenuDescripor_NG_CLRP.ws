//NG
@addField(CR4IngameMenu) var mrckCLRP_descriptor : CmrckCLRP_SU_MenuDescriptor_Super;

//NG Only
@wrapMethod(CR4IngameMenu) function OnShowOptionSubmenu(actionType: int, menuTag: int, id: string)
{
	if( StrBeginsWith(id, "OmrckCLRP_") )
	{
		this.mrckCLRP_descriptor = new CmrckCLRP_SU_MenuDescriptor_Super in this;
		this.mrckCLRP_descriptor.OnShowOptionSubmenu(actionType, menuTag, id, this);
	}

	return wrappedMethod(actionType, menuTag, id);
}

//NG Only
@wrapMethod(CR4IngameMenu)
function OnOptionSelectionChanged(optionName: name, value: bool)
{
  
  this.mrckCLRP_descriptor.OnOptionSelectionChanged(optionName, value);
  
  return wrappedMethod(optionName, value);
}

@wrapMethod(CR4IngameMenu)
function OnOptionValueChanged(
  groupId: int,
  optionName: name,
  optionValue: string
) {
  
  this.mrckCLRP_descriptor.OnOptionValueChanged(groupId, optionName, optionValue);

  return wrappedMethod(groupId, optionName, optionValue);
}

@wrapMethod(CR4IngameMenu)
function OnOptionPanelNavigateBack() {
	
  this.mrckCLRP_descriptor.OnOptionPanelNavigateBack();

  return wrappedMethod();
}