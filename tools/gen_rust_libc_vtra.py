#!/usr/bin/env python3
"""Generate Vetra `$const` modules for the integer constants of the Rust `libc` crate that the ledger lists.

usage: python3 -I tools/gen_rust_libc_vtra.py <rows.tsv written by tools/ledger_audit.py> <empty work folder>

One module per target (x86_64 Linux, x86_64 macOS, x86_64 Windows GNU). Every value is what rustc computes for that
target: a probe crate declares a static for each name and the value is read from the LLVM IR, so nothing is typed by
hand and nothing has to run on the target. A name the target does not define, or that is not an integer, is left out.
The Linux module leaves out what vlib already declares. Needs the `libc` crate in the local cargo registry and the
targets installed with rustup.
"""
import csv
import glob
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "vetra/vdk/vre/vlib/_base/os/libc_consts")
TARGETS = {"linux": "x86_64-unknown-linux-gnu", "darwin": "x86_64-apple-darwin", "windows": "x86_64-pc-windows-gnu"}


def wanted_names(rows):
    csv.field_size_limit(10 ** 9)
    missing = {l.split("\t")[1] for l in open(rows) if l.split("\t")[7] == "missing"}
    ledger = csv.DictReader(open(os.path.join(ROOT, "docs/std/ledger/rust_libraries.tsv")), delimiter="\t",
                            quoting=csv.QUOTE_NONE)
    return sorted({r["name"] for r in ledger if r["id"] in missing and "library=libc" in r["notes"]
                   and r["kind"] in ("constant", "enumerator") and re.fullmatch(r"[A-Za-z_]\w*", r["name"])
                   and r["name"] != "_" and not re.match(r"__(?!_)|.*(?<!_)__$", r["name"])})


def value_of(text):
    """The value of an i128 initialiser in LLVM IR."""
    if text.startswith("zeroinitializer"):
        return 0
    m = re.match(r'c"((?:\\[0-9A-F]{2}|\\\\|[^"\\])*)"', text)
    if m:
        data = bytearray()
        for part in re.findall(r"\\[0-9A-F]{2}|\\\\|[^\\]", m.group(1)):
            data.append(92 if part == "\\\\" else int(part[1:], 16) if part[0] == "\\" else ord(part))
        return int.from_bytes(data, "little", signed=True)
    return int(re.match(r"-?\d+", text).group())


def probe(target, names, work, version):
    os.makedirs(os.path.join(work, "src"), exist_ok=True)
    with open(os.path.join(work, "Cargo.toml"), "w") as f:
        f.write('[package]\nname = "probe"\nversion = "0.0.0"\nedition = "2021"\n'
                '[dependencies]\nlibc = "=%s"\n[workspace]\n' % version)
    wanted = list(names)
    while True:
        with open(os.path.join(work, "src/lib.rs"), "w") as f:
            f.write("#![allow(warnings)]\n#![allow(arithmetic_overflow)]\n")
            for n in wanted:
                f.write("#[no_mangle] pub static VP_%s: i128 = libc::%s as i128;\n" % (n, n))
        r = subprocess.run(["cargo", "rustc", "--offline", "--release", "--lib", "--target", target,
                            "--message-format=short", "--", "--emit=llvm-ir", "--cap-lints=allow"],
                           cwd=work, capture_output=True, text=True)
        if r.returncode == 0:
            break
        bad = {int(n) - 3 for n in re.findall(r"^src/lib\.rs:(\d+):\d+: error", r.stderr, re.M)}
        if not bad:
            sys.exit(r.stderr[-3000:])
        wanted = [n for i, n in enumerate(wanted) if i not in bad]
    values = {}
    for path in glob.glob(os.path.join(work, "target", target, "release/deps/probe-*.ll")):
        for m in re.finditer(r"^@VP_(\w+) = .*?constant (?:i128|\[16 x i8\]) (.*)$", open(path).read(), re.M):
            values[m.group(1)] = value_of(m.group(2))
    absent = set(wanted) - set(values)
    assert not absent, (target, len(absent), sorted(absent)[:5])
    return values


def declared():
    taken = set()
    for folder, _, files in os.walk(os.path.join(ROOT, "vetra/vdk/vre/vlib")):
        for name in files:
            if name.endswith(".vtra") and folder != OUT:
                text = open(os.path.join(folder, name), errors="replace").read()
                taken.update(re.findall(r"^\s*(?:\$pub\s+)?\$(?:const|static):[^\n]*?\b([A-Za-z_]\w*)\s*(?:<-|;)", text, re.M))
    return taken


def literal(name, v):
    if v > 0x7FFFFFFFFFFFFFFF:
        return "$const: uint64 %s <- 0x%X;" % (name, v)
    if v == -0x8000000000000000:
        return "$const: int64 %s <- 0 - 9223372036854775807 - 1;" % name
    if v < 0:
        return "$const: int64 %s <- 0 - %d;" % (name, -v)
    return "$const: int64 %s <- %d;" % (name, v)


def main():
    rows, work = sys.argv[1], os.path.abspath(sys.argv[2])
    names = wanted_names(rows)
    version = max((os.path.basename(p)[len("libc-"):] for p in
                   glob.glob(os.path.expanduser("~/.cargo/registry/src/*/libc-*"))),
                  key=lambda v: [int(x) for x in re.findall(r"\d+", v)])
    os.makedirs(OUT, exist_ok=True)
    taken = declared()
    for platform, target in TARGETS.items():
        values = probe(target, names, os.path.join(work, platform), version)
        # the crate declares CLONE_INTO_CGROUP as a c_int, which truncates the kernel's 1 << 33 to 0
        values.pop("CLONE_INTO_CGROUP", None)
        keep = [n for n in names if n in values and -0x8000000000000000 <= values[n] < 2 ** 64
                and not (platform == "linux" and n in taken)]
        with open(os.path.join(OUT, "%s.vtra" % platform), "w") as f:
            f.write("$lang: 6;\n# %s.vtra : integer constants of the C library on %s, as the Rust libc crate %s defines\n"
                    "# them. Generated by tools/gen_rust_libc_vtra.py; do not edit by hand.\n" % (platform, target, version))
            f.write("".join(literal(n, values[n]) + "\n" for n in keep))
            f.write("$export: $all;\n")
        print(platform, "defined on the target:", len(values), "written:", len(keep))
    with open(os.path.join(OUT, "vpi.vtra"), "w") as f:
        f.write("$lang: 6;\n# vpi.vtra : C library constants of the host platform (Linux). darwin.vtra and windows.vtra reuse the\n"
                "# same names with other values, so import those by name.\n$pub $module: linux;\n$export: $all;\n")


if __name__ == "__main__":
    main()
