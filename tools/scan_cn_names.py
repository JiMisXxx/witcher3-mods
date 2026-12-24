# -*- coding: utf-8 -*-
import sys
sys.path.insert(0, r'e:\data\project\game')
from w3strings_cn_dump import parse

ver, entries, kmap, buf = parse(r'E:\SteamLibrary\steamapps\common\The Witcher 3\content\content0\cn.w3strings')
txt = buf.decode('utf-8', 'replace')
cands = ['过路费', '通行费', '过路的代价', '仇恨之火', '仇恨的火焰', '任人宰割', '任由陌生人',
         '商队遇袭', '商队袭击', '过路税', '通行税']
for c in cands:
    i = txt.find(c)
    while i >= 0:
        seg = txt[max(0, i - 25):i + 25].replace('\n', ' ')
        print('%-8s ...%s...' % (c, seg))
        break
