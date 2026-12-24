# -*- coding: utf-8 -*-
import sys
sys.path.insert(0, r'e:\data\project\game')
from w3strings_encoder import LANGUAGES
from w3strings_cn_dump import parse

ver, entries, kmap, buf = parse(r'E:\SteamLibrary\steamapps\common\The Witcher 3\content\content0\cn.w3strings')
texts = []
for hid, off, ln in entries:
    if ln <= 40:
        texts.append(buf[off:off + ln].decode('utf-8', 'replace'))
exact = ['过路费', '仇恨之火', '商队遇袭', '任人宰割']
for e in exact:
    print('%s 精确匹配 %d' % (e, texts.count(e)))
print('== 含「陌生」且 <=12 字 ==')
print([t for t in texts if '陌生' in t][:10])
print('== 含「商队」且 <=12 字 ==')
print([t for t in texts if '商队' in t and len(t) <= 12][:10])
print('== 含「过路」且 <=12 字 ==')
print([t for t in texts if '过路' in t and len(t) <= 12][:10])
print('== 含「仇恨」且 <=10 字 ==')
print([t for t in texts if '仇恨' in t and len(t) <= 10][:10])
