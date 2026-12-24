// ============================================================
// ACUI · 日志通道（1A 骨架）
// 统一走 LogChannel("ACUI", ...)，落点由 Documents\The Witcher 3\ 下
// user.settings 的 [Scripts] DebugScriptsLogDir 控制（本机为空，走默认日志目录）。
// 约定：[ERROR] 前缀用于异常回退记录，正常状态不带前缀。
// ============================================================

function ACUI_Log( msg : string )
{
	LogChannel( 'ACUI', msg );
}

function ACUI_LogError( where : string, msg : string )
{
	LogChannel( 'ACUI', "[ERROR] " + where + " :: " + msg );
}
