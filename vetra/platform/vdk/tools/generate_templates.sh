#!/bin/sh
# generate_templates.sh : writes platform/vdk/compiler/parts/codegen/templates/templates.vtra, the fixed byte sequences of the code generator.
#
# Usage: sh generate_templates.sh [--check] [--out FILE] [--stdout] [--table FILE] [--ladder-out FILE] [--ladder-stdout] [--ladder-table FILE]
#                                 [--memory-out FILE] [--memory-stdout] [--memory-table FILE]
#                                 [--aggregate-out FILE] [--aggregate-stdout] [--aggregate-table FILE]
#                                 [--intrinsic-out FILE] [--intrinsic-stdout] [--intrinsic-table FILE]
#   (no option)  regenerate compiler/parts/codegen/templates/templates.vtra and compiler/parts/codegen/templates/template_extensions.vtra
#   --check      regenerate into scratch files and require both to equal the committed parts (exit 1 when stale or missing)
#   --out FILE / --stdout   write the primitive templates somewhere else
#   --table FILE            verify against another copy of the template table (the tests use a tampered copy)
#   --ladder-out FILE / --ladder-stdout / --ladder-table FILE   the same for the templates of the language levels
#                           (spec/ladder_templates.table -> template_extensions.vtra, one function xt_<id> per row)
#   --memory-out FILE / --memory-stdout / --memory-table FILE   the same for the typed memory templates
#                           (spec/ladder_templates_b.table -> memory_templates.vtra, one function xv_<id> per row)
#   --aggregate-out FILE / --aggregate-stdout / --aggregate-table FILE   the same for the aggregate templates
#                           (spec/ladder_templates_c.table -> aggregate_templates.vtra, one function xa_<id> per row)
#   --intrinsic-out FILE / --intrinsic-stdout / --intrinsic-table FILE   the same for the intrinsic templates
#   --secret-out FILE / --secret-stdout / --secret-table FILE   the same for the constant time templates (spec/ladder_templates_f.table -> secret_templates.vtra, functions cn_<id>)
#   --float-out FILE / --float-stdout / --float-table FILE   the same for the floating-point templates (spec/ladder_templates_h.table -> float_templates.vtra, functions fe_<id>)
#   --string-out FILE / --string-stdout / --string-table FILE   the same for the string value templates (spec/ladder_templates_p.table -> string_templates.vtra, functions ss_<id>)
#                           (spec/ladder_templates_e.table -> intrinsic_templates.vtra, one function xn_<id> per row)
#
# The inventory below lists every fixed instruction sequence the primitive compiler copies into the code (name, the row of
# spec/primitive_templates.table that contains it, its bytes, the instruction text). Each sequence is VERIFIED against that
# row before anything is written: the bytes must occur in the row's emitted code ('xx' stands for a byte that depends on the
# program, written as 00 in the part and patched by the caller). A sequence that does not occur is an error, so the committed
# part can never drift from the primitive compiler's output. The start stub and the trap stub are verified against the prelude
# of tools/extract_templates.sh in the same way. Every sequence becomes a function tp_<name>() that emits it and returns the
# code offset of its first byte (the `emitter` part provides em_bytes). POSIX sh + awk only.
HERE=$(cd "$(dirname "$0")" && pwd)
BOOT=$(cd "$HERE/.." && pwd)
TABLE=$BOOT/compiler/spec/primitive_templates.table
EXTRACT=$HERE/extract_templates.sh
DEFAULT_OUT=$BOOT/compiler/parts/codegen/templates/templates.vtra
MODE=write
OUT=$DEFAULT_OUT
LADDER_TABLE=$BOOT/compiler/spec/ladder_templates.table
LADDER_OUT=$BOOT/compiler/parts/codegen/templates/template_extensions.vtra
MEMORY_TABLE=$BOOT/compiler/spec/ladder_templates_b.table
MEMORY_OUT=$BOOT/compiler/parts/features/memory/memory_templates.vtra
AGGREGATE_TABLE=$BOOT/compiler/spec/ladder_templates_c.table
AGGREGATE_OUT=$BOOT/compiler/parts/features/aggregates/aggregate_templates.vtra
INTRINSIC_TABLE=$BOOT/compiler/spec/ladder_templates_e.table
INTRINSIC_OUT=$BOOT/compiler/parts/features/intrinsics/intrinsic_templates.vtra
SECRET_TABLE=$BOOT/compiler/spec/ladder_templates_f.table
SECRET_OUT=$BOOT/compiler/parts/features/secrets/secret_templates.vtra
FLOAT_TABLE=$BOOT/compiler/spec/ladder_templates_h.table
FLOAT_OUT=$BOOT/compiler/parts/features/floats/float_templates.vtra
STRING_TABLE=$BOOT/compiler/spec/ladder_templates_p.table
STRING_OUT=$BOOT/compiler/parts/features/strings/string_templates.vtra
USAGE="usage: generate_templates.sh [--check] [--out FILE] [--stdout] [--table FILE] [--ladder-out FILE] [--ladder-stdout] [--ladder-table FILE] [--memory-out FILE] [--memory-stdout] [--memory-table FILE] [--aggregate-out FILE] [--aggregate-stdout] [--aggregate-table FILE] [--intrinsic-out FILE] [--intrinsic-stdout] [--intrinsic-table FILE] [--secret-out FILE] [--secret-stdout] [--secret-table FILE] [--float-out FILE] [--float-stdout] [--float-table FILE] [--string-out FILE] [--string-stdout] [--string-table FILE]"
LMODE=write
MMODE=write
AMODE=write
NMODE=write
SMODE=write
FMODE=write
PMODE=write
while [ $# -gt 0 ]; do
    case $1 in
        --check) MODE=check ;;
        --stdout) MODE=stdout ;;
        --ladder-stdout) LMODE=stdout ;;
        --memory-stdout) MMODE=stdout ;;
        --aggregate-stdout) AMODE=stdout ;;
        --intrinsic-stdout) NMODE=stdout ;;
        --intrinsic-out) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; INTRINSIC_OUT=$1 ;;
        --intrinsic-table) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; INTRINSIC_TABLE=$1 ;;
        --secret-stdout) SMODE=stdout ;;
        --float-stdout) FMODE=stdout ;;
        --string-stdout) PMODE=stdout ;;
        --string-out) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; STRING_OUT=$1 ;;
        --string-table) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; STRING_TABLE=$1 ;;
        --float-out) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; FLOAT_OUT=$1 ;;
        --float-table) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; FLOAT_TABLE=$1 ;;
        --secret-out) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; SECRET_OUT=$1 ;;
        --secret-table) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; SECRET_TABLE=$1 ;;
        --aggregate-out) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; AGGREGATE_OUT=$1 ;;
        --aggregate-table) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; AGGREGATE_TABLE=$1 ;;
        --memory-out) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; MEMORY_OUT=$1 ;;
        --memory-table) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; MEMORY_TABLE=$1 ;;
        --ladder-out) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; LADDER_OUT=$1 ;;
        --ladder-table) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; LADDER_TABLE=$1 ;;
        --out) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; OUT=$1 ;;
        --table) shift; [ $# -gt 0 ] || { echo "$USAGE" >&2; exit 2; }; TABLE=$1 ;;
        *) echo "$USAGE" >&2; exit 2 ;;
    esac
    shift
done
[ -f "$TABLE" ] || { echo "generate_templates: table not found: $TABLE" >&2; exit 1; }
[ -f "$EXTRACT" ] || { echo "generate_templates: not found: $EXTRACT" >&2; exit 1; }
case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
W=$(mktemp -d "$TMPDIR/generate-templates.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT
trap 'exit 130' INT TERM
export LC_ALL=C

# the inventory: name | row | bytes | instruction text
cat > "$W/inventory" <<'INVENTORY_EOF'
prologue|prelude_only_minimal|554889E54881ECxxxxxxxx|push rbp ; mov rbp, rsp ; sub rsp, imm32 (frame size patched at the end of the function)
leave_ret|prelude_only_minimal|C9C3|leave ; ret
xor_eax_eax|function_void_end|31C0|xor eax, eax (void functions return 0)
test_rax_rax|statement_if|4885C0|test rax, rax
neg_rax|unary_neg|48F7D8|neg rax
not_rax|unary_not|48F7D0|not rax
add_rax_rbx|binary_add|4801D8|add rax, rbx
sub_rax_rbx|binary_sub|4829D8|sub rax, rbx
imul_rax_rbx|binary_mul|480FAFC3|imul rax, rbx
and_rax_rbx|binary_and|4821D8|and rax, rbx
or_rax_rbx|binary_or|4809D8|or rax, rbx
xor_rax_rbx|binary_xor|4831D8|xor rax, rbx
mov_rcx_rbx|shift_left|4889D9|mov rcx, rbx (shift count)
shl_rax_cl|shift_left|48D3E0|shl rax, cl
shr_rax_cl|shift_right_logical_uint64|48D3E8|shr rax, cl
sar_rax_cl|shift_right_arithmetic_int64|48D3F8|sar rax, cl
cmp_rax_rbx|compare_equal|4839D8|cmp rax, rbx
push_rax|push_pop_temporary|50|push rax
pop_rax|push_pop_temporary|58|pop rax
mov_rbx_rax|binary_add|4889C3|mov rbx, rax
mov_rax_rdx|modulo_unsigned|4889D0|mov rax, rdx (remainder)
mov_rcx_rax|struct_field_store|4889C1|mov rcx, rax (the value stored into a struct field)
pop_rcx|call_four_arguments|59|pop rcx
pop_rdx|call_three_arguments|5A|pop rdx
pop_rsi|call_two_arguments|5E|pop rsi
pop_rdi|call_one_argument|5F|pop rdi
pop_r8|call_five_arguments|4158|pop r8
pop_r9|call_six_arguments|4159|pop r9
div_signed|divide_floor_signed|4885DB0F84xxxxxxxx4883FBFF751348B900000000000000804839C80F84xxxxxxxx489948F7FB4885D2740E4889D14831D9790648FFC84801DA|zero divisor and INT64_MIN // -1 traps, cqo, idiv, floor adjustment (58 bytes; the rel32 fields at offsets 5 and 30 jump to the trap stub)
div_unsigned|divide_unsigned|4885DB0F84xxxxxxxx31D248F7F3|zero divisor trap, xor edx, edx, div rbx (14 bytes; the rel32 at 5 jumps to the trap stub)
movzx_al|narrow_uint8_variable|0FB6C0|movzx eax, al (uint8 narrowing)
load_u8|intrinsic_load_u8|0FB600|movzx eax, byte [rax]
load_i64|intrinsic_load_i64|488B00|mov rax, [rax]
mov_rdx_rax|intrinsic_store_u8|4889C2|mov rdx, rax (the stored value)
store_u8|intrinsic_store_u8|8810|mov [rax], dl
store_i64|intrinsic_store_i64|488910|mov [rax], rdx
pad_sub|call_alignment_pad_odd_depth|4883EC08|sub rsp, 8 (alignment pad before a call at odd depth)
pad_add|call_alignment_pad_odd_depth|4883C408|add rsp, 8 (undo the pad)
sys_read|system_call_read|B8000000000F05|mov eax, 0 ; syscall
sys_write|system_call_write|B8010000000F05|mov eax, 1 ; syscall
sys_close|system_call_close|B8030000000F05|mov eax, 3 ; syscall
sys_exit|system_call_exit|B8E70000000F05|mov eax, 231 ; syscall
sys_open_shift|system_call_open|4989D24889F24889FE|mov r10, rdx ; mov rdx, rsi ; mov rsi, rdi (openat argument shift)
sys_open|system_call_open|48C7C79CFFFFFFB8010100000F05|mov rdi, -100 ; mov eax, 257 ; syscall
sys_mmap_shift|system_call_mmap|4889FE|mov rsi, rdi (length)
sys_mmap|system_call_mmap|B80900000031FFBA0300000041BA2200000049C7C0FFFFFFFF4531C90F05|mov eax, 9 ; xor edi, edi ; mov edx, 3 ; mov r10d, 0x22 ; mov r8, -1 ; xor r9d, r9d ; syscall
INVENTORY_EOF

# the prelude pieces, checked against PRELUDE of extract_templates.sh (8 underscores are the rel32 of the call to main)
cat > "$W/prelude" <<'PRELUDE_EOF'
start_head|488B3C24488D742408E8|mov rdi, [rsp] ; lea rsi, [rsp+8] ; call (rel32 follows, patched when main is defined)
start_tail|4889C7B8E70000000F05|mov rdi, rax ; mov eax, 231 ; syscall
trap_stub|BF02000000488D3518000000BA21000000B8010000000F05BF01000000B8E70000000F0576657472613A2072756E74696D652074726170202861726974686D65746963290A|write(2, message, 33) ; exit_group(1) ; "vetra: runtime trap (arithmetic)" LF
PRELUDE_EOF

# table rows: name -> hex of the code after the prelude
grep -v '^#' "$TABLE" | awk -F'\t' 'NF >= 2 { print $1 "\t" toupper($2) }' > "$W/rows"
[ -s "$W/rows" ] || { echo "generate_templates: no data rows in $TABLE" >&2; exit 1; }
PRELUDE=$(sed -n 's/^PRELUDE=\([0-9a-f_]*\)$/\1/p' "$EXTRACT" | head -n 1 | tr 'a-f' 'A-F')
[ -n "$PRELUDE" ] || { echo "generate_templates: PRELUDE not found in $EXTRACT" >&2; exit 1; }

awk -v prelude="$PRELUDE" '
function hexok(s) { return (s ~ /^([0-9A-F][0-9A-F]|xx)+$/) }
# does template t (pairs, xx = any byte) occur at a byte boundary in row r?
function occurs(t, r,   nt, nr, i, j, ok, a, b) {
    nt = length(t) / 2; nr = length(r) / 2
    for (i = 0; i + nt <= nr; i++) {
        ok = 1
        for (j = 0; j < nt; j++) {
            a = substr(t, 2 * j + 1, 2)
            if (a == "xx") continue
            if (a != substr(r, 2 * (i + j) + 1, 2)) { ok = 0; break }
        }
        if (ok) return 1
    }
    return 0
}
FILENAME == ROWS { split($0, f, "\t"); row[f[1]] = f[2]; next }
FILENAME == INV {
    n = split($0, f, "|")
    if (n < 4) { print "generate_templates: bad inventory line: " $0 > "/dev/stderr"; bad = 1; next }
    name = f[1]; rw = f[2]; hx = f[3]; txt = f[4]
    if (!hexok(hx)) { print "generate_templates: bad bytes for " name > "/dev/stderr"; bad = 1; next }
    if (!(rw in row)) { print "generate_templates: " name ": no such table row: " rw > "/dev/stderr"; bad = 1; next }
    if (!occurs(hx, row[rw])) { print "generate_templates: " name ": bytes " hx " do not occur in row " rw > "/dev/stderr"; bad = 1; next }
    if (name in seen) { print "generate_templates: duplicate template " name > "/dev/stderr"; bad = 1; next }
    seen[name] = 1; order[++cnt] = name; bytes[name] = hx; desc[name] = txt; src[name] = rw
    next
}
FILENAME == PRE {
    n = split($0, f, "|")
    name = f[1]; hx = f[2]; txt = f[3]
    if (!hexok(hx)) { print "generate_templates: bad bytes for " name > "/dev/stderr"; bad = 1; next }
    seen[name] = 1; order[++cnt] = name; bytes[name] = hx; desc[name] = txt; src[name] = "prelude"
    pre = pre hx (name == "start_head" ? "________" : "")
    next
}
END {
    # the prelude: head + rel32 hole + tail + trap stub must equal PRELUDE
    pre2 = bytes["start_head"] "________" bytes["start_tail"] bytes["trap_stub"]
    if (pre2 != prelude) { print "generate_templates: prelude pieces differ from extract_templates.sh PRELUDE" > "/dev/stderr"; bad = 1 }
    if (length(bytes["start_head"]) / 2 + 4 + length(bytes["start_tail"]) / 2 != 24) { print "generate_templates: start stub is not 24 bytes" > "/dev/stderr"; bad = 1 }
    if (length(bytes["trap_stub"]) / 2 != 69) { print "generate_templates: trap stub is not 69 bytes" > "/dev/stderr"; bad = 1 }
    if (bad) exit 1
    print "# PART templates"
    print "# LEVEL L0"
    print "# OWNER bootstrap-backend"
    print "# REQUIRES emitter"
    print "# PROVIDES tp_*"
    print "# templates.vtra : GENERATED by tools/generate_templates.sh from spec/primitive_templates.table; do not edit by hand."
    print "# One function per fixed instruction sequence of the primitive compiler. Each emits its bytes at the end of the code and returns"
    print "# the offset of the first byte. A byte that depends on the program (a frame size, a jump displacement) is 00 here and is patched"
    print "# by the caller (the comment names it). Every sequence was verified against the named row of the template table when generated."
    for (i = 1; i <= cnt; i++) {
        name = order[i]; hx = bytes[name]; len = length(hx) / 2
        gsub(/xx/, "00", hx)
        lit = ""
        for (j = 0; j < len; j++) lit = lit "\\x" substr(hx, 2 * j + 1, 2)
        print ""
        printf "# tp_%s() -> offset of the first byte; %s (%d bytes, row %s)\n", name, desc[name], len, src[name]
        printf "$fn:\"tp_%s\"() -> int64 {\n", name
        printf "    $ret em_bytes(\"%s\", %d);\n", lit, len
        print "}"
    }
}' ROWS="$W/rows" INV="$W/inventory" PRE="$W/prelude" "$W/rows" "$W/inventory" "$W/prelude" > "$W/out" || exit 1

# ---- the templates of the language levels: spec/ladder_templates.table -> template_extensions.vtra,
#      spec/ladder_templates_b.table -> memory_templates.vtra, spec/ladder_templates_c.table -> aggregate_templates.vtra
#      (same row format and checks, other part and function prefix)
# gen_ladder TABLE OUT PART REQUIRES PREFIX SPEC OWNER-TEXT
gen_ladder() {
    [ -f "$1" ] || { echo "generate_templates: ladder table not found: $1" >&2; return 1; }
    awk -F'\t' -v part="$3" -v requires="$4" -v prefix="$5" -v spec="$6" '
function hole(h) { return (h == "I32" || h == "R32" || h == "D32") ? 4 : (h == "I64" ? 8 : (h == "D8" ? 1 : 0)) }
/^#/ || NF == 0 { next }
{
    if (NF < 4) { print "generate_templates: ladder row with fewer than four columns: " $1 > "/dev/stderr"; bad = 1; next }
    id = $1; hl = $2; hx = $3; txt = $4
    if (id !~ /^[a-z][a-z0-9_]*$/) { print "generate_templates: bad ladder row name: " id > "/dev/stderr"; bad = 1; next }
    if (id in seen) { print "generate_templates: duplicate ladder row " id > "/dev/stderr"; bad = 1; next }
    if (hl != "-" && hl != "I32" && hl != "I64" && hl != "R32" && hl != "D8" && hl != "D32") { print "generate_templates: " id ": unknown hole kind " hl > "/dev/stderr"; bad = 1; next }
    if (hx !~ /^([0-9a-f][0-9a-f])+$/) { print "generate_templates: " id ": bytes are not lowercase hexadecimal pairs" > "/dev/stderr"; bad = 1; next }
    if (txt == "") { print "generate_templates: " id ": empty instruction text" > "/dev/stderr"; bad = 1; next }
    if (id == "rt_panic" && length(hx) != 222) { print "generate_templates: rt_panic is not 111 bytes" > "/dev/stderr"; bad = 1; next }
    if (id == "rt_unreachable" && length(hx) != 140) { print "generate_templates: rt_unreachable is not 70 bytes" > "/dev/stderr"; bad = 1; next }
    if (id == "rt_trap_bounds" && length(hx) != 130) { print "generate_templates: rt_trap_bounds is not 65 bytes" > "/dev/stderr"; bad = 1; next }
    if (id == "rt_str_eq" && length(hx) != 74) { print "generate_templates: rt_str_eq is not 37 bytes" > "/dev/stderr"; bad = 1; next }
    seen[id] = 1; order[++cnt] = id; hole_k[id] = hl; bytes[id] = hx; desc[id] = txt
}
END {
    if (bad) exit 1
    if (cnt == 0) { print "generate_templates: no data rows in the ladder table" > "/dev/stderr"; exit 1 }
    print "# PART " part
    print "# LEVEL L0"
    print "# OWNER bootstrap-backend"
    print "# REQUIRES " requires
    print "# PROVIDES " prefix "_*"
    print "# " part ".vtra : GENERATED by tools/generate_templates.sh from " spec "; do not edit by hand."
    print "# One function per row: it emits the row bytes followed by zero bytes for the hole (an immediate, a displacement or a rel32 that the"
    print "# caller patches with em_put or threads into a jump chain) and returns the code offset of the hole, or of the first byte when the row"
    print "# has no hole. Every row was assembled with GNU as and decoded with objdump when the table was written; the tests assemble them again."
    for (i = 1; i <= cnt; i++) {
        id = order[i]; hx = bytes[id]; pre = length(hx) / 2; n = hole(hole_k[id])
        lit = ""
        for (j = 0; j < pre + n; j++) lit = lit "\\x" (j < pre ? substr(hx, 2 * j + 1, 2) : "00")
        print ""
        printf "# %s_%s() -> %s; %s (%d bytes", prefix, id, (n > 0 ? "offset of the hole" : "offset of the first byte"), desc[id], pre + n
        if (n > 0) printf ", hole %s of %d bytes at +%d", hole_k[id], n, pre
        print ")"
        printf "$fn:\"%s_%s\"() -> int64 {\n", prefix, id
        printf "    $ret em_bytes(\"%s\", %d)%s;\n", lit, pre + n, (n > 0 ? " + " pre : "")
        print "}"
    }
}' "$1" > "$2"
}
gen_ladder "$LADDER_TABLE" "$W/lout" template_extensions state,emitter,templates xt spec/ladder_templates.table || exit 1
gen_ladder "$MEMORY_TABLE" "$W/mout" memory_templates state,emitter,templates xv spec/ladder_templates_b.table || exit 1
gen_ladder "$AGGREGATE_TABLE" "$W/aout" aggregate_templates state,emitter,templates xa spec/ladder_templates_c.table || exit 1
gen_ladder "$INTRINSIC_TABLE" "$W/nout" intrinsic_templates state,emitter,templates xn spec/ladder_templates_e.table || exit 1
gen_ladder "$SECRET_TABLE" "$W/sout" secret_templates state,emitter,templates cn spec/ladder_templates_f.table || exit 1
gen_ladder "$FLOAT_TABLE" "$W/fout" float_templates state,emitter,templates fe spec/ladder_templates_h.table || exit 1
gen_ladder "$STRING_TABLE" "$W/pout" string_templates state,emitter,templates ss spec/ladder_templates_p.table || exit 1

status=0
case $MODE in
    stdout) cat "$W/out" ;;
    check)
        [ -f "$OUT" ] || { echo "generate_templates: error: part missing: $OUT" >&2; status=1; }
        if [ -f "$OUT" ]; then
            if cmp -s "$W/out" "$OUT"; then echo "generate_templates: part is up to date"
            else echo "generate_templates: error: part is stale: $OUT (run sh tools/generate_templates.sh)" >&2; status=1; fi
        fi ;;
    *)
        cp "$W/out" "$OUT" || exit 1
        echo "generate_templates: wrote $OUT ($(grep -c '^\$fn' "$OUT") templates)" ;;
esac
case $LMODE in
    stdout) cat "$W/lout" ;;
    *)
        if [ "$MODE" = check ]; then
            [ -f "$LADDER_OUT" ] || { echo "generate_templates: error: part missing: $LADDER_OUT" >&2; exit 1; }
            if cmp -s "$W/lout" "$LADDER_OUT"; then echo "generate_templates: ladder part is up to date"
            else echo "generate_templates: error: ladder part is stale: $LADDER_OUT (run sh tools/generate_templates.sh)" >&2; status=1; fi
        else
            cp "$W/lout" "$LADDER_OUT" || exit 1
            echo "generate_templates: wrote $LADDER_OUT ($(grep -c '^\$fn' "$LADDER_OUT") templates)"
        fi ;;
esac
case $MMODE in
    stdout) cat "$W/mout" ;;
    *)
        if [ "$MODE" = check ]; then
            [ -f "$MEMORY_OUT" ] || { echo "generate_templates: error: part missing: $MEMORY_OUT" >&2; exit 1; }
            if cmp -s "$W/mout" "$MEMORY_OUT"; then echo "generate_templates: memory part is up to date"
            else echo "generate_templates: error: memory part is stale: $MEMORY_OUT (run sh tools/generate_templates.sh)" >&2; status=1; fi
        else
            cp "$W/mout" "$MEMORY_OUT" || exit 1
            echo "generate_templates: wrote $MEMORY_OUT ($(grep -c '^\$fn' "$MEMORY_OUT") templates)"
        fi ;;
esac
case $AMODE in
    stdout) cat "$W/aout" ;;
    *)
        if [ "$MODE" = check ]; then
            [ -f "$AGGREGATE_OUT" ] || { echo "generate_templates: error: part missing: $AGGREGATE_OUT" >&2; exit 1; }
            if cmp -s "$W/aout" "$AGGREGATE_OUT"; then echo "generate_templates: aggregate part is up to date"
            else echo "generate_templates: error: aggregate part is stale: $AGGREGATE_OUT (run sh tools/generate_templates.sh)" >&2; status=1; fi
        else
            cp "$W/aout" "$AGGREGATE_OUT" || exit 1
            echo "generate_templates: wrote $AGGREGATE_OUT ($(grep -c '^\$fn' "$AGGREGATE_OUT") templates)"
        fi ;;
esac
case $NMODE in
    stdout) cat "$W/nout" ;;
    *)
        if [ "$MODE" = check ]; then
            [ -f "$INTRINSIC_OUT" ] || { echo "generate_templates: error: part missing: $INTRINSIC_OUT" >&2; exit 1; }
            if cmp -s "$W/nout" "$INTRINSIC_OUT"; then echo "generate_templates: intrinsic part is up to date"
            else echo "generate_templates: error: intrinsic part is stale: $INTRINSIC_OUT (run sh tools/generate_templates.sh)" >&2; status=1; fi
        else
            cp "$W/nout" "$INTRINSIC_OUT" || exit 1
            echo "generate_templates: wrote $INTRINSIC_OUT ($(grep -c '^\$fn' "$INTRINSIC_OUT") templates)"
        fi ;;
esac
case $SMODE in
    stdout) cat "$W/sout" ;;
    *)
        if [ "$MODE" = check ]; then
            [ -f "$SECRET_OUT" ] || { echo "generate_templates: error: part missing: $SECRET_OUT" >&2; exit 1; }
            if cmp -s "$W/sout" "$SECRET_OUT"; then echo "generate_templates: secret part is up to date"
            else echo "generate_templates: error: secret part is stale: $SECRET_OUT (run sh tools/generate_templates.sh)" >&2; status=1; fi
        else
            cp "$W/sout" "$SECRET_OUT" || exit 1
            echo "generate_templates: wrote $SECRET_OUT ($(grep -c '^\$fn' "$SECRET_OUT") templates)"
        fi ;;
esac
case $FMODE in
    stdout) cat "$W/fout" ;;
    *)
        if [ "$MODE" = check ]; then
            [ -f "$FLOAT_OUT" ] || { echo "generate_templates: error: part missing: $FLOAT_OUT" >&2; exit 1; }
            if cmp -s "$W/fout" "$FLOAT_OUT"; then echo "generate_templates: float part is up to date"
            else echo "generate_templates: error: float part is stale: $FLOAT_OUT (run sh tools/generate_templates.sh)" >&2; status=1; fi
        else
            cp "$W/fout" "$FLOAT_OUT" || exit 1
            echo "generate_templates: wrote $FLOAT_OUT ($(grep -c '^\$fn' "$FLOAT_OUT") templates)"
        fi ;;
esac
case $PMODE in
    stdout) cat "$W/pout" ;;
    *)
        if [ "$MODE" = check ]; then
            [ -f "$STRING_OUT" ] || { echo "generate_templates: error: part missing: $STRING_OUT" >&2; exit 1; }
            if cmp -s "$W/pout" "$STRING_OUT"; then echo "generate_templates: string part is up to date"
            else echo "generate_templates: error: string part is stale: $STRING_OUT (run sh tools/generate_templates.sh)" >&2; status=1; fi
        else
            cp "$W/pout" "$STRING_OUT" || exit 1
            echo "generate_templates: wrote $STRING_OUT ($(grep -c '^\$fn' "$STRING_OUT") templates)"
        fi ;;
esac
exit $status
