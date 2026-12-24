	function ResetEDSOnUpdate() : Bool
	{
		var modVersionSavedInSettings, currentModVersion : int;
		
		currentModVersion = 5021; //besides here, this is also in modExtendedDamageSliders.xml and playerWitcher.ws files
		
		modVersionSavedInSettings = StringToInt(theGame.GetInGameConfigWrapper().GetVarValue('ExtendedDmgSliders', 'modEDSversion'));
		
		if( modVersionSavedInSettings != currentModVersion )
		{
			return true;
		}
		
		return false;
	}

	function IsWildAnimal(target : CActor) : bool
	{
		var targetStr : string;
		
		if( !target )
			return false;
		
		targetStr = StrLower((string)target);
		
		if( StrFindFirst(targetStr, "\monsters\wild_dog") != -1
			|| StrFindFirst(targetStr, "\monsters\wolf_") != -1
			|| StrFindFirst(targetStr, "\monsters\bear_") != -1
			|| StrFindFirst(targetStr, "\monsters\wild_boar") != -1
			|| StrFindFirst(targetStr, "\monsters\panther_") != -1 )
		{
			return true;
		}
		
		return false;
	}