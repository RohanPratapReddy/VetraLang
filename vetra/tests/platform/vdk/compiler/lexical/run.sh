#!/bin/sh
# tests/platform/vdk/compiler/lexical/run.sh : the lexical layer. A CANDIDATE compiler's token dump (--dump-tokens) is compared with
# the lexer goldens of the primitive compiler, which are reused in place (tests/platform/vdk/seed/lex, never copied). Format: docs/.vetra/tests/platform/vdk/compiler/lexical/FORMAT.md.
# Environment: CANDIDATE (default: the debug primitive compiler, built on demand), QUICK=1 (every fourth case), TMPDIR.
# Per case NAME: NAME.tok (expected stdout, exit 0, empty stderr) or NAME.err (expected stderr line, exit 1); NAME.flags extra
# options. Every accepted case is run twice and must give identical output. POSIX sh + coreutils + awk only.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
LEX=$(cd "$HERE/../../seed/lex" && pwd)
PRIM=$(cd "$HERE/../../seed" && pwd)
: "${PRIMITIVE:=unused}" "${PRIMITIVE_SELFTEST:=unused}"
export PRIMITIVE PRIMITIVE_SELFTEST
. "$PRIM/lib.sh"
t_init lexical
CANDIDATE=${CANDIDATE:-$PRIMITIVE_DEBUG}
[ -x "$CANDIDATE" ] || { echo "FAIL lexical: no executable candidate compiler: $CANDIDATE"; exit 99; }

# run_case NAME FLAGS : candidate on LEX/NAME.vtra from the lex directory (so the source name in a diagnostic is the bare file name)
run_case() {
    n=$1; shift
    ( cd "$LEX" && env -i timeout 30 "$CANDIDATE" "$n.vtra" -o "$T_DIR/cand.bin" --dump-tokens "$@" ) > "$T_DIR/out" 2> "$T_DIR/err" </dev/null
    T_RC=$?
}

i=0
for src in "$LEX"/*.vtra; do
    n=$(basename "$src" .vtra)
    i=$((i + 1))
    if [ -n "${QUICK:-}" ] && [ $((i % 4)) -ne 1 ]; then continue; fi
    flags=
    [ -f "$LEX/$n.flags" ] && flags=$(cat "$LEX/$n.flags")
    rm -f "$T_DIR/cand.bin"
    if [ -f "$LEX/$n.tok" ]; then
        # shellcheck disable=SC2086
        run_case "$n" $flags
        if [ "$T_RC" != 0 ]; then t_fail "$n" "exit status $T_RC, expected 0 (stderr: $(head -c 160 "$T_DIR/err" | tr '\n' '|'))"; continue; fi
        if [ -s "$T_DIR/err" ]; then t_fail "$n" "unexpected stderr: $(head -c 160 "$T_DIR/err" | tr '\n' '|')"; continue; fi
        if ! cmp -s "$T_DIR/out" "$LEX/$n.tok"; then
            t_fail "$n" "token stream differs: $(diff "$LEX/$n.tok" "$T_DIR/out" | sed -n '1,4p' | tr '\n' '|' | head -c 300)"; continue
        fi
        cp "$T_DIR/out" "$T_DIR/first"
        # shellcheck disable=SC2086
        run_case "$n" $flags
        if ! cmp -s "$T_DIR/out" "$T_DIR/first"; then t_fail "$n" "second run differs (not deterministic)"; continue; fi
        t_pass "$n"
    elif [ -f "$LEX/$n.err" ]; then
        # shellcheck disable=SC2086
        run_case "$n" $flags
        if [ "$T_RC" != 1 ]; then t_fail "$n" "exit status $T_RC, expected 1"; continue; fi
        if ! cmp -s "$T_DIR/err" "$LEX/$n.err"; then
            t_fail "$n" "diagnostic differs: want '$(head -c 160 "$LEX/$n.err" | tr '\n' '|')' got '$(head -c 160 "$T_DIR/err" | tr '\n' '|')'"; continue
        fi
        t_pass "$n"
    else
        t_fail "$n" "no .tok or .err golden"
    fi
done
total=$((T_PASS + T_FAIL))
if [ -n "${QUICK:-}" ]; then min=50; else min=300; fi
if [ "$total" -lt "$min" ]; then t_fail corpus "only $total cases checked, at least $min expected"; fi
t_summary
