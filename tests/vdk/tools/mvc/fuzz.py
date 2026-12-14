#!/usr/bin/env python3
"""Damaged input for the front end of mvc: no crash, no hang, no output file after a refusal, and a named error.

usage: fuzz.py MVC SCRATCH [--count N] [--seed S]
"""
import argparse
import glob
import os
import random
import resource
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "../../../.."))
PIECES = ["{", "}", "(", ")", "[", "]", ";", ",", ":", "<-", "->", "=>", "::", "$fn:", "$var:", "$const:", "$struct:", "$union:", "$enum:", "$if", "$else", "$while",
          "$loop", "$match", "$ret", "$break", "$unsafe", "$asm:", "$extern:", "$import:", "$module:", "@naked", "@interrupt", "@section", "@align", "@repr",
          "int64", "uint8", "float64", "float80", "Arr", "ptr", "bool", "void", "*", "**", "&", "+", "-", "/", "//", "%", "+%", "<&s", "==", "!", "~", ".", "..", "_",
          "\"", "'", "\\", "# <BYPASS::$checks:$bounds>", "# </BYPASS::$checks:$bounds>", "# <SYNC::$order:$program>", "/*", "*/", "#", "0x", "1e999", "99999999999999999999",
          "main", "x", "true", "false", " ", "\n", "\x00", "\xff", "$sys_write", "atomic_load", "MemoryOrder::SeqCst", "$sizeof", "$lang: 6;", "as"]


def damage(rng, text):
    data = text
    for _ in range(rng.randrange(1, 6)):
        k = rng.randrange(8)
        n = len(data)
        if n == 0:
            data = rng.choice(PIECES)
            continue
        i = rng.randrange(n)
        j = min(n, i + rng.randrange(1, 60))
        if k == 0:
            data = data[:i] + data[j:]
        elif k == 1:
            data = data[:i] + rng.choice(PIECES) + data[i:]
        elif k == 2:
            data = data[:i] + rng.choice(PIECES) + data[j:]
        elif k == 3:
            data = data[:i]
        elif k == 4:
            data = data[:i] + data[i:j] * rng.randrange(2, 6) + data[j:]
        elif k == 5:
            a = rng.randrange(n)
            data = data[:i] + data[a:a + rng.randrange(1, 200)] + data[i:]
        elif k == 6:
            data = data[:i] + chr(rng.randrange(256)) + data[i + 1:]
        else:
            piece = rng.choice(["(", "[", "{", "*", "-", "!", "&", "$if true {", "Arr["])
            data = data[:i] + piece * rng.choice([50, 5000, 200000]) + data[i:]
    return data


def limits():
    resource.setrlimit(resource.RLIMIT_CPU, (20, 20))
    resource.setrlimit(resource.RLIMIT_FSIZE, (1 << 30, 1 << 30))
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("mvc")
    ap.add_argument("scratch")
    ap.add_argument("--count", type=int, default=3000)
    ap.add_argument("--seed", type=int, default=1)
    a = ap.parse_args()
    os.makedirs(a.scratch, exist_ok=True)
    seeds = []
    for pattern in ("tests/vdk/tools/mvc/run/*.vtra", "tests/vdk/tools/mvc/compare/*.vtra", "vetra/vdk/tools/vetrac/mvc/library/user/*.vtra",
                    "vetra/vdk/tools/vetrac/mvc/library/core/*.vtra", "vetra/vdk/tools/vetrac/mvc/library/kernel/*.vtra",
                    "vetra/vdk/tools/vetrac/mvc/front/*.vtra", "vetra/vdk/tools/vetrac/mvc/middle/*.vtra"):
        for path in sorted(glob.glob(os.path.join(ROOT, pattern))):
            with open(path, "rb") as f:
                seeds.append((path, f.read().decode("latin-1")))
    rng = random.Random(a.seed)
    source = os.path.join(a.scratch, "damaged.vtra")
    out = os.path.join(a.scratch, "damaged.o")
    accepted = refused = 0
    failed = []
    for n in range(a.count):
        origin, text = rng.choice(seeds)
        if len(text) > 12000 and rng.random() < 0.8:
            start = rng.randrange(len(text) - 6000)
            start = text.find("\n$fn:", start)
            text = "$lang: 6;\n" + text[max(start, 0):max(start, 0) + 6000]
        data = damage(rng, text)
        with open(source, "wb") as f:
            f.write(data.encode("latin-1", errors="replace"))
        if os.path.exists(out):
            os.unlink(out)
        profile = rng.choice(["user", "kernel", "firmware"])
        cmd = [a.mvc, "build", "--profile=" + profile, "--bypass=permit", source, "-o", out]
        if rng.random() < 0.1:
            cmd.insert(2, "--seed-dialect")
        problem = None
        try:
            p = subprocess.run(cmd, capture_output=True, stdin=subprocess.DEVNULL, timeout=30, preexec_fn=limits)
        except subprocess.TimeoutExpired:
            problem = "hang"
        else:
            err = p.stderr.decode("latin-1")
            if p.returncode == 0:
                accepted += 1
                if not os.path.exists(out):
                    problem = "accepted without output"
            elif p.returncode in (1, 2):
                refused += 1
                if os.path.exists(out):
                    problem = "output left after a refusal"
                elif "error[" not in err and "mvc:" not in err:
                    problem = "refused without a message"
                elif "Error:" in err and "$asm" not in data:
                    # damaged instructions inside an assembly body are for the assembler to refuse; nothing else may reach it broken
                    problem = "the assembler refused what mvc accepted: " + err[:200]
            else:
                problem = "status %d: %s" % (p.returncode, err[:200])
        if problem:
            keep = os.path.join(a.scratch, "failure%d.vtra" % n)
            os.replace(source, keep)
            failed.append(keep)
            print("FAIL case %d (%s, from %s): %s" % (n, profile, os.path.basename(origin), problem))
            if len(failed) >= 15:
                break
    leftovers = [x for x in os.listdir(a.scratch) if x.endswith((".runtime.s", ".runtime.o"))]
    if leftovers:
        print("FAIL temporary files left: %s" % leftovers[:5])
    print("fuzz: %d cases, %d accepted, %d refused, %d failed" % (n + 1, accepted, refused, len(failed) + len(leftovers)))
    return 1 if failed or leftovers else 0


if __name__ == "__main__":
    sys.exit(main())
