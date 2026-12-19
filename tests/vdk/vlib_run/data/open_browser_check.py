# open_browser_check.py BINARY : the stand-in xdg-open records the file it was given.
import os, subprocess, sys, tempfile
with tempfile.TemporaryDirectory() as d:
    with open(d + "/xdg-open", "w") as f:
        f.write('#!/bin/sh\nprintf %s "$1" > ' + d + '/opened.txt\n')
    os.chmod(d + "/xdg-open", 0o755)
    r = subprocess.run([sys.argv[1]], cwd=d, env=dict(os.environ, PATH=d + ":" + os.environ["PATH"], TMPDIR=d), timeout=60)
    assert r.returncode == 0, r.returncode
    opened = open(d + "/opened.txt").read()
    assert opened == open(d + "/path.txt").read() and opened.startswith(d + "/call_tree_"), opened
    assert "work" in open(opened).read() and os.stat(opened).st_mode & 0o777 == 0o600
print("open_in_browser ok")
