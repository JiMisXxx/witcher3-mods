# -*- coding: utf-8 -*-
"""把新增 6 条译文并入汉化表，重建并部署 cn/zh。"""
import io, os, shutil, sys

BASE = r'e:\data\project\game'
STAGING = r'E:\Vortex Mods\witcher3\Progress On The Path - Remastered 6568 8.0.0.0 2026-12-03T10-56Z SmwGNRmH4\Mods\modProgressOnThePathNG\content'
DEPLOY = r'E:\SteamLibrary\steamapps\common\The Witcher 3\Mods\modProgressOnThePathNG\content'
sys.path.insert(0, BASE)
import w3strings_encoder as enc

NEW = {
    119168466: ('3A92ECB7', '在「又一次过路费」中第二次拒绝交钱。三次都算：第一次付钱，第二次拒绝。'),
    119168465: ('483FD23D', '在「仇恨之火」中当面顶撞神父。若无视他，此事不会发生。'),
    119168430: ('6ED5776D', '只有在先前某个事件中做出正确选择后才会出现的随机事件。'),
    119168467: ('7DCB12C4', '在「过路费」中付钱给士兵。若拒绝，他们会跳过这一处，直接去最后一处。'),
    119168428: ('CB94F30D', '在威伦的第一个「任陌生人处置」事件中解开逃兵的绳子。'),
    119168429: ('F1B36BC8', '在「商队遇袭」中救下商人。至少要有一个人活下来。'),
}

TESTKEYS = {'lore_biography_beledals_grandfather', 'lore_nilfgaardian_history_book'}
meta, rows = [], []
for line in io.open(os.path.join(BASE, 'fix_cn.csv'), encoding='utf-8'):
    s = line.rstrip('\n')
    if s.startswith(';meta['):
        meta.append(s)
    elif s.startswith(';'):
        meta.append(s)
    elif s.strip():
        p = s.split('|', 3)
        if p[2] in TESTKEYS:
            continue
        rows.append([int(p[0]), p[1], p[2], p[3]])

have = {r[0] for r in rows}
added = 0
for sid, (hx, txt) in NEW.items():
    if sid in have:
        continue
    rows.append([sid, hx, '', txt])
    added += 1
print('新增并入 %d 条，总条目 %d' % (added, len(rows)))
assert len(rows) == 1664, '条目数应与 en 表一致'

for lang in ('cn', 'zh'):
    csv_path = os.path.join(BASE, 'deploy_%s.csv' % lang)
    with io.open(csv_path, 'w', encoding='utf-8') as f:
        f.write(';meta[language=%s]\n' % lang)
        for m in meta:
            if not m.startswith(';meta['):
                f.write(m + '\n')
        for r in rows:
            f.write('%d|%s|%s|%s\n' % (r[0], r[1], r[2], r[3]))
    w3 = os.path.join(BASE, 'deploy_%s.w3strings' % lang)
    enc.encode(csv_path, w3)
    # 备份新版原始文件（仅首次）
    dst = os.path.join(STAGING, lang + '.w3strings')
    bak = dst + '.orig_eng.bak'
    if os.path.exists(dst) and not os.path.exists(bak):
        shutil.copyfile(dst, bak)
    shutil.copyfile(w3, dst)
    print('  %s 部署完成 %d 字节，备份=%s' % (lang, os.path.getsize(dst), os.path.basename(bak)))
