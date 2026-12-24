# -*- coding: utf-8 -*-
"""按 string id 对齐原版 en/cn（同一构建，id 一致），查任务名官方中文。"""
import sys
sys.path.insert(0, r'e:\data\project\game')
from w3strings_encoder import LANGUAGES
from w3strings_cn_dump import parse

ROOT = r'E:\SteamLibrary\steamapps\common\The Witcher 3\content\content0'


def load_all(lang):
    ver, entries, kmap, buf = parse(ROOT + '\\' + lang + '.w3strings')
    key, magic = LANGUAGES[lang]
    sk_init = (magic >> 8) & 0xFFFF
    out = {}
    for hid, off, ln in entries:
        raw = buf[off:off + ln]
        sk, dec = sk_init, bytearray()
        for b in raw:
            ck = ((ln + 1) * sk) & 0xFFFF
            dec.append(b ^ (ck & 0xFF))
            sk = ((sk << 1) | (sk >> 15)) & 0xFFFF
        out[hid ^ magic] = dec.decode('utf-8', 'replace')
    return out


en = load_all('en')
cn = load_all('cn')
print('en=%d cn=%d' % (len(en), len(cn)))
for t in ('Price of Passage', 'Flame of Hatred', 'Mercy of Strangers', 'Caravan Attack'):
    hits = [(sid, txt) for sid, txt in en.items() if t.lower() in txt.lower() and len(txt) < 90]
    print('== %s  %d 条' % (t, len(hits)))
    for sid, txt in hits[:4]:
        print('   EN:', txt[:70], '| CN:', (cn.get(sid) or '<无>')[:50])
