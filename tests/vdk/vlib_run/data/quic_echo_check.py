# Runs quic_echo_test (vetra) as a QUIC server against the vetra client and an OpenSSL client, directly and through a UDP relay that loses, reorders and
# changes its source port (a NAT rebinding). usage: python3 quic_echo_check.py <quic_echo_test binary>
import os, random, select, socket, subprocess, sys, tempfile, threading, time

binary = os.path.abspath(sys.argv[1])
here = os.path.dirname(os.path.abspath(__file__))
failures = 0
cases = 0


def ssl(d, *args):
    subprocess.run(["openssl"] + list(args), cwd=d, check=True, capture_output=True)


def free_port():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


class Relay(threading.Thread):
    """client <-> front | back <-> server. loss: fraction dropped; rebind_after: the back socket is replaced after that many datagrams."""

    def __init__(self, server_port, loss=0.0, seed=1, rebind_after=0):
        super().__init__(daemon=True)
        self.server = ("127.0.0.1", server_port)
        self.loss, self.random, self.rebind_after = loss, random.Random(seed), rebind_after
        self.front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.front.bind(("127.0.0.1", 0))
        self.port = self.front.getsockname()[1]
        self.back = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.client, self.count, self.rebound, self.stop = None, 0, 0, False

    def run(self):
        held = []
        while not self.stop:
            ready = select.select([self.front, self.back], [], [], 0.02)[0]
            for s in ready:
                data, source = s.recvfrom(65536)
                if s is self.front:
                    self.client = source
                    self.count += 1
                    if self.rebind_after and self.count == self.rebind_after:
                        self.back.close()
                        self.back = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                        self.rebound += 1
                        ready.clear()
                    out, to = self.back, self.server
                else:
                    out, to = self.front, self.client
                if self.random.random() < self.loss:
                    continue
                if self.loss and not held and self.random.random() < 0.05:
                    held.append((out, data, to))
                    continue
                out.sendto(data, to)
                if held:
                    o, d, t = held.pop()
                    if o.fileno() >= 0:
                        o.sendto(d, t)
                if not ready:
                    break


class Server:
    def __init__(self, d, early):
        self.port = free_port()
        self.log = d + "/server%d.log" % self.port
        self.process = subprocess.Popen([binary, "server", d + "/cert.der", d + "/seed", str(self.port), early], stdout=open(self.log, "w"))
        for _ in range(100):
            if "listening" in open(self.log).read():
                return
            time.sleep(0.05)
        raise SystemExit("the server did not start")

    def lines(self):
        time.sleep(0.3)
        return open(self.log).read().split("\n")

    def stop(self):
        self.process.kill()
        self.process.wait()


def check(name, ok, detail=""):
    global failures, cases
    cases += 1
    if not ok:
        failures += 1
        print("FAIL", name, detail)
    else:
        print("ok  ", name)


def client(d, port, size, streams, rounds, mode):
    try:
        r = subprocess.run([binary, "client", d + "/ca.der", str(port), str(size), str(streams), str(rounds), mode], capture_output=True, text=True, timeout=60)
    except subprocess.TimeoutExpired:
        return 1, "timeout"
    return r.returncode, r.stdout


def rounds_of(out, field):
    return [line.split(field + "=")[1].split()[0] for line in out.split("\n") if line.startswith("round=")]


with tempfile.TemporaryDirectory() as d:
    open(d + "/ext.cnf", "w").write("subjectAltName=DNS:localhost,IP:127.0.0.1\nbasicConstraints=CA:FALSE\nkeyUsage=digitalSignature\nextendedKeyUsage=serverAuth\n")
    ssl(d, "req", "-x509", "-newkey", "ed25519", "-nodes", "-keyout", "cakey.pem", "-out", "ca.pem", "-days", "2", "-subj", "/CN=test ca",
        "-addext", "basicConstraints=critical,CA:TRUE", "-addext", "keyUsage=critical,keyCertSign")
    ssl(d, "req", "-newkey", "ed25519", "-nodes", "-keyout", "key.pem", "-out", "leaf.csr", "-subj", "/CN=localhost")
    ssl(d, "x509", "-req", "-in", "leaf.csr", "-CA", "ca.pem", "-CAkey", "cakey.pem", "-set_serial", "2", "-days", "2", "-extfile", "ext.cnf", "-out", "cert.pem")
    ssl(d, "x509", "-in", "ca.pem", "-outform", "DER", "-out", "ca.der")
    ssl(d, "x509", "-in", "cert.pem", "-outform", "DER", "-out", "cert.der")
    seed = subprocess.run(["openssl", "pkey", "-in", d + "/key.pem", "-outform", "DER"], check=True, capture_output=True).stdout[-32:]
    open(d + "/seed", "wb").write(seed)
    subprocess.run(["cc", "-O2", "-o", d + "/openssl_client", os.path.join(here, "quic_echo_client.c"), "-lssl", "-lcrypto"], check=True)

    server = Server(d, "1")
    for name, size, streams, rounds, mode, resumed, early in (
            ("one stream", 1000, 1, 1, "-", "0", "0"), ("empty stream", 0, 1, 1, "-", "0", "0"), ("large, four streams", 300000, 4, 1, "-", "0", "0"),
            ("more than the connection window", 1500000, 2, 1, "-", "0", "0"), ("resumption", 1000, 2, 3, "-", "011", "000"),
            ("0-RTT", 5000, 3, 3, "e", "011", "022"), ("0-RTT, more than the first flight", 60000, 2, 2, "e", "01", "02"),
            ("migration", 800000, 1, 1, "m", "0", "0"), ("0-RTT then migration", 100000, 2, 2, "em", "01", "02"), ("a session is not offered to another name", 1000, 1, 2, "eo", "00", "00")):
        code, out = client(d, server.port, size, streams, rounds, mode)
        ok = code == 0 and "".join(rounds_of(out, "resumed")) == resumed and "".join(rounds_of(out, "early")) == early
        if "m" in mode:
            ok = ok and set(rounds_of(out, "migrations")) == {"1"} and set(rounds_of(out, "probing")) == {"0"}
        check(name, ok, out)
    log = server.lines()
    check("server saw early streams", any(l.startswith("stream early=1") for l in log))
    check("server saw the migrations", any("migrations=1" in l for l in log if l.startswith("conn")))
    check("no server failures", all(l.endswith("failure=0") for l in log if l.startswith("conn")), str([l for l in log if "failure" in l]))

    for name, size, streams, rounds, resumed in (("openssl client", 1000, 1, 1, "0"), ("openssl client, large", 1000000, 3, 1, "0"),
                                                 ("openssl client, many streams", 100, 60, 1, "0"), ("openssl client, resumption", 2000, 2, 3, "011")):
        r = subprocess.run([d + "/openssl_client", d + "/ca.pem", str(server.port), str(size), str(streams), str(rounds)], capture_output=True, text=True, timeout=90)
        check(name, r.returncode == 0 and "".join(rounds_of(r.stdout, "resumed")) == resumed, r.stdout + r.stderr)

    # another QUIC version is answered with the one spoken here
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.settimeout(3)
    s.sendto(bytes([0xC0, 0x1a, 0x2a, 0x3a, 0x4a, 8]) + b"ABCDEFGH" + bytes([4]) + b"wxyz" + bytes(1200), ("127.0.0.1", server.port))
    try:
        answer = s.recv(2048)
    except socket.timeout:
        answer = b""
    check("version negotiation", answer[1:5] == bytes(4) and answer[5:] == bytes([4]) + b"wxyz" + bytes([8]) + b"ABCDEFGH" + bytes([0, 0, 0, 1]), answer.hex())
    # rubbish is ignored
    for i in range(300):
        first = random.choice((0x40, 0xC0, 0xD0, 0xE0, 0xF0))
        body = bytearray(os.urandom(random.choice((1, 30, 1200))))
        if i % 2 and len(body) > 20:
            body[0:4] = bytes([0, 0, 0, 1])
            body[4] = 8
            body[13] = 0
        s.sendto(bytes([first]) + bytes(body), ("127.0.0.1", server.port))
    code, out = client(d, server.port, 1000, 1, 1, "-")
    check("alive after rubbish", code == 0, out)

    for seed_number in (1, 5, 9):
        relay = Relay(server.port, loss=0.1, seed=seed_number)
        relay.start()
        code, out = client(d, relay.port, 60000, 2, 2, "e")
        check("10%% loss, seed %d" % seed_number, code == 0, out)
        r = subprocess.run([d + "/openssl_client", d + "/ca.pem", str(relay.port), "40000", "2", "1"], capture_output=True, text=True, timeout=90)
        check("10%% loss, openssl client, seed %d" % seed_number, r.returncode == 0, r.stdout)
        relay.stop = True
    relay = Relay(server.port, rebind_after=30)
    relay.start()
    code, out = client(d, relay.port, 500000, 1, 1, "-")
    check("NAT rebinding", code == 0 and relay.rebound == 1, out)
    log = server.lines()
    check("server followed the new address", any("migrations=1" in l for l in log[-6:]), str(log[-6:]))
    relay.stop = True
    server.stop()

    # tickets allow early data, but the server stops accepting it: the data goes again as 1-RTT
    server = Server(d, "2")
    code, out = client(d, server.port, 20000, 2, 3, "e")
    check("0-RTT refused", code == 0 and "".join(rounds_of(out, "early")) == "030" and "".join(rounds_of(out, "resumed")) == "011", out)
    server.stop()

    server = Server(d, "0")
    code, out = client(d, server.port, 1000, 1, 2, "e")
    check("server without 0-RTT", code == 0 and "".join(rounds_of(out, "early")) == "00" and "".join(rounds_of(out, "resumed")) == "01", out)
    server.stop()

print("%d cases, %d failures" % (cases, failures))
sys.exit(1 if failures else 0)
