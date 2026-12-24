# -*- coding: utf-8 -*-
import io, os, sys
sys.path.insert(0, r'e:\data\project\game')
from w3strings_cn_dump import parse, hash_key

DEPLOY = r'E:\SteamLibrary\steamapps\common\The Witcher 3\Mods\modProgressOnThePathNG\content'
ver, entries, kmap, buf = parse(os.path.join(DEPLOY, 'cn.w3strings'))
txt = buf.decode('utf-8', 'replace')
print('部署 cn 条目=%d 字节=%d' % (len(entries), len(buf)))
for phrase in ('又一次过路费', '仇恨之火', '任陌生人处置', '商队遇袭', '随机事件'):
    print('  %s -> %s' % (phrase, phrase in txt))

ws = os.path.join(DEPLOY, r'scripts\local\overlay\PotPOverlay.ws')
t = io.open(ws, encoding='utf-8', errors='replace').read()
print('脚本补丁存在:', '[CN fix]' in t, ' 文件大小=%d' % len(t))
