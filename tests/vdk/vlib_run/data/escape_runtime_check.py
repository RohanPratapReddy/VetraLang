# escape_runtime_check.py BINARY : runs escape_runtime_test without a terminal (environments with and without colour switches) and under a pseudo terminal, and checks the bytes it wrote.
import os, pty, subprocess, sys, struct, fcntl, termios, select
binary = sys.argv[1]
bad = 0
def check(ok, what):
    global bad
    if not ok:
        bad += 1; print("FAIL:", what)
def plain(extra):
    env = {"PATH": "/usr/bin:/bin"}; env.update(extra)
    return subprocess.run([binary], env=env, capture_output=True, timeout=20).stdout.decode()
def tty(extra, rows=30, cols=90):
    env = {"PATH": "/usr/bin:/bin"}; env.update(extra)
    pid, fd = pty.fork()
    if pid == 0: os.execve(binary, [binary], env)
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
# without a terminal: no colour, ANSI stripped by colorama's default policy
o = plain({"TERM": "xterm"})
check("can=0\nhello\nrgb\n" in o, "text and rgb stay plain without a terminal: " + repr(o))
check("rgbstatus=11894\n" in o, "rgb above 0xFFFFFF is an unknown colour")
check("init=0\ngreen plain\nwrote=" in o, "colorama strips escape sequences when stdout is not a terminal: " + repr(o))
check("\x1b[1mbold\x1b[0m\n" in o, "after deinit data goes through unchanged")
check("autoreset-without-wrap=11886" in o and "fix=0" in o, "autoreset without wrap is refused; nothing to fix on POSIX")
check("info st=11888" in o, "no terminal, no screen buffer info")
# FORCE_COLOR turns colour on without a terminal; NO_COLOR beats nothing but FORCE_COLOR argument: check each switch
o = plain({"TERM": "xterm", "FORCE_COLOR": "1"})
check("can=1\n\x1b[47m\x1b[31mhello\x1b[0m\n\x1b[38;2;255;0;255mrgb\x1b[0m\n" in o, "FORCE_COLOR gives colour: " + repr(o))
o = plain({"TERM": "xterm", "FORCE_COLOR": "1", "NO_COLOR": ""})
check("can=0" in o, "NO_COLOR present, even empty, wins over FORCE_COLOR")
o = plain({"TERM": "xterm", "FORCE_COLOR": "1", "ANSI_COLORS_DISABLED": "1"})
check("can=0" in o, "ANSI_COLORS_DISABLED")
o = plain({"TERM": "dumb", "FORCE_COLOR": "1"})
check("can=1" in o, "FORCE_COLOR is checked before TERM=dumb")
# under a terminal
o = tty({"TERM": "xterm"})
check("can=1\n\x1b[47m\x1b[31mhello\x1b[0m\n" in o, "colour on a terminal: " + repr(o))
check("\x1b[32mgreen\x1b[0m plain\n\x1b[0m" in o, "colorama keeps sequences on a terminal and appends the autoreset: " + repr(o))
check("\x1b[0;91;44m" in o, "attribute 12+16 -> bright red on blue: " + repr(o))
check("\x1b[0;37;102m" in o or "\x1b[0;37;42m" in o, "attribute 7+128+32: " + repr(o))
check("info st=0 cols=90 rows=30 attr=7" in o, "screen buffer info of the pseudo terminal: " + repr(o))
o = tty({"TERM": "dumb"})
check("can=0" in o, "TERM=dumb on a terminal")
print("escape runtime check:", "ok" if bad == 0 else "%d failures" % bad)
sys.exit(1 if bad else 0)
