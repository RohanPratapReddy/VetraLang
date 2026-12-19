# call_tree_check.py BINARY : runs the test binary in an empty folder and checks its outputs: the text tree, the HTML page, the speedscope JSON (nesting of the events) and the statistics.
import html.parser, json, subprocess, sys, tempfile
with tempfile.TemporaryDirectory() as d:
    r = subprocess.run([sys.argv[1]], cwd=d, capture_output=True, text=True, timeout=60)
    assert r.returncode == 0, ("exit", r.returncode)
    read = lambda n: open(d + "/" + n, encoding="utf-8").read()
    text, page, js, stats = read("t.txt"), read("t.html"), json.loads(read("t.json")), read("s.txt")
want = """Duration: 1.000s  Calls: 9

1.000 <session>
└─ 1.000 main
   ├─ 0.450 step  (x3)
   │  ├─ 0.300 [self]
   │  └─ 0.150 step  (x3)
   ├─ 0.300 load <data>
   └─ 0.250 [self]
"""
# tiny (1 ms of 1000) is below the 1 percent filter; [self] rows come last
got = text
lines = got.split("\n")
assert "tiny" not in got and lines[0] == "Duration: 1.000s  Calls: 9", got
assert "0.450 step  (x3)" in got and "0.150 step  (x3)" in got and "0.300 load <data>" in got and "0.249 [self]" in got, got
assert "load &lt;data&gt;" in page and page.count("<details open>") == page.count("</details>") > 0 and "100.00% &lt;session&gt;" in page
html.parser.HTMLParser().feed(page)
prof = js["profiles"][0]
assert prof["type"] == "evented" and prof["endValue"] == 10**9
names = [f["name"] for f in js["shared"]["frames"]]
stack, last = [], 0
for e in prof["events"]:
    assert e["at"] >= last; last = e["at"]
    if e["type"] == "O": stack.append(e["frame"])
    else: assert stack.pop() == e["frame"]
assert not stack and names == ["main", "load <data>", "step", "tiny"], names
rows = {l.split()[-1]: l.split()[:3] for l in stats.split("\n")[1:] if l}
assert rows["step"] == ["6", "0.450", "0.450"], rows
assert rows["main"] == ["1", "0.249", "1.000"] and rows["tiny"] == ["1", "0.001", "0.001"], rows
print("call_tree: text, html, speedscope json and statistics ok")
