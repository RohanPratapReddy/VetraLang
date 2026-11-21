#!/bin/sh
# tests/platform/vdk/seed/selfhost/run.sh : layer "selfhost" = seed workloads for self-hosting bring-up . See docs/.vetra/tests/platform/vdk/seed/selfhost/FORMAT.md.
# Each workload is a Vetra-0 program compiled by $PRIMITIVE and run on several inputs; stdout is compared with the expectation
# computed independently by gen.sh (awk lexer / exact 64-bit awk arithmetic / hand-written header bytes).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init selfhost
. "$HERE/../end_to_end/common.sh"
D=$T_DIR

build() { # build <name>  -> $D/<name>.exe
    vt_compile "$HERE/$1.vtra" "$D/$1.exe"
    if [ "$C_RC" != 0 ]; then t_fail "$1.compile" "primitive exit $C_RC: $(head -c 200 "$D/cerr" | tr '\n' '|')"; return 1; fi
    vt_elf_ok "$D/$1.exe" || { t_fail "$1.elf" "not an ELF64"; return 1; }
    return 0
}
check() { # check <case-name> <expected-file>   (uses $R_RC / $D/rout from the last vt_run)
    if [ "$R_RC" != 0 ]; then t_fail "$1" "exit status $R_RC (stderr: $(head -c 100 "$D/rerr" | tr '\n' '|'))"; return; fi
    if cmp -s "$D/rout" "$2"; then t_pass "$1"; else t_fail "$1" "stdout differs from $(basename "$2") (first diff: $(cmp "$D/rout" "$2" 2>&1 | head -1 | sed 's/^cmp: //'))"; fi
}

# ---- (a) lexer: stdin mode on every input, argv-file mode on a few
if build lexer; then
    for src in "$HERE"/in/lex_*.src; do
        n=$(basename "$src" .src)
        VT_STDIN=$src; VT_FILES=
        vt_run "$D/lexer.exe"
        check "lexer.stdin.$n" "${src%.src}.exp"
    done
    for n in lex_self lex_prec_table lex_comments; do
        VT_STDIN=/dev/null; VT_FILES=$HERE/in/$n.src
        vt_run "$D/lexer.exe" "$n.src"
        check "lexer.argv.$n" "$HERE/in/$n.exp"
    done
    VT_STDIN=/dev/null; VT_FILES=
    vt_run "$D/lexer.exe" no-such-file.src
    if [ "$R_RC" = 2 ]; then t_pass lexer.missing_file_status; else t_fail lexer.missing_file_status "exit $R_RC, want 2"; fi
fi

# ---- (b) symbol table with FNV
if build symtab_fnv; then
    for src in "$HERE"/in/sym_*.src; do
        n=$(basename "$src" .src)
        VT_STDIN=$src; VT_FILES=
        vt_run "$D/symtab_fnv.exe"
        check "symtab.$n" "${src%.src}.exp"
    done
fi

# ---- (c) ELF header writer: exact bytes, and readelf must accept the header fields
if build elfhdr; then
    VT_STDIN=/dev/null; VT_FILES=
    vt_run "$D/elfhdr.exe"
    check elfhdr.bytes "$HERE/elfhdr.exp"
    if [ "$R_RC" = 0 ]; then
        cp "$D/rout" "$D/hdr.bin"
        h=$(readelf -h "$D/hdr.bin" 2>&1)
        for want in 'Class: *ELF64' 'Type: *EXEC' 'Machine: *Advanced Micro Devices X86-64' 'Entry point address: *0x4000b0' 'Number of program headers: *2' 'Size of program headers: *56 ' 'Number of section headers: *0'; do
            if printf '%s\n' "$h" | grep -Eq "$want"; then t_pass "elfhdr.readelf.$(echo "$want" | cut -c1-12 | tr -c 'A-Za-z0-9\n' '_')"; else t_fail "elfhdr.readelf" "readelf -h lacks /$want/"; fi
        done
        [ "$(wc -c < "$D/hdr.bin" | tr -d ' ')" = 176 ] && t_pass elfhdr.size176 || t_fail elfhdr.size176 "size is not 176"
    fi
fi
t_summary
