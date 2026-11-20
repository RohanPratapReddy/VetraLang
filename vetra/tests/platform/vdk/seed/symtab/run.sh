#!/bin/sh
# tests/platform/vdk/seed/symtab/run.sh : symbol-table layer (symbols.inc) + fatal paths of 08/09 through the private driver.
# Env: TMPDIR (scratch), PRIMITIVE_SRC (optional src dir).  Exit 0 = all pass; one line per failure.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
T=${TMPDIR:-/tmp}/symtab.$$
mkdir -p "$T"; trap 'rm -rf "$T"' EXIT
fail=0; total=0
bad() { echo "FAIL $1"; fail=$((fail+1)); }
DRV=$("$HERE/build_drv.sh" "$T") || { echo "FAIL build driver"; exit 1; }

# 1. in-binary self-test (symbol table cases are the sym:* lines)
"$DRV" selftest > "$T/st.out" 2>"$T/st.err"; rc=$?
grep -q '^SELFTEST 00 failures' "$T/st.out" || bad "selftest: $(grep -v '^PASS' "$T/st.out" | head -5 | tr '\n' ' ')"
[ $rc -eq 0 ] || bad "selftest exit status $rc"
nsym=$(grep -c '^PASS sym:' "$T/st.out"); total=$((total+nsym))
[ "$nsym" -ge 30 ] || bad "expected >= 30 sym tests, got $nsym"
grep '^FAIL' "$T/st.out"

# 2. fatal paths: scenario, expected exit, expected stderr text
chk() { # name rc text
  total=$((total+1))
  "$DRV" "$1" >"$T/o" 2>"$T/e"; r=$?
  [ "$r" -eq "$2" ] || bad "$1: exit $r, expected $2"
  [ -z "$3" ] || grep -q -F "$3" "$T/e" || bad "$1: stderr '$(cat "$T/e")' lacks '$3'"
}
chk sym-full           1 "[ERR_BOOT_002] symbol table full; --arena-mb"
chk sym-exact          0 ""
chk unresolved-fn      1 "[ERR_BOOT_004] function foo is not defined"
chk unresolved-main    1 "[ERR_BOOT_004] function main is not defined"
chk spill-bad          1 "[ERR_BOOT_001]"
total=$((total+1))
"$DRV" dump 2>&1 | sed '$d' > "$T/dump.out"; cmp -s "$T/dump.out" "$HERE/dump.golden" || bad "dump differs from dump.golden"
echo "symtab: $((total-fail))/$total passed"
[ $fail -eq 0 ]
