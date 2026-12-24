# -*- coding: utf-8 -*-
"""v162 w3strings 只读解析（用于 CN：字符串明文、magic=0）。"""
import struct, sys


def read_bit6(d, p):
    c = d[p]
    val = c & 0x3F
    p += 1
    if c & 0x40:                      # 首字节 bit6 为续读标志
        shift = 6
        while True:
            b = d[p]
            p += 1
            val |= (b & 0x7F) << shift
            shift += 7
            if not (b & 0x80):
                break
    return val, p


def parse(path):
    d = open(path, 'rb').read()
    assert d[:4] == b'RTSW', 'not w3strings'
    ver = struct.unpack_from('<I', d, 4)[0]
    p = 10  # magic + key1(2) ... 实际头: 'RTSW' + version(4) + key1(2)
    n1, p = read_bit6(d, p)
    entries = []
    for _ in range(n1):
        hid, off, ln = struct.unpack_from('<III', d, p)
        p += 12
        entries.append((hid, off, ln))
    n2, p = read_bit6(d, p)
    kmap = {}
    for _ in range(n2):
        h, hid = struct.unpack_from('<II', d, p)
        p += 8
        kmap[h] = hid
    size, p = read_bit6(d, p)
    buf = d[p:p + size]
    return ver, entries, kmap, buf


def hash_key(s):
    h = 0
    b = s.lower().encode('utf-16-le')
    for j in range(0, len(b), 2):
        h = (h * 31 + (b[j] | (b[j + 1] << 8))) & 0xFFFFFFFF
    return h


def lookup(path, keys):
    ver, entries, kmap, buf = parse(path)
    by_id = {hid: (off, ln) for hid, off, ln in entries}
    print('%s  ver=%d  block1=%d  keymap=%d  buf=%d' % (path.rsplit('\\', 1)[-1], ver, len(entries), len(kmap), len(buf)))
    for k in keys:
        h = hash_key(k)
        hid = kmap.get(h)
        if hid is None:
            print('  %-46s 无 keymap 记录' % k)
            continue
        if hid not in by_id:
            print('  %-46s keymap 有, block1 无 (id=%d)' % (k, hid))
            continue
        off, ln = by_id[hid]
        raw = buf[off:off + ln]
        try:
            txt = raw.decode('utf-8')
        except Exception:
            txt = repr(raw[:40])
        print('  %-46s id=%-11d %s' % (k, hid, txt[:40]))


if __name__ == '__main__':
    keys = sys.argv[2:] or ['potp_ov_scale', 'lore_biography_beledals_grandfather', 'lore_nilfgaardian_history_book']
    lookup(sys.argv[1], keys)
