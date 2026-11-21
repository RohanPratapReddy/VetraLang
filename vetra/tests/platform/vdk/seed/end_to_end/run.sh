#!/bin/sh
# tests/platform/vdk/seed/end_to_end/run.sh : layer "end_to_end" = compile every *.vtra with $PRIMITIVE, run it, compare stdout / exit status
# (and stderr when <case>.err exists). Format: see docs/.vetra/tests/platform/vdk/seed/end_to_end/FORMAT.md. Regenerate the corpus with `sh gen.sh`.
# Optional: END_TO_END_ONLY=<glob> restricts the cases (e.g. END_TO_END_ONLY='fnv_*'); END_TO_END_REGEN_CHECK=1 re-runs gen.sh into a temp copy
# and fails if the committed corpus differs from the generator output.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init end_to_end
. "$HERE/common.sh"
D=$T_DIR

n_cases=0
for src in "$HERE"/${END_TO_END_ONLY:-*}.vtra; do
    [ -f "$src" ] || continue
    name=$(basename "$src" .vtra)
    n_cases=$((n_cases + 1))
    exe=$D/$name.exe
    vt_compile "$src" "$exe"
    if [ "$C_RC" != 0 ]; then
        t_fail "$name.compile" "primitive exit $C_RC: $(head -c 200 "$D/cerr" | tr '\n' '|')"
        continue
    fi
    if ! vt_elf_ok "$exe"; then t_fail "$name.elf" "output is not an ELF64 file"; continue; fi
    # arguments: one per line (an empty line is an empty argument)
    set --
    if [ -f "$HERE/$name.args" ]; then
        while IFS= read -r line; do set -- "$@" "$line"; done < "$HERE/$name.args"
    fi
    VT_STDIN=/dev/null
    [ -f "$HERE/$name.in" ] && VT_STDIN=$HERE/$name.in
    VT_FILES=
    [ -f "$HERE/$name.dat" ] && VT_FILES=$HERE/$name.dat
    vt_run "$exe" "$@"
    want_rc=$(cat "$HERE/$name.rc")
    if [ "$R_RC" != "$want_rc" ]; then
        t_fail "$name.rc" "exit status $R_RC, want $want_rc (stderr: $(head -c 120 "$D/rerr" | tr '\n' '|'))"
        continue
    fi
    if ! cmp -s "$D/rout" "$HERE/$name.out"; then
        t_fail "$name.stdout" "stdout differs from $name.out (got $(wc -c < "$D/rout" | tr -d ' ') bytes, want $(wc -c < "$HERE/$name.out" | tr -d ' ') bytes; first diff: $(cmp "$D/rout" "$HERE/$name.out" 2>&1 | head -1))"
        continue
    fi
    if [ -f "$HERE/$name.err" ]; then
        if ! cmp -s "$D/rerr" "$HERE/$name.err"; then
            t_fail "$name.stderr" "stderr '$(head -c 120 "$D/rerr" | tr '\n' '|')' differs from $name.err"
            continue
        fi
    fi
    t_pass "$name"
done
[ -n "${END_TO_END_ONLY:-}" ] || [ "$n_cases" -ge 120 ] || t_fail corpus.size "only $n_cases cases found, expected >= 120"

if [ -n "${END_TO_END_REGEN_CHECK:-}" ]; then
    mkdir "$D/regen" && cp -R "$HERE/." "$D/regen/" && ( cd "$D/regen" && sh gen.sh >/dev/null 2>&1 )
    if diff -r "$HERE" "$D/regen" >/dev/null 2>&1; then t_pass corpus.regen; else t_fail corpus.regen "gen.sh output differs from the committed corpus"; fi
fi
t_summary
