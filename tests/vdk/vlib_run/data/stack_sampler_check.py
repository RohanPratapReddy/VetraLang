# stack_sampler_check.py BINARY : builds stack_sampler_target.c without frame pointers, runs the test binary beside it and checks the dump, the folded file, the table, the SVG and the JSON.
import json, os, subprocess, sys, tempfile, xml.dom.minidom
here = os.path.dirname(os.path.abspath(__file__))
with tempfile.TemporaryDirectory() as d:
    subprocess.run(["gcc", "-O2", "-fomit-frame-pointer", "-fno-optimize-sibling-calls", "-pthread", os.path.join(here, "stack_sampler_target.c"), "-o", d + "/target"], check=True)
    r = subprocess.run([sys.argv[1]], cwd=d, capture_output=True, text=True, timeout=60)
    assert r.returncode == 0, ("exit", r.returncode, r.stdout, r.stderr)
    read = lambda n: open(d + "/" + n, encoding="utf-8").read()
    dump, folded, top, svg, prof = read("dump.txt"), read("folded.txt"), read("top.txt"), read("flame.svg"), json.loads(read("prof.json"))
assert dump.count("Thread ") == 2, dump
assert "leaf_spin\n    middle_call\n    outer_call\n    main\n" in dump, dump
assert "side_leaf\n    side_thread\n" in dump, dump
lines = dict(l.rsplit(" ", 1) for l in folded.splitlines())
assert any(k.endswith("main;outer_call;middle_call;leaf_spin") for k in lines), lines
assert any(k.endswith("side_thread;side_leaf") for k in lines), lines
assert "leaf_spin" in top and "side_leaf" in top and top.startswith("samples: "), top
xml.dom.minidom.parseString(svg)
p = prof["profiles"][0]
assert p["type"] == "sampled" and sum(p["weights"]) == p["endValue"] and len(p["samples"]) == len(p["weights"])
assert all(i < len(prof["shared"]["frames"]) for s in p["samples"] for i in s)
print("stack_sampler: dump, folded, top, flamegraph and speedscope ok")
print(top, end="")
