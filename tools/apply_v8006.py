# -*- coding: utf-8 -*-
"""PotP v8.0.0.6 增量合并：向 final_cn.csv / final_zh.csv 追加 7 条新翻译"""
import io, os

CN = r'E:\data\project\game\The Witcher3\Progress On The Path\data\final_cn.csv'
ZH = r'E:\data\project\game\The Witcher3\Progress On The Path\data\final_zh.csv'

NEW_CN = [
    (119168466, '3A92ECB7', '', '拒绝第二次付费，在「另一条航道代价」中。三次都先付第一次，之后拒绝。'),
    (119168465, '483FD23D', '', '在「仇恨之火」中反抗神父。若无视他则事件不会发生。'),
    (119168430, '6ED5776D', '', '仅在前序事件中做出正确选择后才会触发的随机事件'),
    (119168464, '6ED5776E', '', '仅在诺维格拉德码头同意查看半身人货品并替他向女巫猎人说谎时'),
    (119168467, '7DCB12C4', '', '在「航道代价」中付钱给士兵。若拒绝，他们会跳过此事件直接触发最后一个。'),
    (119168428, 'CB94F30D', '', '在威伦第一次「被陌生人摆布」中解开逃兵的绳索。'),
    (119168429, 'F1B36BC8', '', '在「商队遇袭」中救下商人。至少要有一名商人存活。'),
]

NEW_ZH = [
    (119168466, '3A92ECB7', '', "Refuse to pay the second time, in 'Another Price of Passage'. For all three, pay the first time, then refuse."),
    (119168465, '483FD23D', '', "Stand up to the priest in 'The Flame of Hatred'. Ignore him and it never happens."),
    (119168430, '6ED5776D', '', 'Random events that only happen after the right choice in an earlier one'),
    (119168464, '6ED5776E', '', "Only if you agree to see the halfling's wares at the docks in Novigrad, and lie for him to the witch hunters"),
    (119168467, '7DCB12C4', '', "Pay the soldiers in 'The Price of Passage'. If you refuse, they skip this one and go straight to the last."),
    (119168428, 'CB94F30D', '', "Untie the deserter in the first 'At the Mercy of Strangers', in Velen."),
    (119168429, 'F1B36BC8', '', 'Save the merchants in "Caravan Attack". At least one has to survive.'),
]

def append_csv(path, rows):
    existing = io.open(path, encoding='utf-8').read().rstrip('\n').split('\n')
    existing_ids = set()
    for line in existing:
        if line.startswith(';') or not line.strip(): continue
        parts = line.split('|', 3)
        if len(parts) >= 1 and parts[0].isdigit():
            existing_ids.add(int(parts[0]))
    
    added = 0
    with io.open(path, 'a', encoding='utf-8') as f:
        for sid, hx, ks, txt in rows:
            if sid in existing_ids:
                print('  skip existing sid=%d' % sid)
                continue
            f.write('%d|%s|%s|%s\n' % (sid, hx, ks, txt))
            added += 1
    print('%s: 追加 %d 条 (skipped %d)' % (os.path.basename(path), added, len(rows)-added))

append_csv(CN, NEW_CN)
append_csv(ZH, NEW_ZH)
print('完成')
