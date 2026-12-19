# cli_terminal_check.py BINARY : runs the cli_terminal_test binary without a terminal and under a pseudo terminal, with real pagers, and checks what it printed.
import os, pty, subprocess, sys, struct, fcntl, termios, select
binary = sys.argv[1]
bad = 0
def check(ok, what):
    global bad
    if not ok:
        bad += 1; print("FAIL:", what)
def run_plain(env):
    return subprocess.run([binary], env=env, capture_output=True, timeout=20).stdout.decode()
def run_pty(env, rows, cols):
    pid, fd = pty.fork()
    if pid == 0:
        os.execve(binary, [binary], env)
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", rows, cols, 0, 0))
    out = b""
    while True:
        r, _, _ = select.select([fd], [], [], 15)
        if not r: break
        try: d = os.read(fd, 4096)
        except OSError: break
        if not d: break
        out += d
    os.waitpid(pid, 0)
    return out.decode().replace("\r\n", "\n")
base = {"PATH": "/usr/bin:/bin", "TERM": "xterm"}
o = run_plain(dict(base, COLUMNS="100", LINES="30"))
check("size status=0 cols=100 rows=30" in o, "size from COLUMNS and LINES without a terminal: " + o)
check("page line one\npage line two\n" in o and "pager status=0" in o, "plain text without a terminal")
o = run_plain(base)
check("size status=10554" in o, "no terminal and no variables: not a tty: " + o)
o = run_pty(dict(base, PAGER="cat"), 40, 120)
check("size status=0 cols=120 rows=40" in o, "size of the pseudo terminal: " + o)
check("page line one\npage line two\n" in o and "pager status=0" in o, "text through the pager cat: " + o)
o = run_pty(dict(base, PAGER="tr a-z A-Z"), 40, 120)
check("PAGE LINE ONE\nPAGE LINE TWO\n" in o, "the pager really processed the text: " + o)
o = run_pty(dict(base, PAGER="/no/such/pager"), 40, 120)
check("page line one" in o and "pager status=10547" in o, "missing pager: text is still shown, status 10547: " + o)
o = run_pty(dict(base, PAGER="true"), 40, 120)
check("pager status=0" in o, "a pager that ignores its input is not an error: " + o)
print("cli terminal check:", "ok" if bad == 0 else "%d failures" % bad)
sys.exit(1 if bad else 0)
