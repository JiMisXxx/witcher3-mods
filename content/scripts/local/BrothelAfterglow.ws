// BrothelAfterglow：性爱结束后为杰洛特附加限时增益
// 增益：最大生命值百分比、法印强度、活力恢复速度（具体数值由菜单滑块决定）
// 覆盖：Sleep 模组会话结束 + 红心姑娘原版性爱场景结束
// 实际属性加成通过 DLC 自定义叠层能力（AG_MaxVitalityPct1 / AG_SignPowerPct1 / AG_StaminaRegen01）实现
import function TW3SE_AppendNamed(fileName : string, text : string) : bool;

// ===== 自定义 HUD 效果类（占位 EET，仅用于显示 Buff 图标与倒计时） =====
class W3Effect_AgMaxVitality extends W3ChangeMaxStatEffect
{
	default effectType = EET_Placeholder_001;
	default stat = BCS_Vitality;
	default isPositive = true;

	public function GetEffectNameLocalisationKey() : string	{return "panel_common_statistics_tooltip_maximum_health";}
	public function GetEffectDescriptionLocalisationKey() : string	{return "vitality_desc";}
	public function GetIcon() : string							{return "icons/buffs/vitality_raise.png";}
}

class W3Effect_AgStaminaRegen extends W3ChangeMaxStatEffect
{
	default effectType = EET_Placeholder_002;
	default stat = BCS_Stamina;
	default isPositive = true;

	public function GetEffectNameLocalisationKey() : string	{return "staminaRegen";}
	public function GetEffectDescriptionLocalisationKey() : string	{return "staminaRegen";}
	public function GetIcon() : string							{return "icons/buffs/vitality_regen.png";}
}

class W3Effect_AgSignPower extends W3RaisePowerStatEffect
{
	default effectType = EET_Placeholder_003;
	default stat = CPS_SpellPower;
	default isPositive = true;

	public function GetEffectNameLocalisationKey() : string	{return "stat_signs";}
	public function GetEffectDescriptionLocalisationKey() : string	{return "stat_signs_desc";}
	public function GetIcon() : string							{return "icons/buffs/igni-sign-intensity-increase.png";}
}

// ===== 角色/玩家附加字段 =====
@addField(CActor) var agArmed : bool;
@addField(CR4Player) var agPrevSleep : bool;
@addField(CR4Player) var agScanBusy : bool;
@addField(CR4Player) var agRhArmed : bool;
@addField(CR4Player) var agRhLast : float;
@addField(CR4Player) var agLastGrant : float;
@addField(CR4Player) var agSexScene : bool;
@addField(CR4Player) var agBrothelScene : bool;

// ===== 拦截效果创建，实例化自定义 HUD 效果类 =====
@wrapMethod(W3GameEffectManager)
function MakeNewEffect(effect : EEffectType, ownr : CGameplayEntity, target : CActor, effectManager : W3EffectManager, inDuration : float, srcName : string, optional powerStatValue : SAbilityAttributeValue, optional customVal : SAbilityAttributeValue, optional customAbilityName : name, optional customFXName : name, optional signEffect : bool, optional vibratePadLowFreq : float, optional vibratePadHighFreq : float) : CBaseGameplayEffect
{
	var e : CBaseGameplayEffect;
	var params : SEffectInitInfo;

	if( effect == EET_Placeholder_001 || effect == EET_Placeholder_002 || effect == EET_Placeholder_003 )
	{
		if( effect == EET_Placeholder_001 )
			e = new W3Effect_AgMaxVitality in this;
		else if( effect == EET_Placeholder_002 )
			e = new W3Effect_AgStaminaRegen in this;
		else
			e = new W3Effect_AgSignPower in this;

		params.owner = ownr;
		params.target = target;
		params.duration = inDuration;
		params.sourceName = srcName;
		params.powerStatValue = powerStatValue;
		params.customEffectValue = customVal;
		params.customAbilityName = customAbilityName;
		params.customFXName = customFXName;
		params.isSignEffect = signEffect;
		params.targetEffectManager = effectManager;
		params.vibratePadLowFreq = vibratePadLowFreq;
		params.vibratePadHighFreq = vibratePadHighFreq;

		e.CacheSettings();
		e.Init(params);
		return e;
	}

	return wrappedMethod(effect, ownr, target, effectManager, inDuration, srcName, powerStatValue, customVal, customAbilityName, customFXName, signEffect, vibratePadLowFreq, vibratePadHighFreq);
}

// ===== 菜单配置读取 =====
function agCfgRaw(key : name) : string
{
	return theGame.GetInGameConfigWrapper().GetVarValue('BrothelAfterglow', key);
}

function agIsEnabled() : bool
{
	return agCfgRaw('Enabled') != "false";
}

function agCfgFloat(key : name, defVal : float, lo : float, hi : float) : float
{
	var s : string;
	var v : float;

	s = agCfgRaw(key);
	v = StringToFloat(s, -1.f);
	if( s == "" || v < lo || v > hi )
		return defVal;
	return v;
}

function agGetDurationSeconds() : float
{
	var cfg : CInGameConfigWrapper;
	var raw : string;
	var idx : int;
	var mins : int;

	cfg = theGame.GetInGameConfigWrapper();

	// 优先读原始配置值（存的是 Entry value，例如 60）
	raw = cfg.GetRawConfigValueByStr("BrothelAfterglow", "Duration");
	mins = RoundMath(StringToFloat(raw, -1.f));
	if( mins == 5 || mins == 10 || mins == 15 || mins == 30 || mins == 60 )
		return mins * 60.0;

	// 兜底：按 OPTIONS 选项序号映射
	idx = cfg.GetCurrentOptionId('BrothelAfterglow', 'Duration');
	if( idx == 0 ) return 300.0;
	if( idx == 1 ) return 600.0;
	if( idx == 2 ) return 900.0;
	if( idx == 3 ) return 1800.0;
	if( idx == 4 ) return 3600.0;
	return 600.0;
}

function agDbg(msg : string)
{
	TW3SE_AppendNamed("ag_debug.log", msg + "\n");
}

// ===== 付费倍率 =====
function agFeeMult() : int
{
	var m : int;

	m = RoundMath(agCfgFloat('FeeMult', 4.f, 1.f, 10.f));
	if( m < 1 ) m = 1;
	if( m > 10 ) m = 10;
	return m;
}

function agFeeAmount(base : int) : int
{
	if( base <= 0 ) return base;
	return base * agFeeMult();
}

function agAdjustBrothelFee(base : int) : int
{
	if( thePlayer.agBrothelScene )
		return agFeeAmount(base);
	return base;
}

function agInitDefaults()
{
	var cfg : CInGameConfigWrapper;
	var s : string;
	var v : float;

	cfg = theGame.GetInGameConfigWrapper();

	if( cfg.GetVarValue('BrothelAfterglow', 'Enabled') == "" )
		cfg.SetVarValue('BrothelAfterglow', 'Enabled', "true");
	if( cfg.GetVarValue('BrothelAfterglow', 'Duration') == "" )
		cfg.SetVarValue('BrothelAfterglow', 'Duration', "10");

	s = cfg.GetVarValue('BrothelAfterglow', 'MaxVitality');
	v = StringToFloat(s, -1.f);
	if( s == "" || v < 1.f || v > 100.f )
		cfg.SetVarValue('BrothelAfterglow', 'MaxVitality', "10");

	s = cfg.GetVarValue('BrothelAfterglow', 'SignIntensity');
	v = StringToFloat(s, -1.f);
	if( s == "" || v < 1.f || v > 50.f )
		cfg.SetVarValue('BrothelAfterglow', 'SignIntensity', "10");

	s = cfg.GetVarValue('BrothelAfterglow', 'StaminaRegen');
	v = StringToFloat(s, -1.f);
	if( s == "" || v < 1.f || v > 10.f )
		cfg.SetVarValue('BrothelAfterglow', 'StaminaRegen', "5");

	s = cfg.GetVarValue('BrothelAfterglow', 'FeeMult');
	v = StringToFloat(s, -1.f);
	if( s == "" || v < 1.f || v > 10.f )
		cfg.SetVarValue('BrothelAfterglow', 'FeeMult', "4");
}

// ===== 外观判断（红心姑娘脱衣/裸体外观） =====
function agIsUndressApp(s : string) : bool
{
	if( s == "courtesan_07_naked" ) return true;
	if( s == "courtesan_08_naked" ) return true;
	if( s == "__passiflora_elven_prostitute_naked" ) return true;
	if( s == "prostitute_04_naked" ) return true;
	if( s == "prostitute_05_naked" ) return true;
	if( s == "prostitute_06_naked" ) return true;
	return false;
}

// ===== 叠层能力同步（实际属性加成） =====
function agSetUnits(w : W3PlayerWitcher, abilityName : name, units : int)
{
	var cur : int;

	if( !w ) return;
	cur = w.GetAbilityCount(abilityName);
	if( cur == units ) return;
	if( cur > 0 )
		w.RemoveAbilityAll(abilityName);
	if( units > 0 )
		w.AddAbilityMultiple(abilityName, units);
}

function agSyncUnits(w : W3PlayerWitcher)
{
	var vitUnits, signUnits, stamUnits : int;
	var pctVal, signVal, stamVal : float;

	if( !w ) return;

	vitUnits = 0;
	signUnits = 0;
	stamUnits = 0;

	if( w.HasBuff(EET_Placeholder_001) )
	{
		pctVal = agCfgFloat('MaxVitality', 10.f, 1.f, 100.f);
		vitUnits = RoundMath(pctVal);
	}
	if( w.HasBuff(EET_Placeholder_003) )
	{
		signVal = agCfgFloat('SignIntensity', 10.f, 1.f, 50.f);
		signUnits = RoundMath(signVal);
	}
	if( w.HasBuff(EET_Placeholder_002) )
	{
		stamVal = agCfgFloat('StaminaRegen', 5.f, 1.f, 10.f);
		stamUnits = RoundMath(stamVal * 10.f);
	}

	agSetUnits(w, 'AG_MaxVitalityPct1', vitUnits);
	agSetUnits(w, 'AG_SignPowerPct1', signUnits);
	agSetUnits(w, 'AG_StaminaRegen01', stamUnits);
}

// ===== 施加限时 HUD 效果 =====
function agAddTimedEffect(w : W3PlayerWitcher, eff : EEffectType, sec : float)
{
	var params : SCustomEffectParams;

	params.effectType = eff;
	params.creator = w;
	params.sourceName = "BrothelAfterglow";
	params.duration = sec;
	params.effectValue.valueBase = 0.0;
	params.effectValue.valueAdditive = 1.0;
	params.effectValue.valueMultiplicative = 0.0;

	w.AddEffectCustom(params);
}

// ===== 发放增益 =====
function agDropBuff(w : W3PlayerWitcher, eff : EEffectType)
{
	var e : CBaseGameplayEffect;

	e = w.GetBuff(eff);
	if( e )
		w.RemoveEffect(e, true);
}

function agGrantBuff(w : W3PlayerWitcher)
{
	var now : float;
	var sec : float;
	var cfg : CInGameConfigWrapper;

	if( !w ) return;
	if( !agIsEnabled() ) return;

	now = theGame.GetEngineTimeAsSeconds();
	if( now - w.agLastGrant < 4.0 ) return;
	w.agLastGrant = now;

	sec = agGetDurationSeconds();
	cfg = theGame.GetInGameConfigWrapper();
	agDbg("GRANT raw=[" + cfg.GetRawConfigValueByStr("BrothelAfterglow", "Duration") + "] var=[" + agCfgRaw('Duration') + "] optId=" + IntToString(cfg.GetCurrentOptionId('BrothelAfterglow', 'Duration')) + " sec=" + IntToString(RoundMath(sec)));

	// 先移除旧占位效果再重新施加，确保时长与初始时长都是最新设置
	agDropBuff(w, EET_Placeholder_001);
	agDropBuff(w, EET_Placeholder_003);
	agDropBuff(w, EET_Placeholder_002);

	agAddTimedEffect(w, EET_Placeholder_001, sec);
	agAddTimedEffect(w, EET_Placeholder_003, sec);
	agAddTimedEffect(w, EET_Placeholder_002, sec);

	agSyncUnits(w);
}

// ===== 定时检测 =====
function agTick()
{
	var pw : W3PlayerWitcher;
	var h : array<CGameplayEntity>;
	var g : CGameplayEntity;
	var a : CActor;
	var s : string;
	var i : int;
	var curSleep : bool;
	var want : bool;
	var anyWant : bool;
	var wantApp : string;
	var now : float;

	if( !theGame.IsActive() ) return;
	if( theGame.IsLoadingScreenVideoPlaying() ) return;

	pw = GetWitcherPlayer();
	if( !pw ) return;

	now = theGame.GetEngineTimeAsSeconds();

	// 每 tick 同步叠层能力，确保激活期间数值跟随滑块且关闭后正确清理
	agSyncUnits(pw);

	// Sleep 模组会话结束检测
	curSleep = pw.swsmho;
	if( pw.agPrevSleep && !curSleep )
	{
		agDbg("SLEEP grant");
		agGrantBuff(pw);
	}
	pw.agPrevSleep = curSleep;

	// 场景结束兜底：红心姑娘场景标记仍为真且已不在对话/过场中时发放
	if( pw.agSexScene && (!theGame.IsDialogOrCutscenePlaying() || pw.GetCurrentStateName() != 'PlayerDialogScene') )
	{
		pw.agSexScene = false;
		agDbg("TICK_SCENE_END grant");
		agGrantBuff(pw);
	}

	// 离开妓院对话/相关场景后清除付费倍率生效标记
	if( pw.agBrothelScene && !theGame.IsDialogOrCutscenePlaying() && pw.GetCurrentStateName() != 'PlayerDialogScene' )
		pw.agBrothelScene = false;

	// 红心姑娘原版场景结束检测：始终扫描附近女性外观，出现脱衣/裸体外观即挂起，恢复着装后发放
	anyWant = false;
	wantApp = "";
	FindGameplayEntitiesInRange(h, pw, 30.0, 120, '', FLAG_OnlyActors + FLAG_ExcludePlayer);
	for( i = 0; i < h.Size(); i += 1 )
	{
		g = h[i];
		a = (CActor)g;
		if( !a ) continue;
		if( !a.IsWoman() ) continue;
		s = NameToString(a.GetAppearance());
		want = agIsUndressApp(s);
		if( want )
		{
			anyWant = true;
			if( wantApp == "" )
				wantApp = s;
		}
	}

	if( anyWant )
	{
		if( !pw.agRhArmed )
			agDbg("APPEAR arm " + wantApp);
		pw.agRhArmed = true;
		pw.agRhLast = now;
	}
	else if( pw.agRhArmed && now - pw.agRhLast > 1.5 )
	{
		pw.agRhArmed = false;
		agDbg("APPEAR grant");
		agGrantBuff(pw);
	}
}

@addMethod(CR4Player)
timer function FMBrothelAfterglowTimer(d : float, e : int)
{
	agTick();
}

@wrapMethod(W3PlayerWitcher)
function OnSpawned(b : SEntitySpawnData)
{
	var r : bool;
	r = wrappedMethod(b);
	agInitDefaults();
	agDbg("SPAWN durRaw=[" + theGame.GetInGameConfigWrapper().GetRawConfigValueByStr("BrothelAfterglow", "Duration") + "] durVar=[" + agCfgRaw('Duration') + "] sec=" + IntToString(RoundMath(agGetDurationSeconds())) + " enabled=" + agCfgRaw('Enabled'));
	this.AddTimer('FMBrothelAfterglowTimer', 0.25, true);
	return r;
}

// ===== 红心姑娘原版性爱场景会话检测（场景资源名包含 _sex 且属于妓院/红心姑娘场景） =====
@wrapMethod(W3PlayerWitcher)
function OnBlockingSceneStarted(scene : CStoryScene)
{
	var p : string;

	wrappedMethod(scene);

	p = StrLower(scene.GetPath());
	agDbg("SCENE_START " + p);

	if( StrFindFirst(p, "brothels_") >= 0 && (StrFindFirst(p, "passiflora_girl") >= 0 || StrFindFirst(p, "peggys_girl") >= 0) )
		this.agBrothelScene = true;
	if( StrFindFirst(p, "strumpet") >= 0 )
		this.agBrothelScene = true;

	if( StrFindFirst(p, "_sex.w2scene") >= 0 )
	{
		if( StrFindFirst(p, "brothel") >= 0 || StrFindFirst(p, "passiflora") >= 0 || StrFindFirst(p, "peggy") >= 0 || StrFindFirst(p, "girl") >= 0 )
		{
			this.agSexScene = true;
			agDbg("SCENE_SEX matched");
		}
	}
}

function agOnSceneEnded()
{
	var pw : W3PlayerWitcher;

	pw = GetWitcherPlayer();
	if( !pw ) return;

	if( pw.agSexScene )
	{
		pw.agSexScene = false;
		agDbg("SCENE_END grant");
		agGrantBuff(pw);
	}
}

@wrapMethod(CActor)
function OnBlockingSceneEnded(optional output : CStorySceneOutput)
{
	wrappedMethod(output);
	agOnSceneEnded();
}

// ===== 选项菜单底部说明（使用原版底部说明栏 Flash 接口，不依赖其他模组） =====
function agMenuFallback() : string
{
	return "在<font color=\"#F56106\">妓院余韵</font>中，每次与红心姑娘或 Sleep 模组角色性爱结束后，杰洛特会获得限时增益。<br>增益数值由下方滑块自定义；此功能必须在性爱场景开始前启用。";
}

function agMenuDesc(optionName : name) : string
{
	if( optionName == 'Enabled' )
		return "启用此功能后，杰洛特与<font color=\"#F56106\">红心姑娘</font>或通过 <font color=\"#F56106\">Sleep</font> 模组角色的性爱结束后，将获得限时增益。<br>增益数值由下方滑块自定义；此功能必须在性爱场景开始前启用。";
	if( optionName == 'Duration' )
		return "<font color=\"#F56106\">持续时间</font>：三项增益共同生效的时长；再次触发会刷新为新的时长。";
	if( optionName == 'MaxVitality' )
		return "<font color=\"#F56106\">最大生命</font>：按百分比提高生命值上限，范围 1%-100%。";
	if( optionName == 'SignIntensity' )
		return "<font color=\"#F56106\">法印强度</font>：按百分比提高法印强度，范围 1%-50%。";
	if( optionName == 'StaminaRegen' )
		return "<font color=\"#F56106\">活力再生</font>：提高活力恢复速度，范围每秒 1-10 点。";
	if( optionName == 'FeeMult' )
		return "<font color=\"#F56106\">付费倍率</font>：调整与红心姑娘或 Sleep 模组角色发生性爱的付费金额，范围 1-10 倍，默认 4 倍。";
	return "";
}

@addField(CR4IngameMenu) var agMenuOpen : bool;
@addField(CR4IngameMenu) var agBannerOwned : bool;
@addField(CR4IngameMenu) var agBannerLast : string;
@addField(CR4IngameMenu) var agBannerTextH : float;

@addMethod(CR4IngameMenu)
function AgToggleBanner(show : bool)
{
	var fx : CScriptedFlashFunction;

	if( !this.m_flashModule )
		return;
	fx = this.m_flashModule.GetMemberFlashFunction("showBardsBalladTooltip");
	if( fx )
		fx.InvokeSelfOneArg(FlashArgBool(show));
}

@addMethod(CR4IngameMenu)
function AgFitBanner(fit : bool)
{
	var tf : CScriptedFlashObject;

	if( !this.m_flashModule )
		return;
	tf = this.m_flashModule.GetChildFlashSprite("mcOptionListModule").GetChildFlashSprite("tooltip").GetMemberFlashObject("textField");
	if( !tf )
		return;

	if( this.agBannerTextH <= 0 )
		this.agBannerTextH = tf.GetMemberFlashNumber("height");

	if( fit )
		tf.SetMemberFlashNumber("height", MaxF(this.agBannerTextH, tf.GetMemberFlashNumber("textHeight") + 8));
	else
		tf.SetMemberFlashNumber("height", this.agBannerTextH);
}

@addMethod(CR4IngameMenu)
function AgReleaseBanner()
{
	if( !this.agBannerOwned )
		return;

	this.agBannerOwned = false;
	this.AgFitBanner(false);
	this.UpdateBardsBalladTooltipText();
	this.AgToggleBanner(false);
}

@addMethod(CR4IngameMenu)
function AgShowText(msg : string)
{
	if( msg == this.agBannerLast )
		return;

	this.agBannerLast = msg;

	if( msg == "" )
	{
		this.AgReleaseBanner();
		return;
	}
	if( !this.m_flashModule )
		return;

	this.agBannerOwned = true;
	this.m_fxUpdateBardsBalladText.InvokeSelfOneArg(FlashArgString(msg));
	this.AgFitBanner(true);
	this.AgToggleBanner(true);
}

@wrapMethod(CR4IngameMenu)
function OnShowOptionSubmenu(actionType: int, menuTag: int, id: string)
{
	this.agMenuOpen = (id == "妓院余韵" || id == "BrothelAfterglow");
	if( this.agMenuOpen )
	{
		this.agBannerLast = "";
		this.AgShowText(agMenuFallback());
	}
	return wrappedMethod(actionType, menuTag, id);
}

@wrapMethod(CR4IngameMenu)
function OnOptionPanelNavigateBack()
{
	if( this.agMenuOpen )
	{
		this.agMenuOpen = false;
		this.agBannerLast = "";
		this.AgReleaseBanner();
	}
	return wrappedMethod();
}

@wrapMethod(CR4IngameMenu)
function OnOptionSelectionChanged(optionName : name, value : bool)
{
	var result : bool;
	var d : string;

	result = wrappedMethod(optionName, value);
	if( this.agMenuOpen && value )
	{
		d = agMenuDesc(optionName);
		if( d == "" )
			d = agMenuFallback();
		this.AgShowText(d);
	}
	return result;
}

@wrapMethod(CR4IngameMenu)
function OnOptionValueChanged(groupId: int, optionName: name, optionValue: string)
{
	var result : bool;
	var d : string;

	result = wrappedMethod(groupId, optionName, optionValue);
	if( this.agMenuOpen )
	{
		d = agMenuDesc(optionName);
		if( d == "" )
			d = agMenuFallback();
		this.agBannerLast = "";
		this.AgShowText(d);
	}
	return result;
}


// ===== 性爱付费倍率（覆盖红心姑娘原版付费与 Sleep 模组付费） =====
@wrapMethod(CPayStorySceneChoiceAction)
function CanUseAction() : bool
{
	var orig : int;
	var res : bool;

	orig = this.money;
	if( thePlayer.agBrothelScene )
		this.money = agFeeAmount(orig);
	res = wrappedMethod();
	this.money = orig;
	return res;
}

@wrapMethod(CPayStorySceneChoiceAction)
function PerformAction()
{
	var orig : int;

	orig = this.money;
	if( thePlayer.agBrothelScene )
		this.money = agFeeAmount(orig);
	wrappedMethod();
	this.money = orig;
}

@wrapMethod(CPayStorySceneChoiceAction)
function GetActionText() : string
{
	var orig : int;
	var res : string;

	orig = this.money;
	if( thePlayer.agBrothelScene )
		this.money = agFeeAmount(orig);
	res = wrappedMethod();
	this.money = orig;
	return res;
}

@wrapMethod(FMStrumpetPayBase)
function CanUseAction() : bool
{
	var orig : int;
	var res : bool;

	orig = this.money;
	this.money = agFeeAmount(orig);
	res = wrappedMethod();
	this.money = orig;
	return res;
}

@wrapMethod(FMStrumpetPayBase)
function GetActionText() : string
{
	var orig : int;
	var res : string;

	orig = this.money;
	this.money = agFeeAmount(orig);
	res = wrappedMethod();
	this.money = orig;
	return res;
}

@wrapMethod(FMStrumpetPayAction)
function PerformAction()
{
	var orig : int;

	orig = this.money;
	this.money = agFeeAmount(orig);
	wrappedMethod();
	this.money = orig;
}
