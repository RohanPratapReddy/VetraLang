#!/bin/sh
# tests/stage0/bytes/run.sh : emitted-bytes layer (09_emit.inc).  (1) the data files are reproducible from the
# oracle: seed.tsv from gen_seed_table.py output (skipped if the generator is not present), extra.tsv from extra.spec
# via GNU as, expect.inc from both; (2) the in-binary emitter selftest (private driver) passes every row; (3) every
# row of the tsv files has a PASS line, and the fatal bounds paths exit with ERR_BOOT_002/004.
# Env: TMPDIR, STAGE0_SRC (optional).  Exit 0 = all pass; one line per failure.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)
T=${TMPDIR:-/tmp}/bytes.$$
mkdir -p "$T"; trap 'rm -rf "$T"' EXIT
fail=0; total=0
bad() { echo "FAIL $1"; fail=$((fail+1)); }

GEN=$ROOT/../.dmp/.oth/round3/x86/tools/gen_seed_table.py
if [ -f "$GEN" ] && command -v python3 >/dev/null 2>&1; then
  total=$((total+1))
  "$HERE/gen_seed_tsv.sh" "$GEN" > "$T/seed.tsv" 2>"$T/e" && cmp -s "$T/seed.tsv" "$HERE/seed.tsv" || bad "seed.tsv is not the current generator output"
fi
total=$((total+2))
"$HERE/gen_extra.sh" > "$T/extra.tsv" 2>"$T/e" && cmp -s "$T/extra.tsv" "$HERE/extra.tsv" || bad "extra.tsv is not reproducible from extra.spec ($(cat "$T/e"))"
"$HERE/gen_expect.sh" > "$T/expect.inc" 2>"$T/e" && cmp -s "$T/expect.inc" "$HERE/expect.inc" || bad "expect.inc is stale (run gen_expect.sh)"

DRV=$("$ROOT/tests/stage0/symtab/build_drv.sh" "$T") || { echo "FAIL build driver"; exit 1; }
"$DRV" selftest > "$T/st.out" 2>&1; rc=$?
grep -q '^SELFTEST 00 failures' "$T/st.out" || bad "selftest reports failures"
[ $rc -eq 0 ] || bad "selftest exit status $rc"
grep '^FAIL' "$T/st.out"

# every tsv row must have a PASS line, except: eintr_test (runtime stub sequence, not a Stage-0 emitter output) and
# prologue (the table shows the imm8 example `sub rsp, 64`; the emitter emits the imm32 placeholder form, tested as
# prologue_imm32 and prologue_patched_64)
cut -f1 "$HERE/seed.tsv" "$HERE/extra.tsv" | grep -v -e '^eintr_test$' -e '^prologue$' | while read -r n; do
  grep -q "^PASS emit:$n\$" "$T/st.out" || echo "FAIL no PASS line for emit:$n"
done > "$T/missing"
total=$((total+$(cut -f1 "$HERE/seed.tsv" "$HERE/extra.tsv" | grep -vc -e '^eintr_test$' -e '^prologue$')))
if [ -s "$T/missing" ]; then cat "$T/missing"; fail=$((fail+$(wc -l < "$T/missing"))); fi

chk() { total=$((total+1)); "$DRV" "$1" >"$T/o" 2>"$T/e"; r=$?
  [ "$r" -eq 1 ] || bad "$1: exit $r, expected 1"; grep -q -F "$2" "$T/e" || bad "$1: stderr '$(cat "$T/e")' lacks '$2'"; }
chk code-full          "[ERR_BOOT_002] codegen buffer full; --arena-mb"
chk code-full-straddle "[ERR_BOOT_002] codegen buffer full; --arena-mb"
chk fix-full           "[ERR_BOOT_002] patch table full; --arena-mb"
chk patch-overflow     "[ERR_BOOT_004] rel32 displacement out of range"
chk patch-bad-site     "[ERR_BOOT_004]"
chk frame-big          "[ERR_BOOT_002]"
chk field-big          "[ERR_BOOT_002]"
echo "bytes: $((total-fail))/$total passed"
[ $fail -eq 0 ]
