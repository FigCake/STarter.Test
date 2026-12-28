"""plan.py : the jobs of the file "plan" for the workflow. A line is: name | settings | tests, see tests/list."""
import json, os, re
jobs = []
for l in open('plan', encoding='utf-8'):
    if l.strip() and not l.startswith('#'):
        name, env, tests = (x.strip() for x in l.split('|'))
        assert re.fullmatch(r'[a-z0-9-]+', name) and re.fullmatch(r'[A-Z]+=[\w.+-]+( [A-Z]+=[\w.+-]+)*', env) and re.fullmatch(r'[a-z0-9 ]+', tests), l
        jobs.append({'name': name, 'env': env, 'tests': tests, 'kind': (re.search(r'KIND=(\S+)', env) or [0, 'default'])[1]})
line = 'jobs=' + json.dumps(jobs)
print(line)
if 'GITHUB_OUTPUT' in os.environ:
    open(os.environ['GITHUB_OUTPUT'], 'a').write(line + '\n')
