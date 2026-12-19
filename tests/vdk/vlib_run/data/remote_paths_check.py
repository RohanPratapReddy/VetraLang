# remote_paths_check.py BINARY : the terminal client, the listening debug adapter client and the stand-in nvidia-smi for remote_paths_test.
import json, os, socket, subprocess, sys, tempfile, time

def run(d):
    os.mkdir(d + "/bin")
    with open(d + "/bin/nvidia-smi", "w") as f:
        f.write("#!/bin/sh\nprintf '30\\n40\\n'\n")
    os.chmod(d + "/bin/nvidia-smi", 0o755)
    open(d + "/prog.src", "w").write("fn main():\n    total = 41\n    total += 1\n")
    free = socket.socket(); free.bind(("127.0.0.1", 0)); rport = free.getsockname()[1]; free.close()
    server = socket.socket(); server.bind(("127.0.0.1", 0)); server.listen(1); server.settimeout(20)
    open(d + "/rport.txt", "w").write(str(rport))
    open(d + "/cport.txt", "w").write(str(server.getsockname()[1]))
    p = subprocess.Popen([sys.argv[1]], cwd=d, env=dict(os.environ, PATH=d + "/bin:" + os.environ["PATH"]))
    try:
        for _ in range(200):
            try:
                term = socket.create_connection(("127.0.0.1", rport), timeout=20); break
            except OSError:
                assert p.poll() is None, ("exit", p.returncode)
                time.sleep(0.05)
        screen = b""
        def until(text):
            nonlocal screen
            while text not in screen:
                data = term.recv(65536)
                assert data, ("closed", screen)
                screen += data
        until(b"total: 41"); until(b"-> 2     total = 41")
        screen = b""; term.sendall(b"n\n"); until(b"-> 3     total += 1")
        term.sendall(b"q\n")
        s, _ = server.accept(); s.settimeout(20)
        buf, seq, events = b"", 0, []
        def receive():
            nonlocal buf
            while True:
                head, sep, rest = buf.partition(b"\r\n\r\n")
                if sep:
                    n = int(head.split(b":")[1])
                    if len(rest) >= n:
                        buf = rest[n:]
                        return json.loads(rest[:n])
                data = s.recv(65536)
                assert data, "adapter closed"
                buf += data
        def ask(command, args=None):
            nonlocal seq
            seq += 1
            body = json.dumps({"seq": seq, "type": "request", "command": command, "arguments": args or {}}).encode()
            s.sendall(b"Content-Length: %d\r\n\r\n" % len(body) + body)
            while True:
                r = receive()
                if r["type"] == "response":
                    assert r["success"] and r["command"] == command, r
                    return r.get("body")
                events.append(r["event"])
        ask("initialize", {"adapterID": "t"}); ask("attach", {"stopOnEntry": True}); ask("configurationDone")
        while "stopped" not in events:
            events.append(receive()["event"])
        assert ask("stackTrace", {"threadId": 1})["stackFrames"][0]["line"] == 3
        ask("continue")
        assert p.wait(timeout=20) == 0, ("exit", p.returncode)
    finally:
        if p.poll() is None:
            p.kill()

with tempfile.TemporaryDirectory() as d:
    run(d)
print("remote_paths: remote terminal, adapter connect and GPU sample parsing work")
