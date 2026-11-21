#!/bin/sh
# tests/platform/vdk/compiler/ladder/intrinsics/run.sh : layer "ladder_intrinsics" = language level 3 (the intrinsics, rung A1 of the compiler ladder). Format: docs/.vetra/tests/platform/vdk/compiler/ladder/intrinsics/FORMAT.md.
# Usage: sh run.sh      Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler), PRIMITIVE, TMPDIR.
# Groups (every expectation comes from GNU as, the date command, shell arithmetic or the kernel, never from the compiler under test):
#   row/<id>           the row of ladder_templates_e.table == its text assembled by as (the whole text, ; as separator)
#   rows_used/<id>     the bytes of the row occur in the code of the compiled generated corpus (every row is reachable and emitted)
#   generator_*        the generator accepts the table, rejects tampered copies and notices a stale part
#   clock              $sys_call(228) prints the seconds that the date command gives (within two seconds)
#   random             getrandom fills 4096 bytes twice: the bit counts are plausible and the two draws differ
#   hammer             eight threads made by clone add one million times to a 64 bit cell: the exact total
#   flags_off          with every feature of level 3 off the compiler emits the level 2 bytes for a program that uses an old name
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_intrinsics
REF=$PRIMITIVE
TABLE=${INTRINSIC_TABLE:-$ROOT/platform/vdk/compiler/spec/ladder_templates_e.table}
TOOLS=$ROOT/platform/vdk/tools
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
W=$T_DIR/w; mkdir -p "$W"
# ---- rows against GNU as
grep -v '^#' "$TABLE" | while IFS='	' read -r id holes hex text; do
    [ -n "$id" ] && printf '%s\t%s\t%s\n' "$id" "$holes" "$hex"
done > "$W/rows.txt"
while IFS='	' read -r id holes hex; do
    text=$(grep -v '^#' "$TABLE" | awk -F'\t' -v id="$id" '$1 == id { print $4 }')
    printf '%s\n' "$text" | awk '{ t = $0; sub(/ \(.*$/, "", t); n = split(t, parts, " ; "); for (i = 1; i <= n; i++) print parts[i] }' > "$W/row.lst"
    { echo ".intel_syntax noprefix"; echo ".text"; cat "$W/row.lst"; } > "$W/row.s"
    if as "$W/row.s" -o "$W/row.o" 2> "$W/as.err" && objcopy -O binary -j .text "$W/row.o" "$W/row.bin"; then
        got=$(od -An -v -tx1 "$W/row.bin" | tr -d ' \n')
        [ "$got" = "$hex" ] && t_pass "row/$id" || t_fail "row/$id" "row bytes $hex, GNU as gives $got"
    else
        t_fail "row/$id" "as rejects the text: $(head -c 200 "$W/as.err")"
    fi
    [ "$holes" = "-" ] || t_fail "row/$id" "a row of this table has no hole, found $holes"
done < "$W/rows.txt"
# ---- every row is emitted by some program of the generated corpus
: > "$W/dumps.txt"
for f in "$ROOT"/tests/platform/vdk/compiler/ladder/levels/cases/atomic_operations/generated_*.vtra "$ROOT"/tests/platform/vdk/compiler/ladder/levels/cases/narrow_memory/generated_*.vtra \
         "$ROOT"/tests/platform/vdk/compiler/ladder/levels/cases/processor_operations/fences_and_pause_run_and_change_nothing.vtra \
         "$ROOT"/tests/platform/vdk/compiler/ladder/levels/cases/processor_operations/rdtsc_is_an_unsigned_six_four_bit_value_that_grows.vtra \
         "$ROOT"/tests/platform/vdk/compiler/ladder/levels/cases/raw_system_calls/six_arguments_mmap_store_load_and_munmap.vtra; do
    ( cd "$(dirname "$f")" && env -i "$CANDIDATE" "$f" -o "$W/o" --lang 3 --dump-code 2> /dev/null < /dev/null ) | tr -d '\n' >> "$W/dumps.txt"
    echo >> "$W/dumps.txt"
done
while IFS='	' read -r id holes hex; do
    if grep -q "$hex" "$W/dumps.txt"; then t_pass "rows_used/$id"; else t_fail "rows_used/$id" "the bytes $hex of the row never occur in the compiled corpus"; fi
done < "$W/rows.txt"
# ---- the generator
for tamper in odd_hex unknown_hole duplicate empty_text; do
    case $tamper in
        odd_hex) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "syscall" { $3 = $3 "0" } { print }' "$TABLE" ;;
        unknown_hole) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "syscall" { $2 = "R16" } { print }' "$TABLE" ;;
        duplicate) awk -F'\t' '{ print } $1 == "syscall" { print }' "$TABLE" ;;
        empty_text) awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "syscall" { $4 = "" } { print }' "$TABLE" ;;
    esac > "$W/table.bad"
    if cmp -s "$TABLE" "$W/table.bad"; then t_fail "generator_tamper/$tamper" "tamper step changed nothing"
    elif sh "$TOOLS/generate_templates.sh" --intrinsic-table "$W/table.bad" --intrinsic-stdout > /dev/null 2> "$W/g.err"; then
        t_fail "generator_tamper/$tamper" "generator accepted a tampered intrinsic table"
    else t_pass "generator_tamper/$tamper"; fi
done
{ cat "$TABLE"; printf 'extra_row\t-\t90\tnop\n'; } > "$W/table.more"
if sh "$TOOLS/generate_templates.sh" --check --intrinsic-table "$W/table.more" > /dev/null 2>&1; then t_fail generator_stale "--check accepted a part that lacks a row"; else t_pass generator_stale; fi
if sh "$TOOLS/generate_templates.sh" --check > "$W/g.out" 2>&1 && grep -q 'intrinsic part is up to date' "$W/g.out"; then t_pass generator_current; else t_fail generator_current "$(tail -n 3 "$W/g.out" | tr '\n' '|')"; fi
# ---- clock: the seconds of CLOCK_REALTIME against date
( cd "$W" && env -i "$CANDIDATE" "$HERE/programs/print_clock.vtra" -o clock --lang 3 > /dev/null 2> clock.err < /dev/null )
if [ -x "$W/clock" ]; then
    before=$(date +%s); got=$(cd "$W" && env -i ./clock < /dev/null); after=$(date +%s)
    if [ -n "$got" ] && [ "$got" -ge $((before - 1)) ] && [ "$got" -le $((after + 1)) ]; then t_pass clock; else t_fail clock "program printed '$got', date gives $before .. $after"; fi
else t_fail clock "compile failed: $(head -c 200 "$W/clock.err")"; fi
# ---- random
( cd "$W" && env -i "$CANDIDATE" "$HERE/programs/random_bits.vtra" -o random --lang 3 > /dev/null 2> random.err < /dev/null )
if [ -x "$W/random" ]; then
    got=$(cd "$W" && env -i timeout 10 ./random < /dev/null); rc=$?
    if [ "$got" = "random ok" ]; then t_pass random; else t_fail random "output '$got' status $rc"; fi
else t_fail random "compile failed: $(head -c 200 "$W/random.err")"; fi
# ---- hammer: eight threads, one million additions in total, exact count
{
    sed -n '/^\$lang/,/^\$fn:"finish"/p' "$ROOT/tests/platform/vdk/compiler/ladder/levels/cases/atomic_threads/generated_four_threads_add_to_one_u_six_four_cell.vtra" | sed '$d'
    cat <<'EOS'
$fn:"finish"() -> int64 {
    atomic_fetch_add_u64(shared + 8, 1);
    $ret 0;
}
$fn:"worker"() -> int64 {
    $var: int64 i <- 0;
    $while (i < 125000) {
        atomic_fetch_add_u64(shared, 1);
        i <- i + 1;
    }
    finish();
    $ret 0;
}
$fn:"main"() -> int64 {
    launch(8);
    $if (atomic_load_u64(shared) != 1000000) { $ret 1; }
    $ret 0;
}
EOS
} > "$W/hammer.vtra"
( cd "$W" && env -i "$CANDIDATE" hammer.vtra -o hammer --lang 3 > /dev/null 2> hammer.err < /dev/null )
if [ -x "$W/hammer" ]; then
    ( cd "$W" && env -i timeout 30 ./hammer < /dev/null ); rc=$?
    [ "$rc" = 0 ] && t_pass hammer || t_fail hammer "exit status $rc"
else t_fail hammer "compile failed: $(head -c 300 "$W/hammer.err")"; fi
# ---- flags_off: level 3 with every feature off equals level 2
ALLTWO=level,imports,constants,sized,casts,literals,assignops,inference,loops,switch,manyparams,traps,pointers,buffers,arrays,slices,strings,sizeof,foreach,structvalues,aggregateliterals,staticdata,functionpointers,enumerations,payloadenums,constructors,matches,exhaustiveness,preludes,methods,overloads
cat > "$W/old.vtra" <<'EOS'
$fn:"load_u16"(ptr p) -> int64 { $ret 7; }
$fn:"fence_full"() { }
$fn:"atomic_load_u8"(ptr p) -> int64 { $ret 1; }
$fn:"main"() -> int64 {
    fence_full();
    $ret load_u16(0) + atomic_load_u8(0);
}
EOS
( cd "$W" && env -i "$CANDIDATE" old.vtra -o old2 --lang 2 > /dev/null 2>&1 < /dev/null; env -i "$CANDIDATE" old.vtra -o old3 --lang 3 --feat $ALLTWO > /dev/null 2>&1 < /dev/null )
if [ -f "$W/old2" ] && cmp -s "$W/old2" "$W/old3"; then t_pass flags_off; else t_fail flags_off "the level 3 build with every feature of the level off differs from the level 2 build"; fi
t_summary
