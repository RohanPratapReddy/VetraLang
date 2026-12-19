# a NATS server subset for sd_broker_test on 127.0.0.1:14222: INFO, CONNECT, PING/PONG, SUB (with queue groups, exact subjects and a trailing > wildcard), UNSUB, PUB with fan out,
# and a JetStream style responder: a PUB with a reply subject to "orders.<n>" is answered {"stream":"orders","seq":N}, and one to "broken.*" with {"error":{...}}.
# It follows the text protocol of nats-server; it is not nats-server.
import socketserver, threading, json
lock = threading.Lock(); subs = []; seq = [0]
class H(socketserver.StreamRequestHandler):
    def handle(self):
        self.wfile.write(b'INFO {"server_id":"mock","version":"2.10.0","proto":1,"max_payload":1048576}\r\n')
        mine = []
        try:
            while True:
                line = self.rfile.readline()
                if not line: break
                parts = line.decode().strip().split(' ')
                op = parts[0].upper()
                if op == 'CONNECT': pass
                elif op == 'PING': self.send(b'PONG\r\n')
                elif op == 'PONG': pass
                elif op == 'SUB':
                    subject = parts[1]; queue = parts[2] if len(parts) == 4 else ''; sid = parts[-1]
                    s = (self, subject, sid, queue); mine.append(s)
                    with lock: subs.append(s)
                elif op == 'UNSUB':
                    with lock:
                        for s in [s for s in subs if s[0] is self and s[2] == parts[1]]: subs.remove(s)
                elif op == 'PUB':
                    n = int(parts[-1]); reply = parts[2] if len(parts) == 4 else ''
                    data = self.rfile.read(n + 2)[:n]
                    self.route(parts[1], reply, data)
        finally:
            with lock:
                for s in mine:
                    if s in subs: subs.remove(s)
    def send(self, b):
        with lock: self.wfile.write(b); self.wfile.flush()
    def route(self, subject, reply, data):
        if reply and subject.startswith('orders.'):
            seq[0] += 1; ans = json.dumps({"stream": "orders", "seq": seq[0]}).encode()
            self.deliver(reply, '', ans); return
        if reply and subject.startswith('broken.'):
            self.deliver(reply, '', json.dumps({"error": {"code": 503, "description": "no stream"}}).encode()); return
        self.deliver(subject, reply, data)
    def deliver(self, subject, reply, data):
        groups = {}
        with lock: targets = [s for s in subs if s[1] == subject or (s[1].endswith('>') and subject.startswith(s[1][:-1]))]
        for t in targets:
            if t[3]: groups.setdefault(t[3], []).append(t)
            else: self.push(t, subject, reply, data)
        for g in groups.values(): self.push(g[0], subject, reply, data)
    def push(self, t, subject, reply, data):
        hdr = ('MSG %s %s %s%d\r\n' % (subject, t[2], (reply + ' ') if reply else '', len(data))).encode()
        t[0].send(hdr + data + b'\r\n')
class S(socketserver.ThreadingTCPServer): allow_reuse_address = True; daemon_threads = True
S(('127.0.0.1', 14222), H).serve_forever()
