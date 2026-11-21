#!/bin/sh
# tests/platform/vdk/compiler/backend/run.sh : layer "backend" = the code generator, emitter and image writer of the bootstrap compiler
# (parts emitter, templates, image, codegen) against the primitive compiler. Format and rules: docs/.vetra/tests/platform/vdk/compiler/backend/FORMAT.md in this directory.
# Usage: sh run.sh            (QUICK=1: every eighth corpus program, every fourth generated arithmetic program)
# Environment: PRIMITIVE (release primitive compiler, built on demand), BACKEND_PARTS (directory of the part files to test, default
#   platform/vdk/compiler/parts; the mutation self-test points it at a tampered copy), BACKEND_TABLE (template table, default
#   platform/vdk/compiler/spec/primitive_templates.table), TMPDIR. POSIX sh + coreutils + binutils (readelf) + awk. Deterministic, sequential.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
. "$HERE/../tools/lib.sh"
. "$HERE/../core/partlib.sh"
t_init backend
t_primitive || { t_fail setup "cannot build the primitive compiler"; t_summary; exit 1; }
[ -x "$PRIMITIVE" ] || { t_fail setup "no primitive compiler: $PRIMITIVE"; t_summary; exit 1; }
PRIM=$ROOT/tests/platform/vdk/seed
TR=$HERE/translate_to_hooks.awk
PARTS=${BACKEND_PARTS:-$ROOT/platform/vdk/compiler/parts}
TABLE=${BACKEND_TABLE:-$ROOT/platform/vdk/compiler/spec/primitive_templates.table}
LADDER_TABLE=${BACKEND_LADDER_TABLE:-$ROOT/platform/vdk/compiler/spec/ladder_templates.table}
MEMORY_TABLE=${BACKEND_MEMORY_TABLE:-$ROOT/platform/vdk/compiler/spec/ladder_templates_b.table}
UNIT_PARTS="state strings syscalls hashing messages diagnostics regions levels emitter templates template_extensions memory_templates string_templates image codegen codegen_extensions runtime_stubs memory_codegen"
PRELUDE=488b3c24488d742408e84f0000004889c7b8e70000000f05bf02000000488d3518000000ba21000000b8010000000f05bf01000000b8e70000000f0576657472613a2072756e74696d652074726170202861726974686d65746963290a
PLEN=${#PRELUDE}
QUICK=${QUICK:-0}

# ---- build the driver: the compiler parts needed by the back end + driver.vtra, compiled by the primitive compiler ---------------
build_driver() {
    U=$T_DIR/unit
    mkdir -p "$U" || return 1
    : > "$U/order.txt"
    for p in $UNIT_PARTS; do
        pp=$(part_file "$PARTS" "$p"); [ -f "$pp" ] || { t_fail build "missing part $p.vtra in $PARTS"; return 1; }
        cp "$pp" "$U/$p.vtra"
        echo "$p" >> "$U/order.txt"
    done
    cp "$PARTS/constants.tbl" "$U/constants.tbl" || return 1
    if ! sh "$TOOLS/amalgam.sh" --dir "$U" --out "$U/unit.vtra" > "$U/amalgam.log" 2>&1; then
        t_fail build "amalgam: $(tail -n 3 "$U/amalgam.log" | tr '\n' '|')"; return 1
    fi
    SYMBOLS=$(sed -n 's/^amalgam: symbol budget: \([0-9]*\) of.*/\1/p' "$U/amalgam.log")
    awk -f "$TOOLS/subst_consts.awk" -v table="$U/constants.tbl" "$HERE/driver.vtra" > "$U/main.vtra" 2> "$U/subst.err" ||
        { t_fail build "constants of driver.vtra: $(head -c 200 "$U/subst.err")"; return 1; }
    # the test dispatcher of the template functions of language level 1a (one line per row of the ladder table)
    awk -F'\t' 'BEGIN {
        print "$fn:\"t_xt\"(int64 n) -> int64 {"; print "    $var: int64 at <- 0;"; print "    $var: int64 size <- 0;"; print "    $var: int64 found <- 0;" }
        /^#/ || NF < 4 { next }
        { sz = ($2 == "I32" || $2 == "R32" || $2 == "D32") ? 4 : ($2 == "I64" ? 8 : ($2 == "D8" ? 1 : 0))
          printf "    $if (t_op(1, \"%s\")) { at <- xt_%s(); size <- %d; found <- 1; }\n", $1, $1, sz }
        END { print "    $if (found == 0) { t_fail(\"unknown template name\"); }"
              print "    $if (n > 2 && size > 0) { em_put(at, t_hex(2), size); }"; print "    $ret 0;"; print "}" }' "$LADDER_TABLE" > "$U/xt_dispatch.vtra" ||
        { t_fail build "ladder dispatcher"; return 1; }
    # the same for the rows of the typed memory table (xv_<id>)
    awk -F'\t' 'BEGIN {
        print "$fn:\"t_xv\"(int64 n) -> int64 {"; print "    $var: int64 at <- 0;"; print "    $var: int64 size <- 0;"; print "    $var: int64 found <- 0;" }
        /^#/ || NF < 4 { next }
        { sz = ($2 == "I32" || $2 == "R32" || $2 == "D32") ? 4 : ($2 == "I64" ? 8 : ($2 == "D8" ? 1 : 0))
          printf "    $if (t_op(1, \"%s\")) { at <- xv_%s(); size <- %d; found <- 1; }\n", $1, $1, sz }
        END { print "    $if (found == 0) { t_fail(\"unknown template name\"); }"
              print "    $if (n > 2 && size > 0) { em_put(at, t_hex(2), size); }"; print "    $ret 0;"; print "}" }' "$MEMORY_TABLE" > "$U/xv_dispatch.vtra" ||
        { t_fail build "memory dispatcher"; return 1; }
    # the start-up entry stub of static_data is a part the back end tests do not carry (it needs the front end): a hook that emits nothing
    printf '$fn:"sd_emit_entry"() -> int64 {\n    $ret 0;\n}\n' > "$U/entry_stub.vtra"
    cat "$U/unit.vtra" "$U/main.vtra" "$U/xt_dispatch.vtra" "$U/xv_dispatch.vtra" "$U/entry_stub.vtra" > "$U/full.vtra"
    if ! "$PRIMITIVE" "$U/full.vtra" -o "$T_DIR/driver" --arena-mb 48 > "$T_DIR/pc.out" 2> "$T_DIR/pc.err"; then
        t_fail build "the primitive compiler rejects the unit: $(head -c 300 "$T_DIR/pc.err")"; return 1
    fi
    DRIVER=$T_DIR/driver
}
build_driver || { t_summary; exit 1; }
t_pass build

# image_check NAME SRC [RUN]: the hook script of SRC through the driver gives the file the primitive compiler writes for SRC
image_check() {
    n=$1; src=$2
    if ! awk -f "$TR" "$src" > "$T_DIR/h.hooks" 2> "$T_DIR/h.err"; then t_fail "$n" "translator: $(head -c 150 "$T_DIR/h.err")"; return 1; fi
    rm -f "$T_DIR/h.bin" "$T_DIR/h.ref"
    "$DRIVER" "$T_DIR/h.hooks" "$T_DIR/h.bin" > "$T_DIR/d.out" 2> "$T_DIR/d.err" < /dev/null
    rc=$?
    if [ $rc != 0 ]; then t_fail "$n" "driver exit $rc: $(head -c 200 "$T_DIR/d.err" | tr '\n' '|')"; return 1; fi
    if ! "$PRIMITIVE" "$src" -o "$T_DIR/h.ref" > /dev/null 2>&1; then t_fail "$n" "the primitive compiler rejects the program"; return 1; fi
    if cmp -s "$T_DIR/h.bin" "$T_DIR/h.ref"; then t_pass "$n"; return 0; fi
    t_fail "$n" "image differs from the primitive compiler's: $(cmp "$T_DIR/h.bin" "$T_DIR/h.ref" 2>&1 | head -n 1)"
    return 1
}

# sample N: with QUICK=1 keeps every eighth call (a counter in T_N)
T_N=0
sample() { T_N=$((T_N + 1)); [ "$QUICK" = 1 ] && [ $((T_N % 8)) -ne 0 ] && return 1; return 0; }

# ================================================================= templates: generator and table
if sh "$TOOLS/generate_templates.sh" --check > "$T_DIR/g.out" 2>&1; then t_pass generator_current
else t_fail generator_current "$(tr '\n' '|' < "$T_DIR/g.out" | head -c 200)"; fi
# a tampered table must be rejected by the generator (a deliberately wrong expectation fails)
awk -F'\t' 'BEGIN { OFS = "\t" } /^binary_add\t/ { sub(/4801D8/, "4801D9", $2) } { print }' "$TABLE" > "$T_DIR/table.bad"
if cmp -s "$TABLE" "$T_DIR/table.bad"; then t_fail generator_tamper "tamper step changed nothing"
elif sh "$TOOLS/generate_templates.sh" --table "$T_DIR/table.bad" --stdout > /dev/null 2> "$T_DIR/g.err"; then t_fail generator_tamper "generator accepted a tampered table"
else t_pass generator_tamper; fi

# ================================================================= language level 1a: ladder table, templates, hook scripts
if [ -z "${SUM_ONLY:-}" ]; then
    . "$HERE/ladder_group.sh"
    . "$HERE/memory_group.sh"
fi
. "$HERE/aggregate_group.sh"
if [ -n "${AGGREGATE_ONLY:-}" ] || [ -n "${SUM_ONLY:-}" ]; then t_summary; [ "$T_FAIL" = 0 ]; exit $?; fi
if [ -n "${MEMORY_ONLY:-}" ]; then t_summary; [ "$T_FAIL" = 0 ]; exit $?; fi

# ================================================================= template rows: every row of the table, byte for byte
mkdir -p "$T_DIR/rows"
grep -v '^#' "$TABLE" | awk -F'\t' -v dir="$T_DIR/rows" '$2 != "-" && $7 != "-" {
    n++; prog = $7; gsub(/\\n/, "\n", prog); gsub(/\\t/, "\t", prog)
    f = sprintf("%s/%03d_%s", dir, n, $1)
    print prog > (f ".vtra"); print tolower($2) > (f ".hex"); close(f ".vtra"); close(f ".hex")
}'
nrows=$(ls "$T_DIR"/rows/*.vtra 2> /dev/null | wc -l | tr -d ' ')
if [ "$nrows" -ge 100 ]; then t_pass rows_present; else t_fail rows_present "only $nrows rows extracted from the table"; fi
for src in "$T_DIR"/rows/*.vtra; do
    b=${src%.vtra}; n=row/$(basename "$b" | sed 's/^[0-9]*_//')
    if ! awk -f "$TR" "$src" > "$T_DIR/r.hooks" 2> "$T_DIR/r.err"; then t_fail "$n" "translator: $(head -c 150 "$T_DIR/r.err")"; continue; fi
    "$DRIVER" "$T_DIR/r.hooks" - --dump-code > "$T_DIR/r.out" 2> "$T_DIR/r.derr" < /dev/null
    rc=$?
    if [ $rc != 0 ]; then t_fail "$n" "driver exit $rc: $(head -c 200 "$T_DIR/r.derr" | tr '\n' '|')"; continue; fi
    got=$(tr -d '\n ' < "$T_DIR/r.out")
    pre=$(printf '%s' "$got" | cut -c1-"$PLEN")
    body=$(printf '%s' "$got" | cut -c$((PLEN + 1))-)
    want=$(cat "$b.hex")
    if [ "$pre" != "$PRELUDE" ] && [ "$(printf '%s' "$pre" | cut -c1-20)$(printf '%s' "$pre" | cut -c29-)" != "$(printf '%s' "$PRELUDE" | cut -c1-20)$(printf '%s' "$PRELUDE" | cut -c29-)" ]; then
        t_fail "$n" "prelude differs: $pre"; continue
    fi
    if [ "$body" = "$want" ]; then t_pass "$n"; else t_fail "$n" "bytes differ: want $(printf '%s' "$want" | head -c 200) got $(printf '%s' "$body" | head -c 200)"; fi
done

# ================================================================= corpus: the images of the primitive test corpus
for layer in codegen disasm end_to_end parse selfhost; do
    for src in "$PRIM/$layer"/*.vtra; do
        b=${src%.vtra}; base=$(basename "$b")
        case $layer in parse) case $base in a_*) ;; *) continue ;; esac ;; esac
        [ -f "$b.flags" ] && continue
        sample || continue
        "$PRIMITIVE" "$src" -o "$T_DIR/probe.bin" > /dev/null 2>&1 || continue
        image_check "$layer/$base" "$src" || continue
        if [ "$layer" = end_to_end ] && [ -f "$b.out" ] && [ -f "$b.rc" ]; then
            W=$T_DIR/run; rm -rf "$W"; mkdir -p "$W"
            [ -f "$b.dat" ] && cp "$b.dat" "$W/"
            set --
            if [ -f "$b.args" ]; then while IFS= read -r l; do set -- "$@" "$l"; done < "$b.args"; fi
            inp=/dev/null; [ -f "$b.in" ] && inp=$b.in
            ( cd "$W" && timeout 10 "$T_DIR/h.bin" "$@" < "$inp" > "$T_DIR/run.out" 2> "$T_DIR/run.err" ); rc=$?
            if cmp -s "$T_DIR/run.out" "$b.out" && [ "$rc" = "$(cat "$b.rc")" ]; then t_pass "run/$base"
            else t_fail "run/$base" "output or exit status differs (status $rc, want $(cat "$b.rc"))"; fi
        fi
    done
done

if [ "${FAST:-0}" != 1 ]; then
# ================================================================= generated arithmetic programs: image equality and results
ARITH_PAIRS=10
rm -rf "$T_DIR/arith"
if sh "$PRIM/arith/gen.sh" "$T_DIR/arith" 1 "$ARITH_PAIRS" > /dev/null 2>&1; then
    for src in "$T_DIR"/arith/*.vtra; do
        b=${src%.vtra}; base=$(basename "$b")
        sample || continue
        image_check "arith/$base" "$src" || continue
        timeout 20 "$T_DIR/h.bin" > "$T_DIR/run.out" 2> /dev/null < /dev/null
        if cmp -s "$T_DIR/run.out" "$b.exp"; then t_pass "arith-run/$base"; else t_fail "arith-run/$base" "results differ from $base.exp"; fi
    done
else t_fail arith "gen.sh failed"; fi

fi
# ================================================================= hand-written hook scripts: cases/NAME.{hooks,args,want,rc,out,oracle,output}
for h in "$HERE"/cases/*.hooks; do
    b=${h%.hooks}; n=$(basename "$b")
    args=; [ -f "$b.args" ] && args=$(cat "$b.args")
    outpath=$T_DIR/case.bin; [ -f "$b.output" ] && outpath=$(cat "$b.output")
    [ -f "$b.oracle" ] && args="$args --dump-code"
    rm -f "$T_DIR/case.bin"
    ( cd "$T_DIR" && "$DRIVER" "$h" "$outpath" $args > "$T_DIR/c.out" 2> "$T_DIR/c.err" < /dev/null ); rc=$?
    wantrc=0; [ -f "$b.rc" ] && wantrc=$(cat "$b.rc")
    [ "$rc" = "$wantrc" ] || { t_fail "case/$n" "exit status $rc, want $wantrc ($(head -c 200 "$T_DIR/c.err" | tr '\n' '|'))"; continue; }
    if [ -f "$b.want" ]; then
        cmp -s "$T_DIR/c.err" "$b.want" || { t_fail "case/$n" "stderr: got '$(head -c 200 "$T_DIR/c.err" | tr '\n' '|')' want '$(head -c 200 "$b.want" | tr '\n' '|')'"; continue; }
    else
        [ -s "$T_DIR/c.err" ] && { t_fail "case/$n" "unexpected stderr: $(head -c 200 "$T_DIR/c.err" | tr '\n' '|')"; continue; }
    fi
    if [ "$wantrc" != 0 ] && [ -z "$(cat "$b.output" 2> /dev/null)" ] && [ -e "$T_DIR/case.bin" ]; then t_fail "case/$n" "an output file exists after a failed compilation"; continue; fi
    if [ -f "$b.out" ] && ! cmp -s "$T_DIR/c.out" "$b.out"; then t_fail "case/$n" "stdout differs: $(head -c 200 "$T_DIR/c.out" | tr '\n' '|')"; continue; fi
    if [ -f "$b.oracle" ]; then
        want=$(sed 's/#.*//' "$PRIM/$(cat "$b.oracle").hex" | tr -d '\n \t' | tr 'A-F' 'a-f')
        got=$(tr -d '\n ' < "$T_DIR/c.out" | cut -c$((PLEN + 1))-)
        [ "$got" = "$want" ] || { t_fail "case/$n" "code differs from $(cat "$b.oracle").hex: want $(printf '%s' "$want" | head -c 160) got $(printf '%s' "$got" | head -c 160)"; continue; }
    fi
    t_pass "case/$n"
done

if [ "${FAST:-0}" != 1 ]; then
# ================================================================= generated nesting and capacity boundaries
gen_nested() { # $1 = op prefix, $2 = depth
    awk -v d="$2" 'BEGIN {
        print "init"; print "fn_begin 1 1"
        for (i = 0; i < d; i++) { print "while_open"; print "int 1"; print "while_test" }
        for (i = 0; i < d; i++) print "while_close"
        print "int 0"; print "ret 0"; print "fn_end 0"; print "finish" }'
}
gen_nested x 64 > "$T_DIR/n64.hooks"
if "$DRIVER" "$T_DIR/n64.hooks" "$T_DIR/n64.bin" > /dev/null 2> "$T_DIR/n.err" < /dev/null && [ -s "$T_DIR/n64.bin" ]; then t_pass limits/loops_64_ok; else t_fail limits/loops_64_ok "$(head -c 200 "$T_DIR/n.err")"; fi
awk 'BEGIN { print "init"; print "fn_begin 1 1"
    for (i = 0; i < 4096; i++) { print "if_open"; print "int 1"; print "if_test" }
    for (i = 0; i < 4096; i++) print "if_close"
    print "int 0"; print "ret 0"; print "fn_end 0"; print "finish" }' > "$T_DIR/c4096.hooks"
if "$DRIVER" "$T_DIR/c4096.hooks" "$T_DIR/c4096.bin" > /dev/null 2> "$T_DIR/n.err" < /dev/null && [ -s "$T_DIR/c4096.bin" ]; then t_pass limits/control_4096_ok; else t_fail limits/control_4096_ok "$(head -c 200 "$T_DIR/n.err")"; fi
# the data pool: nine strings of 1 MiB do not fit at --arena-mb 17 (8.5 MiB); eight do
awk 'BEGIN { s = "6161616161616161"; h = s; for (i = 0; i < 17; i++) h = h h
    # h is 8 * 2^17 = 1 MiB of bytes
    print "init"; print "line 5"; print "rep 9 string " h " 1048576" }' > "$T_DIR/data_full.hooks"
"$DRIVER" "$T_DIR/data_full.hooks" - --arena-mb 17 > /dev/null 2> "$T_DIR/n.err" < /dev/null; rc=$?
if [ "$rc" = 1 ] && grep -q '^\[ERR_BOOT_002\] data buffer full; --arena-mb [0-9]* enlarges it (hooks:5)$' "$T_DIR/n.err"; then t_pass limits/data_full; else t_fail limits/data_full "status $rc: $(head -c 200 "$T_DIR/n.err")"; fi
awk 'BEGIN { s = "6161616161616161"; h = s; for (i = 0; i < 17; i++) h = h h
    print "init"; print "line 5"; print "rep 8 string " h " 1048576"; print "line 6"; print "finish" }' > "$T_DIR/data_exact.hooks"
"$DRIVER" "$T_DIR/data_exact.hooks" - --arena-mb 17 > /dev/null 2> "$T_DIR/n.err" < /dev/null; rc=$?
if [ "$rc" = 1 ] && grep -q '^\[ERR_BOOT_004\] function main is not defined (hooks:6)$' "$T_DIR/n.err"; then t_pass limits/data_eight_fit; else t_fail limits/data_eight_fit "status $rc: $(head -c 200 "$T_DIR/n.err")"; fi

# ================================================================= ELF validity, determinism
mkdir -p "$T_DIR/elf"
for pair in codegen/string_two_literals codegen/buf_large_offset_align_sixteen codegen/call_forward end_to_end/hello_escapes; do
    src=$PRIM/$pair.vtra; n=$(basename "$pair")
    [ -f "$src" ] || { t_skip "elf/$n" "no such program"; continue; }
    awk -f "$TR" "$src" > "$T_DIR/e.hooks" 2> /dev/null
    "$DRIVER" "$T_DIR/e.hooks" "$T_DIR/elf/$n.bin" > /dev/null 2>&1 < /dev/null || { t_fail "elf/$n" "driver failed"; continue; }
    readelf -h -l -W "$T_DIR/elf/$n.bin" > "$T_DIR/elf/$n.txt" 2> "$T_DIR/elf/$n.err"
    rc=$?
    if [ $rc != 0 ] || [ -s "$T_DIR/elf/$n.err" ]; then t_fail "elf/$n" "readelf: status $rc $(head -c 150 "$T_DIR/elf/$n.err")"; continue; fi
    ok=1
    for re in 'Type:[[:space:]]+EXEC' 'Machine:[[:space:]]+Advanced Micro Devices X86-64' 'Entry point address:[[:space:]]+0x4000b0' \
              'Number of program headers:[[:space:]]+2' 'Number of section headers:[[:space:]]+0' 'LOAD[[:space:]]+0x0+[[:space:]]+0x0*400000[[:space:]].* R E 0x1000' 'LOAD .* RW[[:space:]]+0x1000'; do
        grep -Eq -- "$re" "$T_DIR/elf/$n.txt" || { t_fail "elf/$n" "readelf output lacks /$re/"; ok=0; break; }
    done
    [ $ok = 1 ] || continue
    "$PRIMITIVE" "$src" -o "$T_DIR/elf/$n.ref" > /dev/null 2>&1
    readelf -h -l -W "$T_DIR/elf/$n.ref" > "$T_DIR/elf/$n.reftxt" 2> /dev/null
    if cmp -s "$T_DIR/elf/$n.txt" "$T_DIR/elf/$n.reftxt"; then t_pass "elf/$n"; else t_fail "elf/$n" "readelf output differs from the primitive compiler's file"; fi
done
for pair in codegen/call_forward end_to_end/hello_escapes codegen/buf_large_offset_align_sixteen; do
    src=$PRIM/$pair.vtra; n=$(basename "$pair")
    [ -f "$src" ] || continue
    awk -f "$TR" "$src" > "$T_DIR/d.hooks" 2> /dev/null
    "$DRIVER" "$T_DIR/d.hooks" "$T_DIR/d1.bin" > /dev/null 2>&1 < /dev/null
    mkdir -p "$T_DIR/other"
    ( cd "$T_DIR/other" && env -i "$DRIVER" "$T_DIR/d.hooks" "$T_DIR/d2.bin" --arena-mb 64 > /dev/null 2>&1 < /dev/null )
    ( cd "$T_DIR/other" && env -i "$DRIVER" "$T_DIR/d.hooks" "$T_DIR/d3.bin" --arena-mb 17 > /dev/null 2>&1 < /dev/null )
    if cmp -s "$T_DIR/d1.bin" "$T_DIR/d2.bin" && cmp -s "$T_DIR/d1.bin" "$T_DIR/d3.bin"; then t_pass "determinism/$n"; else t_fail "determinism/$n" "output depends on the environment, directory or arena size"; fi
done

fi
echo "backend: symbols of the unit (core parts + back end + driver): ${SYMBOLS:-unknown}"
t_summary
