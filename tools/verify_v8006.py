# -*- coding: utf-8 -*-
"""校验 PotP cn/en w3strings 内部一致性。"""
import os, struct, sys

sys.path.insert(0, r'E:\data\project\game\The Witcher3\Progress On The Path\tools')
import w3strings_encoder as enc

STG = r'E:\Vortex Mods\witcher3\Progress On The Path - Remastered 6568 8.0.0.0 2026-12-03T10-56Z SmwGNRmH4\mods\modProgressOnThePathNG\content'

def check(path):
    d = open(path, 'rb').read()
    ver = struct.unpack_from('<I', d, 0)[0]
    # PotP cn uses magic=0 (plain), en uses magic=0x16875467 (encrypted)
    magic = struct.unpack_from('<I', d, 8)[0]
    # entries count at offset 4 (hi+lo)
    hi, lo = struct.unpack_from('<HH', d, 4)
    n = (hi << 16) | lo
    return ver, magic, n, len(d)

for fn in ['en.w3strings', 'cn.w3strings', 'zh.w3strings']:
    p = os.path.join(STG, fn)
    if not os.path.exists(p):
        print('%s: 不存在' % fn)
        continue
    ver, magic, n, sz = check(p)
    print('%s: version=%d entries=%d magic=0x%08X size=%d' % (fn, ver, n, magic, sz))

print()
print('=== en 与 cn/zh 条目数对齐检查 ===')
en_n = check(os.path.join(STG, 'en.w3strings'))[2]
cn_n = check(os.path.join(STG, 'cn.w3strings'))[2]
zh_n = check(os.path.join(STG, 'zh.w3strings'))[2]
print('en=%d  cn=%d  zh=%d' % (en_n, cn_n, zh_n))
print('cn 和 en 一致:', cn_n == en_n)
print('zh 和 en 一致:', zh_n == en_n)
