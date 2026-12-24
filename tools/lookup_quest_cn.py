# -*- coding: utf-8 -*-
"""用原版 en/cn 表按 key 哈希对齐，取官方中文任务名。"""
import io, sys
sys.path.insert(0, r'e:\data\project\game')
from w3strings_encoder import LANGUAGES
from w3strings_cn_dump import parse

ROOT = r'E:\SteamLibrary\steamapps\common\The Witcher 3\content\content0'


def load(lang):
    path = ROOT + '\\' + lang + '.w3strings'
    ver, entries, kmap, buf = parse(path)
    key, magic = LANGUAGES[lang]
    sk_init = (magic >> 8) & 0xFFFF
    by_id = {hid: (off, ln) for hid, off, ln in entries}
    out = {}
    for h, hid in kmap.items():
        if hid not in by_id:
            continue
        off, ln = by_id[hid]
        raw = buf[off:off + ln]
        sk, dec = sk_init, bytearray()
        for b in raw:
            ck = ((ln + 1) * sk) & 0xFFFF
            dec.append(b ^ (ck & 0xFF))
            sk = ((sk << 1) | (sk >> 15)) & 0xFFFF
        out[h] = dec.decode('utf-8', 'replace')
    return out


en = load('en')
cn = load('cn')
print('en keymap=%d  cn keymap=%d' % (len(en), len(cn)))

targets = ['Another Price of Passage', 'The Price of Passage', 'The Flame of Hatred',
           'At the Mercy of Strangers', 'Caravan Attack']
for t in targets:
    hits = [(h, txt) for h, txt in en.items() if txt.strip().lower() == t.lower()]
    if not hits:
        hits = [(h, txt) for h, txt in en.items() if t.lower() in txt.lower() and len(txt) < 80]
    print('== %s  命中 %d' % (t, len(hits)))
    for h, txt in hits[:3]:
        print('   EN:', txt[:60], '| CN:', (cn.get(h) or '<无>')[:40])
