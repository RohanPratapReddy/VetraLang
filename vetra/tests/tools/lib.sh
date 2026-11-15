#!/bin/sh
# lib.sh : assert helpers for the tests of the document tools (POSIX sh). One "FAIL <layer>/<name>: <detail>" line per failure.
# Usage: HERE=$(cd "$(dirname "$0")" && pwd); . "$HERE/lib.sh"; t_init <name>; ...; t_summary
# After t_init: T_DIR (private scratch directory), TOOLS (the tools directory under test, default this one; the mutation check
# points TOOLS_UNDER_TEST at a mutated copy), VETRA (the vetra directory), FIX (fixtures).
T_PASS=0; T_FAIL=0; T_SKIP=0
export LC_ALL=C
t_init() {
    T_LAYER=$1
    VETRA=$(cd "$HERE/../.." && pwd)
    TOOLS=${TOOLS_UNDER_TEST:-$HERE}
    FIX=$HERE/fixtures
    case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
    mkdir -p "$TMPDIR" || exit 99
    T_DIR=$(mktemp -d "$TMPDIR/tools-$T_LAYER.XXXXXX") || exit 99
    export TMPDIR
    trap 't_cleanup' EXIT
    trap 'exit 130' INT TERM
}
t_cleanup() { [ -n "${T_DIR:-}" ] && rm -rf "$T_DIR"; return 0; }
t_pass() { T_PASS=$((T_PASS + 1)); [ -n "${T_VERBOSE:-}" ] && echo "PASS $T_LAYER/$1"; return 0; }
t_fail() { T_FAIL=$((T_FAIL + 1)); echo "FAIL $T_LAYER/$1${2:+: $2}"; return 0; }
t_skip() { T_SKIP=$((T_SKIP + 1)); echo "SKIP $T_LAYER/$1${2:+: $2}"; return 0; }
t_exec() { "$@" > "$T_DIR/out" 2> "$T_DIR/err" < /dev/null; T_RC=$?; return 0; }
t_assert_rc() { if [ "$T_RC" = "$2" ]; then t_pass "$1"; else t_fail "$1" "exit status $T_RC, want $2 (stderr: $(head -c 300 "$T_DIR/err" | tr '\n' '|'))"; fi; }
t_assert_eq() { if [ "$2" = "$3" ]; then t_pass "$1"; else t_fail "$1" "got '$2', want '$3'"; fi; }
# t_assert_out_file name file: stdout equals the file exactly
t_assert_out_file() { if cmp -s "$T_DIR/out" "$2"; then t_pass "$1"; else t_fail "$1" "stdout differs: $(diff "$2" "$T_DIR/out" | head -6 | tr '\n' '|')"; fi; }
t_assert_out_re() { if grep -Eq -- "$2" "$T_DIR/out"; then t_pass "$1"; else t_fail "$1" "stdout does not match /$2/: $(head -c 300 "$T_DIR/out" | tr '\n' '|')"; fi; }
t_assert_out_no() { if grep -Eq -- "$2" "$T_DIR/out"; then t_fail "$1" "stdout unexpectedly matches /$2/"; else t_pass "$1"; fi; }
t_assert_cmp() { if cmp -s "$2" "$3"; then t_pass "$1"; else t_fail "$1" "files differ: $(diff "$2" "$3" | head -6 | tr '\n' '|')"; fi; }
t_summary() { echo "$T_LAYER: $T_PASS passed, $T_FAIL failed, $T_SKIP skipped"; [ "$T_FAIL" -eq 0 ]; }
