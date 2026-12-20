# http_h3_check.py BINARY : the HTTP/3 client against OpenSSL's QUIC (data/http_h3_server.c, compiled here with cc), directly (with and without Retry) and
# through a UDP relay that loses, duplicates and reorders datagrams.
import os, random, select, socket, subprocess, sys, tempfile, threading, heapq, time

here = os.path.dirname(os.path.abspath(__file__))
binary = os.path.abspath(sys.argv[1])

def checksum(data):
    s = 0
    for b in data:
        s = (s * 31 + b) % 1000000007
    return s

def line(body, x="", status=200, tries=1, conns=1):
    return "status=%d len=%d sum=%d x=%s tries=%d conns=%d\n" % (status, len(body), checksum(body), x, tries, conns)

def ssl(d, *args):
    subprocess.run(["openssl"] + list(args), cwd=d, check=True, capture_output=True)

class Relay(threading.Thread):
    def __init__(self, server, loss, seed):
        super().__init__(daemon=True)
        self.server, self.loss, self.random = ("127.0.0.1", server), loss, random.Random(seed)
        self.front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.front.bind(("127.0.0.1", 0))
        self.port = self.front.getsockname()[1]
        self.back, self.peers, self.later, self.order, self.dropped = {}, {}, [], 0, 0

    def forward(self, sock, data, to):
        roll = self.random.random()
        if roll < self.loss:
            self.dropped += 1
            return
        copies = 2 if roll > 1 - self.loss / 2 else 1
        for _ in range(copies):
            if self.random.random() < self.loss * 2:
                self.order += 1
                heapq.heappush(self.later, (time.monotonic() + 0.004, self.order, sock, data, to))
            else:
                sock.sendto(data, to)

    def run(self):
        while True:
            ready = select.select([self.front] + list(self.peers), [], [], 0.002)[0]
            for s in ready:
                data, source = s.recvfrom(65536)
                if s is self.front:
                    if source not in self.back:
                        u = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                        self.back[source], self.peers[u] = u, source
                    self.forward(self.back[source], data, self.server)
                else:
                    self.forward(self.front, data, self.peers[s])
            while self.later and self.later[0][0] <= time.monotonic():
                _, _, sock, data, to = heapq.heappop(self.later)
                sock.sendto(data, to)

with tempfile.TemporaryDirectory() as d:
    open(d + "/ext.cnf", "w").write("subjectAltName=DNS:localhost,IP:127.0.0.1\nbasicConstraints=CA:FALSE\nkeyUsage=digitalSignature\nextendedKeyUsage=serverAuth\n")
    ssl(d, "req", "-x509", "-newkey", "ed25519", "-nodes", "-keyout", "cakey.pem", "-out", "ca.pem", "-days", "2", "-subj", "/CN=test ca",
        "-addext", "basicConstraints=critical,CA:TRUE", "-addext", "keyUsage=critical,keyCertSign")
    ssl(d, "req", "-newkey", "ed25519", "-nodes", "-keyout", "key.pem", "-out", "leaf.csr", "-subj", "/CN=localhost")
    ssl(d, "x509", "-req", "-in", "leaf.csr", "-CA", "ca.pem", "-CAkey", "cakey.pem", "-set_serial", "2", "-days", "2", "-extfile", "ext.cnf", "-out", "cert.pem")
    ssl(d, "x509", "-in", "ca.pem", "-outform", "DER", "-out", "ca.der")
    subprocess.run(["cc", "-O2", "-o", d + "/server", os.path.join(here, "http_h3_server.c"), "-lssl", "-lcrypto"], check=True)
    servers = []
    def start(*extra):
        p = subprocess.Popen([d + "/server", d + "/cert.pem", d + "/key.pem"] + list(extra), stdout=subprocess.PIPE, text=True)
        servers.append(p)
        return int(p.stdout.readline())
    failures, cases = [], 0
    try:
        retry_port, port = start(), start("noretry")
        # the server takes one connection at a time and a CONNECTION_CLOSE can be lost: every lossy case gets a server and a relay of its own
        def lossy():
            relay = Relay(start("noretry"), float(os.environ.get("LOSS", "0.04")), int(os.environ.get("SEED", "7")) + len(servers))
            relay.start()
            return relay.port

        def run(name, kind, url, method="GET", size=0, count=1, want=None, error=None):
            global cases
            if os.environ.get("ONLY", "") not in name:
                return
            cases += 1
            began = time.monotonic()
            try:
                r = subprocess.run([binary, kind, url, d + "/ca.der", method, str(size), str(count)], capture_output=True, text=True, timeout=90)
                got, rc = r.stdout, r.returncode
            except subprocess.TimeoutExpired:
                got, rc = "timeout", -1
            ok = got == want and rc == 0 if error is None else error in got and rc == 1
            if os.environ.get("TIMES"):
                print("%s %.2fs" % (name, time.monotonic() - began), flush=True)
            if not ok:
                failures.append("%s: rc=%d got=%r want=%r" % (name, rc, got[:600], want if error is None else error))

        big = bytes((i * 13 + 5) % 256 for i in range(3000000))
        body = lambda n: bytes((i * 7 + 1) % 256 for i in range(n))
        x = "GET vetra"
        for label, p in (("direct", port), ("retry", retry_port), ("lossy", None)):
            def url(path):
                return "https://localhost:%d%s" % (p if p else lossy(), path)
            def urls(*paths):
                u = url("")
                return ",".join(u + path for path in paths)
            run(label + " get", "fetch", url("/a"), want=line(b"hello /a", x))
            run(label + " reuse", "fetch", urls("/a", "/b?q=1", "/"),
                want=line(b"hello /a", x) + line(b"hello /b?q=1", x) + line(b"hello /", x))
            run(label + " post", "fetch", url("/echo"), method="POST", size=200000, want=line(body(200000), "POST vetra"))
            run(label + " big", "fetch", url("/big"), want=line(big, x))
            run(label + " multi", "multi", url("/m"), count=8, want=line(b"hello /m", x) * 8)
            run(label + " stream", "stream", url("/echo"), method="POST", size=3000000, count=2, want=line(body(3000000), "POST vetra") * 2)
        base = "https://localhost:%d" % port
        run("two connections", "pair", "https://localhost:%d/a,https://localhost:%d/b" % (port, retry_port), count=3,
            want=(line(b"hello /b", x) + line(b"hello /a", x)) * 3)
        run("key update", "fetch", ",".join([base + "/update", base + "/a"]), want=line(big, x) + line(b"hello /a", x))
        run("huffman", "fetch", base + "/huff", want=line(b"huffman", "www.example.com"))
        run("interim", "fetch", base + "/interim", want=line(b"after early hints", x))
        run("trailers", "fetch", base + "/trailers", want=line(b"with trailers", x))
        run("early answer", "fetch", base + "/early-answer", method="POST", size=2000000, want=line(b"refused", "no", status=403))
        run("goaway", "fetch", base + "/goaway", want=line(b"hello /goaway", x, tries=2, conns=2))
        run("reset", "fetch", base + "/reset", method="POST", size=3, error="ERR_HTTP_H2_RST_STREAM")
        run("wrong name", "fetch", "https://127.0.0.2:%d/a" % port, error="error=")
        run("nothing listens", "fetch", "https://127.0.0.1:1/a", error="error=")
        ssl(d, "req", "-x509", "-newkey", "ed25519", "-nodes", "-keyout", "other.key", "-out", "other.pem", "-days", "2", "-subj", "/CN=other ca",
            "-addext", "basicConstraints=critical,CA:TRUE")
        ssl(d, "x509", "-in", "other.pem", "-outform", "DER", "-out", "ca.der")
        run("unknown issuer", "fetch", base + "/a", error="error=")
    finally:
        for p in servers:
            p.kill()
    for f in failures:
        print("FAIL " + f)
    print("http_h3: %d of %d cases ok" % (cases - len(failures), cases))
    sys.exit(1 if failures else 0)
