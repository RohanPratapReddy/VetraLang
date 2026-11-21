#!/bin/sh
# gen/sum_twin_outputs.sh : the struct twins of the categories of language level 2. A case NAME.vtra of cases/<category>/ may have a twin NAME.twin.vtra:
# the same behaviour written at language level 1c (a $struct that holds the tag and the fields of every variant side by side, matches written as $if
# chains). The twin is compiled with --lang 1 by the committed bootstrap compiler unit (built by the primitive compiler, so the compiler under test is not
# involved) and run; its exit status and output must equal the expectation files NAME.rc and NAME.out of the case (which were derived by hand).
# Usage: sh gen/sum_twin_outputs.sh [category ...]     (default: payload_enums sum_calls)   checks every twin and fails on a difference;
#        WRITE=1 sh gen/sum_twin_outputs.sh ...        writes NAME.rc and NAME.out from the twins instead (only where the case has no file yet).
# Environment: PRIMITIVE (the reference compiler; built on demand like the other layers), TMPDIR.
HERE=$(cd "$(dirname "$0")/.." && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init sum_twin_outputs
cats=$*
[ -n "$cats" ] || cats="payload_enums sum_calls"
W=$T_DIR/w
mkdir -p "$W"
"$PRIMITIVE" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$W/old" --arena-mb 64 > "$W/build" 2>&1 \
    || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$W/build")"; t_summary; exit 1; }
for cat in $cats; do
    for tw in "$HERE/cases/$cat"/*.twin.vtra; do
        [ -f "$tw" ] || continue
        base=${tw%.twin.vtra}
        name=$(basename "$base")
        rm -f "$W/prog" "$W/out" "$W/err"
        ( cd "$(dirname "$tw")" && env -i "$W/old" "$name.twin.vtra" -o "$W/prog" --lang 1 ) > "$W/build" 2>&1 \
            || { t_fail "$cat/$name" "the committed compiler rejected the twin: $(head -c 200 "$W/build")"; continue; }
        ( cd "$W" && ulimit -v 1048576 && env -i timeout 10 ./prog > out 2> err < /dev/null ); rc=$?
        if [ -n "${WRITE:-}" ]; then
            [ -f "$base.rc" ] || echo "$rc" > "$base.rc"
            [ -s "$W/out" ] && [ ! -f "$base.out" ] && cp "$W/out" "$base.out"
            continue
        fi
        want=0; [ -f "$base.rc" ] && want=$(cat "$base.rc")
        [ "$want" = "$rc" ] || { t_fail "$cat/$name" "the case expects exit status $want, the twin gives $rc"; continue; }
        if [ -s "$W/out" ]; then cmp -s "$W/out" "$base.out" || { t_fail "$cat/$name" "stdout differs from the twin"; continue; }
        else [ -f "$base.out" ] && { t_fail "$cat/$name" "stdout expected but the twin prints nothing"; continue; }; fi
        t_pass "$cat/$name"
    done
done
t_summary
