#!/usr/bin/env python3
"""
Witcher 3 Next-Gen (w3strings v162) encoder - byte-accurate.

Format facts (verified against the game's own en.w3strings, byte-identical output):
  - magic "RTSW", version=162, key1 (u16), ... key2 (u16) at EOF
  - block1: count(VLQ) + entries[ hashed_id(u32), offset(u32), strlen(u32) ]
            hashed_id = str_id ^ language_magic ; sorted by hashed_id ascending
  - block2: count(VLQ) + entries[ key_hash(u32), hashed_id(u32) ] ; sorted by key_hash
  - block3: count(VLQ) = string buffer size in BYTES
  - string buffer: UTF-8 strings in CSV order, each followed by a RAW 0x00 terminator
            bytes are XOR-encrypted with a rotating 16-bit key
  - strlen / offsets are in BYTES

Usage: python w3strings_encoder.py in.csv out.w3strings
"""
import struct, sys

LANGUAGES = {
    'pl': (0x83496237, 0x73946816), 'en': (0x43975139, 0x79321793),
    'de': (0x75886138, 0x42791159), 'it': (0x45931894, 0x12375973),
    'fr': (0x23863176, 0x75921975), 'cz': (0x24987354, 0x21793217),
    'es': (0x18796651, 0x42387566), 'zh': (0x18632176, 0x16875467),
    'ru': (0x63481486, 0x42386347), 'hu': (0x42378932, 0x67823218),
    'jp': (0x54834893, 0x59825646),
    'cn': (0, 0),
    'ar': (0, 0), 'br': (0, 0), 'esMX': (0, 0), 'kr': (0, 0), 'tr': (0, 0),
}


def write_bit6(c):
    if c == 0:
        return bytes([128])
    raw, left, i = [], c, 0
    while left > 0:
        if i == 0:
            raw.append(left & 63); left >>= 6
        else:
            raw.append(left & 255); left >>= 7
        i += 1
    out, n = [], len(raw)
    for i in range(n):
        last = (i == n - 1)
        cleft = (n - 1) - i
        v = raw[i]
        if not last:
            if cleft >= 1 and i >= 1:
                v |= 128
            elif v < 64:
                v |= 64
            else:
                v |= 128
        out.append(v)
    return bytes(out)


def hash_key(s):
    h = 0
    b = s.lower().encode('utf-16-le')
    for j in range(0, len(b), 2):
        h = (h * 31 + (b[j] | (b[j + 1] << 8))) & 0xFFFFFFFF
    return h


def enc_bytes(raw, sk_init):
    """XOR-encrypt raw UTF-8 bytes, then append a raw 0x00 terminator."""
    n = len(raw)
    sk = sk_init
    out = bytearray()
    for byte in raw:
        ck = ((n + 1) * sk) & 0xFFFF
        out.append(byte ^ (ck & 0xFF))
        sk = ((sk << 1) | (sk >> 15)) & 0xFFFF
    out.append(0x00)          # terminator is NOT encrypted
    return bytes(out)


def encode(csv_path, out_path):
    lang = 'en'
    rows = []
    for line in open(csv_path, encoding='utf-8'):
        line = line.rstrip('\n')
        if line.startswith(';meta[') and line.endswith(']'):
            lang = line[6:-1].split('=', 1)[-1]
            continue
        if not line or line.startswith(';'):
            continue
        p = line.split('|', 3)
        if len(p) < 4:
            continue
        rows.append((int(p[0]), p[2].strip(), int(p[1], 16) if p[1].strip() else None, p[3]))

    if lang not in LANGUAGES:
        raise SystemExit('unknown language handle: ' + lang)
    key, magic = LANGUAGES[lang]
    sk_init = (magic >> 8) & 0xFFFF

    # string buffer: CSV order, offsets in bytes
    buf = bytearray()
    offs = {}
    for sid, kstr, khex, text in rows:
        offs[sid] = (len(buf), len(text.encode('utf-8')))
        buf += enc_bytes(text.encode('utf-8'), sk_init)

    out = bytearray()
    out += b'RTSW'
    out += struct.pack('<I', 162)
    out += struct.pack('<H', (key >> 16) & 0xFFFF)

    b1 = sorted(rows, key=lambda r: r[0] ^ magic)
    out += write_bit6(len(b1))
    for sid, kstr, khex, text in b1:
        o, ln = offs[sid]
        out += struct.pack('<I', sid ^ magic)
        out += struct.pack('<I', o)
        out += struct.pack('<I', ln)

    b2 = []
    for sid, kstr, khex, text in rows:
        h = hash_key(kstr) if kstr else khex
        if h:
            b2.append((h, sid))
    b2.sort(key=lambda x: x[0])
    out += write_bit6(len(b2))
    for h, sid in b2:
        out += struct.pack('<I', h)
        out += struct.pack('<I', sid ^ magic)

    out += write_bit6(len(buf))
    out += buf
    out += struct.pack('<H', key & 0xFFFF)

    open(out_path, 'wb').write(bytes(out))
    print('[ok] %s -> %s  lang=%s entries=%d bytes=%d' % (csv_path, out_path, lang, len(rows), len(out)))


if __name__ == '__main__':
    if len(sys.argv) < 3:
        print('Usage: python w3strings_encoder.py <in.csv> <out.w3strings>')
        sys.exit(1)
    encode(sys.argv[1], sys.argv[2])
