// stands in for an AI service: a short answer, or one of 30 seconds
require('node:http').createServer((q, r) => { let b = ''; q.on('data', d => b += d).on('end', () => {
    console.log(q.method, q.url);
    if (q.url.endsWith('/models')) return r.setHeader('content-type', 'application/json').end('{"object":"list","data":[{"id":"test","object":"model"}]}');
    const j = JSON.parse(b || '{}'), n = b.includes('"long"') ? 30 : 3; let i = 0;
    if (!j.stream) return r.setHeader('content-type', 'application/json').end(JSON.stringify({ choices: [{ message: { role: 'assistant', content: 'hello there' } }] }));
    r.writeHead(200, { 'content-type': 'text/event-stream' });
    const t = setInterval(() => { if (i++ < n) return r.write('data: ' + JSON.stringify({ choices: [{ index: 0, delta: { content: 'part ' + i + '. ' } }] }) + '\n\n'); clearInterval(t); console.log('answered', n); r.end('data: [DONE]\n\n'); }, 1000);
    r.on('close', () => { if (i <= n) console.log('cut at', i); clearInterval(t); });
}); }).listen(8000, () => console.log('on'));
