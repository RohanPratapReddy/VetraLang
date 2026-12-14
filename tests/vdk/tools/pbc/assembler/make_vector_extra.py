#!/usr/bin/env python3
"""Makes vetra/vdk/tools/vetrac/pbc/shared/image/assembler/x86_vector_extra.vtra: the vector table of the instructions that the generated
table x86_vector_tables.vtra does not hold (the XOP set and the AMX tile instructions).

The forms and their encodings are read from LLVM's assembler (llvm-mc), the same source that the other table was made from. For each
mnemonic every shape of operand list is tried (an optional immediate, then one to four of: xmm register, ymm register, tile register,
memory), the ones LLVM accepts are kept, and the roles of the operands (which field of the instruction holds each) are found by giving
every register operand a different number.

The entry is the one of the table (see x86_vector.vtra): key "name/classes", then  v.MAP.PP.OPCODE.W.L.SCALE.ROLES.DIGIT  where ROLES is
followed at once by one marker letter when a form needs it:
    z   the register-direct r/m field is present and zero (tilezero, tilerelease)
    q   the memory operand always has a SIB byte (the tile loads and stores)
The roles are in the order of the operands as AT&T writes them: m (r/m), r (reg), v (vvvv), s (register in the last byte), i (immediate).

Usage: make_vector_extra.py [--llvm-mc PATH] [-o FILE]   (writes to stdout without -o)
"""
import argparse, itertools, subprocess, sys

XOP = """vfrczpd vfrczps vfrczsd vfrczss vpcmov vpcomb vpcomd vpcomq vpcomub vpcomud vpcomuq vpcomuw vpcomw vphaddbd vphaddbq vphaddbw
vphadddq vphaddubd vphaddubq vphaddubw vphaddudq vphadduwd vphadduwq vphaddwd vphaddwq vphsubbw vphsubdq vphsubwd vpmacsdd vpmacsdqh
vpmacsdql vpmacssdd vpmacssdqh vpmacssdql vpmacsswd vpmacssww vpmacswd vpmacsww vpmadcsswd vpmadcswd vpperm vprotb vprotd vprotq vprotw
vpshab vpshad vpshaq vpshaw vpshlb vpshld vpshlq vpshlw vpermil2pd vpermil2ps""".split()
AMX = """ldtilecfg sttilecfg tilerelease tilezero tileloadd tileloaddt1 tilestored tdpbssd tdpbsud tdpbusd tdpbuud tdpbf16ps tdpfp16ps
tcmmimfp16ps tcmmrlfp16ps tmmultf32ps tdpbf8ps tdpbhf8ps tdphbf8ps tdphf8ps""".split()
FEATURES = "+xop,+avx,+avx2,+amx-tile,+amx-int8,+amx-bf16,+amx-fp16,+amx-complex,+amx-tf32,+amx-fp8"
PREDICATES = {"vpcomb": "vpcomltb", "vpcomw": "vpcomltw", "vpcomd": "vpcomltd", "vpcomq": "vpcomltq", "vpcomub": "vpcomltub",
              "vpcomuw": "vpcomltuw", "vpcomud": "vpcomltud", "vpcomuq": "vpcomltuq"}


def shapes(kinds, longest):
    """every list of operand kinds to try: an optional leading immediate, then 0 to longest operands of the kinds"""
    out = []
    for lead in ([], ["i"]):
        for n in range(0, longest + 1):
            for combo in itertools.product(kinds, repeat=n):
                if combo.count("m") <= 1 and (lead or combo):
                    out.append(lead + list(combo))
    if not any(s == [] for s in out):
        out.append([])
    return out


def text_of(kinds):
    """the AT&T text of the operands; registers are numbered 1, 2, 3, ... so that every field can be told from the others"""
    parts, number = [], 1
    for k in kinds:
        if k == "i":
            parts.append("$3")
        elif k == "m":
            parts.append("(%rax)")
        elif k == "x":
            parts.append("%%xmm%d" % number); number += 1
        elif k == "y":
            parts.append("%%ymm%d" % number); number += 1
        elif k == "t":
            parts.append("%%tmm%d" % number); number += 1
    return ", ".join(parts)


def run_batch(llvm_mc, lines):
    """assemble the lines (one per instruction); answer {(mnemonic, operand text): bytes} of the lines that LLVM accepts"""
    source = "\n".join(lines) + "\n"
    done = subprocess.run([llvm_mc, "-triple=x86_64", "-show-encoding", "-mattr=" + FEATURES], input=source, stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL, text=True)
    found = {}
    for line in done.stdout.splitlines():
        if "# encoding:" not in line:
            continue
        left, right = line.split("# encoding:", 1)
        words = left.strip().split(None, 1)
        mnemonic = words[0]
        ops = words[1].strip() if len(words) > 1 else ""
        data = bytes(int(b, 16) for b in right.strip().strip("[]").split(",") if b.strip())
        found[(mnemonic, ops)] = data
    return found


def decode(kinds, data):
    """(map, pp, opcode, W, L, roles, digit, marker) from the bytes of one form, or None when the form is not one this table can carry.
    kinds holds an "i" for every immediate of the table form (also one that the text of the form hides in a predicate name)"""
    if len(data) < 5 or data[0] not in (0xC4, 0x8F):
        return None
    b1, b2, opcode = data[1], data[2], data[3]
    rbit, bbit = (~b1 >> 7) & 1, (~b1 >> 5) & 1
    mp = b1 & 31
    wbit, vvvv, lbit, pp = b2 >> 7, (~b2 >> 3) & 15, (b2 >> 2) & 1, b2 & 3
    modrm = data[4]
    mod, reg, rm = modrm >> 6, ((modrm >> 3) & 7) | (rbit << 3), (modrm & 7) | (bbit << 3)
    has_memory = "m" in kinds
    if has_memory != (mod != 3):
        return None
    # the memory of the shapes is (%rax): a SIB byte is there only when the instruction demands one
    sib = has_memory and (modrm & 7) == 4
    trail = len(data) - 5 - (1 if sib else 0)
    if trail < 0 or trail > 1 or (("i" in kinds) and trail != 1):
        return None
    fields = {"r": reg, "v": vvvv}
    if trail == 1:
        fields["s"] = (data[-1] >> 4) & 15
    if not has_memory:
        fields["m"] = rm
    roles, used, number = "", set(), 0
    for k in kinds:
        if k == "i":
            roles += "i"
        elif k == "m":
            roles += "m"
        else:
            number += 1
            hit = [role for role, value in fields.items() if value == number and role not in used]
            if len(hit) != 1:
                return None
            roles += hit[0]
            used.add(hit[0])
    digit = -1 if "r" in used else reg
    marker = ""
    if not has_memory and "m" not in used:
        if rm != 0:
            return None
        marker = "z"
    if sib:
        marker = "q"
    # a trailing byte that no register and no immediate explains
    if trail == 1 and "i" not in kinds and "s" not in used:
        return None
    return mp, pp, opcode, wbit, lbit, roles, digit, marker


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--llvm-mc", default="llvm-mc-21")
    ap.add_argument("-o")
    args = ap.parse_args()
    entries = {}
    for family, names, kinds, longest in (("xop", XOP, "xym", 4), ("amx", AMX, "tm", 3)):
        for name in names:
            tried = {}
            for shape in shapes(list(kinds), longest):
                text = text_of(shape)
                if name in PREDICATES and shape and shape[0] == "i":
                    continue
                spelled = PREDICATES.get(name, name)
                tried[(spelled, text)] = shape
            lines = ["%s %s" % (spelled, text) if text else spelled for (spelled, text) in tried]
            found = run_batch(args.llvm_mc, lines)
            for (spelled, text), shape in tried.items():
                data = found.get((spelled, text))
                if data is None:
                    continue
                kinds_here = (["i"] if name in PREDICATES else []) + list(shape)
                got = decode(kinds_here, data)
                if got is None:
                    continue
                mp, pp, opcode, wbit, lbit, roles, digit, marker = got
                key = name + "/" + "".join(kinds_here)
                entries.setdefault(key, "v.%d.%d.%d.%d.%d.1.%s%s.%d" % (mp, pp, opcode, wbit, lbit, roles, marker, digit))
    chunks = ["%s %s;" % (key, entries[key]) for key in sorted(entries)]
    body = []
    line = ""
    for chunk in chunks:
        if len(line) + len(chunk) > 200:
            body.append(line)
            line = ""
        line += chunk
    body.append(line)
    out = ["# [$sync]: [$all]", "$lang: 6;",
           "# generated table of the vector instructions that x86_vector_tables does not hold (XOP, AMX): same form as that table. Made by",
           "# tests/vdk/tools/pbc/assembler/make_vector_extra.py from the encodings of LLVM's assembler. Do not edit.",
           "$fn: gv_extra_text(ptr cx) -> ptr {", "    $var: ptr b <- buf_new(cx, 16384);"]
    for text in body:
        out.append('    buf_str(cx, b, "%s");' % text)
    out += ["    buf_byte(cx, b, 0);", "    $ret buf_data(b);", "}"]
    result = "\n".join(out) + "\n"
    if args.o:
        with open(args.o, "w") as f:
            f.write(result)
    else:
        sys.stdout.write(result)
    sys.stderr.write("%d forms\n" % len(entries))


if __name__ == "__main__":
    main()
