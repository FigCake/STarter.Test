"""at.py <screen> <text>: the middle of what shows this text; the whole text goes before a part of it."""
import html, re, sys
found = []
for m in re.finditer(r'<node [^>]*>', open(sys.argv[1], encoding='utf8').read().replace('\u2060', '')):
    get = lambda k: html.unescape((re.search(' ' + k + r'="([^"]*)"', m[0]) or [0, ''])[1])
    for t in (get('text'), get('content-desc')):
        if sys.argv[2].lower() in t.lower():
            a, b, c, d = map(int, re.findall(r'\d+', get('bounds')))
            found.append((t.lower() != sys.argv[2].lower(), len(found), (a + c) // 2, (b + d) // 2))
if not found:
    sys.exit(1)
print(*min(found)[2:])
