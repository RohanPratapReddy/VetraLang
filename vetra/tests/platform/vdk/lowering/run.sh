#!/bin/sh
# run.sh : tests of platform/vdk/lowering.
#   1 hand written listings (cases/*.vbfs: floats, globals, data, ptrtoint, struct values, switch, bounds trap, narrow widths) lowered, executed and compared with the expected status, output and error text;
#   2 refusals (reject/*.vbfs) give the registered error code; 3 determinism (two lowerings are byte identical); 4 the differential layer: every program of programs.list is compiled by the existing
#   compiler (oracle) and lowered through the front end and the dictionary, both are run and standard output, standard error and exit status must be equal; 5 the same code with the dictionary of a
#   second target kit (x86_64_linux_musl). Environment: BOOT_COMPILER (a ready bootstrap compiler; built when unset). Needs the generated dictionary.table of the target
#   (tools/dictionary/build_all.sh --targets "x86_64_linux_gnu x86_64_linux_musl"); the layers that need it are reported as skipped when it is absent.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
DD=$VETRA/platform/vdk/dictionary
. "$VETRA/platform/vdk/tools/dictionary/target_path.sh"
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/lowertest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
passes=0; fails=0; skips=0
ok() { passes=$((passes+1)); echo "ok $1"; }
bad() { fails=$((fails+1)); echo "FAIL $1"; }
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim" | tail -n 1) || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot; export BOOT_COMPILER
fi
sh "$VETRA/tests/platform/vdk/frontend/build_unit.sh" "$VETRA/tests/platform/vdk/frontend/convert_file.vtra" "$RUN/convert_file" || { echo "run.sh: converter build failed"; exit 1; }
sh "$HERE/build_unit.sh" "$HERE/lower_file.vtra" "$RUN/lower_file" || { echo "run.sh: lowering driver build failed"; exit 1; }
CONVERT=$RUN/convert_file; LOWER=$RUN/lower_file; export CONVERT LOWER
if [ ! -f "$DD/x86_64/linux/gnu/dictionary.table" ]; then echo "skip all: no generated dictionary.table (tools/dictionary/build_all.sh --targets x86_64_linux_gnu)"; exit 0; fi
runout() { # binary stdout stderr -> status in $RUN/rc
    ( ulimit -v 1048576; timeout 10 "$1" > "$2" 2> "$3"; echo $? > "$RUN/rc" ) 2>/dev/null
}
# 1 hand written listings
for v in "$HERE"/cases/*.vbfs; do
    n=$(basename "$v" .vbfs); b=${v%.vbfs}
    if ! sh "$HERE/lower_listing.sh" "$v" "$b.bind" "$RUN/c.elf" 2> "$RUN/lerr"; then bad "case $n: lowering refused: $(cat "$RUN/lerr")"; continue; fi
    runout "$RUN/c.elf" "$RUN/c.out" "$RUN/c.err"
    want_out=$b.out; [ -f "$want_out" ] || want_out=/dev/null
    want_err=$b.err; [ -f "$want_err" ] || want_err=/dev/null
    [ -f "$b.noerr" ] && cp "$want_err" "$RUN/c.err"
    if [ "$(cat "$RUN/rc")" = "$(cat "$b.rc")" ] && cmp -s "$RUN/c.out" "$want_out" && cmp -s "$RUN/c.err" "$want_err"; then ok "case $n"; else bad "case $n: status $(cat "$RUN/rc") want $(cat "$b.rc")"; fi
    rm -f "$RUN/c.elf"
done
# 2 refusals: first line of the error text is "err CODE message"
for v in "$HERE"/reject/*.vbfs; do
    n=$(basename "$v" .vbfs); b=${v%.vbfs}
    sh "$HERE/lower_listing.sh" "$v" "$b.bind" "$RUN/r.elf" 2> "$RUN/lerr" && { bad "reject $n: accepted"; continue; }
    if [ "$(cat "$RUN/lerr")" = "$(cat "$b.expect")" ] && [ ! -f "$RUN/r.elf" ]; then ok "reject $n"; else bad "reject $n: got '$(cat "$RUN/lerr")'"; fi
done
# 3 determinism
v=$HERE/cases/recursive_call.vbfs
sh "$HERE/lower_listing.sh" "$v" "${v%.vbfs}.bind" "$RUN/d1.elf" && sh "$HERE/lower_listing.sh" "$v" "${v%.vbfs}.bind" "$RUN/d2.elf" && cmp -s "$RUN/d1.elf" "$RUN/d2.elf" && ok "two lowerings are byte identical" || bad "two lowerings differ"
# 4 differential layer against the existing compiler
n=0; good=0
while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    n=$((n+1)); src=$VETRA/tests/$rel; dir=$(dirname "$src")
    ( cd "$dir" && "$BOOT_COMPILER" "$src" -o "$RUN/o.elf" --lang 1 > /dev/null 2>&1 ) || { bad "differential $rel: oracle did not compile"; continue; }
    runout "$RUN/o.elf" "$RUN/o.out" "$RUN/o.err"; orc=$(cat "$RUN/rc")
    sh "$HERE/lower.sh" "$src" "$RUN/l.elf" 2> "$RUN/lerr" || { bad "differential $rel: lowering failed: $(cat "$RUN/lerr")"; continue; }
    runout "$RUN/l.elf" "$RUN/l.out" "$RUN/l.err"
    if [ "$(cat "$RUN/rc")" = "$orc" ] && cmp -s "$RUN/o.out" "$RUN/l.out" && cmp -s "$RUN/o.err" "$RUN/l.err"; then good=$((good+1)); ok "differential $rel"; else bad "differential $rel: status $(cat "$RUN/rc") oracle $orc"; fi
    rm -f "$RUN/o.elf" "$RUN/l.elf"
done < "$HERE/programs.list"
[ "$n" -ge 30 ] && ok "differential layer covers $n programs ($good equal)" || bad "differential layer covers only $n programs"
# 5 a second kit with the same code
if [ -f "$DD/x86_64/linux/musl/dictionary.table" ]; then
    if TARGET=x86_64_linux_musl sh "$HERE/lower_listing.sh" "$HERE/cases/recursive_call.vbfs" "$HERE/cases/recursive_call.bind" "$RUN/m.elf" 2> "$RUN/lerr"; then
        runout "$RUN/m.elf" "$RUN/m.out" "$RUN/m.err"; [ "$(cat "$RUN/rc")" = 55 ] && ok "second kit (x86_64_linux_musl) gives the same result" || bad "second kit status $(cat "$RUN/rc")"
    else bad "second kit refused: $(cat "$RUN/lerr")"; fi
else skips=$((skips+1)); echo "skip second kit: no dictionary.table for x86_64_linux_musl"; fi
# 6 other targets (aarch64 and riscv64 Linux): direct encoders and container; the binaries cannot run on this host, so each is checked with llvm-readobj (machine) and llvm-objdump (every
#   instruction of the functions decodes; the riscv rows use the bit manipulation, conditional zero and compressed byte extensions); forms that exist only for x86_64 must refuse with a registered code
LLVM=${LLVM_BIN:-/usr/lib/llvm-21/bin}
[ -x "$LLVM/llvm-objdump" ] || LLVM=$(dirname "$(command -v llvm-objdump 2>/dev/null || echo /nonexistent/x)")
for tk in aarch64_linux:EM_AARCH64:80:+v8a riscv64_linux:EM_RISCV:88:+c,+m,+a,+f,+d,+zbb,+zba,+zicond,+zcb,+zbs,+zbc,+zbkb; do
    t=${tk%%:*}; rest=${tk#*:}; mach=${rest%%:*}; rest=${rest#*:}; skip=${rest%%:*}; attr=${rest#*:}
    if [ ! -f "$DD/$(target_path "$t")/dictionary.table" ] || [ ! -x "$LLVM/llvm-objdump" ]; then skips=$((skips+1)); echo "skip $t: no dictionary.table or no llvm-objdump"; continue; fi
    for n in recursive_call integer_forms bounds_trap narrow_widths struct_insert_extract switch_branches atomic_forms atomic_narrow saturating_forms overflow_trap data_text_write named_entry global_array ptrtoint_roundtrip; do
        v=$HERE/cases/$n.vbfs
        if ! TARGET=$t sh "$HERE/lower_listing.sh" "$v" "${v%.vbfs}.bind" "$RUN/t.elf" 2> "$RUN/lerr"; then bad "target $t $n: lowering refused: $(cat "$RUN/lerr")"; continue; fi
        entry=$("$LLVM/llvm-readobj" --file-headers "$RUN/t.elf" | awk '/Entry:/{print $2}')
        "$LLVM/llvm-readobj" --file-headers "$RUN/t.elf" | grep -q "$mach" || { bad "target $t $n: machine is not $mach"; continue; }
        start=$(printf '0x%x' $((entry + skip)))
        nbad=$("$LLVM/llvm-objdump" -d --mattr="$attr" --start-address="$start" "$RUN/t.elf" 2>&1 | grep -c "unknown\|udf")
        [ "$nbad" -eq 0 ] && ok "target $t $n decodes" || bad "target $t $n: $nbad lines do not decode"
    done
    v=$HERE/cases/named_entry.vbfs
    if TARGET=$t sh "$HERE/lower_listing.sh" "$v" "${v%.vbfs}.bind" "$RUN/t.elf" 2> "$RUN/lerr"; then
        "$LLVM/llvm-objdump" -d --mattr="$attr" --start-address="$(printf '0x%x' $((entry + skip)))" "$RUN/t.elf" 2>&1 | grep -q "x8, #0x40\|a7, 0x40" && ok "target $t names carried by the listing give the write number of the target" || bad "target $t: write number not found"
    else bad "target $t named_entry: $(cat "$RUN/lerr")"; fi
    for n in float_arith float_single_compare aggregate_call call_indirect memory_blocks; do
        v=$HERE/cases/$n.vbfs
        if TARGET=$t sh "$HERE/lower_listing.sh" "$v" "${v%.vbfs}.bind" "$RUN/t.elf" 2> "$RUN/lerr"; then bad "target $t $n: accepted"; continue; fi
        case $(cut -d' ' -f1,2 "$RUN/lerr") in "err 9345"|"err 9348") ok "target $t $n refuses with a registered code" ;; *) bad "target $t $n: got '$(cat "$RUN/lerr")'" ;; esac
    done
    rm -f "$RUN/t.elf"
done
# 7 vector operations (vec.*): vec_oracle.c writes, for every operation, a listing and the expected standard output computed by an independent scalar implementation of the specification; each listing
#   is lowered twice (dictionary rows where they match, and with the line `vecscalar`, which forces the per lane expansion), executed, and both outputs must equal the expectation; the rows must change the code.
#   The integer only listing xtarget_int is lowered for aarch64 and riscv64 (expansion only, checked with llvm-objdump).
if command -v cc > /dev/null 2>&1 && cc -O0 -ffp-contract=off -o "$RUN/vec_oracle" "$HERE/vec_oracle.c" -lm 2> "$RUN/cc.err"; then
    mkdir "$RUN/vec" && "$RUN/vec_oracle" "$RUN/vec" || bad "vec_oracle failed"
    nv=0
    for v in "$RUN"/vec/*.vbfs; do
        n=$(basename "$v" .vbfs); b=${v%.vbfs}
        [ "$n" = xtarget_int ] && continue
        sed '1a vecscalar' "$v" > "$RUN/vec/scalar.vbfs"
        for mode in rows scalar; do
            src=$v; [ "$mode" = scalar ] && src=$RUN/vec/scalar.vbfs
            if ! sh "$HERE/lower_listing.sh" "$src" "$b.bind" "$RUN/vec/$mode.elf" 2> "$RUN/lerr"; then bad "vec $n ($mode): lowering refused: $(cat "$RUN/lerr")"; continue; fi
            runout "$RUN/vec/$mode.elf" "$RUN/vec/$mode.out" "$RUN/vec/$mode.err"
            if [ "$(cat "$RUN/rc")" = 0 ] && cmp -s "$RUN/vec/$mode.out" "$b.out"; then nv=$((nv+1)); else bad "vec $n ($mode): output differs from the oracle"; fi
        done
        case $n in bin_add|bin_eq|bin_fgt|un_neg) cmp -s "$RUN/vec/rows.elf" "$RUN/vec/scalar.elf" && bad "vec $n: the dictionary rows were not used" ;; esac
    done
    [ "$nv" -ge 130 ] && ok "vector layer: $nv listing runs equal the oracle (rows and expansion)" || bad "vector layer: only $nv runs equal the oracle"
    for tk in aarch64_linux:EM_AARCH64:80:+v8a riscv64_linux:EM_RISCV:88:+c,+m,+a,+f,+d,+zbb,+zba,+zicond,+zcb,+zbs,+zbc,+zbkb; do
        t=${tk%%:*}; rest=${tk#*:}; mach=${rest%%:*}; rest=${rest#*:}; skip=${rest%%:*}; attr=${rest#*:}
        if [ ! -f "$DD/$(target_path "$t")/dictionary.table" ] || [ ! -x "$LLVM/llvm-objdump" ]; then skips=$((skips+1)); echo "skip vec $t: no dictionary.table or no llvm-objdump"; continue; fi
        if ! TARGET=$t sh "$HERE/lower_listing.sh" "$RUN/vec/xtarget_int.vbfs" "$RUN/vec/xtarget_int.bind" "$RUN/t.elf" 2> "$RUN/lerr"; then bad "vec $t: lowering refused: $(cat "$RUN/lerr")"; continue; fi
        entry=$("$LLVM/llvm-readobj" --file-headers "$RUN/t.elf" | awk '/Entry:/{print $2}')
        nbad=$("$LLVM/llvm-objdump" -d --mattr="$attr" --start-address="$(printf '0x%x' $((entry + skip)))" "$RUN/t.elf" 2>&1 | grep -c "unknown\|udf")
        [ "$nbad" -eq 0 ] && ok "vec $t integer lanes decode" || bad "vec $t: $nbad lines do not decode"
    done
else skips=$((skips+1)); echo "skip vector layer: no C compiler for vec_oracle.c"; fi
echo "lowering: $passes passed, $fails failed, $skips skipped"
[ "$fails" -eq 0 ]
