// targets.cjs : every page and worker that can be asked, and whether it answers
(async () => {
    const all = await (await fetch('http://127.0.0.1:9333/json')).json();
    for (const x of all) {
        const say = await new Promise(done => {
            const t = Date.now(), w = new WebSocket(x.webSocketDebuggerUrl); setTimeout(() => { w.close(); done('no answer'); }, 5000);
            w.onopen = () => w.send(JSON.stringify({ id: 1, method: 'Runtime.evaluate', params: { expression: 'String(self.document?.visibilityState)+" "+String(self.document?.readyState)', returnByValue: true } }));
            w.onmessage = e => { const m = JSON.parse(e.data); if (m.id === 1) done(m.result?.result?.value + ' after ' + (Date.now() - t) + ' ms'); }; w.onerror = () => done('refused');
        });
        console.log('  target', x.type, JSON.stringify(x.title), x.url.replace(/[?#].*/, ''), say);
    }
    process.exit();
})().catch(e => { console.log('  targets: ' + e); process.exit(1); });
