// ============================================================================
// Convenient Looting Redux Plus 本地补丁
// 1. 保留草药拾取弹窗（原版 W3Herb 会走自动拾取，不打开弹窗，导致草药范围扫描不生效）
// ============================================================================

@addMethod(W3Herb) public function ProcessLoot()
{
	if(thePlayer.IsCiri())
		super.ProcessLoot();
	else
		ShowLoot();
}
