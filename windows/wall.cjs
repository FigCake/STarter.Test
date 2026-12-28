// The launcher itself on a real Windows: "allow the firewall" is pressed, first by somebody whom Windows refuses, then by somebody whom it lets.
// What Windows would ask cannot be clicked here. "No" is a user without rights whom Windows refuses at once (ConsentPromptBehaviorUser 0),
// "yes" is an administrator whom it does not have to ask. For the program both are the same answers as those of the window.
const { chromium } = require('playwright'), { execFileSync, spawn } = require('child_process'), fs = require('fs');
const ROOT = 'C:\\t\\hm', EXE = 'C:\\t\\STarter.exe', wait = ms => new Promise(r => setTimeout(r, ms)); let bad = 0, n = 0;
const ok = (t, v, i = '') => { n++; if (v) console.log('OK   ' + t); else { bad++; console.log('BAD  ' + t, typeof i === 'string' ? i : JSON.stringify(i)); } };
const ps = c => { try { return execFileSync('powershell', ['-NoProfile', '-NonInteractive', '-Command', c], { encoding: 'utf8', timeout: 90000 }).trim(); } catch (e) { return 'ERROR ' + (e.stderr || e.message).slice(0, 600); } };
const rules = () => ps(`(Get-NetFirewallApplicationFilter | Where-Object Program -like 'C:\\t\\*' | Get-NetFirewallRule | ForEach-Object { $a = $_ | Get-NetFirewallAddressFilter; $p = $_ | Get-NetFirewallPortFilter; $f = $_ | Get-NetFirewallApplicationFilter; "$($_.DisplayName) $($_.Action) $($_.Profile) port=$($p.LocalPort) from=$($a.RemoteAddress) $($f.Program)" }) -join [char]10`);
const network = () => ps(`(Get-NetConnectionProfile | ForEach-Object { "$($_.InterfaceIndex) $($_.NetworkCategory)" }) -join ', '`);
const off = async () => { ps(`Get-Process | Where-Object { $_.Path -like 'C:\\t\\*' } | Stop-Process -Force`); await wait(2000); };
const on = async who => {
    fs.rmSync(ROOT + '\\panel.json', { force: true });
    if (who) console.log(ps(`$c = New-Object System.Management.Automation.PSCredential('${who}', (ConvertTo-SecureString $env:GUEST_PASS -AsPlainText -Force)); Start-Process -FilePath '${EXE}' -ArgumentList '-root','${ROOT}','-window=false' -WorkingDirectory 'C:\\t' -Credential $c`));
    else spawn(EXE, ['-root', ROOT, '-window=false'], { stdio: 'ignore', detached: true }).unref();
    for (let i = 0; i < 300 && !fs.existsSync(ROOT + '\\panel.json'); i++) await wait(100);
    const p = JSON.parse(fs.readFileSync(ROOT + '\\panel.json')); return `http://${p.Host}/#${p.Token}`;
};
(async () => {
    const b = await chromium.launch({ channel: 'msedge' }), er = [];
    const open = async u => { const g = await b.newPage({ viewport: { width: 900, height: 760 }, locale: 'ko-KR' }); g.on('pageerror', e => er.push(e.message)); await g.goto(u); await wait(1200); return g; };
    const shot = async (g, x) => console.log(`PICTURE ${x} ` + (await g.screenshot({ type: 'jpeg', quality: 60 })).toString('base64'));
    const words = g => g.evaluate(() => ['err', 'note', 'p-fw'].map(i => document.getElementById(i)).filter(e => e && e.checkVisibility()).map(e => e.id + ': ' + e.textContent.trim()).join(' | '));
    const press = async (g, home) => { // the button, and the question about the network when there is one
        await g.click('nav [data-t=phone]'); await wait(500); ok('the button is there', await g.locator('#p-fw').isVisible(), await words(g)); const t = Date.now(); await g.click('#p-fw');
        for (let i = 0; i < 400; i++) { await wait(250); if (await g.locator('#ask').evaluate(e => e.open)) { console.log('  it asks: ' + (await g.textContent('#ask')).replace(/\s+/g, ' ').trim().slice(0, 160)); await shot(g, 'ask'); await g.click('#ask-ok'); home.asked = true; } else if (i > 7 && (home.asked || i > 80) && !await g.evaluate(() => S.busy) && (/err: |허용했어요/.test(await words(g)) || !await g.locator('#p-fw').isVisible())) break; } await wait(300);
        console.log(`  after ${((Date.now() - t) / 1000).toFixed(1)} s: ` + await words(g)); };
    try {
        console.log('network: ' + network()); ok('no rules before', rules() === '', rules());
        let g = await open(await on('guest1')); console.log('runs as ' + ps(`(Get-Process STarter -IncludeUserName).UserName`));
        await g.click('label:has(#s-remote)'); await wait(300); await g.fill('#s-pass', 'open-sesame-1'); await g.click('#install'); const t = Date.now();
        for (let i = 0; i < 1200 && !await g.evaluate(() => S.running && !S.busy); i++) await wait(500);
        ok(`SillyTavern is installed and runs (${Math.round((Date.now() - t) / 1000)} s)`, await g.evaluate(() => S.running), await words(g)); await shot(g, 'installed');
        console.log('== Windows says no'); const no = {}; await press(g, no); let w = await words(g); await shot(g, 'no');
        ok('says that it was not allowed', /허용하지 않았어요/.test(w), w); ok('the button stays', await g.locator('#p-fw').isVisible()); ok('does not count as open', !await g.evaluate(() => S.wall)); ok('no rules', rules() === '', rules());
        await g.close(); await off();
        console.log('== Windows says yes'); g = await open(await on('')); console.log('runs as ' + ps(`(Get-Process STarter -IncludeUserName).UserName`));
        for (let i = 0; i < 240 && !await g.evaluate(() => S.running && !S.busy); i++) await wait(500);
        // The password belongs to the Windows account that set it, so for this one others are kept out again.
        await g.click('nav [data-t=phone]'); await wait(500); if (await g.locator('#p-pass').isVisible()) { console.log('  another account: ' + await words(g)); await g.fill('#p-pass', 'open-sesame-1'); await g.click('#p-set'); for (let i = 0; i < 240; i++) { await wait(500); if (await g.evaluate(() => S.running && S.remote && !S.busy)) break; } }
        const yes = {}; await press(g, yes); w = await words(g); await shot(g, 'yes'); const r = rules(); console.log(r); console.log('network: ' + network());
        ok('says that it is allowed', /방화벽을 허용했어요/.test(w), w); ok('the button is gone', !await g.locator('#p-fw').isVisible()); ok('counts as open', await g.evaluate(() => S.wall));
        ok('rules for the same network and for Tailscale', /LocalSubnet/i.test(r) && /100\.64/.test(r) && !/Public/.test(r), r); ok('the network is no public one any more', !/Public/.test(network()), network());
        await g.reload(); await wait(1500); await g.click('nav [data-t=phone]'); await wait(500); ok('also after opening the window again', !await g.locator('#p-fw').isVisible());
        ok('no errors', !er.length, er);
    } catch (e) { ok('to the end', false, e.message); }
    await b.close(); await off(); for (const f of fs.readdirSync(ROOT).filter(f => /log/i.test(f) && fs.statSync(ROOT + '\\' + f).isFile())) console.log(`== ${f}\n` + fs.readFileSync(ROOT + '\\' + f, 'utf8').slice(-2500));
    console.log(`${n - bad}/${n}`); process.exit(bad ? 1 : 0);
})();
