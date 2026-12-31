"""pc.py <folder> <what> : talks with the launcher of a PC on this computer as its window does. Its exit says yes or no."""
import json, pathlib, sys, urllib.request

root, what = pathlib.Path(sys.argv[1]), sys.argv[2]


def ask(action, **q):
    p = json.loads((root / 'panel.json').read_text())
    r = urllib.request.Request(f'http://{p["Host"]}/api/{action}', json.dumps(q).encode(), {'X-Token': p['Token']})
    a = json.loads(urllib.request.build_opener(urllib.request.ProxyHandler({})).open(r, timeout=20).read())
    if not a['ok']:
        sys.exit(f'{action}: {a.get("error")}')
    return a['data']


if what in ('install', 'quit', 'pair-open'):
    ask(what)
    sys.exit()
s = ask('state')
if what == 'say':
    print(s['step'], s['error'], s['notice'])
elif what == 'running':
    sys.exit(not (s['running'] and not s['busy']))
elif what == 'code':
    code = s['link'].get('code')
    code and pathlib.Path(sys.argv[3]).write_text(code)
    sys.exit(not code)
elif what == 'accept':
    who = s['link'].get('ask')
    who and ask('pair-answer', id=who['id'], on=True)
    sys.exit(not who)
