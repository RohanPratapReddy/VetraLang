#!/bin/sh
# interp_cases.sh : every interp/*.vasm runs under vmtool without the JIT (reference) and with --jit on at low thresholds, synchronous and asynchronous
# compile; stdout and exit status must be identical, equal to interp/<case>.out, and the statistics must show compiled calls or an OSR entry.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
T=$(mktemp -d "${TMPDIR:-/tmp}/jitinterp.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
if [ -z "${PRIMITIVE:-}" ]; then PRIMITIVE=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$T/prim") || exit 1; fi
if [ -z "${VMTOOL:-}" ]; then VMTOOL=$(PRIMITIVE=$PRIMITIVE sh "$VETRA/platform/vvm/interpreter/build.sh" "$T/vt") || exit 1; fi
rc=0
for src in "$HERE"/interp/*.vasm; do
    name=$(basename "$src" .vasm)
    ( cd "$HERE/interp" && sh "$VETRA/platform/vvm/interpreter/tools/assemble.sh" "$name.vasm" "$T/$name.vmar" ) || { echo "FAIL interp/$name: assemble"; rc=1; continue; }
    want=$HERE/interp/$name.out
    opts=$(cat "$HERE/interp/$name.opts" 2>/dev/null)
    "$VMTOOL" run "$T/$name.vmar" > "$T/ref.out" 2> "$T/ref.err"; r0=$?
    for mode in "--jit on --async-compile off" "--jit on --async-compile on" "--jit on --jit-tier zero"; do
        # shellcheck disable=SC2086
        "$VMTOOL" run $mode $opts --jit-stats "$T/$name.vmar" > "$T/jit.out" 2> "$T/jit.err"; r1=$?
        if [ "$r0" != "$r1" ] || ! cmp -s "$T/ref.out" "$T/jit.out"; then echo "FAIL interp/$name [$mode]: output or status differs from the interpreter"; rc=1; fi
        cmp -s "$want" "$T/jit.out" || { echo "FAIL interp/$name [$mode]: differs from $name.out"; rc=1; }
        case $mode in *zero*) grep -q "installed=0 " "$T/jit.err" || { echo "FAIL interp/$name [$mode]: zero tier compiled"; rc=1; } ;;
            *) grep -q "compiled_calls=[1-9]\|osr=[1-9]" "$T/jit.err" || { echo "FAIL interp/$name [$mode]: nothing ran compiled"; rc=1; } ;; esac
    done
done
[ "$rc" = 0 ] && echo "interp_cases: ok"
exit $rc
