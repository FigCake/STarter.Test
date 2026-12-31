// page.cjs <st|own> <script> : runs it in the app's page, as if a finger had started it. "st" is SillyTavern, "own" our own page.
const [, , want, js] = process.argv;
(async () => {
    const all = (await (await fetch('http://127.0.0.1:9333/json')).json()).filter(x => x.webSocketDebuggerUrl);
    const st = x => /SillyTavern|CleanUI/i.test(x.title), p = want === 'st' ? all.find(st) : all.find(x => !st(x) && /^http/.test(x.url));
    if (!p) throw Error('no page: ' + all.map(x => x.title + ' ' + x.url.replace(/#.*/, '')).join(', '));
    const w = new WebSocket(p.webSocketDebuggerUrl);
    w.onopen = () => w.send(JSON.stringify({ id: 1, method: 'Runtime.evaluate', params: { expression: js, awaitPromise: true, returnByValue: true, userGesture: true } }));
    w.onmessage = e => { const m = JSON.parse(e.data); if (m.id !== 1) return; const v = m.result.result?.value; console.log(typeof v === 'string' ? v : JSON.stringify(v ?? m.result)); process.exit(); };
})().catch(e => { console.log(String(e)); process.exit(1); });
setTimeout(() => { console.log('slow'); process.exit(1); }, (process.env.SLOW || 40) * 1000);
