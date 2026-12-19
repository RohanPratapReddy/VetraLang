# terminal_render_diff.py FILTER_BINARY : differential test of terminal/render against rich (the reference implementation), using the filter built from terminal_render_cli_test.vtra.
# Compares: pretty_repr, print_json, markup (as the style of every visible character, since rich writes the same style with different sequences), the panel, and the colour system decision.
import io, json, os, random, re, subprocess, sys
from rich.console import Console
from rich.panel import Panel
from rich.pretty import pretty_repr
from rich import box
from rich.errors import MarkupError

binary = sys.argv[1]
seed = int(sys.argv[2]) if len(sys.argv) > 2 else 7
rnd = random.Random(seed)
bad = 0
def fail(what, mine, theirs):
    global bad
    bad += 1
    if bad <= 12: print("FAIL:", what, "\n  mine:  ", repr(mine), "\n  rich:  ", repr(theirs))
def run(mode, text, env=None):
    e = {"PATH": "/usr/bin:/bin", "TR_MODE": mode}
    e.update(env or {})
    return subprocess.run([binary], input=text.encode(), env=e, capture_output=True, timeout=30).stdout.decode()

WORDS = ["alpha", "beta", "gamma", "delta", "x", "yy", "zzz", "key", "value", "item", "name", "some text", "q-r", "a b c"]
def rand_value(depth):
    k = rnd.random()
    if depth > 3 or k < 0.35:
        c = rnd.random()
        if c < 0.3: return rnd.randint(-5, 100000)
        if c < 0.4: return rnd.choice([1.5, 0.25, -2.5, 10.125])
        if c < 0.5: return rnd.choice([True, False, None])
        return rnd.choice(WORDS)
    if k < 0.65: return [rand_value(depth + 1) for _ in range(rnd.randint(0, 5))]
    d = {}
    for _ in range(rnd.randint(0, 4)): d[rnd.choice(WORDS) + str(rnd.randint(0, 9))] = rand_value(depth + 1)
    return d
def py_to_json_repr(s):
    # rich prints Python reprs: strings in single quotes, True False None
    out = re.sub(r"\bTrue\b", "true", re.sub(r"\bFalse\b", "false", re.sub(r"\bNone\b", "null", s)))
    return out.replace("'", '"')
for _ in range(250):
    obj = rand_value(0)
    width = rnd.choice([10, 16, 20, 30, 40, 60, 80, 120])
    text = json.dumps(obj, ensure_ascii=False)
    theirs = py_to_json_repr(pretty_repr(obj, max_width=width))
    mine = run("pretty", text, {"COLUMNS": str(width), "LINES": "24"})
    if mine != theirs: fail("pretty_repr width %d of %s" % (width, text), mine, theirs)
    mine = run("json", text)
    theirs = json.dumps(obj, indent=2, ensure_ascii=False) + "\n"
    if mine != theirs: fail("print_json of %s" % text, mine, theirs)
# a syntax error is refused
for bad_text in ['{"a": }', '[1, 2] x', '{"a" 1}', '[1,]', '"abc', 'tru', '01', '1.', '{"a":1,}']:
    if not run("json", bad_text).startswith("error=11455"): fail("bad json accepted", run("json", bad_text), "error=11455")

# ---- markup: compare the style of every visible character
def decode(s):
    out = []; attrs = set(); fg = None; bg = None; i = 0
    codes_attr = {1:"bold",2:"dim",3:"italic",4:"underline",5:"blink",6:"blink2",7:"reverse",8:"conceal",9:"strike",21:"underline2",51:"frame",52:"encircle",53:"overline"}
    while i < len(s):
        if s[i] == "\x1b" and i + 1 < len(s) and s[i+1] == "[":
            j = s.index("m", i); params = [int(p) if p else 0 for p in s[i+2:j].split(";")]; i = j + 1; k = 0
            while k < len(params):
                p = params[k]
                if p == 0: attrs = set(); fg = None; bg = None
                elif p in codes_attr: attrs.add(codes_attr[p])
                elif p == 22: attrs -= {"bold", "dim"}
                elif p == 23: attrs.discard("italic")
                elif p == 24: attrs -= {"underline", "underline2"}
                elif 30 <= p <= 37: fg = ("i", p - 30)
                elif 90 <= p <= 97: fg = ("i", p - 90 + 8)
                elif p == 39: fg = None
                elif 40 <= p <= 47: bg = ("i", p - 40)
                elif 100 <= p <= 107: bg = ("i", p - 100 + 8)
                elif p == 49: bg = None
                elif p in (38, 48):
                    if params[k+1] == 5: c = ("i", params[k+2]); k += 2
                    else: c = ("r", params[k+2], params[k+3], params[k+4]); k += 4
                    if p == 38: fg = c
                    else: bg = c
                k += 1
        else:
            out.append((s[i], frozenset(attrs), fg, bg)); i += 1
    return out
STYLES = ["bold", "italic", "underline", "dim", "red", "green", "bright_blue", "on blue", "#ff8800", "rgb(10,20,30)", "color(100)", "bold red", "bold red on white", "italic #00ff00 on rgb(1,2,3)", "not bold", "strike", "reverse"]
def rand_markup():
    parts = []; stack = []
    for _ in range(rnd.randint(1, 10)):
        k = rnd.random()
        if k < 0.35: parts.append(rnd.choice(["hello", "x", "some words", "a1", " ", "[1, 2]", "\\[escaped]", "\\\\[bold]lit", "\\\\\\[bold]lit"]))
        elif k < 0.7:
            st = rnd.choice(STYLES); stack.append(st); parts.append("[" + st + "]")
        elif stack:
            if rnd.random() < 0.5: stack.pop(); parts.append("[/]")
            else:
                n = rnd.randrange(len(stack)); name = stack[n]; del stack[n]; parts.append("[/" + name + "]")
    return "".join(parts)
def rich_render(markup):
    buf = io.StringIO()
    c = Console(file=buf, force_terminal=True, color_system="truecolor", width=10000, legacy_windows=False, _environ={})
    c.print(markup, end="", highlight=False, emoji=False)
    return buf.getvalue()
def to_truecolor(entry):
    return entry
for _ in range(400):
    markup = rand_markup()
    try: theirs = rich_render(markup)
    except MarkupError: theirs = None
    mine = run("markup", markup, {"TR_SYSTEM": "3"})
    if theirs is None:
        if not mine.startswith("error=11452"): fail("markup error expected: " + markup, mine, "MarkupError")
        continue
    if mine.startswith("error="): fail("markup refused: " + markup, mine, theirs); continue
    dm = [(c, a, f, b) for (c, a, f, b) in decode(mine)]
    dt = [(c, a, f, b) for (c, a, f, b) in decode(theirs)]
    if dm != dt: fail("markup style of " + markup, mine, theirs)
# ---- the colour downgrade of a few colours, against rich's own choice
# rich caches the rendered form of a style on the style itself whatever the colour system, so the reference for a downgrade is made in a fresh interpreter
ORACLE = "import io,sys\nfrom rich.console import Console\nbuf=io.StringIO(); c=Console(file=buf,force_terminal=True,color_system=sys.argv[2],width=1000,legacy_windows=False,_environ={})\nc.print(sys.argv[1],end='',highlight=False)\nsys.stdout.write(buf.getvalue())"
for markup, system, cs in [("[#ff8800]o[/]", "2", "256"), ("[#ff8800]o[/]", "1", "standard"), ("[color(200)]c[/]", "1", "standard"), ("[rgb(10,200,30)]g[/]", "2", "256"), ("[rgb(10,200,30)]g[/]", "1", "standard"), ("[color(100) on #123456]c[/]", "1", "standard")]:
    theirs = subprocess.run([sys.executable, "-I", "-c", ORACLE, markup, cs], capture_output=True).stdout.decode()
    mine = run("markup", markup, {"TR_SYSTEM": system})
    if decode(mine) != decode(theirs): fail("downgrade " + markup + " to " + cs, mine, theirs)
# ---- panel
LINEWORDS = ["alpha beta", "x", "some longer line of text", "ccc", "", "a", "tail"]
for _ in range(120):
    width = rnd.choice([20, 24, 30, 40, 60, 80])
    lines = [rnd.choice(LINEWORDS) for _ in range(rnd.randint(1, 5))]
    lines = [l[:width - 4] for l in lines]
    title = rnd.choice(["", "", "t", "title", "a longer title"])
    if len(title) > width - 8: title = ""
    text = "\n".join(lines)
    buf = io.StringIO(); c = Console(file=buf, force_terminal=False, width=width, color_system=None, legacy_windows=False, _environ={})
    c.print(Panel(text, title=title or None, box=box.ROUNDED), end="")
    theirs = buf.getvalue()
    mine = run("panel", text, {"COLUMNS": str(width), "LINES": "24", "TR_TITLE": title})
    if mine.rstrip("\n") != theirs.rstrip("\n"): fail("panel width %d title %r of %r" % (width, title, text), mine, theirs)
# ---- the colour system
for env in [{"TERM": "xterm"}, {"TERM": "xterm-256color"}, {"TERM": "dumb"}, {"TERM": "unknown"}, {"COLORTERM": "truecolor", "TERM": "xterm"}, {"COLORTERM": "24bit"}, {"TERM": "linux"}, {"TERM": "screen"}, {"TERM": "xterm-kitty"}, {"TERM": "rxvt-16color"}, {"TERM": "XTERM-256COLOR"}, {}]:
    c2 = Console(force_terminal=True, _environ=env)
    want = {None: "0", "standard": "1", "256": "2", "truecolor": "3"}[c2.color_system]
    e = dict(env); e["FORCE_COLOR"] = "1"
    got = run("detect", "", e)
    if got != want: fail("color system of %r" % env, got, want)
if run("detect", "", {"TERM": "xterm"}) != "0": fail("no terminal, no colour", run("detect", "", {"TERM": "xterm"}), "0")
print("terminal render differential check:", "ok" if bad == 0 else "%d failures" % bad)
sys.exit(1 if bad else 0)
