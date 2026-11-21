#!/bin/sh
# tests/platform/vvm/interpreter/debugger/run.sh : layer "debugger" = scripted debugger sessions (see docs/.vetra/tests/platform/vvm/interpreter/debugger/FORMAT.md).
# For every NAME.dbg: its first line is "# program: FILE [vmtool debug options]" (FILE in programs/); the whole file is fed to `vmtool debug` on
# standard input and standard output is compared byte for byte with NAME.out; the exit status must be 0 and standard error empty. A session is
# also run twice under different environments and must print the same bytes (determinism).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init debugger
D=$T_DIR
for dbg in "$HERE"/*.dbg; do
    n=$(basename "$dbg" .dbg)
    spec=$(sed -n '1s/^# program: //p' "$dbg")
    prog=${spec%% *}; rest=; [ "$prog" != "$spec" ] && rest=${spec#* }
    case $rest in *--stdin*) rest=--stdin; opts="--stdin $HERE/programs/input.txt" ;; *) opts=$rest ;; esac
    ( cd "$D" && "$VMTOOL" debug $opts "$HERE/programs/$prog" ) < "$dbg" > "$D/out" 2> "$D/err"
    rc=$?
    if [ "$rc" != 0 ]; then t_fail "$n" "exit status $rc"; continue; fi
    if [ -s "$D/err" ]; then t_fail "$n" "standard error is not empty: $(head -c 100 "$D/err")"; continue; fi
    if [ ! -f "$HERE/$n.out" ]; then t_fail "$n" "missing golden $n.out"; continue; fi
    if cmp -s "$D/out" "$HERE/$n.out"; then t_pass "$n"; else t_fail "$n" "transcript differs from $n.out ($(diff "$D/out" "$HERE/$n.out" | head -3 | tr '\n' '|'))"; continue; fi
    ( cd "$D" && env -i PATH="$PATH" setarch -R "$VMTOOL" debug $opts "$HERE/programs/$prog" ) < "$dbg" > "$D/out2" 2>/dev/null
    t_assert_cmp "$n.deterministic" "$D/out" "$D/out2"
done
t_summary
