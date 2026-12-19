# net_resolver_check.py BINARY : a DNS server on loopback (UDP and TCP) for net_resolver_test.
import socket, struct, subprocess, sys, threading

binary = sys.argv[1]

def name(n):
    return b"".join(bytes([len(p)]) + p.encode() for p in n.split(".")) + b"\0"

A = lambda n, ip: name(n) + struct.pack(">HHIH", 1, 1, 60, 4) + socket.inet_aton(ip)
AAAA = lambda n, ip: name(n) + struct.pack(">HHIH", 28, 1, 60, 16) + socket.inet_pton(socket.AF_INET6, ip)
CNAME = lambda n, t: name(n) + struct.pack(">HHIH", 5, 1, 60, len(name(t))) + name(t)
ZONE = {
    "plain.test": ([A("plain.test", "192.0.2.1"), A("plain.test", "192.0.2.2")], [AAAA("plain.test", "2001:db8::1")]),
    "alias.test": ([CNAME("alias.test", "mid.test"), CNAME("mid.test", "end.test"), A("end.test", "192.0.2.9"), A("other.test", "192.0.2.66")],
                   [CNAME("alias.test", "mid.test"), CNAME("mid.test", "end.test")]),
    "big.test": ([A("big.test", "192.0.2.7")], []),
    "spoof.test": ([A("spoof.test", "192.0.2.5")], []),
    "both.test": ([A("both.test", "127.0.0.1")], [AAAA("both.test", "::1")]),
    "hole.test": ([A("hole.test", "10.255.255.1"), A("hole.test", "127.0.0.1")], []),
    "none.test": ([], []),
}

def answer(query, tcp):
    qid = query[:2]
    end = query.index(b"\0", 12)
    labels, i = [], 12
    while query[i]:
        labels.append(query[i + 1:i + 1 + query[i]].decode())
        i += 1 + query[i]
    qname, qtype = ".".join(labels).lower(), struct.unpack(">H", query[end + 1:end + 3])[0]
    question = query[12:end + 5]
    if qname not in ZONE:
        return qid + struct.pack(">HHHHH", 0x8183, 1, 0, 0, 0) + question
    if qname == "big.test" and not tcp:
        return qid + struct.pack(">HHHHH", 0x8380, 1, 0, 0, 0) + question
    records = ZONE[qname][0 if qtype == 1 else 1]
    return qid + struct.pack(">HHHHH", 0x8180, 1, len(records), 0, 0) + question + b"".join(records)

udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
udp.bind(("127.0.0.1", 0))
port = udp.getsockname()[1]
tcp = socket.socket()
tcp.bind(("127.0.0.1", port))
tcp.listen()

def serve_udp():
    while True:
        query, peer = udp.recvfrom(4096)
        reply = answer(query, False)
        if b"spoof" in query:
            udp.sendto(bytes([reply[0] ^ 1]) + reply[1:-1] + b"\x63", peer)
        udp.sendto(reply, peer)

def serve_tcp():
    while True:
        c, _ = tcp.accept()
        with c:
            size = struct.unpack(">H", c.recv(2))[0]
            reply = answer(c.recv(size), True)
            c.sendall(struct.pack(">H", len(reply)) + reply)

threading.Thread(target=serve_udp, daemon=True).start()
threading.Thread(target=serve_tcp, daemon=True).start()

web = socket.socket()
web.bind(("127.0.0.1", 0))
web.listen()
webport = web.getsockname()[1]

cases = [
    (["plain.test"], "2001:db8::1 192.0.2.1 192.0.2.2"),
    (["PLAIN.test"], "2001:db8::1 192.0.2.1 192.0.2.2"),
    (["alias.test"], "192.0.2.9"),
    (["big.test"], "192.0.2.7"),
    (["spoof.test"], "192.0.2.5"),
    (["missing.test"], "error "),
    (["none.test"], "error "),
    (["192.0.2.200"], "192.0.2.200"),
    (["localhost"], "127.0.0.1"),
    (["both.test", str(webport)], "connected 127.0.0.1 fast=1"),
    (["hole.test", str(webport)], "connected 127.0.0.1 fast=1"),
    (["both.test", "1"], "error "),
]
failures = 0
for args, want in cases:
    got = subprocess.run([binary, str(port)] + args, capture_output=True, text=True, timeout=60).stdout.strip()
    if not (got.startswith(want) if want == "error " else got == want):
        failures += 1
        print("FAIL", args, "got", repr(got), "want", repr(want))
print("net_resolver: %d of %d cases ok" % (len(cases) - failures, len(cases)))
sys.exit(1 if failures else 0)
