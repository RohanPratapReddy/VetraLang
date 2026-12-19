# debug_adapter_check.py BINARY : runs the test binary and drives it as a Debug Adapter Protocol client.
import json, os, socket, subprocess, sys, tempfile, time

def run(d):
    p = subprocess.Popen([sys.argv[1]], cwd=d)
    for _ in range(200):
        if os.path.exists(d + "/port.txt"): break
        time.sleep(0.05)
    s = socket.create_connection(("127.0.0.1", int(open(d + "/port.txt").read())), timeout=20)
    buf = b""
    seq = 0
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
            assert data, "connection closed"
            buf += data
    def send(command, args=None):
        nonlocal seq
        seq += 1
        body = json.dumps({"seq": seq, "type": "request", "command": command, "arguments": args or {}}).encode()
        s.sendall(b"Content-Length: %d\r\n\r\n" % len(body) + body)
    def ask(command, args=None, ok=True):
        send(command, args)
        r = receive()
        assert r["type"] == "response" and r["command"] == command and r["request_seq"] == seq and r["success"] == ok, r
        return r.get("body")
    def stopped(reason, line):
        e = receive()
        assert e["event"] == "stopped" and e["body"]["reason"] == reason, e
        frames = ask("stackTrace", {"threadId": 1})["stackFrames"]
        assert frames[0]["line"] == line, (frames, line)
        return frames
    assert ask("initialize", {"adapterID": "t"})["supportsSetVariable"]
    assert receive()["event"] == "initialized"
    ask("attach", {"stopOnEntry": True})
    src = {"path": "prog.src"}
    made = ask("setBreakpoints", {"source": src, "breakpoints": [{"line": 7, "condition": "i == 2"}]})["breakpoints"]
    assert made[0]["verified"] and made[0]["line"] == 7
    ask("setExceptionBreakpoints", {"filters": ["uncaught"]})
    ask("configurationDone")
    stopped("step", 2)
    assert ask("threads")["threads"] == [{"id": 1, "name": "main"}]
    ask("next"); stopped("step", 3)
    ask("stepIn"); frames = stopped("step", 7)
    assert [f["name"] for f in frames] == ["square", "main"] and frames[0]["source"]["name"] == "prog.src"
    assert ask("source", {"source": frames[0]["source"]})["content"].startswith("fn main():\n")
    ask("source", {"source": {"path": "/etc/passwd"}}, ok=False)
    ask("stepOut"); stopped("step", 4)
    ask("continue"); frames = stopped("breakpoint", 7)
    scope = ask("scopes", {"frameId": frames[0]["id"]})["scopes"][0]
    assert ask("variables", {"variablesReference": scope["variablesReference"]})["variables"] == [{"name": "i", "value": "2", "type": "int", "variablesReference": 0}]
    outer = ask("variables", {"variablesReference": frames[1]["id"]})["variables"]
    assert {v["name"]: v["value"] for v in outer} == {"total": "1", "name": 'say "hi"'}, outer
    assert ask("evaluate", {"expression": "total < i", "frameId": frames[0]["id"]})["result"] == "True"
    ask("evaluate", {"expression": "nothing"}, ok=False)
    assert ask("setVariable", {"variablesReference": frames[1]["id"], "name": "name", "value": "bye"})["value"] == "bye"
    assert ask("evaluate", {"expression": "name", "frameId": frames[1]["id"]})["result"] == "bye"
    ask("nonsense", ok=False)
    ask("setBreakpoints", {"source": src, "breakpoints": []})
    ask("continue")
    e = receive(); assert e["event"] == "output" and e["body"]["output"] == "finished\n", e
    e = receive(); assert e["event"] == "stopped" and e["body"]["reason"] == "exception" and e["body"]["text"] == "boom", e
    ask("continue")
    assert receive()["event"] == "terminated"
    assert p.wait(timeout=20) == 0, p.returncode
    assert "recv " in open(d + "/dap.log").read()
    s.close()

with tempfile.TemporaryDirectory() as d:
    run(d)
print("debug_adapter: protocol session ok")
