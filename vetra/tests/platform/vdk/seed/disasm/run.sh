#!/bin/sh
# tests/platform/vdk/seed/disasm/run.sh : layer "disasm" = independent decoding of the emitted machine code + native execution.
# For every NAME.vtra (composite programs, gen_cases.sh):
#   1. compile with $PRIMITIVE_DEBUG (also --dump-code, to learn the code length N);
#   2. decode the ELF text (file offset 0xB0+93 (after the runtime prelude), N-93 bytes) with
#        objdump -b binary -m i386:x86-64 -M intel -D --start-address=0xB0+93 --stop-address=0xB0+N
#      and normalize: drop the address/byte columns, print "<code offset hex 4 digits>  <instruction>" and rewrite the
#      absolute targets of call/jmp/jcc into code offsets (target - 0xB0), so goldens do not depend on the ELF base;
#      compare with NAME.asm (any decode difference, e.g. a misaligned instruction stream, shows up);
#   3. run the program (timeout 5, in a private directory) and compare exit status (NAME.rc) and stdout (NAME.out if present).
# `UPDATE=1 sh run.sh` rewrites the NAME.asm goldens from the current output (review them with objdump before committing:
# the .rc/.out expectations come from independent Python models, the .asm files are regression goldens that were reviewed).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init disasm
. "$HERE/../end_to_end/common.sh"
if ! command -v objdump >/dev/null 2>&1; then t_skip all "objdump not available"; t_summary; exit $?; fi
norm() {   # stdin: objdump -D output -> normalized listing
    awk -F'\t' '
        function hex(s,   i, c, v, d) { v = 0; s = tolower(s); sub(/^0x/, "", s)
            for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); d = index("0123456789abcdef", c) - 1; v = v * 16 + d } return v }
        NF >= 3 && $3 != "" {
            a = $1; sub(/^ +/, "", a); sub(/:$/, "", a)
            ins = $3; gsub(/ +$/, "", ins)
            n = split(ins, w, /[ ]+/)
            if ((w[1] ~ /^j/ || w[1] == "call") && w[2] ~ /^0x[0-9a-f]+$/) ins = w[1] " L" sprintf("%x", hex(w[2]) - 176)
            printf "%04x  %s\n", hex(a) - 176, ins
        }'
}
for src in "$HERE"/*.vtra; do
    n=$(basename "$src" .vtra)
    t_exec "$PRIMITIVE_DEBUG" "$src" -o "$T_DIR/$n.bin" --dump-code
    if [ "$T_RC" != 0 ]; then t_fail "$n" "compile failed rc=$T_RC: $(head -c 200 "$T_DIR/err" | tr '\n' '|')"; continue; fi
    nhex=$(tr -d '\n ' < "$T_DIR/out" | wc -c)
    len=$((nhex / 2))
    stop=$((176 + len))
    objdump -b binary -m i386:x86-64 -M intel -D --start-address=269 --stop-address=$stop "$T_DIR/$n.bin" 2>/dev/null | norm > "$T_DIR/$n.asm"
    if [ ! -s "$T_DIR/$n.asm" ]; then t_fail "$n.decode" "objdump produced no instructions"; continue; fi
    # the decode must tile the text exactly: last instruction ends at the end of the code (no partial/bad bytes)
    if grep -q '(bad)' "$T_DIR/$n.asm"; then t_fail "$n.decode" "objdump reports (bad) bytes"; continue; fi
    if [ -n "${UPDATE:-}" ]; then cp "$T_DIR/$n.asm" "$HERE/$n.asm"; fi
    if [ ! -f "$HERE/$n.asm" ]; then t_fail "$n.asm" "no golden"; 
    elif cmp -s "$T_DIR/$n.asm" "$HERE/$n.asm"; then t_pass "$n.asm"
    else t_fail "$n.asm" "disassembly differs: $(diff "$HERE/$n.asm" "$T_DIR/$n.asm" | head -n 4 | tr '\n' '|' | head -c 300)"; fi
    # native run
    VT_STDIN=/dev/null vt_run "$T_DIR/$n.bin"
    want=$(cat "$HERE/$n.rc")
    if [ "$R_RC" = "$want" ]; then t_pass "$n.rc"; else t_fail "$n.rc" "exit status $R_RC, expected $want"; fi
    if [ -f "$HERE/$n.out" ]; then
        if cmp -s "$HERE/$n.out" "$T_DIR/rout"; then t_pass "$n.out"; else t_fail "$n.out" "stdout differs"; fi
    fi
done
t_summary
