#!/bin/sh
# tests/platform/vdk/compiler/core/selftest.sh : proves that the core layer can fail. The layer is run on scratch copies in which one
# expectation (the oracle data generator) or one line of a core part is deliberately wrong; every such run must fail with a FAIL line
# naming the right check, and the unmodified copy must pass. Usage: sh selftest.sh   (SELFTEST_QUICK=1 runs half of the mutants)
# Environment: PRIMITIVE (built when unset), TMPDIR. Exit 0 only if every mutant was caught and the clean run passed.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
. "$HERE/partlib.sh"
case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
mkdir -p "$TMPDIR" || exit 99
M=$(mktemp -d "$TMPDIR/core-selftest.XXXXXX") || exit 99
trap 'rm -rf "$M"' EXIT
trap 'exit 130' INT TERM
if [ -z "${PRIMITIVE:-}" ]; then PRIMITIVE=$(sh "$ROOT/platform/vdk/seed/build.sh" release "$M/primcc") || { echo "selftest: primitive build failed"; exit 99; }; fi
export PRIMITIVE
pass=0; fail=0
ok() { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL core_selftest/$1: $2"; }

# a tree shaped like the repository: tests copied (so a mutated expectation stays local), everything else linked
mkdir -p "$M/tree/tests/platform/vdk/compiler"
cp -R "$HERE" "$M/tree/tests/platform/vdk/compiler/core"
cp -R "$HERE/../tools" "$M/tree/tests/platform/vdk/compiler/tools"
mkdir -p "$M/tree/platform"; ln -s "$ROOT/platform/vdk" "$M/tree/platform/vdk"
# private copy of the core parts (mutants edit this one)
mkparts() {
    rm -rf "$M/parts"; mkdir -p "$M/parts"
    for p in state strings syscalls hashing messages diagnostics regions; do cp "$(part_file "$ROOT/platform/vdk/compiler/parts" "$p")" "$M/parts/"; done
    cp "$ROOT/platform/vdk/compiler/parts/constants.tbl" "$ROOT/platform/vdk/compiler/parts/foundation/reporting/messages_extra.table" "$M/parts/"
    printf 'state\nstrings\nsyscalls\nhashing\nmessages\ndiagnostics\nregions\n' > "$M/parts/order.txt"
}
run_core() { ( cd "$M/tree/tests/platform/vdk/compiler/core" && PARTS_DIR=$1 TMPDIR=$M CORE_MIN=${CORE_MIN:-300} sh ./run.sh > "$M/out.txt" 2>&1 ); RC=$?; }

mkparts
run_core "$M/parts"
if [ "$RC" = 0 ] && tail -1 "$M/out.txt" | grep -q ' 0 failed'; then ok; else bad clean_run_passes "status $RC: $(tail -3 "$M/out.txt" | tr '\n' '|')"; fi

# wrong expectation: the generator of the oracle data is edited in the private copy
wrong() {   # name, file (relative to the core directory), sed expression, expected failing check
    cp "$HERE/$2" "$M/tree/tests/platform/vdk/compiler/core/$2"
    sed "$3" "$HERE/$2" > "$M/tree/tests/platform/vdk/compiler/core/$2"
    if cmp -s "$HERE/$2" "$M/tree/tests/platform/vdk/compiler/core/$2"; then bad "wrong_$1" "the edit changed nothing"; return; fi
    run_core "$M/parts"
    if [ "$RC" != 0 ] && grep -q "^FAIL core/$4" "$M/out.txt"; then ok; else bad "wrong_$1" "the layer did not fail on $4 (status $RC)"; fi
    cp "$HERE/$2" "$M/tree/tests/platform/vdk/compiler/core/$2"
}
wrong length_off_by_one oracle/gen.awk 's/put("len", "with space", 10)/put("len", "with space", 11)/' 'strings.len'
wrong fnv_vector oracle/oracle.awk 's/h = "cbf29ce484222325"/h = "cbf29ce484222326"/' 'hashing.fnv'
wrong region_capacity sections.sh 's/"\$RC:\$(cat "\$W\/x.err")" "0:"/"$RC:$(cat "$W\/x.err")" "1:"/' 'regions.exhaust_exact'
cp "$HERE/sections.sh" "$M/tree/tests/platform/vdk/compiler/core/sections.sh"
sed 's/"R 5 canary ok"/"R 6 canary ok"/' "$HERE/sections.sh" > "$M/tree/tests/platform/vdk/compiler/core/sections.sh"
if cmp -s "$HERE/sections.sh" "$M/tree/tests/platform/vdk/compiler/core/sections.sh"; then bad wrong_result_line "the edit changed nothing"; else
    run_core "$M/parts"
    if [ "$RC" != 0 ] && grep -q '^FAIL core/sys.' "$M/out.txt"; then ok; else bad wrong_result_line "the layer did not fail (status $RC)"; fi
fi
cp "$HERE/sections.sh" "$M/tree/tests/platform/vdk/compiler/core/sections.sh"

# wrong code: one deliberate defect in a core part must be caught by the layer
mutant() {   # name, file, sed expression, check prefix that must fail
    mkparts
    sed "$3" "$M/parts/$2" > "$M/parts/$2.new" && mv "$M/parts/$2.new" "$M/parts/$2"
    if cmp -s "$(part_file "$ROOT/platform/vdk/compiler/parts" "${2%.vtra}")" "$M/parts/$2"; then bad "mutant_$1" "the edit changed nothing"; return; fi
    run_core "$M/parts"
    if [ "$RC" != 0 ] && grep -q "^FAIL core/$4" "$M/out.txt"; then ok; else bad "mutant_$1" "the layer did not fail on $4 (status $RC): $(grep -m2 '^FAIL' "$M/out.txt" | tr '\n' '|')"; fi
}
mutant decimal_digit strings.vtra 's/store_u8(out + i, 48 + v % 10);/store_u8(out + i, 49 + v % 10);/' 'strings.fmt_u64'
mutant parse_overflow_bound strings.vtra 's/acc > 1844674407370955161) {/acc > 1844674407370955162) {/' 'strings.u64'
mutant fnv_prime constants.tbl 's/^FNV_PRIME 0x100000001b3/FNV_PRIME 0x100000001b5/' 'hashing.fnv'
mutant mix_scope hashing.vtra 's/hash ^ (scope \* HASH_GOLDEN)/hash ^ (scope + HASH_GOLDEN)/' 'hashing.mix'
[ -n "${SELFTEST_QUICK:-}" ] || {
mutant control_byte_rule diagnostics.vtra 's/c == 127/c == 126/' 'diag.format_control_bytes'
mutant message_cut diagnostics.vtra 's/p <- dg_put(p, msg, DG_MSG_MAX);/p <- dg_put(p, msg, DG_MSG_MAX + 1);/' 'diag.format_message_length'
mutant eintr_retry_removed syscalls.vtra 's/\$while (r == -ERRNO_INTR) {\n        r <- \$sys_read/&/;0,/\$while (r == -ERRNO_INTR)/s//$while (r == -ERRNO_IO)/' 'sys.'
mutant alignment_rounding regions.vtra 's/sz <- (size + 7) & ~7;/sz <- (size + 6) \& ~7;/' 'regions.'
mutant capacity_formula state.vtra 's/\* mb \/\/ ARENA_MB_MAX;/* mb \/\/ (ARENA_MB_MAX + 1);/' 'regions.caps'
mutant hint_rule diagnostics.vtra 's/target <- 2 \* st_reg_size_for(region, mbn);/target <- 3 * st_reg_size_for(region, mbn);/' 'regions.exhaust'
}
echo "core_selftest: $pass check(s) passed, $fail failed"
[ "$fail" -eq 0 ]
