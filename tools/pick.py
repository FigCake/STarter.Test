"""pick.py --tests <group or test...>    the tests in their order; "first" comes along, because the others need its SillyTavern
pick.py --changed <path...>            what a change of these files of the project calls for: commands to run at once, and tests for the phone
Example: pick.py --changed $(git diff --name-only main...)"""
import pathlib, sys

def tests():
    out = []
    for l in (pathlib.Path(__file__).parent.parent / 'tests/list').read_text('utf-8').splitlines():
        if l and not l.startswith('#'):
            name, groups, _, files = (x.strip() for x in l.split('|'))
            out.append((name, groups.split(), files.split()))
    return out

ALONE = {'over48', 'javet', 'move', 'fake', 'cut', 'pages', 'render', 'stall'}  # they bring their own SillyTavern folder or a stand-in, but take the program from "first"

def order(wanted):
    all_ = tests()
    known = {n for n, _, _ in all_} | {g for _, gs, _ in all_ for g in gs} | {'all'}
    if bad := set(wanted) - known:
        sys.exit('unknown: ' + ' '.join(sorted(bad)))
    names = [n for n, gs, _ in all_ if n in wanted or 'all' in wanted or set(gs) & set(wanted)]
    if set(names) - {'fake', 'cut', 'pages', 'render', 'stall'} and 'first' not in names:  # these two bring everything
        names.insert(0, 'first')
    # what puts another app on the phone goes last
    return [n for n in names if n not in ALONE] + [n for n in names if n in ALONE]

def fits(path, mark):
    return path.startswith(mark) if '/' in mark else pathlib.PurePosixPath(path).name in (mark, mark + '.java')

def changed(paths):
    paths = [p for p in paths if not p.endswith('.md') and not pathlib.PurePosixPath(p).name.startswith('LICENSE')]
    now = []
    if any(p.startswith('pc/') for p in paths):
        now += ['(cd pc && go vet ./... && go vet -tags hosted ./... && go test ./...)']
    if any(p.startswith('pc/ui/') or p.startswith('pc/lang/') for p in paths):
        now += ['node pc/uitest/app.js <folder of an installed launcher>']
    if any(p.startswith('android/') for p in paths):
        now += ['(cd android && ./gradlew testReleaseUnitTest)']
    if any(p.startswith('engine/') for p in paths):
        now += ['(cd engine && go vet ./... && go test ./...)']
    code = [p for p in paths if not p.endswith(('_test.go', 'Test.java', '.test.cjs')) and '/src/test/' not in p]
    phone = {n for n, _, files in tests() if any(fits(p, m) for p in code for m in files)}
    if any(p in ('android/app/node.json', 'android/app/build.gradle') or p.startswith('engine/') for p in code):
        phone.add('full')  # another Node.js or other build rules touch everything
    return now, order(phone) if phone else []

if __name__ == '__main__':
    if len(sys.argv) < 3 or sys.argv[1] not in ('--tests', '--others', '--changed'):
        sys.exit(__doc__)
    if sys.argv[1] == '--others':
        print(*[n for n, _, _ in tests() if n not in order(sys.argv[2:])] or ['nothing'])
    elif sys.argv[1] == '--tests':
        print(*order(sys.argv[2:]))
    else:
        now, phone = changed(sys.argv[2:])
        print('at once:', *(now or ['nothing']), sep='\n  ')
        print('on the phone:', *(phone or ['nothing']))
