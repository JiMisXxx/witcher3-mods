import struct, sys

def read_bit6(b, i):
    v = b[i]; i += 1
    if v == 128: return 0, i
    out, first = [], True
    while True:
        if first:
            out.append(v & 63); first = False
            if not (v & 128) and not (v & 64): break
        else:
            out.append(v & 255)
            if not (v & 128): break
        v = b[i]; i += 1
    c = out[0]
    for k, x in enumerate(out[1:], 1):
        c |= (x & 255) << (6 + 7 * (k - 1))
    return c, i

def dec(buf):
    assert buf[:4] == b'RTSW'
    ver = struct.unpack('<I', buf[4:8])[0]
    key_hi = struct.unpack('<H', buf[8:10])[0]
    n1, i = read_bit6(buf, 10)
    ents = []
    for _ in range(n1):
        sid, off, ln = struct.unpack('<III', buf[i:i+12]); i += 12
        ents.append((sid, off, ln))
    n2, i = read_bit6(buf, i)
    i += 8 * n2
    size, i = read_bit6(buf, i)
    sbuf = buf[i:i+size]; i += size
    key_lo = struct.unpack('<H', buf[i:i+2])[0]
    magic = (key_hi << 16) | key_lo
    sk_init = (magic >> 8) & 0xFFFF
    out = []
    for sid, off, ln in ents:
        raw = sbuf[off:off+ln]
        sk = sk_init; dec = bytearray()
        for byte in raw:
            ck = ((ln + 1) * sk) & 0xFFFF
            dec.append(byte ^ (ck & 0xFF))
            sk = ((sk << 1) | (sk >> 15)) & 0xFFFF
        out.append((sid ^ magic, dec.decode('utf-8', 'replace')))
    return ver, key_hi, key_lo, n1, n2, out

p = sys.argv[1]
d = open(p, 'rb').read()
ver, hi, lo, n1, n2, out = dec(d)
print('%s\n  version=%d key=0x%04x%04x entries=%d keymap=%d' % (p.split('\\')[-2] + '\\' + p.split('\\')[-1], ver, hi, lo, n1, n2))
for sid, s in out[:8]:
    print('   %10d  %r' % (sid, s[:40]))
