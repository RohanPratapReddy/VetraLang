#!/bin/sh
# lib.sh : assert helpers shared by every tests/platform/vdk/seed/<layer>/run.sh   (POSIX sh + coreutils + binutils + awk only)
# Usage in a layer script:   HERE=$(cd "$(dirname "$0")" && pwd); . "$HERE/../lib.sh"; t_init <layer>; ...; t_summary
# Environment (set by tests/platform/vdk/seed/run.sh, or built on demand by t_need_binaries):
#   PRIMITIVE = release binary, PRIMITIVE_DEBUG = debug binary, PRIMITIVE_SELFTEST = selftest binary, TMPDIR = scratch root.
# Output contract: one line per failure ("FAIL <name>: <detail>"), skips as "SKIP <name>: <why>", PASS lines only with T_VERBOSE=1.

T_PASS=0
T_FAIL=0
T_SKIP=0

# t_init <layer>: names the layer, creates a private scratch dir ($T_DIR, removed on exit), builds missing binaries.
t_init() {
    T_LAYER=$1
    T_LIB_DIR=$(cd "$HERE/.." && pwd)               # layer scripts set HERE=their own directory
    case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
    mkdir -p "$TMPDIR" || exit 99
    T_DIR=$(mktemp -d "$TMPDIR/s0-$T_LAYER.XXXXXX") || exit 99
    export TMPDIR
    trap 't_cleanup' EXIT
    trap 'exit 130' INT TERM
    t_need_binaries
}

# t_cleanup: remove the scratch dir (never fails)
t_cleanup() {
    [ -n "${T_DIR:-}" ] && rm -rf "$T_DIR"
    return 0
}

# t_need_binaries: ensure PRIMITIVE, PRIMITIVE_DEBUG, PRIMITIVE_SELFTEST exist; build the missing ones with build.sh into $T_DIR/build.
t_need_binaries() {
    if [ -n "${PRIMITIVE:-}" ] && [ -n "${PRIMITIVE_DEBUG:-}" ] && [ -n "${PRIMITIVE_SELFTEST:-}" ]; then
        return 0
    fi
    T_ROOT=$(cd "$T_LIB_DIR/../../../.." && pwd)            # .../vetra
    T_BUILD=$T_ROOT/platform/vdk/seed/build.sh
    [ -f "$T_BUILD" ] || { echo "FAIL $T_LAYER: build.sh not found at $T_BUILD"; exit 99; }
    [ -n "${PRIMITIVE:-}" ]          || PRIMITIVE=$(sh "$T_BUILD" release  "$T_DIR/build") || { echo "FAIL build release"; exit 99; }
    [ -n "${PRIMITIVE_DEBUG:-}" ]    || PRIMITIVE_DEBUG=$(sh "$T_BUILD" debug "$T_DIR/build") || { echo "FAIL build debug"; exit 99; }
    [ -n "${PRIMITIVE_SELFTEST:-}" ] || PRIMITIVE_SELFTEST=$(sh "$T_BUILD" selftest "$T_DIR/build") || { echo "FAIL build selftest"; exit 99; }
    export PRIMITIVE PRIMITIVE_DEBUG PRIMITIVE_SELFTEST
}

# t_pass <name> / t_fail <name> [detail] / t_skip <name> [why]
t_pass() { T_PASS=$((T_PASS + 1)); [ -n "${T_VERBOSE:-}" ] && echo "PASS $T_LAYER/$1"; return 0; }
t_fail() { T_FAIL=$((T_FAIL + 1)); echo "FAIL $T_LAYER/$1${2:+: $2}"; return 0; }
t_skip() { T_SKIP=$((T_SKIP + 1)); echo "SKIP $T_LAYER/$1${2:+: $2}"; return 0; }

# t_exec <cmd> [args...]: run, capture stdout -> $T_DIR/out, stderr -> $T_DIR/err, status -> $T_RC (never aborts the script)
t_exec() {
    "$@" >"$T_DIR/out" 2>"$T_DIR/err" </dev/null
    T_RC=$?
    return 0
}

# t_exec_in <dir> <cmd> [args...]: like t_exec but with another working directory
t_exec_in() {
    _d=$1; shift
    ( cd "$_d" && "$@" ) >"$T_DIR/out" 2>"$T_DIR/err" </dev/null
    T_RC=$?
    return 0
}

# t_assert_rc <name> <want>: compares $T_RC
t_assert_rc() {
    if [ "$T_RC" = "$2" ]; then t_pass "$1"; else t_fail "$1" "exit status $T_RC, want $2 (stderr: $(head -c 200 "$T_DIR/err" | tr '\n' '|'))"; fi
}

# t_assert_err_re <name> <ERE>: stderr has a line matching the extended regex
t_assert_err_re() {
    if grep -Eq -- "$2" "$T_DIR/err"; then t_pass "$1"; else t_fail "$1" "stderr does not match /$2/: $(head -c 300 "$T_DIR/err" | tr '\n' '|')"; fi
}

# t_assert_out_re <name> <ERE>: same for stdout
t_assert_out_re() {
    if grep -Eq -- "$2" "$T_DIR/out"; then t_pass "$1"; else t_fail "$1" "stdout does not match /$2/: $(head -c 300 "$T_DIR/out" | tr '\n' '|')"; fi
}

# t_assert_err_empty <name>: nothing on stderr
t_assert_err_empty() {
    if [ ! -s "$T_DIR/err" ]; then t_pass "$1"; else t_fail "$1" "unexpected stderr: $(head -c 200 "$T_DIR/err" | tr '\n' '|')"; fi
}

# t_assert_eq <name> <got> <want>
t_assert_eq() {
    if [ "$2" = "$3" ]; then t_pass "$1"; else t_fail "$1" "got '$2', want '$3'"; fi
}

# t_assert_cmp <name> <fileA> <fileB>: byte-identical files
t_assert_cmp() {
    if cmp -s "$2" "$3"; then t_pass "$1"; else t_fail "$1" "files differ: $2 $3"; fi
}

# t_assert_mode <name> <file> <octal>
t_assert_mode() {
    _m=$(stat -c %a "$2" 2>/dev/null)
    if [ "$_m" = "$3" ]; then t_pass "$1"; else t_fail "$1" "mode of $2 is '$_m', want $3"; fi
}

# t_assert_true <name> <cmd...>: command succeeds
t_assert_true() {
    _n=$1; shift
    if "$@" >/dev/null 2>&1; then t_pass "$_n"; else t_fail "$_n" "command failed: $*"; fi
}

# t_have_strace: 0 when strace works here (ptrace allowed); t_have_inject: 0 when strace fault injection works.
t_have_strace() { strace -o /dev/null true >/dev/null 2>&1; }
t_have_inject() { strace -qq -o /dev/null -e inject=getpid:error=EINTR:when=1 true >/dev/null 2>&1; }

# t_summary: print the layer line, return 0 only if nothing failed
t_summary() {
    echo "$T_LAYER: $T_PASS passed, $T_FAIL failed, $T_SKIP skipped"
    [ "$T_FAIL" -eq 0 ]
}
