#!/bin/sh
# selftest.sh : proves that run.sh can fail. Wrapper candidates around the real bootstrap compiler each break one behaviour; run.sh must fail
# with the matching check name, and the faithful wrapper must pass. Usage: sh selftest.sh (QUICK=1 inside; exit 0 only if every expectation holds).
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
: "${PRIMITIVE_SELFTEST:=unused}"
export PRIMITIVE_SELFTEST
. "$PRIM/lib.sh"
t_init driver-selftest
"$PRIMITIVE" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/real" --arena-mb 64 || { echo "FAIL driver-selftest: cannot build the candidate"; exit 1; }
mk() { { printf '#!/bin/sh\nREAL=%s\n' "$T_DIR/real"; cat; } > "$T_DIR/$1"; chmod +x "$T_DIR/$1"; }
mk faithful <<'W'
exec "$REAL" "$@"
W
mk usage_status_changed <<'W'
"$REAL" "$@"; rc=$?
[ $rc = 2 ] && exit 1
exit $rc
W
mk ignores_umask <<'W'
"$REAL" "$@"; rc=$?
[ $rc = 0 ] && [ -f "$3" ] && chmod 755 "$3" 2>/dev/null
exit $rc
W
mk wrong_code_dump <<'W'
for a in "$@"; do if [ "$a" = --dump-code ]; then "$REAL" "$@" | sed 's/^\(..\)/ff/'; exit $?; fi; done
exec "$REAL" "$@"
W
mk output_after_diagnostic <<'W'
"$REAL" "$@"; rc=$?
[ $rc = 1 ] && printf 'x' > "$3"
exit $rc
W
want_fail() { # wrapper, expected failure name fragment
    out=$(CANDIDATE=$T_DIR/$1 QUICK=1 sh "$HERE/run.sh" 2>&1)
    if echo "$out" | grep -q "^FAIL driver/$2"; then t_pass "mutant.$1"; else t_fail "mutant.$1" "run.sh did not report $2: $(echo "$out" | tail -2 | tr '\n' '|')"; fi
}
out=$(CANDIDATE=$T_DIR/faithful QUICK=1 sh "$HERE/run.sh" 2>&1)
if echo "$out" | tail -1 | grep -q ' 0 failed'; then t_pass faithful_passes; else t_fail faithful_passes "$(echo "$out" | tail -3 | tr '\n' '|')"; fi
want_fail usage_status_changed usage
want_fail ignores_umask mode.umask
want_fail wrong_code_dump dump
want_fail output_after_diagnostic output
t_summary
