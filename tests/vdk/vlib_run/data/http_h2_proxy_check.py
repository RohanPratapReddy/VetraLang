# http_h2_proxy_check.py BINARY : HTTP/1.1 and HTTP/2, directly and through every kind of proxy, against node's servers (data/http_h2_proxy_servers.js).
import json, os, subprocess, sys, tempfile

here = os.path.dirname(os.path.abspath(__file__))
binary = os.path.abspath(sys.argv[1])

def checksum(data):
    s = 0
    for b in data:
        s = (s * 31 + b) % 1000000007
    return s

def cline(body, x="", v=2, tries=1, conns=1, joins=0, status=200):
    return "status=%d len=%d sum=%d x=%s v=%d tries=%d conns=%d joins=%d\n" % (status, len(body), checksum(body), x, v, tries, conns, joins)

def line(body, x=""):
    return "status=200 len=%d sum=%d x=%s\n" % (len(body), checksum(body), x)

def ssl(d, *args):
    subprocess.run(["openssl"] + list(args), cwd=d, check=True, capture_output=True)

with tempfile.TemporaryDirectory() as d:
    open(d + "/ext.cnf", "w").write("subjectAltName=DNS:localhost,IP:127.0.0.1\nbasicConstraints=CA:FALSE\nkeyUsage=digitalSignature\nextendedKeyUsage=serverAuth\n")
    ssl(d, "req", "-x509", "-newkey", "ed25519", "-nodes", "-keyout", "cakey.pem", "-out", "ca.pem", "-days", "2", "-subj", "/CN=test ca",
        "-addext", "basicConstraints=critical,CA:TRUE", "-addext", "keyUsage=critical,keyCertSign")
    ssl(d, "req", "-newkey", "ed25519", "-nodes", "-keyout", "key.pem", "-out", "leaf.csr", "-subj", "/CN=localhost")
    ssl(d, "x509", "-req", "-in", "leaf.csr", "-CA", "ca.pem", "-CAkey", "cakey.pem", "-set_serial", "2", "-days", "2", "-extfile", "ext.cnf", "-out", "cert.pem")
    ssl(d, "x509", "-in", "ca.pem", "-outform", "DER", "-out", "ca.der")
    node = subprocess.Popen(["node", os.path.join(here, "http_h2_proxy_servers.js"), d], stdout=subprocess.PIPE, text=True)
    failures = []
    cases = 0
    try:
        port = json.loads(node.stdout.readline())

        def run(name, kind, url, proxy="-", method="GET", size=0, count=1, want=None, error=None, env=None, log=None):
            global cases
            if os.environ.get("ONLY", "") not in name:
                return
            cases += 1
            open(d + "/proxy.log", "w").close()
            environment = {k: v for k, v in os.environ.items() if "proxy" not in k.lower()}
            environment.update(env or {})
            try:
                r = subprocess.run([binary, kind, url, proxy, d + "/ca.der", method, str(size), str(count)], capture_output=True, text=True, timeout=60, env=environment)
                got, rc = r.stdout, r.returncode
            except subprocess.TimeoutExpired:
                got, rc = "timeout", -1
            seen = open(d + "/proxy.log").read()
            ok = got == want and rc == 0 if error is None else error in got and rc == 1
            if ok and log is not None:
                ok = seen == "" if log == "" else log in seen
            if not ok:
                failures.append("%s: rc=%d got=%r want=%r log=%r" % (name, rc, got, want if error is None else error, seen))

        big = bytes((i * 13 + 5) % 256 for i in range(3000000))
        body = bytes((i * 7 + 1) % 256 for i in range(200000))
        auth = "Bearer secret-token"
        h2c, h2s = "http://127.0.0.1:%d" % port["h2c"], "https://localhost:%d" % port["h2s"]
        for label, base in (("h2c", h2c), ("h2 tls", h2s)):
            run(label + " get", "h2", base + "/a", want=line(b"hello /a", "GET " + auth))
            run(label + " multiplex", "h2", base + "/m", count=8, want=line(b"hello /m", "GET " + auth) * 8)
            run(label + " post", "h2", base + "/echo", method="POST", size=200000, want=line(body, "POST " + auth))
            run(label + " parallel posts", "h2", base + "/echo", method="POST", size=200000, count=4, want=line(body, "POST " + auth) * 4)
            run(label + " big", "h2", base + "/big", count=3, want=line(big, "GET " + auth) * 3)
            run(label + " continuation", "h2", base + "/huge-header", want=line(b"hello /huge-header", "GET " + auth))
            run(label + " trailers", "h2", base + "/trailers", want=line(b"with trailers", "GET " + auth + " done"))
            run(label + " early hints", "h2", base + "/early", want=line(b"hello /early", "GET " + auth))
            run(label + " refused", "h2", base + "/refuse", error="retry")
            run(label + " goaway", "h2", base + "/goaway", error="ERR_HTTP_H2_GOAWAY")
            run(label + " goaway after first", "h2", base + "/goaway-after-first", count=2, error=" retry")
        run("alpn refused", "h2", "https://localhost:%d/a" % port["h1s"], error="ERR_")

        h1, h1s = "http://127.0.0.1:%d" % port["h1"], "https://localhost:%d" % port["h1s"]
        run("h1", "h1", h1 + "/p?q=1", want=line(b"hello /p?q=1", "GET /p?q=1"))
        run("h1 tls", "h1", h1s + "/s", count=3, want=line(b"hello /s", "GET /s") * 3)
        run("h1 post", "h1", h1 + "/echo", method="POST", size=200000, want=line(body, "POST /echo"))

        def px(name, scheme="http", user=""):
            return "%s://%s127.0.0.1:%d" % (scheme, user, port[name])
        creds = "user:p%40ss@"
        run("forward", "h1", h1 + "/f", px("proxy"), want=line(b"hello /f", "GET /f"), log="http GET " + h1 + "/f -")
        run("forward auth", "h1", h1 + "/f", px("auth_proxy", user=creds), want=line(b"hello /f", "GET /f"), log="auth GET " + h1 + "/f -\nauth GET " + h1 + "/f Basic ")
        run("connect", "h1", h1s + "/c", px("proxy"), want=line(b"hello /c", "GET /c"), log="http CONNECT localhost:%d -" % port["h1s"])
        run("connect auth", "h1", h1s + "/c", px("auth_proxy", user=creds), want=line(b"hello /c", "GET /c"), log="auth CONNECT localhost:%d -\nauth CONNECT localhost:%d Basic " % (port["h1s"], port["h1s"]))
        run("connect without credentials", "h1", h1s + "/c", px("auth_proxy"), error="ERR_HTTP_AUTH_FAILED")
        run("h2 via connect", "h2", h2s + "/big", px("proxy"), count=2, want=line(big, "GET " + auth) * 2, log="http CONNECT localhost:")
        run("h2c via connect", "h2", h2c + "/a", px("proxy"), want=line(b"hello /a", "GET " + auth), log="http CONNECT 127.0.0.1:")
        run("https proxy forward", "h1", h1 + "/t", px("tls_proxy", "https"), want=line(b"hello /t", "GET /t"), log="https GET")
        run("https proxy tls in tls", "h1", h1s + "/t", px("tls_proxy", "https"), count=2, want=line(b"hello /t", "GET /t") * 2, log="https CONNECT")
        run("https proxy tls in tls post", "h1", h1s + "/echo", px("tls_proxy", "https"), method="POST", size=200000, want=line(body, "POST /echo"), log="https CONNECT")
        run("h2 in tls in tls", "h2", h2s + "/big", px("tls_proxy", "https"), count=2, want=line(big, "GET " + auth) * 2, log="https CONNECT")
        run("h2 post in tls in tls", "h2", h2s + "/echo", px("tls_proxy", "https"), method="POST", size=200000, want=line(body, "POST " + auth), log="https CONNECT")

        # the client: protocol selection, reuse, retries
        dual, plain = "https://localhost:%d" % port["dual"], "http://127.0.0.1:%d" % port["plain"]
        dual_ip = "https://127.0.0.1:%d" % port["dual"]
        get = "GET vetra"
        for label, base, v in (("h2", dual, 2), ("h1", plain, 1)):
            v = 11 if v == 1 else 2
            run("client %s reuse" % label, "client", ",".join([base + "/a", base + "/b"]), want=cline(b"hello /a", get, v) + cline(b"hello /b", get, v))
            run("client %s post" % label, "client", base + "/e", method="POST", size=200000, want=cline(body, "POST vetra", v))
            run("client %s big" % label, "client", base + "/big", want=cline(big, "GET", v))
            run("client %s flaky" % label, "client", base + "/flaky?" + label, want=cline(b"hello /flaky", get, v, tries=3))
            run("client %s gives up" % label, "client", base + "/always503?" + label, want=cline(b"busy", "", v, tries=4, status=503))
            run("client %s post not repeated" % label, "client", base + "/always503?p" + label, method="POST", size=3, want=cline(b"busy", "", v, status=503))
            run("client %s stream" % label, "stream", base + "/e", method="POST", size=3000000, count=2,
                want=cline(bytes((i * 7 + 1) % 256 for i in range(3000000)), "POST vetra", v) * 2)
            run("client %s early answer" % label, "client", base + "/early-answer", method="POST", size=2000000, want=cline(b"refused", "no", v, status=403))
        # three connections held at once, one of them inside an HTTPS proxy's TLS (or a SOCKS or CONNECT tunnel)
        for proxy_label, through in (("alone", "-"), ("connect", px("auth_proxy", user=creds)), ("tls proxy", px("tls_proxy", "https")), ("socks", px("socks", "socks5h"))):
            for label, base, v in (("h2", dual, 2), ("h1", "https://localhost:%d" % port["h1s"], 11)):
                if label == "h2":
                    run("trio %s %s" % (label, proxy_label), "trio", base + "/a", through, want=cline(b"hello /a", get, v) * 9)
                else:
                    run("trio %s %s" % (label, proxy_label), "trio", base + "/a", through, want=("status=200 len=8 sum=%d x=GET /a v=11 tries=1 conns=1 joins=0\n" % checksum(b"hello /a")) * 9)
        run("client h1 only server", "client", "https://localhost:%d/s" % port["h1s"], want="status=200 len=8 sum=%d x=GET /s v=11 tries=1 conns=1 joins=0\n" % checksum(b"hello /s"))
        run("client refused stream", "client", dual + "/refuse-once?a", method="POST", size=5, want=cline(body[:5], "POST vetra", tries=2, conns=2))
        run("client falls back to 1.1", "client", ",".join([dual + "/need11", dual + "/need11"]), want=cline(b"hello /need11", get, 11, tries=2, conns=2) + cline(b"hello /need11", get, 11, conns=2))
        run("client joins hosts", "client", ",".join([dual_ip + "/a", dual + "/b", dual_ip + "/c"]),
            want=cline(b"hello /a", get) + cline(b"hello /b", get, joins=1) + cline(b"hello /c", get, joins=1))
        run("client misdirected", "client", ",".join([dual_ip + "/a", dual + "/misdirect", dual + "/b"]),
            want=cline(b"hello /a", get) + cline(b"hello /misdirect", get, tries=2, conns=2, joins=1) + cline(b"hello /b", get, conns=2, joins=1))
        run("client dropped connection", "client", ",".join([plain + "/then-drop", plain + "/b"]),
            want=cline(b"hello /then-drop", get, 11) + cline(b"hello /b", get, 11, tries=2, conns=2))
        run("client forward auth", "client", ",".join([h1 + "/f", h1 + "/g"]), px("auth_proxy", user=creds),
            want=cline(b"hello /f", "GET /f", 11, tries=2) + cline(b"hello /g", "GET /g", 11))
        run("client forward auth post", "client", h1 + "/echo", px("auth_proxy", user=creds), method="POST", size=200000, want=cline(body, "POST /echo", 11, tries=2))
        run("client through connect", "client", ",".join([dual + "/a", dual + "/b"]), px("auth_proxy", user=creds),
            want=cline(b"hello /a", get) + cline(b"hello /b", get), log="auth CONNECT localhost:%d Basic" % port["dual"])
        run("client through socks", "client", dual + "/a", px("socks", "socks5h"), want=cline(b"hello /a", get), log="socks5 name")
        run("client through https proxy stream", "stream", dual + "/e", px("tls_proxy", "https"), method="POST", size=1000000,
            want=cline(bytes((i * 7 + 1) % 256 for i in range(1000000)), "POST vetra"), log="https CONNECT")
        run("client nothing listens", "client", "http://127.0.0.1:1/", error="error=")

        name = "http://localhost:%d" % port["h1"]
        for scheme, seen in (("socks4", "socks4 ip 127.0.0.1"), ("socks4a", "socks4 name localhost"), ("socks5", "socks5 ip 127.0.0.1"), ("socks5h", "socks5 name localhost")):
            run(scheme, "h1", name + "/k", px("socks", scheme), want=line(b"hello /k", "GET /k"), log=seen)
        run("socks5 auth", "h1", name + "/k", px("socks_auth", "socks5h", creds), want=line(b"hello /k", "GET /k"), log="socks5 name")
        run("socks5 wrong password", "h1", name + "/k", px("socks_auth", "socks5h", "user:no@"), error="ERR_HTTP_AUTH_FAILED")
        run("socks5 no credentials", "h1", name + "/k", px("socks_auth", "socks5h"), error="ERR_HTTP_AUTH_FAILED")
        run("socks tls", "h1", h1s + "/k", px("socks", "socks5h"), want=line(b"hello /k", "GET /k"), log="socks5 name localhost")
        run("socks h2", "h2", h2s + "/a", px("socks", "socks5h"), want=line(b"hello /a", "GET " + auth), log="socks5 name localhost")
        run("socks refused target", "h1", "http://127.0.0.1:1/", px("socks", "socks5"), error="ERR_HTTP_PROXY")

        run("env http_proxy", "h1", h1 + "/e", "env", env={"http_proxy": px("proxy")}, want=line(b"hello /e", "GET /e"), log="http GET")
        run("env https_proxy", "h1", h1s + "/e", "env", env={"HTTPS_PROXY": px("proxy")}, want=line(b"hello /e", "GET /e"), log="http CONNECT")
        run("env all_proxy", "h1", h1 + "/e", "env", env={"ALL_PROXY": px("socks", "socks5h")}, want=line(b"hello /e", "GET /e"), log="socks5")
        run("env httpoxy", "h1", h1 + "/e", "env", env={"HTTP_PROXY": px("proxy"), "REQUEST_METHOD": "GET"}, want=line(b"hello /e", "GET /e"), log="")
        for entry in ("*", "127.0.0.1", "127.0.0.0/8", "other,127.0.0.1:%d" % port["h1"]):
            run("no_proxy " + entry, "h1", h1 + "/e", "env", env={"http_proxy": px("proxy"), "no_proxy": entry}, want=line(b"hello /e", "GET /e"), log="")
        for entry in ("10.0.0.0/8", "127.0.0.1:1", "example.com"):
            run("no_proxy other " + entry, "h1", h1 + "/e", "env", env={"http_proxy": px("proxy"), "no_proxy": entry}, want=line(b"hello /e", "GET /e"), log="http GET")
    finally:
        node.kill()
    for f in failures:
        print("FAIL", f[:700])
    print("http_h2_proxy: %d of %d cases ok" % (cases - len(failures), cases))
    sys.exit(1 if failures else 0)
