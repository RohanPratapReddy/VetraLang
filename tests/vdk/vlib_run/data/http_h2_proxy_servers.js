// http_h2_proxy_servers.js DIR : the peers of http_h2_proxy_test on free loopback ports; prints the ports as JSON and logs what the proxies saw.
'use strict';
const http = require('http'), https = require('https'), http2 = require('http2'), net = require('net'), fs = require('fs');
const dir = process.argv[2];
const key = fs.readFileSync(dir + '/key.pem'), cert = fs.readFileSync(dir + '/cert.pem');
const log = (s) => fs.appendFileSync(dir + '/proxy.log', s + '\n');
const big = Buffer.alloc(3000000); for (let i = 0; i < big.length; i++) big[i] = (i * 13 + 5) % 256;

const seen = {};
const count = (key) => (seen[key] = (seen[key] || 0) + 1);
// HTTP/2 and HTTP/1.1 on one port, for the client tests
function both(req, res) {
  const url = new URL(req.url, 'https://x'), path = url.pathname, key = url.search;
  const h2 = req.httpVersion === '2.0';
  if (!h2 && req.socket.dropNext) return req.socket.destroy();
  if (h2) {
    const s = req.stream.session;
    s.first = s.first || req.headers[':authority'];
    if (path === '/misdirect' && s.first !== req.headers[':authority']) { res.writeHead(421); return res.end(); }
    if (path === '/need11') return req.stream.close(13);
    if (path === '/refuse-once' && count('refuse' + key) === 1) return req.stream.close(http2.constants.NGHTTP2_REFUSED_STREAM);
  }
  if (path === '/flaky' && count('flaky' + key) <= 2) { res.writeHead(503, { 'retry-after': '0' }); return res.end('busy'); }
  if (path === '/always503') { count('always' + key); res.writeHead(503, { 'retry-after': '0' }); return res.end('busy'); }
  if (path === '/big') { res.writeHead(200, { 'x-test': req.method }); return res.end(big); }
  if (path === '/early-answer') { res.writeHead(403, { 'x-test': 'no' }); return res.end('refused'); }
  const chunks = [];
  req.on('data', (c) => chunks.push(c));
  req.on('end', () => {
    const body = Buffer.concat(chunks);
    res.writeHead(200, { 'x-test': req.method + ' ' + (req.headers['x-client'] || '-') });
    res.end(body.length ? body : 'hello ' + path);
    // a kept connection that goes away without saying so
    if (path === '/then-drop') req.socket.dropNext = true;
  });
}
function h2handler(stream, headers) {
  const path = headers[':path'];
  stream.on('error', () => {});
  if (path === '/refuse') return stream.close(http2.constants.NGHTTP2_REFUSED_STREAM);
  // GOAWAY with no answer, then the connection closes
  if (path === '/goaway') { stream.session.goaway(2); return setTimeout(() => stream.session.destroy(), 50); }
  // the first stream is answered, later ones are above the last id of the GOAWAY
  if (path === '/goaway-after-first' && stream.id === 1) stream.session.goaway(0, 1);
  if (path === '/early') stream.additionalHeaders({ ':status': 103, 'link': '</a.css>; rel=preload' });
  const chunks = [];
  stream.on('data', (c) => chunks.push(c));
  stream.on('end', () => {
    const body = Buffer.concat(chunks);
    const out = { ':status': 200, 'x-test': headers[':method'] + ' ' + headers.authorization };
    if (path === '/big') { stream.respond(out); return stream.end(big); }
    if (path === '/huge-header') { out['x-huge'] = 'h'.repeat(40000); }
    if (path === '/trailers') {
      stream.respond(out, { waitForTrailers: true });
      stream.on('wantTrailers', () => stream.sendTrailers({ 'x-trailer': ' done' }));
      return stream.end('with trailers');
    }
    stream.respond(out);
    stream.end(body.length ? body : 'hello ' + path);
  });
}
function h1handler(req, res) {
  const chunks = [];
  req.on('data', (c) => chunks.push(c));
  req.on('end', () => {
    const body = Buffer.concat(chunks);
    res.writeHead(200, { 'x-test': req.method + ' ' + req.url });
    res.end(body.length ? body : 'hello ' + req.url);
  });
}
const want = 'Basic ' + Buffer.from('user:p@ss').toString('base64');
function tunnel(name, needAuth) {
  return (req, socket, head) => {
    log(name + ' CONNECT ' + req.url + ' ' + (req.headers['proxy-authorization'] || '-'));
    socket.on('error', () => {});
    if (needAuth && req.headers['proxy-authorization'] !== want) return socket.end('HTTP/1.1 407 Proxy Authentication Required\r\n\r\n');
    const i = req.url.lastIndexOf(':');
    const up = net.connect(+req.url.slice(i + 1), req.url.slice(0, i).replace(/[\[\]]/g, ''), () => {
      socket.write('HTTP/1.1 200 Connection established\r\n\r\n');
      up.write(head); up.pipe(socket); socket.pipe(up);
    });
    up.on('error', () => socket.destroy());
  };
}
function forward(name, needAuth) {
  return (req, res) => {
    log(name + ' ' + req.method + ' ' + req.url + ' ' + (req.headers['proxy-authorization'] || '-'));
    if (needAuth && req.headers['proxy-authorization'] !== want) {
      req.resume();
      return req.on('end', () => { res.writeHead(407, { 'proxy-authenticate': 'Basic realm="x"', 'content-length': '0' }); res.end(); });
    }
    const u = new URL(req.url);
    const headers = Object.assign({}, req.headers); delete headers['proxy-authorization'];
    const up = http.request({ host: u.hostname, port: u.port, path: u.pathname + u.search, method: req.method, headers }, (r) => { res.writeHead(r.statusCode, r.headers); r.pipe(res); });
    up.on('error', () => { res.writeHead(502); res.end(); });
    req.pipe(up);
  };
}
// SOCKS 4, 4a and 5; with `auth`, SOCKS5 wants user / p@ss
function socks(auth) {
  return net.createServer((c) => {
    let buf = Buffer.alloc(0), state = 'start';
    c.on('error', () => {});
    const open = (host, port, reply, fail) => {
      state = 'tunnel';
      c.removeAllListeners('data');
      const up = net.connect(port, host, () => { c.write(reply); up.pipe(c); c.pipe(up); });
      up.on('error', () => c.end(fail));
    };
    c.on('data', (d) => {
      buf = Buffer.concat([buf, d]);
      if (state === 'start' && buf[0] === 4) {
        const nul = buf.indexOf(0, 8); if (nul < 0) return;
        const port = buf.readUInt16BE(2), user = buf.slice(8, nul).toString();
        let host = [...buf.slice(4, 8)].join('.'), kind = 'ip';
        if (buf[4] === 0 && buf[5] === 0 && buf[6] === 0) { const end = buf.indexOf(0, nul + 1); if (end < 0) return; host = buf.slice(nul + 1, end).toString(); kind = 'name'; }
        log('socks4 ' + kind + ' ' + host + ':' + port + ' ' + (user || '-'));
        return open(host, port, Buffer.from([0, 90, 0, 0, 0, 0, 0, 0]), Buffer.from([0, 91, 0, 0, 0, 0, 0, 0]));
      }
      if (state === 'start') {
        if (buf.length < 2 || buf.length < 2 + buf[1]) return;
        const method = auth ? 2 : 0, offered = [...buf.slice(2, 2 + buf[1])];
        buf = buf.slice(2 + buf[1]);
        if (!offered.includes(method)) return c.end(Buffer.from([5, 255]));
        c.write(Buffer.from([5, method])); state = auth ? 'auth' : 'request'; return;
      }
      if (state === 'auth') {
        if (buf.length < 2 || buf.length < 3 + buf[1] || buf.length < 3 + buf[1] + buf[2 + buf[1]]) return;
        const user = buf.slice(2, 2 + buf[1]).toString(), pass = buf.slice(3 + buf[1], 3 + buf[1] + buf[2 + buf[1]]).toString();
        buf = buf.slice(3 + buf[1] + buf[2 + buf[1]]);
        if (user !== 'user' || pass !== 'p@ss') return c.end(Buffer.from([1, 1]));
        c.write(Buffer.from([1, 0])); state = 'request'; return;
      }
      if (state === 'request') {
        if (buf.length < 5) return;
        let host, at, kind;
        if (buf[3] === 1) { host = [...buf.slice(4, 8)].join('.'); at = 8; kind = 'ip'; }
        else if (buf[3] === 3) { host = buf.slice(5, 5 + buf[4]).toString(); at = 5 + buf[4]; kind = 'name'; }
        else { return c.end(Buffer.from([5, 8, 0, 1, 0, 0, 0, 0, 0, 0])); }
        if (buf.length < at + 2) return;
        const port = buf.readUInt16BE(at);
        log('socks5 ' + kind + ' ' + host + ':' + port);
        open(host, port, Buffer.from([5, 0, 0, 1, 127, 0, 0, 1, 0, 0]), Buffer.from([5, 5, 0, 1, 0, 0, 0, 0, 0, 0]));
      }
    });
  });
}

const servers = {
  dual: http2.createSecureServer({ key, cert, allowHTTP1: true }, both),
  plain: http.createServer(both),
  h2c: http2.createServer().on('stream', h2handler),
  h2s: http2.createSecureServer({ key, cert, allowHTTP1: false }).on('stream', h2handler),
  h1: http.createServer(h1handler),
  h1s: https.createServer({ key, cert }, h1handler),
  proxy: http.createServer(forward('http')).on('connect', tunnel('http', false)),
  auth_proxy: http.createServer(forward('auth', true)).on('connect', tunnel('auth', true)),
  tls_proxy: https.createServer({ key, cert, ciphers: 'TLS_CHACHA20_POLY1305_SHA256' }, forward('https')).on('connect', tunnel('https', false)),
  socks: socks(false),
  socks_auth: socks(true),
};
const ports = {};
let left = Object.keys(servers).length;
for (const [name, s] of Object.entries(servers)) s.listen(0, '127.0.0.1', () => { ports[name] = s.address().port; if (--left === 0) console.log(JSON.stringify(ports)); });
