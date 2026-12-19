# a small etcd v3 JSON gateway on 127.0.0.1:23790 for sd_etcd_test: lease grant, keepalive, revoke, kv txn (create_revision == 0 compare, put with lease, range on failure),
# kv range. Responses follow the shapes of the real gateway (proto3 JSON: int64 as strings, false and zero omitted). Not etcd: no raft, no revisions beyond a counter.
import http.server, socketserver, json, base64, time, threading
lock = threading.Lock(); kv = {}; leases = {}; rev = [1]; nextid = [7587000000000000001]
def hdr(): return {"cluster_id": "1", "member_id": "2", "revision": str(rev[0]), "raft_term": "2"}
def expire():
    now = time.time()
    for lid in [l for l, v in leases.items() if v[0] <= now]:
        for k in [k for k, v in kv.items() if v[1] == lid]: del kv[k]
        del leases[lid]; rev[0] += 1
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def log_message(self, *a): pass
    def do_POST(self):
        n = int(self.headers.get('Content-Length', 0)); req = json.loads(self.rfile.read(n) or b'{}')
        with lock:
            expire(); out = {"header": hdr()}
            if self.path == '/v3/lease/grant':
                ttl = int(req.get('TTL', 0)); lid = str(nextid[0]); nextid[0] += 1
                leases[lid] = [time.time() + ttl, ttl]; out.update({"ID": lid, "TTL": str(ttl)})
            elif self.path == '/v3/lease/keepalive':
                lid = req.get('ID'); l = leases.get(lid)
                if l: l[0] = time.time() + l[1]; out = {"result": {"header": hdr(), "ID": lid, "TTL": str(l[1])}}
                else: out = {"result": {"header": hdr(), "ID": lid}}
            elif self.path == '/v3/lease/revoke':
                lid = req.get('ID')
                for k in [k for k, v in kv.items() if v[1] == lid]: del kv[k]
                leases.pop(lid, None); rev[0] += 1
            elif self.path == '/v3/kv/txn':
                ok = True
                for c in req.get('compare', []):
                    k = base64.b64decode(c['key']); cr = kv[k][2] if k in kv else 0
                    if c['target'] == 'CREATE' and c['result'] == 'EQUAL' and cr != int(c['create_revision']): ok = False
                ops = req.get('success' if ok else 'failure', []); resp = []
                for op in ops:
                    if 'request_put' in op:
                        p = op['request_put']; k = base64.b64decode(p['key']); rev[0] += 1
                        kv[k] = [base64.b64decode(p.get('value', '')), p.get('lease'), rev[0]]; resp.append({"response_put": {"header": hdr()}})
                    if 'request_range' in op:
                        k = base64.b64decode(op['request_range']['key'])
                        resp.append({"response_range": {"header": hdr(), "kvs": [{"key": base64.b64encode(k).decode(), "value": base64.b64encode(kv[k][0]).decode()}] if k in kv else []}})
                if ok: out["succeeded"] = True
                out["responses"] = resp
            elif self.path == '/v3/kv/range':
                k = base64.b64decode(req['key'])
                if k in kv: out.update({"kvs": [{"key": base64.b64encode(k).decode(), "create_revision": str(kv[k][2]), "value": base64.b64encode(kv[k][0]).decode()}], "count": "1"})
            else:
                self.send_response(404); self.send_header('Content-Length', '0'); self.end_headers(); return
        body = json.dumps(out).encode()
        self.send_response(200); self.send_header('Content-Type', 'application/json'); self.send_header('Content-Length', str(len(body))); self.send_header('Connection', 'close'); self.end_headers(); self.wfile.write(body); self.close_connection = True
class S(socketserver.ThreadingTCPServer): allow_reuse_address = True; daemon_threads = True
S(('127.0.0.1', 23790), H).serve_forever()
