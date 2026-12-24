# -*- coding: utf-8 -*-
"""修复预览行里残留的英文标签/地区/套装名，并加一条图鉴书名测试键。"""
import io, os, re, shutil, struct, sys

sys.path.insert(0, r'e:\data\project\game')
import w3strings_encoder as enc

BASE = r'e:\data\project\game'
GAME = r'E:\SteamLibrary\steamapps\common\The Witcher 3\Mods\modProgressOnThePathNG\content'
STAGING = r'E:\Vortex Mods\witcher3\Progress On The Path - Remastered 6568 8.0.0.0 2026-12-03T10-56Z SmwGNRmH4\Mods\modProgressOnThePathNG\content'

LBL = {
    "Player Stashes": "玩家储物箱", "Smugglers' Caches": "走私者的货物", "Spoils of War": "战争战利品",
    "Hidden Treasure": "隐藏的宝藏", "Monster Hunt 委托任务": "狩魔委托", "Monster Hunt": "狩魔委托",
    "Monster Nests": "怪物巢穴", "Monster Dens": "怪物巢穴", "Abandoned Sites": "废弃村庄",
    "Bandit Camps": "强盗营地", "Guarded Treasure": "守卫的宝藏", "Places of Power": "力量之地",
    "Signposts": "路标", "Person(s) In Distress": "遇险者", "Gwent Cards": "昆特牌",
    "Silver Swords": "银剑", "Steel Swords": "钢剑",
    "Berserker Set": "狂战士套装", "Bismarck Set": "俾斯麦套装", "Blood Hunter Set": "血猎套装",
    "Crow-feathered Hunter Set": "鸦羽猎人套装", "Fallen Knight Set": "堕落骑士套装",
    "Faraam Set": "法汉套装", "Headtaker Set": "斩首者套装", "Hitokiri Set": "人斩套装",
    "Kara Set": "卡拉套装", "Lionhunter Set": "猎狮套装", "Master Assassin Set": "刺客大师套装",
    "Old Hunter Set": "老猎人套装", "Revenant Set": "亡魂套装", "Stalker Set": "潜行者套装",
    "Taifeng Set": "泰丰套装", "Unseen Hunter Set": "无形猎手套装", "Sithis Set": "西帝斯套装",
    "Toussaint": "陶森特", "Non Regional": "其他", "MARKER-ASCII": "宽度",
    "PROGRESS ON THE PATH": "猎魔人之路", "Progress on the Path": "猎魔人之路",
}
# 长的先替换，避免 "Monster Hunt" 抢先命中 "Monster Hunt 委托任务"
KEYS = sorted(LBL, key=len, reverse=True)

meta, rows = [], []
for line in io.open(os.path.join(BASE, 'final_cn.csv'), encoding='utf-8'):
    line = line.rstrip('\n')
    if line.startswith(';meta['):
        continue
    if line.startswith(';'):
        meta.append(line)
    elif line.strip():
        p = line.split('|', 3)
        rows.append([int(p[0]), p[1], p[2], p[3]])

changed = 0
for r in rows:
    new = r[3]
    for k in KEYS:
        if k in new:
            new = new.replace(k, LBL[k])
    new = re.sub(r'：\s+', '：', new)
    new = re.sub(r'(?<=[\u4e00-\u9fff])\s*:\s*', '：', new)
    if new != r[3]:
        r[3] = new
        changed += 1
print('替换标签/地区/套装名:', changed, '条')

# 图鉴书名测试键：若 GetLocStringByKeyExt 只查 mod 表，这条会显示中文，否则仍是原始 key
used = {r[0] for r in rows}
nid = 2116575000
while nid in used:
    nid += 1
rows.append([nid, '', 'lore_biography_beledals_grandfather', '贝雷达尔家族祖父传'])
rows.append([nid + 1, '', 'lore_nilfgaardian_history_book', '尼弗迦德史'])

def write_csv(lang, path):
    with io.open(path, 'w', encoding='utf-8') as f:
        f.write(';meta[language=%s]\n' % lang)
        f.write('\n'.join(meta) + '\n')
        for r in rows:
            f.write('%d|%s|%s|%s\n' % (r[0], r[1], r[2], r[3]))

for lang in ('cn', 'zh'):
    c = os.path.join(BASE, 'fix_%s.csv' % lang)
    write_csv(lang, c)
    enc.encode(c, os.path.join(BASE, 'fix_%s.w3strings' % lang))
    for d in (STAGING, GAME):
        shutil.copyfile(os.path.join(BASE, 'fix_%s.w3strings' % lang), os.path.join(d, lang + '.w3strings'))
    got = open(os.path.join(GAME, lang + '.w3strings'), 'rb').read()
    print('%s 部署 %d 字节 一致=%s' % (lang, len(got), got == open(os.path.join(BASE, 'fix_%s.w3strings' % lang), 'rb').read()))

print('\n抽查:')
for k in ('PotP_Preview_Sites_1', 'PotP_Preview_Camps_2', 'PotP_Preview_ContQ_1',
          'PotP_Preview_SignP_2', 'PotP_Preview_Cache_1', 'PotP_Preview_Guard_4', 'potp_ov_width'):
    for r in rows:
        if r[2] == k:
            print('  %-28s %s' % (k, r[3][:80]))
