# an HTTP/1.1 origin for sd_cdn_test on 127.0.0.1:18080; /hits tells how many requests each path got.  usage: python3 -I mock_http.py
import http.server, socketserver, threading
hits = {}
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def log_message(self, *a): pass
    def send(self, code, body=b'', headers=()):
        self.send_response(code)
        for k, v in headers: self.send_header(k, v)
        if code != 304: self.send_header('Content-Length', str(len(body)))
        self.send_header('Connection', 'close')
        self.end_headers()
        if code != 304: self.wfile.write(body)
        self.close_connection = True
    def do_GET(self):
        p = self.path; hits[p] = hits.get(p, 0) + 1
        if p == '/a': self.send(200, b'hello', [('ETag', '"v1"'), ('Cache-Control', 'max-age=60')])
        elif p == '/etag':
            if self.headers.get('If-None-Match') == '"e1"': self.send(304, b'', [('ETag', '"e1"'), ('Cache-Control', 'max-age=10')])
            else: self.send(200, b'etag body', [('ETag', '"e1"'), ('Cache-Control', 'max-age=10')])
        elif p == '/nostore': self.send(200, b'private', [('Cache-Control', 'no-store')])
        elif p == '/big': self.send(200, b'x' * 5000, [('Cache-Control', 'max-age=100')])
        elif p == '/chunked':
            self.send_response(200); self.send_header('Transfer-Encoding', 'chunked'); self.send_header('Cache-Control', 'max-age=5'); self.send_header('Connection', 'close'); self.end_headers()
            for part in (b'abc', b'defgh', b'i' * 300): self.wfile.write(b'%x\r\n' % len(part) + part + b'\r\n')
            self.wfile.write(b'0\r\n\r\n'); self.close_connection = True
        elif p == '/flaky':
            if hits[p] == 1: self.send(200, b'v1', [('Cache-Control', 'max-age=1'), ('ETag', '"f"')])
            else: self.send(503, b'down')
        elif p == '/hits': self.send(200, ','.join('%s=%d' % kv for kv in sorted(hits.items())).encode(), [('Cache-Control', 'no-store')])
        else: self.send(404, b'nope')
class S(socketserver.ThreadingTCPServer): allow_reuse_address = True; daemon_threads = True
S(('127.0.0.1', 18080), H).serve_forever()
