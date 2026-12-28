"""pack.py <helper> <folder> <version> <to>: plays the app for its helper, which makes a backup of the folder."""
import base64, json, os, shutil, subprocess, sys, urllib.request
helper, root, version, to = sys.argv[1:]
root = os.path.abspath(root)
h = subprocess.Popen([os.path.abspath(helper), '-hosted', '-root', root], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, env={'HOME': root, 'TMPDIR': root})
h.stdin.write(json.dumps({'key': base64.b64encode(b'\7' * 32).decode(), 'version': version, 'step': 'STOPPED', 'port': 0}) + '\n')
h.stdin.flush()
for line in h.stdout:
    w = json.loads(line)
    if w['do'] == 'panel':
        url, token = w['url'].split('#')
        urllib.request.build_opener(urllib.request.ProxyHandler({})).open(urllib.request.Request(url.rstrip('/') + '/api/backup-out', b'{}', {'X-Token': token.split('.')[0]})).read()
    if w['do'] == 'save':
        shutil.copy(w['path'], to)
        break
h.stdin.close()
h.wait(5)
