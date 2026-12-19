# call_count_check.py BINARY : runs the test binary in an empty folder and compares its table with the one pstats prints for the same statistics (the reference).
import io, pstats, subprocess, sys, tempfile
binary = sys.argv[1]
with tempfile.TemporaryDirectory() as d:
    r = subprocess.run([binary], cwd=d, capture_output=True, text=True, timeout=60)
    assert r.returncode == 0, ("exit", r.returncode)
    names, rows, edges = [], [], []
    for line in open(d + "/cc.stats").read().split("\n")[1:]:
        f = line.split(" ", 5)
        if f[0] == "F": names.append(f[5]); rows.append(tuple(map(int, f[1:5])))
        elif f[0] == "E": edges.append(tuple(map(int, line.split(" ")[1:])))
class Raw:
    def create_stats(self):
        self.stats = {}
        for i, (nc, cc, tt, ct) in enumerate(rows):
            callers = {("~", 0, names[a]): (c, c, t / 1e9, u / 1e9) for a, b, c, t, u in edges if b == i}
            self.stats[("~", 0, names[i])] = (cc, nc, tt / 1e9, ct / 1e9, callers)
buf = io.StringIO()
st = pstats.Stats(Raw(), stream=buf)
st.sort_stats("cumulative").print_stats()
def table(text):
    lines = [l.rstrip() for l in text.split("\n")]
    start = next(i for i, l in enumerate(lines) if "ncalls" in l)
    head = next(l for l in lines if "function calls" in l).strip()
    out = []
    for l in lines[start + 1:]:
        if not l.strip(): break
        out.append(l)
    return head, lines[start], out
mine, ref = table(r.stdout), table(buf.getvalue())
if mine != ref:
    print("FAIL\nmine", mine, "\nref ", ref); sys.exit(1)
print("call_count: table equals pstats:", len(mine[2]), "rows, ok")
