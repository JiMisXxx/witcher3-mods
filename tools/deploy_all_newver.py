# -*- coding: utf-8 -*-
"""写入游戏目录本身（硬链接），并给新版本脚本重新打书名补丁。"""
import io, os, shutil

BASE = r'e:\data\project\game'
STAGING = r'E:\Vortex Mods\witcher3\Progress On The Path - Remastered 6568 8.0.0.0 2026-12-03T10-56Z SmwGNRmH4\Mods\modProgressOnThePathNG\content'
DEPLOY = r'E:\SteamLibrary\steamapps\common\The Witcher 3\Mods\modProgressOnThePathNG\content'

for lang in ('cn', 'zh'):
    src = os.path.join(BASE, 'deploy_%s.w3strings' % lang)
    for d in (STAGING, DEPLOY):
        dst = os.path.join(d, lang + '.w3strings')
        shutil.copyfile(src, dst)
        print('%s -> %s  %d 字节' % (lang, 'STAGING' if d == STAGING else 'DEPLOY', os.path.getsize(dst)))

DECL_ANCHOR = '\tvar listed\t\t: EPotP_Status;\n\tvar Idx\t\t\t: int;\n'
DECL_ADD = '\tvar cn_raw\t\t: string;\t// [CN fix]\n\tvar cn_cut\t\t: int;\t\t// [CN fix]\n'
BLOCK = (
    '\t\t// [CN fix] 书名在目录构建阶段取不到字符串（那时字符串表还没就绪），落成了物品内部名。\n'
    '\t\t// 输出这一行时字符串已可用，重查一次；查不到则保持原样。\n'
    "\t\tif (tracked.item_name != '' && StrCmp(tracked.title, NameToString(tracked.item_name)) == 0)\n"
    '\t\t{\n'
    '\t\t\tcn_raw = GetLocStringByKeyExt(theGame.GetDefinitionsManager().GetItemLocalisationKeyName(tracked.item_name));\n'
    '\t\t\tcn_cut = StrFindFirst(cn_raw, "<br");\n'
    '\n'
    '\t\t\tif (cn_cut > 0)\n'
    '\t\t\t{\n'
    '\t\t\t\tcn_raw = StrLeft(cn_raw, cn_cut);\n'
    '\t\t\t}\n'
    '\t\t\tcn_raw = PotP_CleanTitle(cn_raw);\n'
    '\t\t\tif (StrLen(cn_raw) > 0 && !StrBeginsWith(cn_raw, "#"))\n'
    '\t\t\t{\n'
    '\t\t\t\ttracked.title = cn_raw;\n'
    '\t\t\t}\n'
    '\t\t}\n'
    '\n'
)
ANCHOR = '\t\tresult += "\\nE|" + tracked.uuid'

for d in (STAGING, DEPLOY):
    p = os.path.join(d, r'scripts\local\overlay\PotPOverlay.ws')
    t = io.open(p, encoding='utf-8', errors='replace').read()
    if '[CN fix]' in t:
        print('已含补丁，跳过:', 'STAGING' if d == STAGING else 'DEPLOY')
        continue
    bak = p + '.orig_newver.bak'
    if not os.path.exists(bak):
        shutil.copyfile(p, bak)
    assert t.count(DECL_ANCHOR) == 1, '声明锚点数量异常: %d' % t.count(DECL_ANCHOR)
    assert t.count(ANCHOR) == 1, '插入锚点数量异常: %d' % t.count(ANCHOR)
    t = t.replace(DECL_ANCHOR, DECL_ANCHOR + DECL_ADD, 1)
    t = t.replace(ANCHOR, BLOCK + ANCHOR, 1)
    io.open(p, 'w', encoding='utf-8', newline='').write(t)
    print('补丁已打: %s  %d 字节' % ('STAGING' if d == STAGING else 'DEPLOY', len(t)))
