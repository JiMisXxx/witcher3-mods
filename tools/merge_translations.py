# -*- coding: utf-8 -*-
"""合并后台翻译结果，做占位符校验，生成 cn/zh 并部署。"""
import io, json, os, re, shutil, struct, sys

sys.path.insert(0, r'e:\data\project\game')
import w3strings_encoder as enc
from ui_text import T

BASE = r'e:\data\project\game'
SRC = os.path.join(BASE, 'zh.csv')
GAME = r'E:\SteamLibrary\steamapps\common\The Witcher 3\Mods\modProgressOnThePathNG\content'
STAGING = r'E:\Vortex Mods\witcher3\Progress On The Path - Remastered 6568 8.0.0.0 2026-12-03T10-56Z SmwGNRmH4\Mods\modProgressOnThePathNG\content'

meta, rows = [], []
for line in io.open(SRC, encoding='utf-8'):
    line = line.rstrip('\n')
    if line.startswith(';meta['):
        continue
    if line.startswith(';'):
        meta.append(line)
    elif line.strip():
        p = line.split('|', 3)
        rows.append([int(p[0]), p[1], p[2], p[3]])

idx = {r[2]: r for r in rows if r[2]}
orig = {r[2]: r[3] for r in rows if r[2]}

trans = json.load(io.open(os.path.join(BASE, 'translated.json'), encoding='utf-8'))
TOK = re.compile(r'\[\d+\]|\[[A-Z][A-Z_0-9]*\]|%[0-9.]*[fds]|<[^>]+>')
rejected, applied = [], 0
for k, v in trans.items():
    if k not in idx:
        continue
    v = v.strip()
    if not v or '|' in v or '\n' in v or '\t' in v:
        rejected.append((k, '非法字符')); continue
    if sorted(TOK.findall(orig[k])) != sorted(TOK.findall(v)):
        rejected.append((k, '占位符不一致')); continue
    idx[k][3] = v
    applied += 1

# 界面词条用统一译法覆盖
for bare, v in T.items():
    v = v.strip()
    k = 'potp_ov_' + bare
    if k in idx and v and '|' not in v and '\n' not in v:
        idx[k][3] = v
if 'potp_ov_width' in idx:
    idx['potp_ov_width'][3] = 'MARKER-ASCII'

def write_csv(lang, path):
    with io.open(path, 'w', encoding='utf-8') as f:
        f.write(';meta[language=%s]\n' % lang)
        f.write('\n'.join(meta) + '\n')
        for r in rows:
            f.write('%d|%s|%s|%s\n' % (r[0], r[1], r[2], r[3]))

zh_rows = [r for r in rows if any('\u4e00' <= c <= '\u9fff' for c in r[3])]
print('合并成功 %d 条，拒绝 %d 条，当前中文条目 %d/%d (%.1f%%)'
      % (applied, len(rejected), len(zh_rows), len(rows), 100.0 * len(zh_rows) / len(rows)))
for k, why in rejected[:8]:
    print('  拒绝', k, why)

for lang in ('cn', 'zh'):
    c = os.path.join(BASE, 'final_%s.csv' % lang)
    write_csv(lang, c)
    enc.encode(c, os.path.join(BASE, 'final_%s.w3strings' % lang))

for lang in ('cn', 'zh'):
    src = os.path.join(BASE, 'final_%s.w3strings' % lang)
    for d in (STAGING, GAME):
        shutil.copyfile(src, os.path.join(d, lang + '.w3strings'))
    got = open(os.path.join(GAME, lang + '.w3strings'), 'rb').read()
    print('%s: %d 字节, 游戏侧一致=%s' % (lang, len(got), got == open(src, 'rb').read()))

print('\n抽样检查:')
n = 0
for k, v in trans.items():
    if k in idx and n < 12:
        print('  %-42s %s' % (k, idx[k][3][:60]))
        n += 1
