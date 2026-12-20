# http_h3_check.py BINARY : the HTTP/3 client against OpenSSL's QUIC (data/http_h3_server.c, compiled here with cc), directly (with and without Retry) and
# through a UDP relay that loses, duplicates and reorders datagrams.
import base64, http.server, os, random, select, socket, socketserver, ssl as tls, struct, subprocess, sys, tempfile, threading, heapq, time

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

# ---- an HTTPS (TCP) server of the same host that announces the QUIC server, and proxies that carry UDP
alternatives = {}

class Origin(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def log_message(self, *a):
        pass
    def do_GET(self):
        body = ("tcp " + self.path).encode()
        self.send_response(200)
        value = alternatives.get(self.path.split("/")[1].split("?")[0])
        if value:
            self.send_header("Alt-Svc", value)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

class Quiet(socketserver.ThreadingMixIn, socketserver.TCPServer):
    daemon_threads = allow_reuse_address = True
    context = None
    def get_request(self):
        sock, addr = super().get_request()
        if self.context:
            sock = self.context.wrap_socket(sock, server_side=True, do_handshake_on_connect=False)
        return sock, addr
    def handle_error(self, request, client_address):
        pass

def serve(handler, context=None):
    server = Quiet(("127.0.0.1", 0), handler)
    server.context = context
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server.server_address[1]

used = []

def exact(sock, n):
    out = b""
    while len(out) < n:
        part = sock.recv(n - len(out))
        if not part:
            raise ConnectionError
        out += part
    return out

class Socks(socketserver.BaseRequestHandler):
    def handle(self):
        s = self.request
        methods = exact(s, exact(s, 2)[1])
        if 2 in methods:
            s.sendall(b"\x05\x02")
            user = exact(s, exact(s, 2)[1])
            password = exact(s, exact(s, 1)[0])
            ok = (user, password) == (b"ann", b"secret")
            s.sendall(b"\x01" + bytes([0 if ok else 1]))
            if not ok:
                return
        else:
            s.sendall(b"\x05\x00")
        head = exact(s, 4)
        exact(s, {1: 4, 4: 16}[head[3]] + 2)
        if head[1] != 3:
            s.sendall(b"\x05\x07\x00\x01" + bytes(6))
            return
        front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        front.bind(("127.0.0.1", 0))
        back = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.sendall(b"\x05\x00\x00\x01" + bytes(4) + struct.pack(">H", front.getsockname()[1]))
        client = None
        while True:
            # datagrams first: the last one before the TCP connection closes still goes out
            for r in sorted(select.select([s, front, back], [], [], 30)[0] or [s], key=lambda r: r is s):
                if r is s:
                    return
                data, source = r.recvfrom(65536)
                if r is front:
                    client = source
                    if data[3] == 1:
                        host, rest = socket.inet_ntoa(data[4:8]), data[8:]
                    else:
                        host, rest = data[5:5 + data[4]].decode(), data[5 + data[4]:]
                    used.append("socks %s %s" % ("ip" if data[3] == 1 else "name", host))
                    back.sendto(rest[2:], (host, struct.unpack(">H", rest[:2])[0]))
                else:
                    front.sendto(b"\x00\x00\x00\x01" + socket.inet_aton(source[0]) + struct.pack(">H", source[1]) + data, client)

def number(data, at):
    size = 1 << (data[at] >> 6)
    if at + size > len(data):
        raise IndexError
    return int.from_bytes(data[at:at + size], "big") & ((1 << (8 * size - 2)) - 1), at + size

def encode(v):
    return bytes([v]) if v < 64 else struct.pack(">H", 0x4000 | v)

class ConnectUdp(socketserver.BaseRequestHandler):
    need_auth = False
    def handle(self):
        s = self.request
        head = b""
        while b"\r\n\r\n" not in head:
            part = s.recv(4096)
            if not part:
                return
            head += part
        head, buffered = head.split(b"\r\n\r\n", 1)
        lines = head.decode().split("\r\n")
        fields = dict((l.split(":", 1)[0].lower(), l.split(":", 1)[1].strip()) for l in lines[1:])
        if self.need_auth and fields.get("proxy-authorization") != "Basic " + base64.b64encode(b"ann:secret").decode():
            s.sendall(b"HTTP/1.1 407 Proxy Authentication Required\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
            return
        path = lines[0].split()[1].split("/.well-known/masque/udp/")[1].split("/")
        if fields.get("upgrade") != "connect-udp" or len(path) != 3:
            s.sendall(b"HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\n\r\n")
            return
        target = (path[0].replace("%3A", ":"), int(path[1]))
        used.append("connect-udp %s" % target[0])
        udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        udp.connect(target)
        # the first reply comes with a capsule of an unknown type, which the client has to pass over
        s.sendall(b"HTTP/1.1 101 Switching Protocols\r\nConnection: Upgrade\r\nUpgrade: connect-udp\r\nCapsule-Protocol: ?1\r\n\r\n" + encode(33) + encode(5000) + bytes(5000))
        while True:
            try:
                while True:
                    kind, at = number(buffered, 0)
                    size, at = number(buffered, at)
                    if at + size > len(buffered):
                        break
                    if kind == 0 and buffered[at] == 0:
                        udp.send(buffered[at + 1:at + size])
                    buffered = buffered[at + size:]
            except IndexError:
                pass
            if not (hasattr(s, "pending") and s.pending()):
                ready = select.select([s, udp], [], [], 30)[0]
                if not ready:
                    return
                if udp in ready:
                    data = udp.recv(65536)
                    try:
                        s.sendall(b"\x00" + encode(len(data) + 1) + b"\x00" + data)
                    except OSError:
                        # the client has gone; what it sent before going still has to reach the server
                        pass
                if s not in ready:
                    continue
            part = s.recv(65536)
            if not part:
                return
            buffered += part

class ConnectUdpAuth(ConnectUdp):
    need_auth = True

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
        context = tls.SSLContext(tls.PROTOCOL_TLS_SERVER)
        context.load_cert_chain(d + "/cert.pem", d + "/key.pem")
        web = serve(Origin, context)
        closed = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        closed.bind(("127.0.0.1", 0))
        alternatives.update({"alt": 'h3=":%d"; ma=60' % port, "dead": 'h3=":%d"' % closed.getsockname()[1], "other": 'h2=":1", h3-29=":2"',
                             "gone": "clear"})
        closed.close()
        w = "https://localhost:%d" % web
        def tcp(path, conns=1):
            return "status=200 len=%d sum=%d x= v=11 conns=%d\n" % (len(path) + 4, checksum(b"tcp " + path.encode()), conns)
        def quic(path, conns=2, text=x):
            return "status=200 len=%d sum=%d x=%s v=3 conns=%d\n" % (len(path) + 6, checksum(b"hello " + path.encode()), text, conns)
        run("alt-svc", "client", ",".join([w + "/alt/a", w + "/alt/b", w + "/alt/c"]), want=tcp("/alt/a") + quic("/alt/b") + quic("/alt/c"))
        run("alt-svc off", "never", ",".join([w + "/alt/a", w + "/alt/b"]), want=tcp("/alt/a") + tcp("/alt/b"))
        run("alt-svc unreachable", "client", ",".join([w + "/dead/a", w + "/dead/b", w + "/dead/c"]), want=tcp("/dead/a") + tcp("/dead/b", 2) + tcp("/dead/c", 2))
        run("alt-svc other protocols", "client", ",".join([w + "/other/a", w + "/other/b"]), want=tcp("/other/a") + tcp("/other/b"))
        run("h3 forced", "always", base + "/a", want=quic("/a", 1))
        run("h3 forced, nothing there", "always", w + "/alt/a", error="error=")
        run("priority", "upload", base + "/priority", method="POST", size=3, want=base + "/priorityheader=u=5 update=this:u=1, i\n")
        socks = serve(Socks)
        plain, secure, signed = serve(ConnectUdp), serve(ConnectUdp, context), serve(ConnectUdpAuth)
        for label, proxy, seen in (("socks5", "socks5://127.0.0.1:%d" % socks, "socks ip 127.0.0.1"), ("socks5h", "socks5h://ann:secret@127.0.0.1:%d" % socks, "socks name localhost"),
                                   ("connect-udp", "http://127.0.0.1:%d" % plain, "connect-udp localhost"), ("connect-udp tls", "https://localhost:%d" % secure, "connect-udp localhost"),
                                   ("connect-udp sign-in", "http://ann:secret@127.0.0.1:%d" % signed, "connect-udp localhost")):
            for name, path, size, method, want in (("get", "/a", 0, "GET", quic("/a", 1)), ("big", "/big", 0, "GET", "status=200 len=%d sum=%d x=%s v=3 conns=1\n" % (len(big), checksum(big), x)),
                                                   ("post", "/echo", 300000, "POST", "status=200 len=300000 sum=%d x=POST vetra v=3 conns=1\n" % checksum(body(300000)))):
                before = len(used)
                cases += 1
                r = subprocess.run([binary, "always", base + path, d + "/ca.der", method, str(size), "1", proxy], capture_output=True, text=True, timeout=90)
                if r.stdout != want or r.returncode != 0 or seen not in used[before:]:
                    failures.append("%s %s: rc=%d got=%r used=%r" % (label, name, r.returncode, r.stdout[:300], used[before:][:2]))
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
