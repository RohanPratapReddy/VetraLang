#!/usr/bin/env python3
"""Writes style_lint_test.vtra: style_lint_main (flake8 7.5 with pycodestyle 2.15, pyflakes 4.1 and mccabe 0.7) against the output of flake8 itself on the same files.
Needs flake8 7.5, pycodestyle, pyflakes and mccabe in the folder FLAKE8_PATH (their packages side by side); run it with python -I."""
import os, subprocess, sys, tempfile

PATH = os.environ.get("FLAKE8_PATH")
if not PATH: sys.exit("set FLAKE8_PATH")

A = '''import os, sys
import json
from typing import List
x=1
y = [1,2 ,3]
def f( a,b ):
    if a==None:
        return b
    l = lambda: 0
    try:
        pass
    except:
        pass
    return a  
class C:
  def g(self):
      return {'a':1, 'b' : 2}
  def h(self): return 1
z = x if x else(y)
if x == True and not x in y:
    pass
print(f"{x}" , "%s" % (1, 2))
very_long_line = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
def k():
    import re
    r = re.compile('\\d')
    return r
	
foo = (1 +
    2)
bar = [
    1, 2,
  3]
'''
B = '''from __future__ import annotations
import collections
import os.path
from os import *
def f(a, b=[]):
    unused = 1
    print(undefined_thing)
    return a
def f(c):
    global gg
    del c
    for i in range(3):
        pass
    else:
        continue
def g():
    try:
        import json
    except ImportError:
        json = None
    x: int = "a"
    return locals()
class K:
    def m(self):
        return __class__
    "%s %s" % (1,)
    "{} {x}".format(1)
    "%(a)s" % {'b': 1}
    d = {'k': 1, 'k': 2}
    assert (1, "msg")
    if x is 1:
        pass
    raise NotImplemented
print >>sys.stderr, "x"
__all__ = ["f", "nope"]
'''
C = '''def big(a, b, c):
    if a:
        for i in b:
            while c:
                if i and a or c:
                    pass
                elif b:
                    pass
            try:
                pass
            except ValueError:
                pass
            except TypeError:
                pass
    with a as b:
        pass
    return [x for x in a if x]
def small():
    return 1  # noqa: C901
import os  # noqa
import sys  # noqa: E501
import re  # NOQA:F401,E501
def lam():
    f = lambda x: x  # noqa: E731
    return f
'''
D = 'def f(:\n    pass\n'
E = 'if True:\n        x = 1\n\ty = 2\n'
F = 'class A:\n    def f(self):\n        return 1\n   x = 2\n'
G = '# -*- coding: latin-1 -*-\nname = "caf\xe9"\nimport os\n'
H = 'import os\n# flake8: noqa\nx=1\n'
I = '"""doc"""\n\nimport os\nfrom . import sibling\n__all__ = ["sibling", "missing"]\n'
J = 'def f(\n        a,\n        b):\n    return (a\n            + b)\n\n\nx = {\n    "a": 1,\n    "b": [\n        1,\n        2,\n        ],\n    }\ny = f(1,\n      2)\nz = f(1,\n    2)\n'
K = 'async def f():\n    async with a as b:\n        await b\n    async for i in c:\n        yield i\nmatch x:\n    case [1, 2]:\n        pass\n    case {"a": y}:\n        pass\n    case _:\n        pass\ntype X = int\ndef g[T](a: T) -> T:\n    return a\nprint(f"{x!r:>{w}}")\n'
DOC = '"""Module.\n\n>>> import os\n"""\n\n\ndef f(a):\n    """Do f.\n\n    >>> f(1)\n    1\n    >>> undefined_name\n    >>> a b\n    >>> def g():\n    ...     return zz\n    >>> _\n    """\n    return a\n\n\nclass C:\n    """Class.\n\n    >>> q = 3\n    >>>bad\n    """\n\n    def m(self):\n        """\n        >>> print(zed)\n        """\n'
FILES = {
    "proj/a.py": A, "proj/b.py": B, "proj/c.py": C, "proj/bad.py": D, "proj/tab.py": E, "proj/dedent.py": F, "proj/latin.py": G, "proj/skip.py": H,
    "proj/pkg/__init__.py": I, "proj/pkg/j.py": J, "proj/pkg/k.py": K, "proj/build/z.py": "import os\n", "proj/notes.txt": "x = 1\n",
    "proj/doc.py": DOC, "proj/enc1252.py": "# coding: cp1252\nx = \"\x93q\x94\"  \nimport os\n", "proj/enc15.py": "# coding: iso-8859-15\nx = \"\xa4\"\nimport os\n",
    "proj/encasc.py": "# coding: ascii\nx = \"caf\xc3\xa9\"\nimport os\n", "proj/encbog.py": "# coding: bogus-enc\nx = 1\nimport os\n",
    "proj/comma.py": "x = [1, 2 3]\n", "proj/colon.py": "x = {'a': 1, 'b'  C}\n", "proj/dedent2.py": "if x:\npass\n", "proj/unind.py": "def f():\n    if x:\n        pass\n  else:\n    y\n",
    "setup.cfg": "[flake8]\nmax-line-length = 100\nextend-ignore = E203, W291\nper-file-ignores =\n    proj/a.py: F401, E501\n    proj/pkg/*.py: E302\nexclude = proj/build\n",
    "tox.ini": "[tox]\nenvlist = py\n",
    "cfg/.flake8": "[flake8]\nselect = E,F\nignore = E501\nmax_complexity = 3\nbuiltins = undefined_thing\n",
    "cfg/m.py": "def f(a):\n    if a:\n        for x in a:\n            if x:\n                return undefined_thing\n    return 1 \n",
}
SCEN = [
    ["--isolated", "proj"], ["proj"], ["--isolated", "proj/a.py", "proj/b.py"], ["--isolated", "--select=F", "proj"], ["--isolated", "--select=E,W", "proj/a.py"],
    ["--isolated", "--ignore=E501,W291,E231", "proj/a.py"], ["--isolated", "--extend-ignore=E2,E3", "proj/a.py"], ["--isolated", "--extend-select=E226,W503", "proj/a.py"],
    ["--isolated", "--max-line-length=120", "proj/a.py"], ["--isolated", "--max-doc-length=40", "proj/a.py"], ["--isolated", "--max-complexity=3", "proj/c.py"],
    ["--isolated", "--max-complexity=1", "proj"], ["--isolated", "--indent-size=2", "proj/a.py"], ["--isolated", "--hang-closing", "proj/pkg/j.py"],
    ["--isolated", "--count", "proj"], ["--isolated", "--statistics", "proj"], ["--isolated", "--count", "--statistics", "-q", "proj"], ["--isolated", "-q", "proj"],
    ["--isolated", "-qq", "--count", "proj"], ["--isolated", "--show-source", "proj/a.py", "proj/bad.py"], ["--isolated", "--show-source", "--no-show-source", "proj/b.py"],
    ["--isolated", "--format=pylint", "proj/b.py"], ["--isolated", "--format=%(path)s|%(row)d|%(col)d|%(code)s|%(text)s", "proj/c.py"], ["--isolated", "--format=%(row)3d:%(col)-4d %(code)s", "proj/a.py"],
    ["--isolated", "--color=always", "proj/c.py"], ["--isolated", "--exit-zero", "proj"], ["--isolated", "--disable-noqa", "proj/c.py", "proj/skip.py"],
    ["--isolated", "--exclude=proj/pkg", "proj"], ["--isolated", "--extend-exclude=proj/pkg,proj/build", "proj"], ["--isolated", "--filename=*.txt,*.py", "proj"],
    ["--isolated", "--per-file-ignores=proj/a.py:E,W proj/b.py:F8", "proj"], ["--isolated", "--builtins=undefined_thing,unused", "proj/b.py"],
    ["--isolated", "nothing.py"], ["--isolated", "./proj/../proj/c.py"], ["--isolated", "--select=E501", "--max-line-length=40", "--show-source", "proj/c.py"],
    ["--isolated", "--select=E,F,W,C", "--ignore=E5,F4", "proj/b.py"], ["--isolated", "--ignore=", "proj/c.py"], ["--isolated", "--select=C90", "--max-complexity=0", "proj/c.py"],
    ["--config=setup.cfg", "proj"], ["--config=cfg/.flake8", "cfg/m.py"], ["--config=setup.cfg", "--max-line-length=60", "proj/a.py"], ["--config=setup.cfg", "--isolated", "proj/a.py"],
    ["--append-config=cfg/.flake8", "cfg/m.py"], ["--config=missing.cfg", "proj"], ["--max-line-length=abc", "proj"], ["--bogus", "proj"], ["--max-l=90", "proj/a.py"],
    ["--ma=90", "proj"], ["--color=purple", "proj"], ["--format"], ["-j", "2", "--isolated", "proj/c.py"], ["-j2", "--isolated", "proj/c.py"], ["-jx"], ["-qv", "--isolated", "proj/c.py"],
    ["--isolated", "--per-file-ignores=bad pattern", "proj"], ["--isolated", "--format=quiet-filename", "proj"], ["--isolated", "--format=quiet-nothing", "--count", "proj"],
    ["--isolated", "--", "proj/c.py"],
    ["--isolated", "--doctests", "proj/doc.py"], ["--isolated", "proj/doc.py"], ["--isolated", "--doctests", "--select=F", "proj"],
    ["--isolated", "proj/enc1252.py", "proj/enc15.py", "proj/encasc.py", "proj/encbog.py"], ["--isolated", "proj/comma.py", "proj/colon.py", "proj/dedent2.py", "proj/unind.py"],
    ["--isolated", "--require-plugins=pyflakes,Flake8", "proj/c.py"], ["--isolated", "--require-plugins=foo,Bar_baz,pyflakes", "proj/c.py"],
]
def real(argv, cwd):
    code = "import sys; sys.path.insert(0, %r); sys.argv = ['flake8'] + %r\nfrom flake8.main.cli import main\nsys.exit(main(sys.argv[1:]))" % (PATH, argv)
    p = subprocess.run([sys.executable, "-I", "-c", code], capture_output=True, cwd=cwd, stdin=subprocess.DEVNULL)
    return p.stdout.decode("utf8"), p.returncode, p.stderr.decode("utf8")
def lit(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t").replace("\r", "\\r") + '"'
with tempfile.TemporaryDirectory() as d:
    for n, s in FILES.items():
        os.makedirs(os.path.dirname(os.path.join(d, n)) or d, exist_ok=True)
        open(os.path.join(d, n), "wb").write(s.encode("latin-1") if n == "proj/latin.py" else s.encode("utf8"))
    out = ['$lang: 6;', '# generated by gen_style_lint_test.py: style_lint_main against flake8 7.5 (pycodestyle 2.15, pyflakes 4.1, mccabe 0.7) on the same files.',
           '$import: ../../../vetra/vdk/vre/vlib/stdlib/devtools/code_quality/style_lint/driver;',
           '$fn: say(s: str) -> void { $sys_call(1, 1, s.ptr, s.len); }',
           '# <ESC> in a text stands for the escape byte (27); <E9> for the byte 0xE9',
           '$fn: w(s: str) -> $list[uint8] { $var: $list[uint8] t <- []; $var: uint64 i <- 0; $while (i < s.len) { $if (i + 4 < s.len && s[i] == 60 && s[i + 1] == 69 && s[i + 2] == 83 && s[i + 3] == 67 && s[i + 4] == 62) { t.push(27); i <- i + 5; } $elif (i + 3 < s.len && s[i] == 60 && s[i + 1] == 69 && s[i + 2] == 57 && s[i + 3] == 62) { t.push(233); i <- i + 4; } $else { t.push(s[i]); i <- i + 1; } } $ret t; }',
           '$fn: eq(a: &$list[uint8], b: &$list[uint8]) -> bool { $if (a.len() != b.len()) { $ret false; } $var: uint64 i <- 0; $while (i < a.len() as uint64) { $if (a[i] != b[i]) { $ret false; } i <- i + 1; } $ret true; }',
           '$fn: files(names: &mut $list[$list[uint8]], srcs: &mut $list[$list[uint8]]) -> void {']
    for n, s in FILES.items():
        t = s.replace("\xe9", "<E9>") if n == "proj/latin.py" else s
        out.append("    names.push(w(%s)); srcs.push(w(%s));" % (lit(n), lit(t)))
    out.append('}')
    out.append('$fn: run(tag: str, argv: &$list[$list[uint8]], want: &$list[uint8], rc: int64) -> uint64 {')
    out += ['    $var: $list[$list[uint8]] names <- []; $var: $list[$list[uint8]] srcs <- []; files(&mut names, &mut srcs);',
            '    $var: $list[uint8] out <- []; $var: $list[uint8] err <- []; $var: $list[uint8] on <- []; $var: $list[uint8] of <- []; $var: $list[uint8] stdin <- [];',
            '    $var: int64 got <- style_lint_main(argv, &names, &srcs, &[], &[], &w("/w"), &[], &stdin, &mut out, &mut err, &mut on, &mut of);',
            '    $if (!eq(&out, want) || got != rc) { say(tag); $ret 1; }', '    $ret 0;', '}']
    out.append('$fn: main() -> int64 {\n    $var: uint64 bad <- 0;')
    n_ok = 0
    for k, argv in enumerate(SCEN):
        o, rc, e = real(argv, d)
        if rc == 2: continue  # the usage errors go to standard error: the exit status is compared by the scenarios below
        o = o.replace(d, "/w").replace("\x1b", "<ESC>")
        out.append('    {\n        $var: $list[$list[uint8]] av <- [w("flake8")];' + "".join(' av.push(w(%s));' % lit(a) for a in argv))
        out.append('        bad <- bad + run(%s, &av, &w(%s), %d);\n    }' % (lit("scenario %d differs\n" % k), lit(o), rc))
        n_ok += 1
    for k, argv in enumerate(SCEN):
        o, rc, e = real(argv, d)
        if rc != 2: continue
        out.append('    {\n        $var: $list[$list[uint8]] av <- [w("flake8")];' + "".join(' av.push(w(%s));' % lit(a) for a in argv))
        out.append('        bad <- bad + run(%s, &av, &w(""), 2);\n    }' % lit("usage scenario %d differs\n" % k))
        n_ok += 1
    out.append('    $if (bad > 0) { $ret 1; }\n    $ret 0;\n}')
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "style_lint_test.vtra"), "w").write("\n".join(out) + "\n")
print(n_ok, "scenarios")
