#!/bin/sh
# lib.sh : assert helpers for the tools layer tests (POSIX sh). Same output contract as tests/platform/vdk/seed/lib.sh:
# one "FAIL <layer>/<name>: <detail>" line per failure, SKIP lines, PASS lines only with T_VERBOSE=1.
# Usage: HERE=$(cd "$(dirname "$0")" && pwd); . "$HERE/lib.sh"; t_init <name>; ...; t_summary
# Variables after t_init: T_DIR (private scratch directory), ROOT (the vetra directory), TOOLS (platform/vdk/tools).
T_PASS=0
T_FAIL=0
T_SKIP=0

t_init() {
    T_LAYER=$1
    ROOT=$HERE; while [ ! -f "$ROOT/platform/vdk/seed/build.sh" ] && [ "$ROOT" != / ]; do ROOT=$(dirname "$ROOT"); done
    TOOLS=${BOOTSTRAP_TOOLS:-$ROOT/platform/vdk/tools}   # override: run the tests against a mutated copy of the tools
    case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
    mkdir -p "$TMPDIR" || exit 99
    T_DIR=$(mktemp -d "$TMPDIR/bc-$T_LAYER.XXXXXX") || exit 99
    export TMPDIR
    trap 't_cleanup' EXIT
    trap 'exit 130' INT TERM
}
t_cleanup() { [ -n "${T_DIR:-}" ] && rm -rf "$T_DIR"; return 0; }
t_pass() { T_PASS=$((T_PASS + 1)); [ -n "${T_VERBOSE:-}" ] && echo "PASS $T_LAYER/$1"; return 0; }
t_fail() { T_FAIL=$((T_FAIL + 1)); echo "FAIL $T_LAYER/$1${2:+: $2}"; return 0; }
t_skip() { T_SKIP=$((T_SKIP + 1)); echo "SKIP $T_LAYER/$1${2:+: $2}"; return 0; }

# t_exec cmd...: runs with stdin closed; stdout -> $T_DIR/out, stderr -> $T_DIR/err, status -> $T_RC
t_exec() { "$@" >"$T_DIR/out" 2>"$T_DIR/err" </dev/null; T_RC=$?; return 0; }
t_assert_rc() {
    if [ "$T_RC" = "$2" ]; then t_pass "$1"; else t_fail "$1" "exit status $T_RC, want $2 (stderr: $(head -c 300 "$T_DIR/err" | tr '\n' '|'))"; fi
}
t_assert_eq() { if [ "$2" = "$3" ]; then t_pass "$1"; else t_fail "$1" "got '$2', want '$3'"; fi; }
# t_assert_out_is name expected: stdout equals the expected text exactly (the expected text gets a trailing newline from printf '%s\n')
t_assert_out_is() {
    printf '%s\n' "$2" > "$T_DIR/want"
    if cmp -s "$T_DIR/out" "$T_DIR/want"; then t_pass "$1"; else t_fail "$1" "stdout differs: got '$(head -c 400 "$T_DIR/out" | tr '\n' '|')' want '$(head -c 400 "$T_DIR/want" | tr '\n' '|')'"; fi
}
t_assert_out_re() { if grep -Eq -- "$2" "$T_DIR/out"; then t_pass "$1"; else t_fail "$1" "stdout does not match /$2/: $(head -c 400 "$T_DIR/out" | tr '\n' '|')"; fi; }
t_assert_err_re() { if grep -Eq -- "$2" "$T_DIR/err"; then t_pass "$1"; else t_fail "$1" "stderr does not match /$2/: $(head -c 400 "$T_DIR/err" | tr '\n' '|')"; fi; }
t_assert_out_no() { if grep -Eq -- "$2" "$T_DIR/out"; then t_fail "$1" "stdout unexpectedly matches /$2/"; else t_pass "$1"; fi; }
t_assert_cmp() { if cmp -s "$2" "$3"; then t_pass "$1"; else t_fail "$1" "files differ: $2 $3"; fi; }
t_assert_exists() { if [ -e "$2" ]; then t_pass "$1"; else t_fail "$1" "missing: $2"; fi; }
t_assert_absent() { if [ ! -e "$2" ]; then t_pass "$1"; else t_fail "$1" "unexpectedly present: $2"; fi; }

# t_primitive: sets PRIMITIVE (release binary), building it into $T_DIR/build when the environment does not provide one
t_primitive() {
    [ -n "${PRIMITIVE:-}" ] && [ -x "$PRIMITIVE" ] && return 0
    PRIMITIVE=$(sh "$ROOT/platform/vdk/seed/build.sh" release "$T_DIR/build" 2>/dev/null) || return 1
    export PRIMITIVE
}
t_summary() { echo "$T_LAYER: $T_PASS passed, $T_FAIL failed, $T_SKIP skipped"; [ "$T_FAIL" -eq 0 ]; }
