// The launcher itself on a real Windows: SillyTavern on and off, other devices let in and kept out, and updates that go wrong.
// The new version in here is made up: it does what mode.txt says. The other files belong to the real one.
const { chromium } = require('playwright'), { execFileSync, spawn } = require('child_process'), fs = require('fs');
const ROOT = 'C:\\t\\hm', BUTTONS = process.argv[2] === 'buttons', BOX = process.argv[2] === 'box', PICK_ = process.argv[2] === 'pick', EXE = BUTTONS ? 'C:\\t\\wpack\\trial.exe' : 'C:\\t\\STarter.exe', CHAT = ROOT + '\\data\\default-user\\chats\\하린\\1.jsonl', wait = ms => new Promise(r => setTimeout(r, ms)); let bad = 0, n = 0;
const ok = (t, v, i = '') => { n++; if (v) console.log('OK   ' + t); else { bad++; console.log('BAD  ' + t, typeof i === 'string' ? i : JSON.stringify(i)); } };
const ps = c => { try { return execFileSync('powershell', ['-NoProfile', '-NonInteractive', '-Command', c], { encoding: 'utf8', timeout: 90000 }).trim(); } catch (e) { return 'ERROR ' + (e.stderr || e.message).slice(0, 400); } };
const nodes = () => ps(`(Get-CimInstance Win32_Process -Filter "Name='node.exe'" | Where-Object { $_.ExecutablePath -like 'C:\\t\\*' } | ForEach-Object { "$($_.ProcessId)" }) -join ' '`).split(' ').filter(Boolean);
const set = () => JSON.parse(fs.readFileSync(ROOT + '\\launcher.json', 'utf8')), change = o => fs.writeFileSync(ROOT + '\\launcher.json', JSON.stringify({ ...set(), ...o }));
const app = v => `${ROOT}\\app\\${v}`, has = v => fs.existsSync(app(v) + '\\.ready'), read = f => { try { return fs.readFileSync(f, 'utf8'); } catch (e) { return e.code; } };
let b, g; const er = [];
const until = async (s, f) => { for (const end = Date.now() + s * 1000; Date.now() < end; await wait(300)) if (await f()) return true; return false; };
const st = () => g.evaluate(() => ({ running: S.running, busy: S.busy, version: S.version, error: S.error || '', notice: S.notice || '', remains: S.remains, shown: $('err').textContent }));
const rest = async (s = 280) => { await wait(1500); await until(s, () => g.evaluate(() => S.running !== undefined && !S.busy).catch(() => false)); await wait(1200); return st(); };
const act = async (a, o) => { const t = Date.now(); await g.evaluate(([a, o]) => act(a, o), [a, o]); const r = await rest(); r.took = Math.round((Date.now() - t) / 100) / 10 + ' s'; return r; };
const on = async () => {
    fs.rmSync(ROOT + '\\panel.json', { force: true }); spawn(EXE, ['-root', ROOT, '-window=false'], { stdio: 'ignore', detached: true }).unref();
    if (!await until(40, () => fs.existsSync(ROOT + '\\panel.json'))) throw Error('the launcher does not start');
    const p = JSON.parse(fs.readFileSync(ROOT + '\\panel.json')); g = await b.newPage({ viewport: { width: 1000, height: 800 }, locale: 'ko-KR' }); g.on('pageerror', e => er.push(e.message)); await g.goto(`http://${p.Host}/#${p.Token}`); await wait(1000);
};
const now_ = () => g.evaluate(() => ({ busy: S.busy, quiet: S.quiet, step: S.step, running: S.running, notice: S.notice, error: S.error, also: S.also })).catch(e => e.message);
// The launcher does not end while it works, for example on an automatic backup. So: until nothing is on, and then once.
const quit = async (most = 120) => {
    let no = 'not asked';
    if (!await until(most, async () => { if (await g.evaluate(() => poll().then(() => !!S.busy)).catch(() => false)) return false; no = await g.evaluate(() => call('quit', {}).then(() => '', e => e.message)).catch(() => ''); return !/다른 작업/.test(no); })) console.log('  still at work after ' + most + ' s: ' + JSON.stringify(await now_()));
    if (no) console.log('  refused: ' + no); await g.close(); const gone = await until(40, () => !ps(`(Get-Process STarter,trial -ErrorAction SilentlyContinue).Id`)); await wait(500); return gone && !nodes().length;
};
const http = async (h, l) => fetch(`http://${h}:8000/version`, { signal: AbortSignal.timeout(4000), headers: l ? { Authorization: 'Basic ' + Buffer.from(l).toString('base64') } : {} }).then(r => r.status, () => 0);
const FAKE = `const fs=require('fs'),v=process.argv,port=+v[v.indexOf('--port')+1],mode=fs.readFileSync('C:/t/mode.txt','utf8').trim(),chat=${JSON.stringify(CHAT)};
fs.appendFileSync(chat,'\\nnew');fs.writeFileSync('C:/t/ran.txt',mode);
const end=()=>process.exit(1);
if(mode==='broken')setTimeout(end,300);else{const t=setInterval(()=>{if(!fs.existsSync('C:/t/go.txt'))return;clearInterval(t);if(mode==='good')require('http').createServer((q,r)=>r.end('{}')).listen(port,'127.0.0.1');else end()},100)}`;
const fake = (v, mode) => { fs.mkdirSync(app(v), { recursive: true }); fs.writeFileSync(app(v) + '\\server.js', FAKE); fs.writeFileSync(app(v) + '\\package.json', '{"type":"commonjs","version":"' + v + '"}'); fs.writeFileSync(app(v) + '\\.ready', read(app(OLD) + '\\.ready')); fs.writeFileSync('C:\\t\\mode.txt', mode); fs.rmSync('C:\\t\\ran.txt', { force: true }); fs.rmSync('C:\\t\\go.txt', { force: true }); };
const chat = () => { fs.mkdirSync(CHAT.replace(/\\[^\\]*$/, ''), { recursive: true }); fs.writeFileSync(CHAT, 'before'); };
const OLD = '1.20.0'; let NEW;
// The buttons of a build that may change extensions. It switches SillyTavern off only after the user has said so and only when something is new.
const buttons = async () => {
    const X = ROOT + '\\data\\default-user\\extensions\\', own = ROOT + '\\git\\cmd\\git.exe', git = (...a) => execFileSync(fs.existsSync(own) ? own : 'git', a, { encoding: 'utf8', timeout: 90000 }).trim(); console.log('  Git: ' + fs.existsSync(own));
    for (const x of ['Look-1', 'Look-2', 'Look-Edited']) git('clone', '-q', 'https://github.com/SillyTavern/Extension-Notebook', X + x);
    const now = git('-C', X + 'Look-1', 'rev-parse', 'HEAD'), at = x => git('-C', X + x, 'rev-parse', 'HEAD'), back = () => ['Look-1', 'Look-2'].forEach(x => git('-C', X + x, 'reset', '-q', '--hard', 'HEAD~1')); back(); fs.appendFileSync(X + 'Look-Edited\\manifest.json', '\n// mine'); fs.writeFileSync(X + 'Look-1\\notes.txt', 'mine');
    const sum = () => g.textContent('#e-done > p'), say = () => g.textContent('#e-say'), done = async () => { await g.waitForFunction(() => !S.busy && document.querySelector('#e-done').checkVisibility(), null, { timeout: 180000 }); return st(); };
    const look = async w => { await g.click('#e-look'); await wait(1500); await g.waitForFunction(w => !S.busy && document.querySelector('#e-say').textContent.startsWith(w), w, { timeout: 120000 }); };
    const asked = []; g.on('request', r => /api\/(ext-update|ext-look|ext-renew|plugin-renew)$/.test(r.url()) && asked.push(r.url().split('/').pop()));
    await g.evaluate(() => go('plug', 'mine')); await g.waitForSelector('#e-list .ext'); await g.waitForFunction(() => known); await g.click('#e-up'); await wait(1500); await g.waitForFunction(() => !S.busy && document.querySelector('#e-say').textContent.startsWith('업데이트 2개'), null, { timeout: 120000 });
    ok('nothing was known, so it has looked first', asked.join() === 'ext-look' && at('Look-1') !== now, [asked, await say()]);
    let was = nodes(), r; await g.click('#e-up'); await g.click('#ask-no'); await wait(1500); ok('no is no', nodes().join() === was.join() && at('Look-1') !== now);
    await g.click('#e-up'); await g.click('#ask-ok'); await wait(800); r = await done(); ok('both are new', await sum() === '완료 2개' && at('Look-1') === now && at('Look-2') === now, [await sum(), r]); ok('what the user has put there and changed is as it was', read(X + 'Look-1\\notes.txt') === 'mine' && /mine$/.test(read(X + 'Look-Edited\\manifest.json')));
    let is = nodes(); ok('SillyTavern was off for it, and is on again', r.running && is.length === 1 && is[0] !== was[0] && await http('127.0.0.1') === 200, [was, is, r]);
    await look('모두 최신'); await g.click('#e-up'); await wait(1500); ok('nothing new, so it says so and goes on running', /모두 최신/.test(await g.textContent('#note')) && nodes().join() === is.join(), [await g.textContent('#note'), is, nodes()]);
    r = await act('stop'); back(); await look('업데이트 2개'); await g.click('#e-up'); await wait(800); r = await done(); ok('it was off, and stays off', await sum() === '완료 2개' && !r.running && !nodes().length, [await sum(), r]);
    // A program that holds a file of one of them: that one stays whole, and works again afterwards.
    back(); await look('업데이트 2개'); const old = at('Look-2');
    const hold = spawn('powershell', ['-NoProfile', '-Command', `$f=[IO.File]::Open('${X}Look-2\\manifest.json','Open','Read','Read'); 'held'; Start-Sleep 600`], { stdio: ['ignore', 'pipe', 'ignore'] }); await new Promise(y => hold.stdout.once('data', y));
    await g.click('#e-up'); await wait(800); await done(); console.log('  ' + (await g.innerText('#e-done')).replace(/\n+/g, ' | ')); ok('one is held by another program', /완료 1개, 실패 1개/.test(await sum()) && at('Look-1') === now && at('Look-2') === old, [await sum(), at('Look-2') === old]);
    hold.kill(); await wait(800); await g.click('#e-done .main'); await wait(800); await done(); ok('only that one, again', await sum() === '완료 1개' && at('Look-2') === now, await sum());
    ok('nothing is left over', !fs.existsSync(ROOT + '\\extension-work') && !fs.existsSync(ROOT + '\\extension-recovery')); r = await act('start'); ok('on again', r.running, r);
    // The same folder for all users, and off: only the one that is meant goes.
    const V = app(r.version), shared = V + '\\public\\scripts\\extensions\\third-party\\Look-2', off = ROOT + '\\data\\default-user\\_extensions-off\\Look-2', put = (d, n) => { fs.mkdirSync(d, { recursive: true }); fs.writeFileSync(d + '\\manifest.json', JSON.stringify({ display_name: n, js: 'index.js' })); fs.writeFileSync(d + '\\index.js', ''); };
    put(shared, 'Twin for all'); put(off, 'Twin that is off'); await g.evaluate(() => refresh()); await wait(1500);
    r = await g.evaluate(() => call('ext-hide', { ids: ['user/Look-2'], on: true }).then(() => 'hidden', e => e.message)); ok('two with one name are not hidden', /켜진 것과 꺼진 것/.test(r), r);
    const remove = async n => { await g.locator('#e-list .ext', { hasText: n }).locator('button').first().click(); await g.locator('#sh-b button', { hasText: '확장 제거' }).click(); await g.click('#ask-ok'); await wait(2000); return st(); };
    r = await remove('Twin for all'); ok('only the one for all is gone', !fs.existsSync(shared) && fs.existsSync(off) && at('Look-2') === now, r); r = await remove('Twin that is off'); ok('only the one that is off is gone', !fs.existsSync(off) && at('Look-2') === now, r);
    // A server plugin with an address of its own is a job for itself.
    const P = V + '\\plugins-apart\\by-url'; fs.mkdirSync(V + '\\plugins-apart', { recursive: true }); git('clone', '-q', 'https://github.com/SillyTavern/Extension-Notebook', P); git('-C', P, 'reset', '-q', '--hard', 'HEAD~1'); is = nodes(); asked.length = 0;
    await g.evaluate(() => go('plug', 'server')); await g.waitForSelector('#g-renew:visible'); await g.click('#g-renew'); r = await rest(); ok('the server plugin is new, and SillyTavern was off for it', git('-C', P, 'rev-parse', 'HEAD') === now && r.running && nodes().join() !== is.join() && asked.join() === 'plugin-renew', [r, asked]);
    ok('the launcher ends', await quit()); ok('no errors', !er.length, er);
};
// Backups that are opened, what is taken out of them, and what goes to other folders. SillyTavern runs meanwhile, as it does for a user.
const box = async () => {
    const U = ROOT + '\\data\\default-user\\', CARD = U + 'characters\\default_Seraphina.png', TALK = U + 'chats\\default_Seraphina\\별빛 이야기.jsonl', DL = ps(`(New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path`), ALSO = 'C:\\t\\다른 곳', list = d => { try { return fs.readdirSync(d); } catch { return []; } }, text = q => g.textContent(q), note = () => g.textContent('#note').catch(() => ''); console.log('  downloads: ' + (DL ? 'found' : 'none'));
    const words = JSON.stringify({ user_name: '나', character_name: 'Seraphina', chat_metadata: { integrity: 'k1' } }) + '\n' + JSON.stringify({ name: 'Seraphina', is_user: false, mes: '안녕' }), idle = async () => { await wait(700); await g.waitForFunction(() => !S.busy, null, { timeout: 120000 }); await wait(500); };
    ok('there is a character', fs.existsSync(CARD), list(U + 'characters')); fs.mkdirSync(U + 'chats\\default_Seraphina', { recursive: true }); fs.writeFileSync(TALK, words); const card = fs.readFileSync(CARD);
    let r = await quit(); fs.mkdirSync(ALSO, { recursive: true }); change({ also: ALSO, autoUpdate: false }); await on(); r = await rest(); if (!r.running) r = await act('start'); ok('on', r.running, r);
    await g.evaluate(() => go('back', 'full')); await idle(); ok('the second folder is shown', (await text('#b-where')).includes(ALSO), await text('#b-where')); await g.click('#b-make'); await idle();
    const mine = list(ROOT + '\\backups').filter(f => /manual/.test(f)); ok('a backup, and the same in the second folder', mine.length === 1 && list(ALSO).length === 1 && fs.statSync(ALSO + '\\' + list(ALSO)[0]).size === fs.statSync(ROOT + '\\backups\\' + mine[0]).size, [mine, list(ALSO), await st()]);
    fs.rmSync(CARD); fs.rmSync(TALK); await g.locator('#b-list .item').first().click(); await idle(); await g.waitForSelector('#u-list .one'); ok('what is gone is shown', await g.isChecked('#u-gone'), await text('#u-t'));
    await g.locator('.one label', { hasText: 'Seraphina' }).first().click(); await g.click('#u-take'); await wait(400); await g.click('#out-ok'); await idle(); ok('the character and its chat are back, with SillyTavern on', fs.existsSync(CARD) && fs.readFileSync(CARD).equals(card) && read(TALK) === words && (await st()).running, [list(U + 'characters'), list(U + 'chats\\default_Seraphina'), await st()]);
    const had = new Set(list(DL)); await g.locator('#u-acts button', { hasText: '내보내기' }).click(); await wait(400); await g.locator('.where').first().click(); await g.click('#out-ok'); await idle(); const out = list(DL).filter(f => !had.has(f) && f.endsWith('.zip')); ok('a whole backup in the downloads', out.length === 1, [out, await st()]);
    fs.rmSync(CARD); fs.writeFileSync(TALK, 'changed later'); await g.click('#back'); await wait(400); await g.setInputFiles('#b-file', DL + '\\' + out[0]); await idle(); await g.waitForSelector('#u-acts button'); ok('the file is opened', /전체 복원/.test(await text('#u-acts')) && read(TALK) === 'changed later', await text('#u-acts'));
    await g.locator('#u-acts button', { hasText: '전체 복원' }).click(); await wait(400); await g.click('#ask-ok'); r = await rest(); ok('all of it is restored', fs.existsSync(CARD) && read(TALK) === words && !r.error, [read(TALK), r]); ok('SillyTavern is on again', (await until(60, async () => (await st()).running)) && await http('127.0.0.1') === 200, await st());
    ok('nothing is left over', !list(ROOT + '\\incoming').some(f => f.endsWith('.part')) && !fs.existsSync(ROOT + '\\data.old') && !fs.existsSync(ROOT + '\\data.new'), [list(ROOT + '\\incoming'), list(ROOT)]);
    // The second folder is gone, like a USB stick that has been taken out.
    await quit(); change({ also: 'Q:\\USB' }); await on(); await rest(); const n0 = list(ROOT + '\\backups').filter(f => /manual/.test(f)).length; await g.evaluate(() => go('back', 'full')); await idle(); await g.click('#b-make'); await idle(); r = await st(); console.log('  ' + (r.notice || r.error)); ok('without the second folder there is still a backup, and it is said', list(ROOT + '\\backups').filter(f => /manual/.test(f)).length === n0 + 1 && (r.notice + r.error + r.shown).length > 0, r);
    ok('the launcher ends', await quit()); ok('no errors', !er.length, er);
};
const pick = async () => {
    // The window of Windows for choosing a folder, as somebody would use it: closed once, and then with a folder.
    const UIA = `$ErrorActionPreference='Stop'; Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes; Add-Type -Name W -Namespace U -MemberDefinition '[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h,uint m,IntPtr w,string l); [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);'; $A=[Windows.Automation.AutomationElement]; function by($p,$v){New-Object Windows.Automation.PropertyCondition($p,$v)}; $title='%T%'; $w=$null; for($i=0;$i -lt 60 -and !$w;$i++){ $w=$A::RootElement.FindFirst('Subtree',(by $A::NameProperty $title)); if(!$w){Start-Sleep -Milliseconds 300} }; if(!$w){'no window'; exit}; Start-Sleep -Milliseconds 1500; function all{ foreach($x in $w.FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition)){ $c=$x.Current; if($c.AutomationId -match '^[0-9]{1,5}$'){ "[$($c.ControlType.ProgrammaticName) $($c.ClassName) $($c.AutomationId) $($c.Name)]" } } }; function one($id,$class){ $x=$w.FindFirst('Descendants',(New-Object Windows.Automation.AndCondition((by $A::AutomationIdProperty $id),(by $A::ClassNameProperty $class)))); if(!$x){ throw ('no ' + $id + ' ' + ((all) -join ' ')) }; $x }; `.replace('%T%', '저장할 폴더를 골라 주세요');
    const press = id => `[void][U.W]::PostMessage([IntPtr](one '${id}' 'Button').Current.NativeWindowHandle,0xF5,[IntPtr]::Zero,[IntPtr]::Zero); for($i=0;$i -lt 30 -and $A::RootElement.FindFirst('Subtree',(by $A::NameProperty $title));$i++){Start-Sleep -Milliseconds 200}; if($i -lt 30){'pressed'}else{'still open ' + ((all) -join ' ')}`;
    const window_ = c => { const f = 'C:\\t\\window.ps1'; fs.writeFileSync(f, '\ufeff' + UIA + c); try { return execFileSync('powershell', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', f], { encoding: 'utf8', timeout: 90000 }).trim(); } catch (e) { return 'ERROR ' + (e.stdout || '') + (e.stderr || e.message).slice(0, 500); } };
    const was = set().also, PICK = 'C:\\t\\고른 폴더 [1]'; fs.mkdirSync(PICK, { recursive: true }); await g.evaluate(() => go('back', 'full')); await wait(1500);
    // The choice is there when the launcher has stored it and is at rest again.
    const settled = also => until(30, async () => { await g.evaluate(() => poll()); const x = await now_(); return !x.busy && set().also === also && (x.also || '') === (also || ''); });
    await g.click('#b-alsos button >> nth=0'); let w = window_(press(2)), r; await settled(was); r = await st(); if (w !== 'pressed') console.log('PICTURE desktop ' + ps(`Add-Type -AssemblyName System.Windows.Forms,System.Drawing; $s=[Windows.Forms.Screen]::PrimaryScreen.Bounds; $b=New-Object Drawing.Bitmap $s.Width,$s.Height; [Drawing.Graphics]::FromImage($b).CopyFromScreen(0,0,0,0,$b.Size); $m=New-Object IO.MemoryStream; $b.Save($m,[Drawing.Imaging.ImageFormat]::Jpeg); [Convert]::ToBase64String($m.ToArray())`)); ok('the window for a folder, closed again', w === 'pressed' && !r.error && set().also === was, [w, r, set().also]);
    await g.click('#b-alsos button >> nth=0'); w = window_(`$e=one '1152' 'Edit'; [void][U.W]::SendMessage([IntPtr]$e.Current.NativeWindowHandle,0xC,[IntPtr]::Zero,'${PICK}'); Start-Sleep -Milliseconds 500; ` + press(1)); await settled(PICK); r = await st(); ok('and with a folder chosen in it', w === 'pressed' && !r.error && set().also === PICK && (await g.textContent('#b-where')).includes(PICK), [w, r, set().also]);
    ok('the launcher ends', await quit());
    // Again and again, the end right after a choice: nine more times.
    for (let i = 2; i <= 10; i++) {
        await on(); await rest(60); const dir = `C:\\t\\고른 폴더 ${i}`, before = set().also; fs.mkdirSync(dir, { recursive: true }); await g.evaluate(() => go('back', 'full')); await wait(500);
        await g.click('#b-alsos button >> nth=0'); const c = window_(press(2)), kept = await settled(before);
        await g.click('#b-alsos button >> nth=0'); const p = window_(`$e=one '1152' 'Edit'; [void][U.W]::SendMessage([IntPtr]$e.Current.NativeWindowHandle,0xC,[IntPtr]::Zero,'${dir}'); Start-Sleep -Milliseconds 500; ` + press(1)), there = await settled(dir), x = await now_(), end = await quit();
        ok(`${i}: closed, chosen, and the launcher ends`, c === 'pressed' && kept && p === 'pressed' && there && end && set().also === dir, [c, kept, p, there, end, x, set().also]);
    }
    ok('no errors', !er.length, er);
};
(async () => {
    b = await chromium.launch({ channel: 'msedge' });
    try {
        console.log('== a new installation, on and off'); await on(); await g.click('#install'); let r = await rest(600); ok('SillyTavern is installed and runs', r.running && await http('127.0.0.1') === 200, r); NEW = set().current; console.log('  version ' + NEW);
        if (PICK_) { console.log('== the window for a folder'); await pick(); throw null; }
        if (BOX) { console.log('== backups that are opened'); await box(); throw null; }
        if (BUTTONS) { console.log('== the buttons of a build for tests'); await buttons(); throw null; }
        for (let i = 0; i < 3; i++) { r = await act('stop'); ok(`off (${r.took})`, !r.running && !r.remains && !r.error && !nodes().length && await http('127.0.0.1') === 0, r); r = await act('start'); ok(`on (${r.took})`, r.running && !r.error && await http('127.0.0.1') === 200, r); }
        for (let i = 1; i < 5; i++) {
            const before = nodes(), fresh = () => g.evaluate(() => call('state', {})); ps(`Stop-Process -Id ${before.join(',')} -Force`); let early = '-';
            const back = await until(90, async () => { const now = nodes(); if (!now.length || now.some(x => before.includes(x))) return false; const s = await fresh(); if (s.busy && early === '-') early = await g.evaluate(() => call('quit', {}).then(() => 'taken', e => e.message)); return s.running && !s.busy; });
            ok(`comes back by itself after it was killed, ${i}`, back, await st()); console.log('  told to end while it was coming back: ' + early); if (i < 4) { ok('  the launcher ends, and SillyTavern with it', await quit()); await on(); if (!(await rest()).running) await act('start'); }
        }
        ok('the launcher ends, and SillyTavern with it', await quit());

        console.log('== other devices: access.js of the project'); change({ autoUpdate: false }); fs.writeFileSync('C:\\t\\edge.cjs', `const p=require(${JSON.stringify(require.resolve('playwright'))}),l=p.chromium.launch.bind(p.chromium);p.chromium.launch=o=>l({...o,channel:'msedge'});`);
        fs.mkdirSync('C:\\t\\access', { recursive: true }); fs.copyFileSync('C:\\t\\wpack\\access.js', __dirname + '\\access.js'); let out = ''; try { out = execFileSync(process.execPath, ['-r', 'C:\\t\\edge.cjs', __dirname + '\\access.js', ROOT, EXE], { encoding: 'utf8', timeout: 400000, env: { ...process.env, STARTER_OUT: 'C:\\t' } }); } catch (e) { out = 'ended badly ' + (e.stdout || '') + (e.stderr || '').slice(0, 600); } fs.rmSync(__dirname + '\\access.js', { force: true });
        console.log(out.trim().split('\n').map(x => '  ' + x.slice(0, 400)).join('\n')); ok('all of it', / 0 bad errors \[\]/.test(out)); ps(`Get-Process STarter -ErrorAction SilentlyContinue | Stop-Process -Force`); await wait(3000);

        console.log('== a program that a plugin has started keeps the output open'); fs.renameSync(app(NEW), app(OLD)); change({ current: OLD, autoUpdate: false, remote: false, badVersion: '', unsure: '', previous: '' });
        const real = read(app(OLD) + '\\server.js'); fs.writeFileSync(app(OLD) + '\\server.js', real + `\nimport('node:child_process').then(c => c.spawn(process.execPath, ['-e', 'setTimeout(() => {}, 6e5)'], { stdio: 'inherit' }));\n`);
        await on(); if (!(r = await rest()).running) r = await act('start'); await wait(1500); ok('both are there', r.running && nodes().length >= 2, [r, nodes()]); r = await act('stop'); ok(`both end (${r.took})`, !r.running && !r.remains && !r.error && !nodes().length, [r, nodes()]); r = await act('start'); ok('on again', r.running, r); await act('stop'); fs.writeFileSync(app(OLD) + '\\server.js', real);

        console.log('== the new version does not run'); chat(); fake(NEW, 'broken'); r = await act('update'); let s = set(); console.log(`  ${r.took} ${r.notice}`);
        ok('it was tried', read('C:\\t\\ran.txt') === 'broken'); ok('the old one runs', r.running && s.current === OLD && s.badVersion === NEW && !s.unsure && !s.undone, [r, s.current, s.badVersion, s.unsure, s.undone]); ok('the chat is as before', read(CHAT) === 'before', read(CHAT)); ok('the files of the broken one are gone, the old ones stay', !has(NEW) && has(OLD)); await act('stop');

        console.log('== the chat cannot be put back: another program holds it'); chat(); fake(NEW, 'slow'); const upd = act('update'); let hold;
        ok('the new version has changed it', await until(120, () => fs.existsSync('C:\\t\\ran.txt'))); hold = spawn('powershell', ['-NoProfile', '-Command', `$f=[IO.File]::Open('${CHAT}','Open','Read','Read'); 'held'; Start-Sleep 600`], { stdio: ['ignore', 'pipe', 'ignore'] }); await new Promise(y => hold.stdout.once('data', y)); fs.writeFileSync('C:\\t\\go.txt', '');
        r = await upd; s = set(); console.log(`  ${r.took} ${r.error || r.shown}`); ok('nothing runs', !r.running && !nodes().length, r); ok('says that the data is not back', /데이터를 되돌리지 못해서/.test(r.error + r.shown), r); ok('it is written down', /update-1\.20\.0/.test(s.undone || '') && s.current === OLD && has(OLD) && has(NEW), s.undone);
        hold.kill(); await wait(500); r = await act('start'); ok('pressed again: still nothing', !r.running && !nodes().length && /모두 되돌리지 못해서/.test(r.error + r.shown), r); await quit();
        await on(); r = await rest(); if (!r.error) r = await act('start'); ok('nor in a new launcher', !r.running && !nodes().length && /모두 되돌리지 못해서/.test(r.error + r.shown), r);
        r = await act('backup-restore', { id: s.undone }); ok('the backup is restored', !set().undone && read(CHAT) === 'before', [r, set().undone, read(CHAT)]); r = await act('start'); ok('and SillyTavern runs again', r.running && set().current === OLD, r); await act('stop');

        console.log('== the new version runs, but launcher.json cannot be written'); chat(); fake(NEW, 'good'); fs.mkdirSync(app('1.19.0'), { recursive: true }); fs.writeFileSync(app('1.19.0') + '\\.ready', ''); await quit(); change({ previous: '1.19.0', autoUpdate: false, unsure: '', badVersion: '' }); await on(); r = await rest(); await act('stop');
        const up2 = act('update'); await until(120, () => fs.existsSync('C:\\t\\ran.txt')); hold = spawn('powershell', ['-NoProfile', '-Command', `$f=[IO.File]::Open('${ROOT}\\launcher.json','Open','Read','Read'); 'held'; Start-Sleep 600`], { stdio: ['ignore', 'pipe', 'ignore'] }); await new Promise(y => hold.stdout.once('data', y)); fs.writeFileSync('C:\\t\\go.txt', '');
        r = await up2; console.log(`  ${r.took} ${r.error || r.shown || r.notice}`); s = set(); ok('says so', /기록을 저장하지 못했어요/.test(r.error + r.shown), r); ok('no files are gone', s.current === OLD && has('1.19.0') && has(OLD) && has(NEW), [s.current, has('1.19.0'), has(OLD), has(NEW)]); hold.kill(); await wait(500); await act('stop');

        console.log('== and an update that works'); await quit(); chat(); change({ current: OLD, previous: '1.19.0', autoUpdate: false }); fs.rmSync('C:\\t\\ran.txt', { force: true }); await on(); await rest(); await act('stop'); r = await act('update'); s = set(); console.log('  ' + r.notice); ok('the new one runs', r.running && s.current === NEW && s.previous === OLD, [r, s.current, s.previous]); ok('only the one before the last is gone', !has('1.19.0') && has(OLD) && has(NEW));
        ok('no errors', !er.length, er);
    } catch (e) { if (e) ok('to the end', false, e.stack.slice(0, 700)); }
    if (bad) { try { console.log(`PICTURE end ` + (await g.screenshot({ type: 'jpeg', quality: 60 })).toString('base64')); } catch {} console.log(read(ROOT + '\\logs\\launcher.log').split('\n').filter(l => /런처/.test(l)).slice(-40).join('\n')); }
    ps(`Get-Process | Where-Object { $_.Path -like 'C:\\t\\*' } | Stop-Process -Force`); console.log(`${n - bad}/${n}`); process.exit(bad ? 1 : 0);
})();
