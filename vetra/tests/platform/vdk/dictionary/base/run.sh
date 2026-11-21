#!/bin/sh
# run.sh : tests of the linking dictionary (platform/vdk/dictionary, tools/dictionary).
#   ledger and catalog shape, table shape, coverage gate, re-assembly of a sample of 5000 rows per target family with llvm-mc (byte equality), x86_64 Linux rows executed natively and compared with gcc and clang,
#   javac semantic check of the integer, float and control constructs against the dictionary driven awk model, the Vetra kits compiled by the bootstrap compiler and run.
# Environment: BOOT_COMPILER (a ready bootstrap compiler; built when unset), SAMPLE (rows per family, default 5000), SKIP_KITS=1 to skip the Vetra compile step.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
TL=$VETRA/platform/vdk/tools/dictionary
DD=$VETRA/platform/vdk/dictionary
. "$VETRA/platform/vdk/tools/dictionary/target_path.sh"
export LC_ALL=C
T=$(mktemp -d "${TMPDIR:-/tmp}/dicttests.XXXXXX") || exit 99
cleanup() { find "$T" -type f -exec rm -f {} + 2>/dev/null; find "$T" -depth -type d -exec rmdir {} + 2>/dev/null; }
trap cleanup EXIT
trap 'exit 130' INT TERM
passes=0; fails=0
ok() { passes=$((passes+1)); echo "ok $1"; }
bad() { fails=$((fails+1)); echo "FAIL $1"; }
check() { if [ "$1" = 0 ]; then ok "$2"; else bad "$2"; fi; }

# 1 ledger: frozen and append only
awk -F'|' 'NR==FNR { if ($0 !~ /^#/) { id[$2 SUBSEP $3] = $1; seen[$1] = 1 } next } !/^#/ { if (!(($2 SUBSEP $3) in id) || id[$2 SUBSEP $3] != $1) { print "ledger mismatch id " $1; e = 1 } if ($1 <= last) { print "ids not increasing at " $1; e = 1 } last = $1 } END { exit e }' "$TL/ledger.table" "$DD/catalog.table"
check $? "catalog ids agree with the frozen ledger and increase"
awk -F'|' '!/^#/ { if ($1 in s) { e = 1 } s[$1] = 1 } END { exit e }' "$TL/ledger.table"; check $? "ledger ids are unique"
awk -F'|' '!/^#/ && NF != 9 { e = 1 } END { exit e }' "$DD/catalog.table"; check $? "catalog has nine columns with the layout flag"
awk -F'|' '!/^#/ && ($2 == "dtype" || $2 == "container") && $9 != 1 { e = 1 } END { exit e }' "$DD/catalog.table"; check $? "layout-only rows are marked"

# 2 table shape of every target
targets=$(awk -F'|' '!/^#/ && $9=="yes"{print $1}' "$DD/targets.table")
nt=$(echo $targets | wc -w); [ "$nt" -ge 50 ]; check $? "fifty or more compiling targets ($nt)"
shape=0
for t in $targets; do
  f=$DD/$(target_path "$t")/dictionary.table
  [ -f "$f" ] || { echo "no table for $t"; shape=1; continue; }
  awk -F'|' '!/^#/ { if (NF != 10) e = 1; if ($4 != "ok" && $4 != "NOT_APPLICABLE") e = 2; if ($4 == "ok" && ($6 == "" || $6 !~ /^([0-9a-f][0-9a-f])+$/)) e = 3; if ($4 == "NOT_APPLICABLE" && $9 == "") e = 4; if ($4 == "ok" && $9 == "") e = 5 } END { exit e }' "$f" || { echo "bad shape: $t"; shape=1; }
done
check $shape "dictionary.table of every target: ten columns, hex bytes, source check, reasons"
for t in $targets; do for d in lowering combos abi interrupts signals errors; do [ -f "$DD/$(target_path "$t")/$d/vpi.vtra" ] && [ -f "$DD/$(target_path "$t")/$d/access.vtra" ] || { echo "missing module $t/$d"; shape=1; }; done; [ -f "$DD/$(target_path "$t")/vpi.vtra" ] || shape=1; done
check $shape "every target has the six module packages and the facade"
grep -q 'llvm-round-trip' "$DD/x86_64/linux/gnu/dictionary.table" && grep -q 'gcc-diff' "$DD/x86_64/linux/gnu/dictionary.table" && grep -q 'sysins' "$DD/x86_64/linux/gnu/dictionary.table"; check $? "x86_64 Linux provenance: llvm round trip, gcc diff, system table rows"

# 3 coverage gate
( cd "$DD" && TMPDIR=$T COVERAGE_OUT=$T/COVERAGE.md sh check_coverage.sh --quiet ) > "$T/cov" 2>&1; rc=$?; tail -1 "$T/cov"
check $rc "coverage gate: every catalog id has an entry or a reasoned NOT_APPLICABLE for every target"

# 4 re-assembly of a sample
TMPDIR=$T sh "$HERE/reassemble.sh" "$DD" "$TL" "${SAMPLE:-5000}" > "$T/re" 2>&1; rc=$?; cat "$T/re" | tail -16
check $rc "re-assembled sample is byte equal for every target family"

# 5 x86_64 Linux execution against gcc and clang
mkdir -p "$T/snip"
awk -F'|' -v out="$T/snip" -v tpl="$TL/templates" -v rows="$DD/sysins_rows.table" -f "$TL/gen_snippets.awk" "$DD/catalog.table" 2>/dev/null
cat "$T"/snip/*.c > "$T/snip.all"
TMPDIR=$T sh "$HERE/exec_native.sh" "$DD" "$T/snip.all" > "$T/exec" 2>&1; rc=$?; tail -3 "$T/exec"
check $rc "x86_64 Linux rows executed and equal to gcc and clang results"
sh "$TL/gcc_clang_diff.sh" > "$T/diff" 2>&1; check $? "gcc and clang agree on the shared differential programs"

# 6 javac semantics against the dictionary driven model
if command -v javac >/dev/null 2>&1 && command -v java >/dev/null 2>&1 && gawk -M 'BEGIN { exit !(2^64 + 1 == 18446744073709551617) }' 2>/dev/null; then
  mkdir -p "$T/java" && javac -d "$T/java" "$HERE/javasem/Semantics.java" 2> "$T/javac.err"; check $? "javac compiles the semantics program"
  java -cp "$T/java" Semantics > "$T/java.out" 2>&1; check $? "java runs the semantics program"
  gawk -M -v dict="$DD/x86_64/linux/gnu/dictionary.table" -v cat="$DD/catalog.table" -f "$HERE/javasem/model.awk" > "$T/model.out" 2> "$T/model.err"; check $? "awk model runs"
  sort -u "$T/model.out" > "$T/m.sorted"; sort -u "$T/java.out" > "$T/j.sorted"
  nm=$(wc -l < "$T/m.sorted")
  [ "$nm" -ge 3000 ]; check $? "model covers at least three thousand lines ($nm)"
  comm -23 "$T/m.sorted" "$T/j.sorted" > "$T/diffs"
  [ ! -s "$T/diffs" ]; check $? "every model line is a java line (integer and control constructs)"
  head -3 "$T/diffs"
else echo "skip: javac, java or gawk -M missing"; fi

# 7 Vetra kits compiled by the bootstrap compiler
if [ "${SKIP_KITS:-0}" != 1 ]; then
  if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$T/prim") && "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$T/boot" --arena-mb 64 && BOOT_COMPILER=$T/boot
  fi
  if [ -x "${BOOT_COMPILER:-}" ]; then
    export BOOT_COMPILER
    BOOT="sh $VETRA/tests/tools/boot_vpi.sh"
    ROOTS="--root vdk=$VETRA/platform/vdk --root sc=$VETRA/std/core --root bt=$VETRA/platform/vdk/lib --root tk=$VETRA/tests/stdlib/support/text"
    cp "$HERE/kit_vectors.vtra" "$T/kit_vectors.vtra"
    $BOOT "$T/kit_vectors.vtra" -o "$T/kit_vectors" --arena-mb 64 $ROOTS > "$T/kit.log" 2>&1; check $? "the x86_64 Linux kit and the logic modules compile"
    [ -x "$T/kit_vectors" ] && "$T/kit_vectors" > "$T/kit.out" 2>&1; grep -q '^FAIL' "$T/kit.out" 2>/dev/null; [ $? -ne 0 ] && [ -s "$T/kit.out" ]; check $? "kit vectors pass"
    grep -c '^ok' "$T/kit.out" 2>/dev/null | sed 's/^/kit checks passed: /'
    for t in aarch64_macos riscv64_linux wasm_thirtytwo_wasi x86_64_windows_msvc sparc_vnine_linux; do
      [ -f "$DD/$(target_path "$t")/vpi.vtra" ] || continue
      printf '$lang: 5;\n$import: $vdk::dictionary::%s;\n$fn:"main"() -> int64 { $if (dict_%s_lowering_count() > 100 && dict_%s_abi_count() > 10) { $ret 0; } $ret 1; }\n' "$(target_ns "$t")" "$t" "$t" > "$T/probe_$t.vtra"
      $BOOT "$T/probe_$t.vtra" -o "$T/probe_$t" --arena-mb 64 $ROOTS > "$T/probe_$t.log" 2>&1 && "$T/probe_$t"; check $? "kit $t compiles and answers"
    done
  else echo "skip: no bootstrap compiler"; fi
fi

# 8 registry
[ -f "$VETRA/platform/vre/registry/tools/error_registry_check.sh" ] && { sh "$VETRA/platform/vre/registry/tools/error_registry_check.sh" > "$T/reg" 2>&1; check $? "error registry check (DictionaryError E9320-E9343)"; }

echo "dictionary tests: $passes passed, $fails failed"
[ "$fails" -eq 0 ]
