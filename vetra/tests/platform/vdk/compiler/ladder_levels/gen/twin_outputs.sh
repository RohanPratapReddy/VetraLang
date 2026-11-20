#!/bin/sh
# gen/twin_outputs.sh : the output oracle of the statement categories. Every case NAME.vtra of cases/<category>/ may have a level-0 twin
# NAME.twin.vtra (the same behaviour written with the primitive constructs: $while and $if chains, x <- x op e); the twin is compiled by the
# PRIMITIVE compiler and run, and its stdout, stderr and exit status are the expected files NAME.out, NAME.err and NAME.rc of the case.
# The twins are hand written by the case author, never derived from the level-1 program, so the compiler under test is not involved.
# Usage: sh twin_outputs.sh [category ...]      writes the expectation files (only where the twin produced something; a case whose twin
#                                               exits 0 with empty output gets no files)
#        REGEN_CHECK=1 sh twin_outputs.sh ...   writes nothing and fails when a committed file differs from the twin's behaviour
# Environment: PRIMITIVE (the reference compiler; built on demand like the other layers), TMPDIR.
HERE=$(cd "$(dirname "$0")/.." && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../primitive" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init twin_outputs
cats=$*
[ -n "$cats" ] || cats="loops switch"
W=$T_DIR/w
mkdir -p "$W"
bad=0
for cat in $cats; do
    for tw in "$HERE/cases/$cat"/*.twin.vtra; do
        [ -f "$tw" ] || continue
        base=${tw%.twin.vtra}
        name=$(basename "$base")
        rm -f "$W/prog" "$W/out" "$W/err"
        "$PRIMITIVE" "$tw" -o "$W/prog" > "$W/build" 2>&1 || { t_fail "$cat/$name" "the primitive compiler rejected the twin: $(head -c 200 "$W/build")"; bad=1; continue; }
        ( cd "$W" && ulimit -v 1048576 && env -i timeout 10 ./prog > out 2> err < /dev/null ); rc=$?
        if [ -n "${REGEN_CHECK:-}" ]; then
            if [ -s "$W/out" ]; then cmp -s "$W/out" "$base.out" || { t_fail "$cat/$name" "stdout differs from the twin"; bad=1; }
            else [ -f "$base.out" ] && { t_fail "$cat/$name" "stdout expected but the twin prints nothing"; bad=1; }; fi
            if [ -s "$W/err" ]; then cmp -s "$W/err" "$base.err" || { t_fail "$cat/$name" "stderr differs from the twin"; bad=1; }
            else [ -f "$base.err" ] && { t_fail "$cat/$name" "stderr expected but the twin prints nothing"; bad=1; }; fi
            want=0; [ -f "$base.rc" ] && want=$(cat "$base.rc")
            [ "$want" = "$rc" ] || { t_fail "$cat/$name" "exit status $want, the twin gives $rc"; bad=1; }
            continue
        fi
        rm -f "$base.out" "$base.err" "$base.rc"
        [ -s "$W/out" ] && cp "$W/out" "$base.out"
        [ -s "$W/err" ] && cp "$W/err" "$base.err"
        [ "$rc" = 0 ] || printf '%s\n' "$rc" > "$base.rc"
        t_pass "$cat/$name"
    done
done
t_summary
[ "$bad" = 0 ]
