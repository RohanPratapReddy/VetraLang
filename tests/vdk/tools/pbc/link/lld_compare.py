#!/usr/bin/env python3
"""pbc's own linker (--ld=mvc) against LLD (docs/platform/vdk/35-mvc-linker.md).

Every case is built twice from the same unit, the same objects and the same script: once with --ld=mvc and once with LLD. Compared: the
entry; the loaded sections by name, address, size and bytes; the values of the global and weak symbols; the debug sections .debug_info,
.debug_line and .debug_addr. Allowed to differ: a byte of a code section that the own linker leaves zero outside every symbol that has a
size (LLD fills such gaps with trap bytes). LLD does not link 32 bit SPARC: not compared.

Written, not run: the command lines of the two tools are kept in the functions mvc_unit and link_image, the only places to change when a
flag differs. The old program (mvc driving both linkers) is in .dmp/.vbf/mvc_retired_tests/link.

Usage: lld_compare.py --mvc PATH --pbc PATH [--lld PATH] [--clang PATH] [--only NAME]
Scratch lives in a folder made under $TMPDIR, which must be set, and is removed at the end.
"""
import argparse, os, shutil, struct, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
FIXTURES = os.path.join(HERE, "..", "..", "mvc", "link", "fixtures")
UNIT = os.path.join(HERE, "..", "..", "mvc", "run", "parts", "linker_words.vtra")
ALLOWED_DEBUG = (".debug_info", ".debug_line", ".debug_addr")


class Image:
    """The parts of an ELF file that the comparison reads: header fields, section headers, the symbol table."""

    def __init__(self, data):
        if len(data) < 52 or data[:4] != b"\x7fELF":
            raise ValueError("not an ELF image")
        self.data = data
        self.wide = data[4] == 2
        self.big = data[5] == 2
        self.end = ">" if self.big else "<"
        e = self.end
        if self.wide:
            self.machine, = struct.unpack_from(e + "H", data, 18)
            self.entry = struct.unpack_from(e + "Q", data, 24)[0]
            shoff = struct.unpack_from(e + "Q", data, 40)[0]
            shentsize, shnum, shstrndx = struct.unpack_from(e + "HHH", data, 58)
        else:
            self.machine, = struct.unpack_from(e + "H", data, 18)
            self.entry = struct.unpack_from(e + "I", data, 24)[0]
            shoff = struct.unpack_from(e + "I", data, 32)[0]
            shentsize, shnum, shstrndx = struct.unpack_from(e + "HHH", data, 46)
        self.sections = []
        for i in range(shnum):
            at = shoff + i * shentsize
            if self.wide:
                name, kind, flags, addr, off, size, link, info, align, entsize = struct.unpack_from(e + "IIQQQQIIQQ", data, at)
            else:
                name, kind, flags, addr, off, size, link, info, align, entsize = struct.unpack_from(e + "IIIIIIIIII", data, at)
            self.sections.append(dict(name_at=name, kind=kind, flags=flags, addr=addr, off=off, size=size, link=link, entsize=entsize))
        names = self.sections[shstrndx] if shnum else None
        for s in self.sections:
            s["name"] = self.string(names, s["name_at"]) if names else ""
        self.symbols = self.read_symbols()

    def string(self, table, at):
        end = self.data.index(b"\0", table["off"] + at)
        return self.data[table["off"] + at:end].decode("latin-1")

    def read_symbols(self):
        out = []
        for s in self.sections:
            if s["kind"] != 2:
                continue
            strings = self.sections[s["link"]]
            step = s["entsize"] or (24 if self.wide else 16)
            for i in range(1, s["size"] // step):
                at = s["off"] + i * step
                if self.wide:
                    name, info, other, shndx, value, size = struct.unpack_from(self.end + "IBBHQQ", self.data, at)
                else:
                    name, value, size, info, other, shndx = struct.unpack_from(self.end + "IIIBBH", self.data, at)
                out.append(dict(name=self.string(strings, name), value=value, size=size, bind=info >> 4, shndx=shndx))
        return out

    def find(self, name):
        for s in self.sections:
            if s["name"] == name:
                return s
        return None

    def body(self, s):
        return self.data[s["off"]:s["off"] + s["size"]]


def covered(ours, address):
    """whether a symbol of the own image that has a size covers the address (the lowest bit of an Arm function address marks Thumb code)"""
    for sym in ours.symbols:
        start = sym["value"] - (sym["value"] & 1) if ours.machine == 40 else sym["value"]
        if sym["size"] > 0 and start <= address < start + sym["size"]:
            return True
    return False


def compare(ours, theirs, fail):
    if ours.wide != theirs.wide or ours.big != theirs.big:
        fail("not two images of one form")
        return
    if ours.entry != theirs.entry:
        fail("entries differ: %#x against %#x" % (ours.entry, theirs.entry))
    for a in ours.sections[1:]:
        loaded = (a["flags"] & 2) != 0
        if a["size"] == 0 or (not loaded and a["name"] not in ALLOWED_DEBUG):
            continue
        b = theirs.find(a["name"])
        if b is None:
            fail("LLD has no section " + a["name"])
            continue
        if a["size"] != b["size"]:
            fail("sizes differ of %s: %d against %d" % (a["name"], a["size"], b["size"]))
            continue
        if loaded and a["addr"] != b["addr"]:
            fail("addresses differ of %s: %#x against %#x" % (a["name"], a["addr"], b["addr"]))
            continue
        if a["kind"] == 8:
            continue
        mine, other = ours.body(a), theirs.body(b)
        if mine == other:
            continue
        for i in range(len(mine)):
            if mine[i] != other[i] and not ((a["flags"] & 4) != 0 and mine[i] == 0 and not covered(ours, a["addr"] + i)):
                fail("bytes differ in %s at %d" % (a["name"], i))
                break
    for b in theirs.sections[1:]:
        # the one section LLD may have that the own linker does not: on MIPS a global offset table of the two reserved entries
        reserved = ours.machine == 8 and b["name"] == ".got" and b["kind"] == 8 and b["size"] == 8
        if b["size"] != 0 and (b["flags"] & 2) != 0 and ours.find(b["name"]) is None and not reserved:
            fail("the own linker has no section " + b["name"])
    their_values = {s["name"]: s["value"] for s in theirs.symbols if s["bind"] != 0 and s["shndx"] != 0}
    for sym in ours.symbols:
        if sym["bind"] == 0 or sym["shndx"] == 0:
            continue
        if sym["name"] not in their_values:
            fail("LLD has no symbol " + sym["name"])
        elif their_values[sym["name"]] != sym["value"]:
            fail("symbol values differ: " + sym["name"])


def run(words, log):
    done = subprocess.run(words, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if done.returncode != 0:
        log.append(" ".join(words) + "\n" + done.stdout)
    return done.returncode == 0


def build_object(clang, source, out, triple_words, c_words):
    words = [clang] + triple_words
    if source.endswith(".c"):
        words += ["-g", "-O1", "-ffreestanding", "-fno-unwind-tables", "-fno-asynchronous-unwind-tables"] + c_words
    return words + ["-c", os.path.join(FIXTURES, source), "-o", out]


def mvc_unit(mvc, mvc_words, out):
    """the unit of the case, as a container"""
    return [mvc, "build"] + mvc_words + [UNIT, "-o", out]


def link_image(pbc, unit, objects, linker_word, pbc_words, out):
    """the container and the objects, linked with the linker that linker_word names"""
    return [pbc, "build", unit] + objects + pbc_words + [linker_word, "-o", out]


def wrapper_for_lld(lld, folder):
    """a program that the own build calls as its linker: it starts LLD with the same words and --no-relax and -O0 (the own linker relaxes
    nothing and merges no sections)"""
    path = os.path.join(folder, "lld_as_linker.sh")
    with open(path, "w") as f:
        f.write('#!/bin/sh\nexec "%s" "$@" --no-relax -O0\n' % lld)
    os.chmod(path, 0o755)
    return path


def cases():
    """(name, source, clang words, mvc words, pbc words, c words)"""
    flat = os.path.join(FIXTURES, "lld_flat.ld")
    placed = lambda target: ["--target=" + target, "--profile=firmware", "-T", flat]
    mips_c = ["-fno-pic", "-G0"]
    ppc = ["--chip=mpc860", "--chip-set=code.origin=0x100000", "--chip-set=code.size=1M", "--chip-set=data.origin=0x400000", "--chip-set=data.size=1M"]
    arm = ["--target=armv7m", "--profile=firmware", "-T", os.path.join(FIXTURES, "lld_arm.ld")]
    return [
        ("thumb", "lld_thumb.s", ["--target=thumbv7m-none-eabi"], arm, [], []),
        ("riscv narrow", "lld_riscv.s", ["--target=riscv32-unknown-elf", "-march=rv32imc", "-mabi=ilp32", "-mno-relax"], ["--chip=esp32c3"], [], []),
        ("riscv wide", "lld_riscv_wide.s", ["--target=riscv64-unknown-elf", "-march=rv64imac", "-mabi=lp64", "-mno-relax"], placed("riscv64"), [], []),
        ("aarch", "lld_aarch.s", ["--target=aarch64-unknown-elf"], placed("arm64"), [], []),
        ("loongarch", "lld_loongarch.s", ["--target=loongarch64-unknown-elf", "-msoft-float"], placed("loongarch64"), [], []),
        ("intel wide", "lld_intel.s", ["--target=x86_64-unknown-elf", "-fno-pic"], placed("x86_64"), [], []),
        ("intel narrow", "lld_intel.s", ["--target=i386-unknown-elf", "-fno-pic"], ["--chip=pc-multiboot"], [], []),
        ("mips", "lld_mips.s", ["--target=mipsel-unknown-elf", "-march=mips32r2", "-mno-abicalls", "-msoft-float"], ["--chip=pic32mx250f128b"], [], mips_c),
        ("powerpc", "lld_powerpc.s", ["--target=powerpc-unknown-eabi", "-mcpu=ppc", "-msoft-float"], ppc, [], []),
        ("hexagon", "lld_hexagon.s", ["--target=hexagon-unknown-elf", "-mv68"], placed("hexagon"), [], ["-G0"]),
    ]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mvc", required=True)
    ap.add_argument("--pbc", required=True)
    ap.add_argument("--lld", default=shutil.which("ld.lld") or "/usr/bin/ld.lld")
    ap.add_argument("--clang", default=shutil.which("clang") or "/usr/bin/clang")
    ap.add_argument("--only")
    args = ap.parse_args()
    if not os.path.exists(args.lld):
        print("LLD is needed: install it or name it with --lld")
        return 2
    scratch = os.environ.get("TMPDIR")
    if not scratch:
        print("set TMPDIR to a scratch folder")
        return 2
    work = tempfile.mkdtemp(prefix="lld-compare.", dir=scratch)
    failures = 0
    try:
        wrapper = wrapper_for_lld(args.lld, work)
        for name, source, triple, mvc_words, pbc_words, c_words in cases():
            if args.only and args.only != name:
                continue
            log, problems = [], []
            hand, words, unit = [os.path.join(work, n) for n in ("hand.o", "words.o", "unit.vbf")]
            ours, theirs = os.path.join(work, "ours.elf"), os.path.join(work, "theirs.elf")
            steps = [
                build_object(args.clang, source, hand, triple, c_words),
                build_object(args.clang, "lld_words.c", words, triple, c_words),
                mvc_unit(args.mvc, mvc_words, unit),
                link_image(args.pbc, unit, [hand, words], "--ld=mvc", pbc_words, ours),
                link_image(args.pbc, unit, [hand, words], "--ld=" + wrapper, pbc_words, theirs),
            ]
            if all(run(step, log) for step in steps):
                with open(ours, "rb") as a, open(theirs, "rb") as b:
                    compare(Image(a.read()), Image(b.read()), problems.append)
            else:
                problems.append("a step failed")
            for text in problems + log:
                print("%s: %s" % (name, text))
            failures += len(problems)
            print("%s: %s" % (name, "ok" if not problems else "FAILED"))
    finally:
        shutil.rmtree(work, ignore_errors=True)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
