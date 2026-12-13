# usage: python3 -I crosscheck_bsd.py <folder with openbsd.master, freebsd.master, netbsd.master (sys/kern/syscalls.master of each system)> <system.vtra>
# checks every syscall row of the three BSD tables against the master file of its system; prints the rows that differ (exit 1 if any)
import re, sys
D = sys.argv[1].rstrip("/") + "/"
def openbsd():
    d={}
    for l in open(D+"openbsd.master").read().replace('\\\n',' ').splitlines():
        m=re.match(r'(\d+)\s+(STD|NODEF|NOARGS)\b[^{]*\{[^(]*?\b(?:sys_)?(\w+)\(',l)
        if m: d[m.group(3)]=int(m.group(1))
    return d
def freebsd():
    d={}; t=open(D+"freebsd.master").read()
    for m in re.finditer(r'^(\d+)\s+\S+\s+(STD|NOPROTO|NODEF)[^{\n]*\{\s*(?:[\w\s\*]*?)\b(\w+)\s*\(',t,re.M|re.S):
        d.setdefault(m.group(3),int(m.group(1)))
    return d
def netbsd():
    d={}
    for l in open(D+"netbsd.master").read().replace('\\\n',' ').splitlines():
        m=re.match(r'(\d+)\s+([^{]*)\{\s*[^|{]*\|sys\|(\w*)\|(\w+)(?:\(|_)',l)
        if m and 'COMPAT' not in m.group(2) and 'OBSOL' not in m.group(2):
            d.setdefault(m.group(4),int(m.group(1)))
            if m.group(3): d[m.group(4)+m.group(3)]=int(m.group(1))
    return d
CAND={"pread64":["pread"],"pwrite64":["pwrite"],"exit_group":["exit","_exit"],"exit":["exit","_exit"],"newfstatat":["fstatat"],"getdents64":["getdirentries","getdents"],"getrandom":["getrandom","getentropy"],"getcwd":["__getcwd","getcwd"],"pipe":["pipe"],"gettid":["_lwp_self","gettid","getthrid"],"clock_gettime":["clock_gettime50","clock_gettime"],"nanosleep":["nanosleep50","nanosleep"],"gettimeofday":["gettimeofday50","gettimeofday"],"fstat":["fstat50","fstat"],"getpid":["getpid_with_ppid","getpid"],"getppid":["getppid"],"getuid":["getuid_with_euid","getuid"],"geteuid":["geteuid"],"getgid":["getgid_with_egid","getgid"],"getegid":["getegid"],"futex":["futex","_umtx_op"],"wait4":["wait450","wait4"],"mmap":["mmap"],"sysinfo":[],"tgkill":[],"prlimit64":[],"sched_setaffinity":[],"sched_getaffinity":[],"set_tid_address":[]}
src = open(sys.argv[2]).read()
bad = 0
for name, fn in (("openbsd", openbsd), ("freebsd", freebsd), ("netbsd", netbsd)):
    m = fn()
    rows = {k: int(v) for k, v in re.findall(r'"%s/syscall/(\w+)", \d+, "(\d+)"' % name, src)}
    ok = 0
    for k, v in rows.items():
        got = [m[x] for x in CAND.get(k, [k]) if x in m]
        if got and v in got: ok += 1
        else: bad += 1; print(name, k, v, "master:", got)
    print(name, ok, "rows agree with the master of the system")
sys.exit(1 if bad else 0)
