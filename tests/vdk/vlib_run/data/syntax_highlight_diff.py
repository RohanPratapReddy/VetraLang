# syntax_highlight_diff.py FILTER_BINARY [CORPUS_DIR] : differential test of editor_support/syntax_highlight against Pygments (the reference), using the filter built from syntax_highlight_cli_test.vtra.
# Token streams are compared with the 63 types of tokens.vtra (a Pygments type outside it is taken to its nearest parent in the table), whitespace and plain text are one class, adjacent tokens of one class merge, a line feed ends a comment.
# The html and terminal256 outputs are compared byte for byte (html) and by the style of every character (terminal256).
import os, re, subprocess, sys
from pygments import highlight
from pygments.lexers import get_lexer_by_name
from pygments.formatters import HtmlFormatter, Terminal256Formatter
from pygments import token as T

IDS = ['Token','Text','Text.Whitespace','Escape','Error','Other','Keyword','Keyword.Constant','Keyword.Declaration','Keyword.Namespace','Keyword.Reserved','Keyword.Type','Name','Name.Builtin','Name.Class','Name.Constant','Name.Decorator','Name.Exception','Name.Function','Name.Namespace','Name.Tag','Name.Variable','Literal','Literal.String','Literal.String.Doc','Literal.String.Escape','Literal.String.Interpol','Literal.String.Single','Literal.String.Double','Literal.Number','Literal.Number.Float','Literal.Number.Hex','Literal.Number.Integer','Operator','Operator.Word','Punctuation','Comment','Comment.Hashbang','Comment.Multiline','Comment.Preproc','Comment.Single','Comment.Special']
IDS += ['Generic','Generic.Deleted','Generic.Emph','Generic.Error','Generic.Heading','Generic.Inserted','Generic.Output','Generic.Prompt','Generic.Strong','Generic.Subheading','Generic.Traceback','Name.Attribute','Comment.PreprocFile','Name.Builtin.Pseudo','Literal.String.Affix','Literal.Number.Oct','Literal.Number.Bin','Literal.String.Char','Name.Variable.Magic','Name.Function.Magic','Literal.String.Backtick']
def tid(tt):
    while tt is not T.Token:
        s = str(tt)[6:]
        if s in IDS: return IDS.index(s)
        tt = tt.parent
    return 0
WS = (1, 2)
def norm(tokens):
    # tokens: (type id, text) -> merged classes with whitespace and text unified
    out = []
    for t, v in tokens:
        if t in (36, 37, 38, 39, 40, 41) and v.endswith("\n"):
            parts = [(t, v.rstrip("\n")), (2, v[len(v.rstrip("\n")):])]
        else: parts = [(t, v)]
        for t2, v2 in parts:
            if not v2: continue
            if t2 in WS: t2 = 2
            if out and out[-1][0] == t2: out[-1] = (t2, out[-1][1] + v2)
            else: out.append((t2, v2))
    return out
binary = sys.argv[1]
corpus = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "syntax_corpus")
bad = 0
def fail(what, mine, theirs):
    global bad
    bad += 1
    if isinstance(mine, str) and isinstance(theirs, str):
        k = 0
        while k < min(len(mine), len(theirs)) and mine[k] == theirs[k]: k += 1
        lo = max(0, k - 60); mine = mine[lo:k + 120]; theirs = theirs[lo:k + 120]
    if bad <= 10: print("FAIL:", what, "\n  mine: ", repr(mine)[:500], "\n  ref:  ", repr(theirs)[:500])
def run(mode, lang, text, extra=None):
    env = {"PATH": "/usr/bin:/bin", "SH_MODE": mode, "SH_LANG": lang}
    env.update(extra or {})
    return subprocess.run([binary], input=text.encode(), env=env, capture_output=True, timeout=60).stdout.decode()
def mine_tokens(lang, text):
    raw = run("lex", lang, text)
    b = text.encode()
    toks = []
    for line in raw.split("\n"):
        if not line: continue
        t, s, e = map(int, line.split())
        toks.append((t, b[s:e].decode("utf-8", "replace")))
    return toks
def ref_tokens(lang, text):
    lx = get_lexer_by_name(lang, stripnl=False, ensurenl=False)
    return [(tid(t), v) for t, v in lx.get_tokens(text)]
def sgr_chars(s):
    out = []; cur = None; i = 0
    while i < len(s):
        if s[i] == "\x1b":
            j = s.index("m", i); cur = None if s[i+2:j] in ("39", "39;00", "00") else s[i+2:j]; i = j + 1
        else: out.append((s[i], cur)); i += 1
    return out
cases = []
for name in sorted(os.listdir(corpus)):
    ext = name.rsplit(".", 1)[-1]
    lang = {"py": "python", "c": "c", "json": "json", "sh": "bash", "ini": "ini"}.get(ext)
    if lang: cases.append((lang, name, open(os.path.join(corpus, name), encoding="utf-8").read()))
total = 0
for lang, name, text in cases:
    # the whole file, then every prefix of lines (small files only), so unterminated constructs are exercised
    pieces = [text]
    lines = text.split("\n")
    for k in range(1, len(lines)):
        pieces.append("\n".join(lines[:k]) + "\n")
    for piece in pieces[:60]:
        total += 1
        a = norm(mine_tokens(lang, piece)); b = norm(ref_tokens(lang, piece))
        if a != b:
            # report the first difference only
            for x, y in zip(a, b):
                if x != y: fail("%s (%s) first difference" % (name, lang), x, (y[0], y[1])); break
            else: fail("%s (%s) token count %d vs %d" % (name, lang, len(a), len(b)), a[-3:], b[-3:])
            break
    # outputs on the whole text
    for style in ("default", "monokai"):
        theirs = highlight(text, get_lexer_by_name(lang, stripnl=False, ensurenl=False), Terminal256Formatter(style=style))
        mine = run("highlight", lang, text, {"SH_FORMAT": "terminal256", "SH_STYLE": style})
        a, b = sgr_chars(mine), sgr_chars(theirs)
        if a != b:
            k = 0
            while k < min(len(a), len(b)) and a[k] == b[k]: k += 1
            fail("terminal256 %s %s at char %d" % (name, style, k), a[max(0, k - 12):k + 12], b[max(0, k - 12):k + 12])
    theirs = highlight(text, get_lexer_by_name(lang, stripnl=False, ensurenl=False), HtmlFormatter(nowrap=True))
    mine = run("highlight", lang, text, {"SH_FORMAT": "html"})
    if mine != theirs: fail("html " + name, mine, theirs)
# guess
for text, want in [("#!/usr/bin/env python3\nprint(1)\n", "1"), ("#!/bin/sh\nls\n", "4"), ('{"a": 1}', "3"), ("#include <stdio.h>\nint main(void) {\n}\n", "2"), ("[core]\nname = x\n", "5"), ("def f(x):\n    return x\n", "1")]:
    got = run("guess", "", text)
    if got != want: fail("guess_lexer of %r" % text, got, want)
print("syntax highlight differential check (%d prefix runs):" % total, "ok" if bad == 0 else "%d failures" % bad)
sys.exit(1 if bad else 0)
