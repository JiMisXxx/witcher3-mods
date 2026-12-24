#!/usr/bin/env python3
"""
Machine-translate cn.csv → cn_translated.csv
Strategy:
- Keep game-native strings (locations, monsters) unchanged — engine falls back to zh.w3strings
- Translate UI labels, status text, tutorial, quest outcomes, etc.
- Preserve HTML tags and [ICON_PATH]/[COUNTS] placeholders
"""
import re, sys

src = r'e:\data\project\game\cn.csv'
dst = r'e:\data\project\game\cn_translated.csv'

# ─── Translation dictionary (manual, curated) ───
# key_str prefix → translation rules
# "PATTERN" → "replacement" with $1 for matched group

# Core UI labels
LABEL_TRANSLATIONS = {
    # Tab headers
    'QUESTS': '任务',
    'WORLD MAP': '世界地图',
    'ITEMS': '物品',
    'GWENT': '昆特牌',
    'CHARACTERS': '角色',
    'MISSABLES': '易错过',
    'RANDOM EVENTS': '随机事件',
    'TREASURE HUNTS': '寻宝任务',
    'SIGNS': '法印',
    'PATCHES': '补丁',
    'SETTINGS': '设置',
    'WARDROBE': '衣柜',
    'MAP MARKERS': '地图标记',
    'HOTKEYS': '快捷键',
    'INFORMATION': '信息',
    'GENERAL': '通用',
    'BOOKS': '书籍',
    'CUSTOM GROUPS': '自定义分组',
    'UPDATE': '更新',
    'LOG': '日志',
    'PROGRESS ON THE PATH': '猎魔人之路',
    'MAIN QUESTS': '主线任务',
    'SIDE QUESTS': '支线任务',
    'CONTRACTS': '委托任务',
    'SECONDARY QUESTS': '次要任务',
    'UNIQUE': '唯一',
    'MONSTERS AND MEN': '怪物与人类',
    'NAME': '名称',
    'COUNT': '数量',
    'STATUS': '状态',
    'DONE': '已完成',
    'TOTAL': '总计',
    'AVAILABLE': '可用',
    'COMPLETED': '已完成',
    'NEW': '新',
    'CLOSE': '关闭',
    'OK': '确定',
    'CANCEL': '取消',
    'APPLY': '应用',
    'RESET': '重置',
    'NONE': '无',
    'RELOAD': '重载',
    'HOTKEY': '快捷键',
    'Wardrobe': '衣柜',
    'WARDROBE': '衣柜',
    'Previewing only. Nothing here changes what Geralt has equipped.': '仅预览。此处的更改不会影响杰洛特的装备。',
    'Home': '主页',
    'End': '结束',
    'Insert': '插入',
    'Page Up': '上一页',
    'Page Down': '下一页',
    'Undiscovered': '未发现',
    'Not collected': '未收集',
    'Not started': '未开始',
    'In progress': '进行中',
    'Finished': '已结束',
    'Failed': '已失败',
    'Skipped': '已跳过',
    'Completed': '已完成',
    'Discover what happened': '发现发生了什么',
    'Show the Book': '显示书籍',
    'Read as Text': '以文本形式阅读',
    'New to Progress on the Path?': '第一次使用猎魔人之路？',
    'Take a short tour of what\'s here. It only takes a minute, and you can return to it later from the Information tab.': '简单介绍一下这里的功能。只需一分钟，之后可随时从"信息"标签页重新查看。',
    'Take the Tour': '开始介绍',
    'Skip the Tour': '跳过介绍',
    'Welcome to Progress on the Path. This panel is your hub for tracking everything you do as a witcher.': '欢迎使用猎魔人之路。此面板是您追踪猎魔人一切活动的枢纽。',
    'From the radial menu or its hotkey, select Progress on the Path to open it at any time.': '从环形菜单或其快捷键中选择"猎魔人之路"即可随时打开。',
    'Use the tabs at the top to navigate between quests, items, gwent and more.': '使用顶部标签在任务、物品、昆特牌等类别之间切换。',
    'Custom groups let you organise entries any way you like, with manual sorting and colours.': '自定义分组可让您按任意方式组织条目，支持手动排序和颜色标记。',
    'Missables warn you when things will soon be gone — get them before they slip away.': '易错过会提醒您哪些内容即将消失——抓紧时间获取。',
    'Filter by status, search by name, or jump straight to the quest marker.': '按状态筛选、按名称搜索，或直接跳到任务标记。',
    'You can come back to this tour any time from the Information tab. Enjoy!': '您可随时从"信息"标签页返回此介绍。玩得开心！',
    'Click on any quest to jump to its map marker.': '点击任意任务即可跳到其地图标记。',
    'Click to open this item in the inventory.': '点击在背包中打开此物品。',
    'Click to open this quest in the journal.': '点击在任务日志中打开此任务。',
    'Click to set a map marker for this location.': '点击为此位置设置地图标记。',
    'Right-click to remove a manual marker.': '右键移除手动标记。',
    'Drag groups to reorder them. Drag entries within a group.': '拖动分组可重新排序。分组内的条目也可拖动。',
    'New to Progress on the Path? ': '第一次使用猎魔人之路？',
    'Take the Tour ': '开始介绍 ',
    'Skip the Tour ': '跳过介绍 ',
    'Take a short tour of what\'s here. It only takes a minute, and you can return to it later from the Information tab. ': '简单介绍一下这里的功能。只需一分钟，之后可随时从"信息"标签页重新查看。 ',
    'Welcome to Progress on the Path. ': '欢迎使用猎魔人之路。 ',
    'This panel is your hub for tracking everything you do as a witcher. ': '此面板是您追踪猎魔人一切活动的枢纽。 ',
    'From the radial menu or its hotkey, select Progress on the Path to open it at any time. ': '从环形菜单或其快捷键中选择"猎魔人之路"即可随时打开。 ',
    'Use the tabs at the top to navigate between quests, items, gwent and more. ': '使用顶部标签在任务、物品、昆特牌等类别之间切换。 ',
    'Custom groups let you organise entries any way you like, with manual sorting and colours. ': '自定义分组可让您按任意方式组织条目，支持手动排序和颜色标记。 ',
    'Missables warn you when things will soon be gone — get them before they slip away. ': '易错过会提醒您哪些内容即将消失——抓紧时间获取。 ',
    'Filter by status, search by name, or jump straight to the quest marker. ': '按状态筛选、按名称搜索，或直接跳到任务标记。 ',
    'You can come back to this tour any time from the Information tab. Enjoy! ': '您可随时从"信息"标签页返回此介绍。玩得开心！ ',
    'Click on any quest to jump to its map marker. ': '点击任意任务即可跳到其地图标记。 ',
    'Click to open this item in the inventory. ': '点击在背包中打开此物品。 ',
    'Click to open this quest in the journal. ': '点击在任务日志中打开此任务。 ',
    'Click to set a map marker for this location. ': '点击为此位置设置地图标记。 ',
    'Right-click to remove a manual marker. ': '右键移除手动标记。 ',
    'Drag groups to reorder them. Drag entries within a group. ': '拖动分组可重新排序。分组内的条目也可拖动。 ',
    'mods': '模组',
    "Faen's mod": 'Faen的模组',
    'Progress on the Path': '猎魔人之路',
    'Library: Monster Tomes': '图书馆：怪物图鉴',
    'Library: Journals and Diaries': '图书馆：日志与日记',
    'Library: Letters': '图书馆：信件',
    'Library: Notices and Contracts': '图书馆：告示与委托',
    'Library: Notes and Documents': '图书馆：笔记与文档',
    'Library': '图书馆',
}

# Section header patterns (with HTML) — translate embedded English
SECTION_TRANSLATIONS = [
    # Main Quests section headers
    (r'(Main Quests: Prologue) (\[COUNTS\])(<br/>)', r'主线任务：序章 \2\3'),
    (r'(Main Quests: Act 1 - Velen) (\[COUNTS\])(<br/>)', r'主线任务：第一章 - 威伦 \2\3'),
    (r'(Main Quests: Act 1 - Novigrad) (\[COUNTS\])(<br/>)', r'主线任务：第一章 - 诺维格瑞 \2\3'),
    (r'(Main Quests: Act 1 - Skellige) (\[COUNTS\])(<br/>)', r'主线任务：第一章 - 史凯利格 \2\3'),
    (r'(Main Quests: Act 2) (\[COUNTS\])(<br/>)', r'主线任务：第二章 \2\3'),
    (r'(Main Quests: Act 3) (\[COUNTS\])(<br/>)', r'主线任务：第三章 \2\3'),
    (r'(Main Quests: Hearts of Stone) (\[COUNTS\])(<br/>)', r'主线任务：石之心 \2\3'),
    (r'(Main Quests: Blood and Wine) (\[COUNTS\])(<br/>)', r'主线任务：血与酒 \2\3'),
    (r'(Main Quests: Vizima) (\[COUNTS\])(<br/>)', r'主线任务：维吉玛 \2\3'),
    # Side Quests
    (r'(Side Quests: White Orchard) (\[COUNTS\])(<br/>)', r'支线任务：白果园 \2\3'),
    (r'(Side Quests: Velen) (\[COUNTS\])(<br/>)', r'支线任务：威伦 \2\3'),
    (r'(Side Quests: Novigrad) (\[COUNTS\])(<br/>)', r'支线任务：诺维格瑞 \2\3'),
    (r'(Side Quests: Skellige) (\[COUNTS\])(<br/>)', r'支线任务：史凯利格 \2\3'),
    (r'(Side Quests: Kaer Morhen) (\[COUNTS\])(<br/>)', r'支线任务：凯尔莫罕 \2\3'),
    (r'(Side Quests: Hearts of Stone) (\[COUNTS\])(<br/>)', r'支线任务：石之心 \2\3'),
    (r'(Side Quests: Blood and Wine) (\[COUNTS\])(<br/>)', r'支线任务：血与酒 \2\3'),
    (r'(Side Quests: Faroe) (\[COUNTS\])(<br/>)', r'支线任务：法罗岛 \2\3'),
    # Contracts
    (r'(Contracts: Velen) (\[COUNTS\])(<br/>)', r'委托任务：威伦 \2\3'),
    (r'(Contracts: Novigrad) (\[COUNTS\])(<br/>)', r'委托任务：诺维格瑞 \2\3'),
    (r'(Contracts: Skellige) (\[COUNTS\])(<br/>)', r'委托任务：史凯利格 \2\3'),
    (r'(Contracts: Kaer Morhen) (\[COUNTS\])(<br/>)', r'委托任务：凯尔莫罕 \2\3'),
    (r'(Contracts: Hearts of Stone) (\[COUNTS\])(<br/>)', r'委托任务：石之心 \2\3'),
    (r'(Contracts: Blood and Wine) (\[COUNTS\])(<br/>)', r'委托任务：血与酒 \2\3'),
    # Secondary quests
    (r'(Secondary Quests: Velen) (\[COUNTS\])(<br/>)', r'次要任务：威伦 \2\3'),
    (r'(Secondary Quests: Novigrad) (\[COUNTS\])(<br/>)', r'次要任务：诺维格瑞 \2\3'),
    (r'(Secondary Quests: Skellige) (\[COUNTS\])(<br/>)', r'次要任务：史凯利格 \2\3'),
    (r'(Secondary Quests: Hearts of Stone) (\[COUNTS\])(<br/>)', r'次要任务：石之心 \2\3'),
    (r'(Secondary Quests: Blood and Wine) (\[COUNTS\])(<br/>)', r'次要任务：血与酒 \2\3'),
    # Treasure hunts
    (r'(Treasure Hunts: Velen) (\[COUNTS\])(<br/>)', r'寻宝任务：威伦 \2\3'),
    (r'(Treasure Hunts: Novigrad) (\[COUNTS\])(<br/>)', r'寻宝任务：诺维格瑞 \2\3'),
    (r'(Treasure Hunts: Skellige) (\[COUNTS\])(<br/>)', r'寻宝任务：史凯利格 \2\3'),
    # Missables
    (r'(Missables: Prologue) (\[COUNTS\])(<br/>)', r'易错过：序章 \2\3'),
    (r'(Missables: Velen) (\[COUNTS\])(<br/>)', r'易错过：威伦 \2\3'),
    (r'(Missables: Novigrad) (\[COUNTS\])(<br/>)', r'易错过：诺维格瑞 \2\3'),
    (r'(Missables: Skellige) (\[COUNTS\])(<br/>)', r'易错过：史凯利格 \2\3'),
    # Random events
    (r'(Random Events: Velen) (\[COUNTS\])(<br/>)', r'随机事件：威伦 \2\3'),
    (r'(Random Events: Novigrad) (\[COUNTS\])(<br/>)', r'随机事件：诺维格瑞 \2\3'),
    (r'(Random Events: Skellige) (\[COUNTS\])(<br/>)', r'随机事件：史凯利格 \2\3'),
]

# Simple word replacements in section headers
WORD_REPLACEMENTS = [
    ('Main Quests:', '主线任务：'),
    ('Side Quests:', '支线任务：'),
    ('Secondary Quests:', '次要任务：'),
    ('Contracts:', '委托任务：'),
    ('Treasure Hunts:', '寻宝任务：'),
    ('Missables:', '易错过：'),
    ('Random Events:', '随机事件：'),
    ('Gwent:', '昆特牌：'),
    ('Signs:', '法印：'),
    ('Locations:', '地点：'),
    ('Items:', '物品：'),
    ('Characters:', '角色：'),
]

# Sentence translations
SENTENCE_REPLACEMENTS = {
    'Do these as soon as you find them, they can fail or disappear': '一旦发现就尽快完成，否则可能失败或消失',
    'Perform A Full Update       :    When Meditating': '完全更新：冥想时',
    'Perform A Full Update       :    Via Hotkey': '完全更新：通过快捷键',
    'Global Settings       :   Notification Font Size': '全局设置：通知字体大小',
    'Global Settings       :   Max Rows Per Page': '全局设置：每页最大行数',
    'Global Settings       :   Coloured Text': '全局设置：彩色文字',
    'Global Settings       :   Show Count In Tab': '全局设置：标签中显示数量',
    'Global Settings       :   Default Sort': '全局设置：默认排序',
    'Global Settings       :   Icons Next To Items': '全局设置：物品旁显示图标',
    'Global Settings       :   Status Icons': '全局设置：状态图标',
    'Global Settings       :   Filter Colour': '全局设置：筛选颜色',
    'Global Settings       :   Hotkey': '全局设置：快捷键',
    'Global Settings       :   Menu Colour Theme': '全局设置：菜单颜色主题',
    'Global Settings       :   Confirm On Reset': '全局设置：重置前确认',
    'Global Settings       :   Show CTE Warning': '全局设置：显示CTE警告',
    'Global Settings       :   Show Playlists': '全局设置：显示播放列表',
    'Global Settings       :   Hide Groups Without Items': '全局设置：隐藏空分组',
    'Global Settings       :   Inline Progress': '全局设置：内嵌进度',
    'Global Settings       :   Compact Group Header': '全局设置：紧凑分组头',
    'Global Settings       :   Show Duplicate Entries': '全局设置：显示重复条目',
    'Global Settings       :   Track Quests': '全局设置：追踪任务',
    'Global Settings       :   Auto Track New Quests': '全局设置：自动追踪新任务',
    'Global Settings       :   Lock Hotkey When Inputting Text': '全局设置：输入文本时锁定快捷键',
    'Global Settings       :   Use Native Sort For Journal': '全局设置：日志使用原生排序',
    'Global Settings       :   Library: Sort Order': '全局设置：图书馆排序方式',
    'Global Settings       :   Library: Display Mode': '全局设置：图书馆显示模式',
    'Global Settings       :   Click Opens In Journal': '全局设置：点击在日志中打开',
    'Global Settings       :   Tab Colour Theme': '全局设置：标签颜色主题',
    'Global Settings       :   Search Case Sensitive': '全局设置：搜索区分大小写',
    'Global Settings       :   Show All Quests': '全局设置：显示所有任务',
    'Global Settings       :   Show Completed Quests': '全局设置：显示已完成任务',
    'Global Settings       :   Show Failed Quests': '全局设置：显示已失败任务',
    'Global Settings       :   Show Secondary Quests': '全局设置：显示次要任务',
    'Global Settings       :   Sort By Name': '按名称排序',
    'Sort By Status': '按状态排序',
    'Sort By Count': '按数量排序',
    'Sort By Id': '按ID排序',
    'Sort By Time Added': '按添加时间排序',
    'Custom': '自定义',
    'Light': '浅色',
    'Dark': '深色',
    'Auto': '自动',
    'Disabled': '已禁用',
    'Enabled': '已启用',
    'Page Up': '上一页',
    'Page Down': '下一页',
    'Scroll Up': '向上滚动',
    'Scroll Down': '向下滚动',
    'Scroll Left': '向左滚动',
    'Scroll Right': '向右滚动',
    'Jump To Map': '跳到地图',
    'Open In Journal': '在日志中打开',
    'Open In Inventory': '在背包中打开',
    'Set Marker': '设置标记',
    'Remove Marker': '移除标记',
    'Refresh': '刷新',
    'Expand All': '展开全部',
    'Collapse All': '折叠全部',
    'Export As CSV': '导出为CSV',
    'Import From CSV': '从CSV导入',
    'Add Custom Group': '添加自定义分组',
    'Rename Group': '重命名分组',
    'Delete Group': '删除分组',
    'Move Up': '上移',
    'Move Down': '下移',
    'Set Colour': '设置颜色',
    'Play All': '播放全部',
    'Play Next': '播放下一个',
    'Play Previous': '播放上一个',
    'Stop': '停止',
    'Loop': '循环',
    'Shuffle': '随机',
}

def translate_line(text: str) -> str:
    """Translate a single text line."""
    result = text

    # 1. Section header regex replacements
    for pattern, repl in SECTION_TRANSLATIONS:
        new = re.sub(pattern, repl, result)
        if new != result:
            result = new
            return result  # section header matched, done

    # 2. Direct sentence match
    if result in SENTENCE_REPLACEMENTS:
        return SENTENCE_REPLACEMENTS[result]

    # 3. Direct label match (case-insensitive, exact)
    if result.strip() in LABEL_TRANSLATIONS:
        return LABEL_TRANSLATIONS[result.strip()]

    # 4. Simple word replacement pass
    for eng, zh in WORD_REPLACEMENTS:
        result = result.replace(eng, zh)

    # 5. Label translations with surrounding whitespace
    stripped = result.strip()
    if stripped in LABEL_TRANSLATIONS:
        # preserve leading/trailing whitespace
        ws_l = len(result) - len(result.lstrip())
        ws_r = len(result) - len(result.rstrip())
        return (' ' * ws_l) + LABEL_TRANSLATIONS[stripped] + (' ' * ws_r)

    return result

# ─── Read and translate ───
lines_in = []
with open(src, 'r', encoding='utf-8') as f:
    for line in f:
        lines_in.append(line.rstrip('\n'))

lines_out = []
stats = {'total': 0, 'translated': 0, 'kept_english': 0}

for line in lines_in:
    if not line or line.startswith(';'):
        lines_out.append(line)
        continue

    parts = line.split('|', 3)
    if len(parts) < 4:
        lines_out.append(line)
        continue

    stats['total'] += 1
    original_text = parts[3]
    new_text = translate_line(original_text)

    if new_text != original_text:
        stats['translated'] += 1
    else:
        stats['kept_english'] += 1

    parts[3] = new_text
    lines_out.append('|'.join(parts))

with open(dst, 'w', encoding='utf-8', newline='') as f:
    for l in lines_out:
        f.write(l + '\n')

print('Translation stats:')
for k, v in stats.items():
    print(f'  {k}: {v}')
print(f'Translated ratio: {stats["translated"]}/{stats["total"]} = {100*stats["translated"]//max(stats["total"],1)}%')
print(f'Output: {dst}')
