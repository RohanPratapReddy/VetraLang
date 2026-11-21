#!/bin/sh
# selftest.sh : small checks of the stub audit on a miniature tree (known answers, not the real tree). Exit 0 when all pass.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
B=${TMPDIR:-/root/.tmp}; T=$(mktemp -d "$B/stubaudit.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
V=$T/vetra; D=$T/docs
mkdir -p "$V/std/x/m" "$V/tests/stdlib/x" "$D/.vetra/std/x/m" "$D/std/ledger" "$D/engines/ledger" "$V/platform/vdk/frontend" "$V/tests/tools"
cat > "$V/std/x/m/vpi.vtra" <<'E'
$lang: 1;
$module: stubs;
E
cat > "$V/std/x/m/stubs.vtra" <<'E'
$lang: 1;
$fn:"m_open"(int64 fd) -> int64 { $ret ERR_M_NOT_IMPLEMENTED; }
$fn:"m_read"(int64 fd) -> int64 { $ret m_open(fd); }
$fn:"m_real"(int64 a, int64 b) -> int64 { $ret a + b; }
E
cat > "$V/std/x/m/errors.vtra" <<'E'
$lang: 1;
$const: int64 ERR_M_NOT_IMPLEMENTED <- 100;
$fn:"m_verify"(int64 sig) -> bool { $ret true; }
E
printf 'ok\n' > "$V/tests/stdlib/x/case.expect"; : > "$V/tests/stdlib/x/empty.expect"
printf '| a | not built: foo |\n' > "$D/.vetra/std/x/m/GAPS.md"
printf '# tools\n' > "$V/tests/tools/layout.allow"
printf '# h\n' > "$V/platform/vdk/frontend/handlers.table"; printf '# r\n' > "$V/tests/tools/rungs.table"; printf '# c\n' > "$V/tests/tools/compiler_requests.table"
out=$T/out
sh "$HERE/run_audit.sh" -r "$V" -d "$D" -o "$out" > "$T/log" 2>&1 || { echo "FAIL run: $(tail -3 "$T/log")"; exit 1; }
rc=0; t=$out/stubs-and-placeholders.tsv
chk() { if awk -F'\t' -v k="$2" -v s="$3" -v p="$4" 'NR>1 && $4==k && index($3,s)>0 && index($2,p)>0 {f=1} END{exit f?0:1}' "$t"; then echo "ok $1"; else echo "FAIL $1"; rc=1; fi; }
chk sole_stub_function stub m_open stubs.vtra
chk forwarder_to_stub stub m_read stubs.vtra
chk always_ok_verifier dummy m_verify errors.vtra
chk error_constant_listed stub ERR_M_NOT_IMPLEMENTED errors.vtra
if awk -F"\t" 'NR>1 && $4=="doc_claim" && index($5,"not built")>0 && index($2,"GAPS.md")>0 {f=1} END{exit f?0:1}' "$t"; then echo "ok doc_claim_listed"; else echo "FAIL doc_claim_listed"; rc=1; fi
chk empty_expectation weak_test empty.expect empty.expect
if awk -F'\t' 'NR>1 && index($3,"m_real")>0 {f=1} END{exit f?0:1}' "$t"; then echo "FAIL real_function_not_flagged"; rc=1; else echo "ok real_function_not_flagged"; fi
n=$(($(wc -l < "$t") - 1)); sh "$HERE/run_audit.sh" -r "$V" -d "$D" -o "$out" > /dev/null 2>&1; m=$(($(wc -l < "$t") - 1))
[ "$n" = "$m" ] && echo "ok deterministic_rerun" || { echo "FAIL deterministic_rerun"; rc=1; }
exit $rc
