# -*- coding: utf-8 -*-
"""对比 PotP v8.0.0.6 en.w3strings 和已有 final_cn.csv，导出新增条目。"""
import io, os, struct, sys

sys.path.insert(0, r'E:\data\project\game\The Witcher3\Progress On The Path\tools')
sys.path.insert(0, r'E:\data\project\game')
import w3strings_encoder as enc
import w3strings_cn_dump as dump

STAGING6 = r'E:\Vortex Mods\witcher3\Progress On The Path - Remastered 6568 8.0.0.6 staging\mods\modProgressOnThePathNG\content'
OLD_CSV  = r'E:\data\project\game\The Witcher3\Progress On The Path\data\final_cn.csv'
OUT_TSV  = r'E:\data\project\game\The Witcher3\Progress On The Path\data\new_v8006.tsv'

EN = os.path.join(STAGING6, 'en.w3strings')
print('读取新版 en.w3strings:', EN)

ver, entries, kmap, buf = dump.parse(EN)
key, magic = enc.LANGUAGES['en']
sk_init = (magic >> 8) & 0xFFFF
print('  version=%d  entries=%d  keymap=%d' % (ver, len(entries), len(kmap)))

def decrypt(raw, sk_init):
    n = len(raw)
    sk = sk_init
    out = bytearray()
    for b in raw:
        ck = ((n + 1) * sk) & 0xFFFF
        out.append(b ^ (ck & 0xFF))
        sk = ((sk << 1) | (sk >> 15)) & 0xFFFF
    return bytes(out)

by_id = {hid: (off, ln) for hid, off, ln in entries}
def text_of(sid):
    if sid not in by_id: return ''
    off, ln = by_id[sid]
    return decrypt(buf[off:off+ln], sk_init).decode('utf-8', 'replace')

en_map = {h: sid for h, sid in kmap.items()}

ours = {}
for line in io.open(OLD_CSV, encoding='utf-8'):
    line = line.rstrip('\n')
    if line.startswith(';') or not line.strip():
        continue
    p = line.split('|', 3)
    if len(p) < 4: continue
    sid = int(p[0])
    h = int(p[1], 16) if p[1].strip() else (enc.hash_key(p[2]) if p[2].strip() else 0)
    if h: ours[h] = sid

new = sorted([h for h in en_map if h not in ours])
gone = [h for h in ours if h not in en_map]
print('汉化表条目=%d  新增=%d  消失=%d' % (len(ours), len(new), len(gone)))

out = io.open(OUT_TSV, 'w', encoding='utf-8')
for h in new:
    sid = en_map[h]
    txt = text_of(sid)
    out.write('%d\t%08X\t%s\n' % (sid, h, txt.replace('\t', ' ').replace('\n', '\\n')))
out.close()
print('已导出', OUT_TSV)
print()
for h in new[:30]:
    sid = en_map[h]
    print(' %08X  %s' % (h, text_of(sid)[:80]))
