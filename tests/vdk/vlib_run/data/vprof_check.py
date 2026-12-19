# vprof_check.py VPROF : runs the unmarked vprof_target.vtra under every tool of vprof and checks the reports. COMPL and PBC name the compiler.
import json, os, re, socket, subprocess, sys, tempfile
vprof = os.path.abspath(sys.argv[1])
root = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../../.."))
target = "tests/vdk/vlib_run/data/vprof_target.vtra"

def run(tool, out=None, stdin=None):
    cmd = [vprof, tool] + (["-o", out] if out else []) + [target]
    r = subprocess.run(cmd, cwd=root, input=stdin, capture_output=True, text=True, timeout=240)
    assert r.returncode == 3 and "ran\n" in r.stdout, (tool, r.returncode, r.stdout, r.stderr)
    return r

def dap():
    p = subprocess.Popen([vprof, "dap", target], cwd=root, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        err = b""
        while not re.search(rb"127\.0\.0\.1:(\d+)", err):
            data = os.read(p.stderr.fileno(), 4096); assert data, err; err += data
        s = socket.create_connection(("127.0.0.1", int(re.search(rb"127\.0\.0\.1:(\d+)", err).group(1))), timeout=30)
        buf, seq, events = b"", 0, []
        def receive():
            nonlocal buf
            while True:
                head, sep, rest = buf.partition(b"\r\n\r\n")
                if sep:
                    n = int(head.split(b":")[1])
                    if len(rest) >= n:
                        buf = rest[n:]; return json.loads(rest[:n])
                data = s.recv(65536); assert data, "closed"; buf += data
        def ask(command, args=None):
            nonlocal seq
            seq += 1
            body = json.dumps({"seq": seq, "type": "request", "command": command, "arguments": args or {}}).encode()
            s.sendall(b"Content-Length: %d\r\n\r\n" % len(body) + body)
            while True:
                r = receive()
                if r["type"] == "response":
                    assert r["success"], r
                    return r.get("body")
                events.append(r)
        ask("initialize", {"adapterID": "t"}); ask("attach")
        ask("setBreakpoints", {"source": {"path": target}, "breakpoints": [{"line": 18}]}); ask("configurationDone")
        while not any(e["event"] == "stopped" for e in events):
            events.append(receive())
        frames = ask("stackTrace", {"threadId": 1})["stackFrames"]
        assert frames[0]["line"] == 18 and frames[0]["name"] == "note", frames
        ref = ask("scopes", {"frameId": frames[0]["id"]})["scopes"][0]["variablesReference"]
        assert {v["name"]: v["value"] for v in ask("variables", {"variablesReference": ref})["variables"]} == {"v": "1"}
        ask("setBreakpoints", {"source": {"path": target}, "breakpoints": []}); ask("continue")
        assert p.wait(timeout=30) == 3, p.returncode
    finally:
        if p.poll() is None:
            p.kill()

with tempfile.TemporaryDirectory() as d:
    calls = run("calls").stderr
    assert "49 function calls (21 primitive calls)" in calls and re.search(r"34/6 .*\(fib\)", calls), calls
    run("calls", d + "/c.stats")
    assert open(d + "/c.stats").read().startswith("CALLSTATS 1")
    run("tree", d + "/t.json")
    assert json.load(open(d + "/t.json"))["profiles"]
    assert "(note)  (x6)" in run("tree").stderr
    lines = run("lines").stderr
    assert re.search(r"\n +7 +54 .*\$if \(n < 2\)", lines) and re.search(r"\n +12 +1 .*\$ret;", lines), lines
    run("lines", d + "/l.lprof")
    assert open(d + "/l.lprof").read().startswith("LINESTATS 1")
    memory = run("memory").stderr
    assert re.search(r"\n +7 .*MiB .* 54 ", memory), memory
    resource = run("resource").stderr
    assert re.search(r"\n +32 +5 .*sum \+= xs\[i\];", resource), resource
    pdb = run_pdb = subprocess.run([vprof, "pdb", target], cwd=root, input="b note\nc\np v\nbt\ndisable 1\nc\n", capture_output=True, text=True, timeout=240)
    assert pdb.returncode == 3 and "(11)note()" in pdb.stdout and "(Pdb) 0\n" in pdb.stdout and "(43)main()" in pdb.stdout, pdb.stdout
    run("snoop", d + "/s.txt")
    snoop = open(d + "/s.txt").read()
    for want in ("New var:....... balance = -7", "Modified var:.. label = two", "Return value:.. 5", "call         6 $fn: fib"):
        assert want in snoop, (want, snoop[:2000])
    dap()
assert not [f for f in os.listdir(os.path.join(root, os.path.dirname(target))) if "_vinstr" in f]
print("vprof: calls, tree, lines, memory, resource, pdb, snoop and dap ok")
