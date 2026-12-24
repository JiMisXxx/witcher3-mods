class Cmrck_CLRP
{
	var enable_stealing : bool;
	var enable_guards_reaction : bool;
	var scan_range_herbs : float;
	var scan_range_remains : float;
	var scan_range_container : float;
	var max_results : int;
	var vertical_scan_range : float;
	var vertical_scan_range_remains : float;
	var mix_container_types : bool;
	var path_check : bool;
	
	var cfg : CInGameConfigWrapper;
	var saveLock : int; default saveLock = -1;
	var lootPopup : CR4LootPopup;
	var _container, lastContainer : W3Container;
	var activeContainers		: array<W3Container>;
	var inventoryComponents		: array<CInventoryComponent>;
	var takeContainerIdx		: int;
	var iqm_installed, iqm_StealFreely : bool;
	
	const var obstacles			: array<name>;	default obstacles = {'Terrain', 'Static'};
	
	
	public function Init( lootPopup : CR4LootPopup, _container : W3Container )
	{
		this.cfg = theGame.GetInGameConfigWrapper();
		this.lootPopup = lootPopup;
		this._container = _container;
		
		SetDefaultValues();
		
		if( this.obstacles.Size() < 1 ) //In case there are issues with default initializations.
		{	
			this.obstacles.PushBack('Terrain');
			this.obstacles.PushBack('Static');
		}
		
		ContainerSetup();
	}
	
	public function SetDefaultValues()
	{
		if( this.cfg.GetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__initialized') )
		{
			this.enable_stealing = this.cfg.GetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__enable_stealing');
			this.scan_range_herbs = StringToFloat(this.cfg.GetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__scan_range_herbs'));
			this.scan_range_remains = StringToFloat(this.cfg.GetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__scan_range_remains'));
			this.scan_range_container = StringToFloat(this.cfg.GetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__scan_range_container'));
			this.vertical_scan_range = StringToFloat(this.cfg.GetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__vertical_scan_range'));
			this.vertical_scan_range_remains = StringToFloat(this.cfg.GetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__vertical_scan_range_remains'), this.vertical_scan_range);
			this.max_results = StringToInt(this.cfg.GetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__max_results'));
			this.mix_container_types = this.cfg.GetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__mix_container_types');
			this.path_check = this.cfg.GetVarValue('OmrckCLRP_Main', 'OmrckCLRP_Main__path_check');
		}
		else
		{
			this.enable_stealing = false;
			this.scan_range_herbs = 5;
			this.scan_range_remains = 6;
			this.scan_range_container = 5;
			this.vertical_scan_range = 2;
			this.vertical_scan_range_remains = 2;
			this.max_results = 10;
			this.mix_container_types = false;
			this.path_check = true;
		}
		
		this.iqm_installed = GetLocStringByKeyExt("panel_TmrckIQM_ItemQuantityManagement") != "";
		this.iqm_StealFreely = this.cfg.GetVarValue('GmrckIQM_Other', 'StealFreely');
		if( this.iqm_StealFreely )
		{
			this.enable_stealing = true;
		}
	}
	
	function TakeAllAction() : void
	{
		var i, size : int;
		
		size = this.activeContainers.Size();
		for(i=0; i<size; i+=1)
		{
			if( i >= size - 1 )
			{
				this.lastContainer = this.activeContainers[i];
			}
			
			this.activeContainers[i].TakeAllItems();
		}
		
		this.lastContainer = NULL;
	}
	
	var itemsCategories : array< name >;
	function TakeAllSound( container : W3Container, itemsCategories : array< name > ) : bool
	{
		ArrayOfNamesAppend( this.itemsCategories, itemsCategories );
		
		if( container == this.lastContainer )
		{
			if( this.itemsCategories.Size() == 1 )
			{
				PlayItemEquipSound(this.itemsCategories[0]);
			}
			else
			{
				PlayItemEquipSound('generic');
			}
			
			this.itemsCategories.Clear();
		}
		
		return true;
	}
	
	function SignalReactionEvent(type : name, optional idx : int)
	{
		var i, size	: int;
		var arg1	: int;
		var arg2	: float;
		var container : W3Container;
		
		
		if( this.iqm_StealFreely )
		{
			return;
		}
		
		if( idx != 0 )
		{
			this.takeContainerIdx = idx;
		}
		
		switch(type)
		{
			case 'LootingAction': // When the container is opened.
				arg1 = -1;
				arg2 = 10.0f;
				this.takeContainerIdx = -1;
			break ;
			
			case 'StealingAction': // When you loot items.
				if( this.iqm_installed )
				{
					return;
				}
				arg1 = -1;
				arg2 = 10.0f;
			break;
			
			case 'ContainerClosed': // When the container is closed.
				theGame.ReleaseNoSaveLock(this.saveLock);
				arg1 = 10;
				arg2 = 15.0f;
				this.takeContainerIdx = -1;
			break ;
			
			default:
			break ;
		}
		
		if( this.takeContainerIdx >= 0 )
		{
			container = this.activeContainers[this.takeContainerIdx];
			if( container.disableStealing || container.HasQuestItem() || (W3Herb)container || (W3ActorRemains)container )
			{
				return;
			}
		}
		else
		{
			size = this.activeContainers.Size();
			for( i=size-1; i>=0; i-=1 )
			{
				container = this.activeContainers[i];
				if( container.disableStealing || container.HasQuestItem() || (W3Herb)container || (W3ActorRemains)container )
				{
					if( i <= 0 )
					{
						return;
					}
					
					continue;
				}
				
				break;
			}
		}
		
		if( type == 'LootingAction' )
		{
			theGame.CreateNoSaveLock("Stealing", this.saveLock, true);
		}
		
		arg2 += VecDistance(thePlayer.GetWorldPosition(), container.GetWorldPosition() );
		theGame.GetBehTreeReactionManager().CreateReactionEventIfPossible(thePlayer, type, arg1, arg2, -1.f, -1, true);
	}
	
	function GetContainerItemsCount() : int
	{
		var itemCount, totalCount, i, j, size, sizeJ : int;
		var containerItems : array<SItemUniqueId>;
		var item : SItemUniqueId;
		var inv : CInventoryComponent;
		
		size = this.activeContainers.Size();
		for(i=0; i<size; i+=1)
		{
			itemCount = 0;
			containerItems.Clear();
			inv = GetActiveContainerInv(i);
			inv.GetAllItems(containerItems);
			sizeJ = containerItems.Size();
			for(j=0; j<sizeJ; j+=1)
			{
				item = containerItems[j];
				if( inv.ItemHasTag(item, theGame.params.TAG_DONT_SHOW) && !inv.ItemHasTag(item, 'Lootable') )
				{
					itemCount += 1;
				}
			}
			totalCount += sizeJ - itemCount;
		}
		
		return totalCount;
	}
	
	function GetScanRange(type : name) : float
	{
		if( type == 'Z' )
		{
			return this.vertical_scan_range;
		}
		
		if( !this.mix_container_types )
		{
			if( type == 'W3Herb' )
			{
				return this.scan_range_herbs;
			}
			else
			if( type == 'W3ActorRemains' )
			{
				return this.scan_range_remains;
			}
		}
		
		return this.scan_range_container;
	}
	
	function ContainerSetup() : void
	{
		var entities : array<CGameplayEntity>;
		var initialHeight, containerHeight : Vector;
		var container : W3Container;
		var cont_type : name;
		var i, size : int;
		var skip : bool;
		var zRange : float;
		
		
		this.activeContainers.Clear();
		this.activeContainers.PushBack(this._container);
		
		if( (W3HouseDecorationBase)this._container )
		{
			return;
		}
		
		
		if( this.max_results > 0 )
		{
			if( (W3Herb)this._container && !this.mix_container_types )
			{
				FindGameplayEntitiesInRange(entities, thePlayer, GetScanRange('W3Herb'), this.max_results, , FLAG_ExcludePlayer, , 'W3Herb');
			}
			else
			if( (W3ActorRemains)this._container && !this.mix_container_types )
			{
				FindGameplayEntitiesInRange(entities, thePlayer, GetScanRange('W3ActorRemains'), this.max_results, , FLAG_ExcludePlayer, , 'W3ActorRemains');
			}
			else
			{
				skip = !this.mix_container_types;
				FindGameplayEntitiesInRange(entities, thePlayer, GetScanRange(''), this.max_results, , FLAG_ExcludePlayer, , 'W3Container');
			}
			
			initialHeight = this._container.GetWorldPosition();
			size = entities.Size();
			
			for( i=0; i<size; i+=1 )
			{
				container = (W3Container)entities[i];
				
				if(	container == this._container
				 || (!container.disableStealing && !this.enable_stealing)
				 || container.lockedByKey
				 || container.focusModeHighlight == FMV_Clue
				 || container.factOnContainerOpened != ""
				 || container.HasQuestItem()
				 || container.disableLooting
				 || !container.GetComponent('Loot').IsEnabled()
				 || (skip && ((W3Herb)container || (W3ActorRemains)container))
				 || container.GetInventory().GetItemCount() <= 0
				 // 尸体合并跳过路径检测：地形起伏容易误判遮挡，导致稍远尸体合并不进来
				 || (this.path_check && !((W3ActorRemains)container) && !PathCheck(container))
				 )
				{
					continue;
				}
				
				containerHeight = container.GetWorldPosition();
				// 尸体与其它对象使用独立的垂直扫描范围
				if( (W3ActorRemains)container )
					zRange = this.vertical_scan_range_remains;
				else
					zRange = this.vertical_scan_range;
				if( initialHeight.Z - containerHeight.Z > zRange || initialHeight.Z - containerHeight.Z < -zRange )
				{
					continue;
				}
				
				this.activeContainers.PushBack(container);
				container.OnInteractionActivated("Loot", thePlayer);
			}
		}
	}
	
	//( 'Terrain' );( 'Static' );( 'Foliage' );( 'Dynamic' );( 'Destructible' );( 'RigidBody' );( 'Platforms' );( 'Boat' );( 'BoatDocking' );
	function PathCheck(target : CEntity) : bool
	{
		var origin, destination, hitPoint, hitNormal : Vector;
		var obstructed	: bool;
		var collision	: CComponent;
		var mat			: name;
		var bbox		: Box;
		var centerPos, bboxMin, bboxMax : Vector;
		var capsuleHeight, midX, midY, midZ : float;
		var originIdx, sampleIdx : int;
		var bboxHeight : float;
		
		centerPos = target.GetWorldPosition();
		if( (W3Herb)target )
		{
			centerPos.Z += 1.0f;
		}
		
		target.CalcBoundingBox(bbox);
		bboxMin = bbox.Min;
		bboxMax = bbox.Max;
		midX = (bboxMin.X + bboxMax.X) * 0.5f;
		midY = (bboxMin.Y + bboxMax.Y) * 0.5f;
		midZ = (bboxMin.Z + bboxMax.Z) * 0.5f;
		bboxHeight = bboxMax.Z - bboxMin.Z;
		
		capsuleHeight = ((CMovingPhysicalAgentComponent)thePlayer.GetMovingAgentComponent()).GetCapsuleHeight();
		
		// 多采样检测：避免桌子/货架/包裹堆挡住单条射线就误判为不可达
		for( sampleIdx = 0; sampleIdx < 8; sampleIdx += 1 )
		{
			destination = centerPos;
			switch( sampleIdx )
			{
				case 1:
					destination.X = midX;
					destination.Y = midY;
					destination.Z = midZ;
					break;
				case 2:
					destination.X = midX;
					destination.Y = midY;
					destination.Z = bboxMax.Z;
					break;
				case 3:
					destination.X = midX;
					destination.Y = midY;
					destination.Z = bboxMin.Z;
					break;
				case 4:
					destination.X = bboxMin.X;
					destination.Y = midY;
					destination.Z = midZ;
					break;
				case 5:
					destination.X = bboxMax.X;
					destination.Y = midY;
					destination.Z = midZ;
					break;
				case 6:
					destination.X = midX;
					destination.Y = bboxMin.Y;
					destination.Z = midZ;
					break;
				case 7:
					destination.X = midX;
					destination.Y = bboxMax.Y;
					destination.Z = midZ;
					break;
				default:
					break;
			}
			
			for( originIdx = 0; originIdx < 3; originIdx += 1 )
			{
				origin = thePlayer.GetWorldPosition();
				if( originIdx == 0 )
					origin.Z += capsuleHeight * 0.9f;
				else if( originIdx == 1 )
					origin.Z += capsuleHeight * 0.55f;
				else
					origin.Z += capsuleHeight * 0.25f;
				
				obstructed = theGame.GetWorld().StaticTraceWithAdditionalInfo(origin, destination, hitPoint, hitNormal, mat, collision, this.obstacles);
				if( !obstructed )
				{
					return true;
				}
				
				if( collision )
				{
					// 命中目标自身，或命中紧邻目标的其它可拾取容器，视为路径可达
					if( collision.GetEntity() == target || ( (W3Container)collision.GetEntity() && VecDistance(hitPoint, centerPos) <= 1.5f ) )
					{
						return true;
					}
					
					// 命中目标上方/内部的水平表面（桌面、货架隔板等）
					if( AbsF(hitNormal.Z) > 0.5f
					 && hitPoint.X >= bboxMin.X - 1.0f && hitPoint.X <= bboxMax.X + 1.0f
					 && hitPoint.Y >= bboxMin.Y - 1.0f && hitPoint.Y <= bboxMax.Y + 1.0f )
					{
						// 表面位于容器包围盒内部或附近
						if( hitPoint.Z >= bboxMin.Z - 0.2f && hitPoint.Z <= bboxMax.Z + 0.2f )
						{
							return true;
						}
						// 小型目标（压在桌子/低矮杂物下的包裹）：允许上方近距离桌面，但限制高度差避免跨楼层
						if( bboxHeight < 1.2f && hitPoint.Z > bboxMax.Z + 0.2f && hitPoint.Z <= bboxMax.Z + 1.5f )
						{
							return true;
						}
					}
				}
			}
		}
		
		return false;
	}
	
	function GetContainerIndexByInventory( id : int ) : int
	{
		var i, size : int;
		var inv : CInventoryComponent;
		
		inv = this.inventoryComponents[id];
		size = this.activeContainers.Size();
		for(i=0; i<size; i+=1)
		{
			if( this.activeContainers[i].GetInventory() == inv )
			{
				return i;
			}
		}
		
		return -1;
	}
	
	function GetItemIndexByID( ID : int ) : int
	{
		var i, idx, size : int;
		
		size = this.inventoryComponents.Size();
		for(i=0; i<size; i+=1)
		{
			if( this.inventoryComponents[i] != this.inventoryComponents[ID] )
			{
				idx += 1;
			}
			else
			{
				return (ID - idx);
			}
		}
		
		return -1;
	}
	
	function UpdateContainers( inv : CInventoryComponent )
	{
		var i, size : int;
		
		size = this.activeContainers.Size();
		for(i=0; i<size; i+=1)
		{
			if( this.activeContainers[i].GetInventory() == inv )
			{
				this.activeContainers.Erase(i);
			}
		}		
	}
	
	function Set_takeContainerIdx( val : int )
	{
		this.takeContainerIdx = val;
	}
	
	function Push_inventoryComponents( inv : CInventoryComponent )
	{
		this.inventoryComponents.PushBack(inv);
	}
	
	function Clear_inventoryComponents()
	{
		this.inventoryComponents.Clear();
	}
	
	function GetinventoryComponent( id : int ) : CInventoryComponent
	{
		return this.inventoryComponents[id];
	}
	
	function GetActiveContainersSize() : int
	{
		return this.activeContainers.Size();
	}
	
	function GetActiveContainerInv( id : int ) : CInventoryComponent
	{
		return this.activeContainers[id].GetInventory();
	}
	
	function EndPopupTakeItem( containerInv : CInventoryComponent, l_allItemsSize, m_indexToSelect : int, m_fxSetSelectionIndex : CScriptedFlashFunction )
	{
		var container : W3Container = this.activeContainers[this.takeContainerIdx];
		
		
		container.InformClueStash();
		
		if( l_allItemsSize <= 0 )
		{
			container.Enable(false);
			container.OnContainerClosed();	
			UpdateContainers(containerInv);
		}
		
		if( !GetContainerItemsCount() )
		{
			this.lootPopup.OnCloseLootWindow();
		}
		else
		{
			m_fxSetSelectionIndex.InvokeSelfOneArg( FlashArgInt( m_indexToSelect ) );
			this.lootPopup.PopulateData();
		}
	}
	
	function OnContainerClosed()
	{
		var i, size : int;
		
		size = this.activeContainers.Size();
		for(i=0; i<size; i+=1)
		{
			this.activeContainers[i].OnContainerClosed();
		}
	}
}