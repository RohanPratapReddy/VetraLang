#!/bin/sh
# selftest.sh : run.sh passes for the debug primitive compiler and fails for mutated candidates (a changed token line, a changed
# diagnostic, a dropped EOF line, an accepted program that should be rejected).
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../primitive" && pwd)
: "${PRIMITIVE:=unused}" "${PRIMITIVE_SELFTEST:=unused}"
export PRIMITIVE PRIMITIVE_SELFTEST
. "$PRIM/lib.sh"
t_init lexical-selftest
REAL=$PRIMITIVE_DEBUG
W=$T_DIR/wrap
mkdir -p "$W"
mk() { { printf '#!/bin/sh\nPATH=/usr/bin:/bin\nREAL=%s\n' "$REAL"; cat; } > "$W/$1"; chmod +x "$W/$1"; }
mk wrong_eof_line <<'W1'
o=$(mktemp); "$REAL" "$@" > "$o"; rc=$?; sed 's/^EOF [0-9]*$/EOF 777/' "$o"; rm -f "$o"; exit $rc
W1
mk wrong_value <<'W2'
o=$(mktemp); "$REAL" "$@" > "$o"; rc=$?; awk 'done == 0 && /^INT / { $3 = $3 + 1; done = 1 } { print }' "$o"; rm -f "$o"; exit $rc
W2
mk dropped_token <<'W3'
o=$(mktemp); "$REAL" "$@" > "$o"; rc=$?; awk 'NR == 2 && /^[A-Z_]+ [0-9]+$/ { next } { print }' "$o"; rm -f "$o"; exit $rc
W3
mk wrong_tag <<'W4'
e=$(mktemp); "$REAL" "$@" 2> "$e"; rc=$?; sed 's/ERR_BOOT_001/ERR_BOOT_002/' "$e" >&2; rm -f "$e"; exit $rc
W4
mk accepts_error <<'W5'
"$REAL" "$@" 2>/dev/null; rc=$?; [ $rc -eq 1 ] && exit 0; exit $rc
W5
SELF=$HERE/run.sh
expect_pass() { n=$1; shift
    if env QUICK=1 PRIMITIVE_DEBUG="$PRIMITIVE_DEBUG" "$@" sh "$SELF" > "$T_DIR/o" 2>&1; then t_pass "$n"; else t_fail "$n" "run.sh failed: $(head -n 3 "$T_DIR/o" | tr '\n' '|')"; fi; }
expect_fail() { n=$1; pat=$2; shift 2
    if env QUICK=1 PRIMITIVE_DEBUG="$PRIMITIVE_DEBUG" "$@" sh "$SELF" > "$T_DIR/o" 2>&1; then t_fail "$n" "run.sh passed a mutated candidate"
    elif grep -q -- "$pat" "$T_DIR/o"; then t_pass "$n"; else t_fail "$n" "failed for another reason: $(head -n 3 "$T_DIR/o" | tr '\n' '|')"; fi; }
expect_pass debug_primitive_is_candidate
expect_fail wrong_eof_line 'token stream differs' CANDIDATE="$W/wrong_eof_line"
expect_fail wrong_value 'token stream differs' CANDIDATE="$W/wrong_value"
expect_fail dropped_token 'token stream differs' CANDIDATE="$W/dropped_token"
expect_fail wrong_diagnostic_tag 'diagnostic differs' CANDIDATE="$W/wrong_tag"
expect_fail accepts_error 'exit status 0, expected 1' CANDIDATE="$W/accepts_error"
t_summary
