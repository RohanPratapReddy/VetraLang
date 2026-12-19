# stack_sampler_python_check.py BINARY : starts stack_sampler_target.py, runs the test binary beside it and checks that the Python frames and lines are named.
import os, subprocess, sys, tempfile, time
here = os.path.dirname(os.path.abspath(__file__))
target = os.path.join(here, "stack_sampler_target.py")
lines = open(target, encoding="utf-8").read().split("\n")
def at(text):
    return "%s:%d)" % (target, 1 + next(i for i, l in enumerate(lines) if l.strip() == text))
with tempfile.TemporaryDirectory() as d:
    p = subprocess.Popen([sys.executable, "-I", target])
    try:
        time.sleep(0.5)
        open(d + "/pid.txt", "w").write(str(p.pid))
        r = subprocess.run([sys.argv[1]], cwd=d, timeout=60)
        assert r.returncode == 0, ("exit", r.returncode)
        dump = open(d + "/dump.txt", encoding="utf-8").read()
        folded = open(d + "/folded.txt", encoding="utf-8").read()
    finally:
        p.kill()
assert dump.count("Thread ") == 2, dump
for want in ("    middle_call (" + at("leaf_spin()"), "    outer_call (" + at("middle_call()"), "    <module> (" + at("outer_call()"), "    Worker.run_héllo (" + target, "    leaf_spin (" + target):
    assert want in dump, (want, dump)
assert any("<module> (" in l and ";outer_call (" in l and ";middle_call (" in l and ";leaf_spin (" in l for l in folded.splitlines()), folded
assert "Worker.run_héllo (" in folded and "Thread._bootstrap" in folded, folded
print("stack_sampler: Python frames, names and lines ok")
