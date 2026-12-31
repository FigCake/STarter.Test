"""shade.py <picture.png> : how light most of a screenshot is, from 0 to 255. Without anything that has to be installed."""
import struct, sys, zlib

b = open(sys.argv[1], 'rb').read()
wide, high, bits, kind = struct.unpack('>IIBB', b[16:26])
size, at, data = {2: 3, 6: 4}[kind] * bits // 8, 8, b''
while at < len(b):
    n = struct.unpack('>I', b[at:at + 4])[0]
    if b[at + 4:at + 8] == b'IDAT':
        data += b[at + 8:at + 8 + n]
    at += n + 12
raw, line, last, seen = zlib.decompress(data), wide * size, bytearray(wide * size), []
for y in range(high):
    f, now = raw[y * (line + 1)], bytearray(raw[y * (line + 1) + 1:(y + 1) * (line + 1)])
    if f == 1:
        for i in range(size, line):
            now[i] = now[i] + now[i - size] & 255
    elif f == 2:
        now = bytearray(a + c & 255 for a, c in zip(now, last))
    elif f > 2:
        for i in range(line):
            a, c, d = now[i - size] if i >= size else 0, last[i], last[i - size] if i >= size else 0
            if f == 3:
                now[i] = now[i] + (a + c >> 1) & 255
            else:
                p = a + c - d
                now[i] = now[i] + min((abs(p - a), 0, a), (abs(p - c), 1, c), (abs(p - d), 2, d))[2] & 255
    last = now
    if y % 24 == 0 and high // 8 < y < high * 7 // 8:
        seen += [sum(now[i:i + 3]) // 3 for i in range(size * 8, line - size, size * 24)]
print(sorted(seen)[len(seen) // 2])
