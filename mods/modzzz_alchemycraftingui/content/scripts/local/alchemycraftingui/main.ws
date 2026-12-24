// ============================================================
// ACUI · 1C 入口
// 1A：脚本加载、默认值补齐、总开关读取、权重行按开关置灰。
// 1B：权重排序算法与档位链常量。
// 1C：权限扫描、动态过滤、缓存指纹、读档/学配方/任务事实清缓存。
// 任何异常一律按原版表现运行并写日志。
// 挂法参照本机 modShopOwnedCount（OnConfigUI）与
// modWearableLantern（OnShowOptionSubmenu / OnOptionValueChanged）。
// ============================================================

@wrapMethod( CR4IngameMenu )
function OnConfigUI()
{
	var result : bool;

	ACUI_OnConfigMenuOpen();
	result = wrappedMethod();
	return result;
}

// 选项面板重建前补默认值，重建后刷一次可用性
@wrapMethod( CR4IngameMenu )
function showOptionsPanel() : void
{
	ACUI_InitDefaults();
	wrappedMethod();
	ACUI_RefreshOptionStates();
}

// 打开任一选项子页后：按当前开关状态刷新权重行的可用性
@wrapMethod( CR4IngameMenu )
function OnShowOptionSubmenu( actionType, menuTag : int, id : string )
{
	var result : bool;

	result = wrappedMethod( actionType, menuTag, id );
	ACUI_RefreshOptionStates();
	return result;
}

// 任一选项改动后：显隐相关开关即时刷新；权重项额外记一条回读日志
@wrapMethod( CR4IngameMenu )
function OnOptionValueChanged( groupId : int, optionName : name, optionValue : string )
{
	var result : bool;
	var wname : string;
	var wgrp : name;

	result = wrappedMethod( groupId, optionName, optionValue );

	wname = NameToString( optionName );
	if ( StrStartsWith( wname, "ACUI_W_" ) )
	{
		if ( StrStartsWith( wname, "ACUI_W_Alc" ) )
			wgrp = 'ACUI_AlcTab';
		else
			wgrp = 'ACUI_CraftTab';
		ACUI_Log( "权重改动 " + wname + " 传入=" + optionValue + " 回读=" + ACUI_GetRaw( wgrp, optionName ) );
	}

	if ( ACUI_IsAffectingOption( optionName ) )
		ACUI_RefreshOptionStates();
	return result;
}

// 选项菜单打开：补齐默认值，记录总开关状态
function ACUI_OnConfigMenuOpen()
{
	var on : bool;

	ACUI_InitDefaults();

	on = ACUI_IsMasterEnabled();
	if ( on )
	{
		ACUI_EnsureEventBridge();
		ACUI_Log( "选项菜单打开：总开关=右（启用）；1C 权限扫描已接入" );
	}
	else
		ACUI_Log( "选项菜单打开：总开关=左（停用）；按原版表现运行" );
}
