#!/bin/sh
# tests/platform/vvm/interpreter/machine/run.sh : layer "machine" = assemble every hand-written *.vasm, verify it, run it under vmtool and compare stdout,
# exit status and (when present) stderr with the expectation files. Format: see docs/.vetra/tests/platform/vvm/interpreter/FORMAT.md.
# MACHINE_ONLY=<glob> restricts the cases (e.g. MACHINE_ONLY='fib*').
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init machine
D=$T_DIR
for src in "$HERE"/${MACHINE_ONLY:-*}.vasm; do
    [ -f "$src" ] || continue
    name=$(basename "$src" .vasm)
    if ! t_asm "$src" "$D/$name.vmar"; then t_fail "$name.assemble" "$(head -c 200 "$D/aerr" | tr '\n' '|')"; continue; fi
    set --
    if [ -f "$HERE/$name.args" ]; then
        while IFS= read -r line; do set -- "$@" "$line"; done < "$HERE/$name.args"
    fi
    opts=
    [ -f "$HERE/$name.opts" ] && opts=$(cat "$HERE/$name.opts")
    in=/dev/null
    [ -f "$HERE/$name.in" ] && in=$HERE/$name.in
    work=$D/work.$name
    mkdir -p "$work"
    [ -f "$HERE/$name.dat" ] && cp "$HERE/$name.dat" "$work/"
    # shellcheck disable=SC2086
    t_exec_in "$in" "$work" "$VMTOOL" run $opts "$D/$name.vmar" "$@"
    want_rc=0
    [ -f "$HERE/$name.rc" ] && want_rc=$(cat "$HERE/$name.rc")
    if [ "$T_RC" != "$want_rc" ]; then
        t_fail "$name.rc" "exit status $T_RC, want $want_rc (stderr: $(head -c 160 "$D/err" | tr '\n' '|'))"
        continue
    fi
    if [ -f "$HERE/$name.out" ] && ! cmp -s "$D/out" "$HERE/$name.out"; then
        t_fail "$name.stdout" "stdout differs from $name.out ($(cmp "$D/out" "$HERE/$name.out" 2>&1 | head -1); got: $(head -c 80 "$D/out" | tr '\n' '|'))"
        continue
    fi
    if [ -f "$HERE/$name.err" ] && ! cmp -s "$D/err" "$HERE/$name.err"; then
        t_fail "$name.stderr" "stderr '$(head -c 160 "$D/err" | tr '\n' '|')' differs from $name.err"
        continue
    fi
    t_pass "$name"
done
t_summary
