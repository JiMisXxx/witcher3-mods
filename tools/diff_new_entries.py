# -*- coding: utf-8 -*-
"""对比新版 en.w3strings 与 final_cn.csv 的条目差异，并导出新增条目英文原文。"""
import io, os, struct, sys

sys.path.insert(0, r'e:\data\project\game')
from w3strings_encoder import LANGUAGES, hash_key
from w3strings_cn_dump import parse

BASE = r'e:\data\project\game'
MOD = r'E:\SteamLibrary\steamapps\common\The Witcher 3\Mods\modProgressOnThePathNG\content'
EN = os.path.join(MOD, 'en.w3strings')


def decrypt(raw, sk_init):
    n = len(raw)
    sk = sk_init
    out = bytearray()
    for b in raw:
        ck = ((n + 1) * sk) & 0xFFFF
        out.append(b ^ (ck & 0xFF))
        sk = ((sk << 1) | (sk >> 15)) & 0xFFFF
    return bytes(out)


ver, entries, kmap, buf = parse(EN)
key, magic = LANGUAGES['en']
sk_init = (magic >> 8) & 0xFFFF
by_id = {hid: (off, ln) for hid, off, ln in entries}

def text_of(sid):
    if sid not in by_id:
        return ''
    off, ln = by_id[sid]
    return decrypt(buf[off:off + ln], sk_init).decode('utf-8', 'replace')

en_map = {h: sid for h, sid in kmap.items()}

ours = {}
for line in io.open(os.path.join(BASE, 'final_cn.csv'), encoding='utf-8'):
    if line.startswith(';') or not line.strip():
        continue
    p = line.rstrip('\n').split('|', 3)
    if len(p) < 4:
        continue
    sid = int(p[0])
    h = int(p[1], 16) if p[1].strip() else (hash_key(p[2]) if p[2].strip() else 0)
    if h:
        ours[h] = sid

new = [h for h in en_map if h not in ours]
gone = [h for h in ours if h not in en_map]
print('en 条目=%d  汉化表=%d  新增=%d  消失=%d  en ver=%d' % (len(en_map), len(ours), len(new), len(gone), ver))

out = io.open(os.path.join(BASE, 'new_keys.tsv'), 'w', encoding='utf-8')
for h in new:
    sid = en_map[h]
    txt = text_of(sid)
    out.write('%d\t%08X\t%s\n' % (sid, h, txt.replace('\t', ' ').replace('\n', '\\n')))
out.close()
print('已导出 new_keys.tsv')
for h in new[:12]:
    print(' ', '%08X' % h, text_of(en_map[h])[:70])
if gone:
    print('== 消失的 key（汉化表里多出来的）==')
    for h in gone[:8]:
        print(' ', '%08X' % h)
