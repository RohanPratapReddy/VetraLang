#!/bin/sh
# tests/platform/vdk/compiler/ladder/packages/run.sh : layer "ladder_packages" = language level 5 (directory packages: vpi.vtra facades, $module children, export surface). Format: docs/.vetra/tests/platform/vdk/compiler/ladder/packages/FORMAT.md.
# Usage: sh run.sh      Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler), PRIMITIVE, TMPDIR, QUICK=1 (fewer baseline cases).
# Groups (every expectation comes from the specification text, hand values or the byte comparison with a hand written single file twin, never from the compiler under test):
#   case/<name>        cases/<name>.case/: a directory tree whose root unit is main.vtra
#   unchanged/<case>   the baseline of LADDER_INTERFACES_G.md: sampled cases of levels 1 to 4 compile to the same bytes at their level and at --lang 5 (unchanged_five.sh)
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_packages
REF=$PRIMITIVE
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
W=$T_DIR/w; mkdir -p "$W"
for src in "$HERE"/cases/*.case; do
    b=$(basename "$src" .case)
    # the case is copied to a scratch folder; a file stored as <name>.keep (a tree that breaks a layout rule on purpose) gets its real name there
    d=$W/tree; rm -rf "$d"; cp -R "$src" "$d"
    find "$d" -name "*.keep" | while read -r k; do mv "$k" "${k%.keep}"; done
    fl=--lang\ 5; [ -f "$d/main.flags" ] && fl=$(cat "$d/main.flags")
    rm -f "$W/prog" "$W/prog2"
    # shellcheck disable=SC2086
    ( cd "$d" && env -i "$CANDIDATE" main.vtra -o "$W/prog" $fl > "$W/c.out" 2> "$W/c.err" < /dev/null ); rc=$?
    if [ -f "$d/main.rej" ]; then
        want=$(awk -F'\t' '{ printf "[%s] %s (%s:%s)", $1, $4, ($2 == "-" ? "main.vtra" : $2), $3 }' "$d/main.rej")
        got=$(cat "$W/c.err")
        if [ "$rc" = 1 ] && [ ! -e "$W/prog" ] && [ "$got" = "$want" ]; then t_pass "case/$b"; else t_fail "case/$b" "want exit 1 and '$want', got exit $rc and '$got'"; fi
        continue
    fi
    [ "$rc" = 0 ] || { t_fail "case/$b" "rejected: $(head -c 240 "$W/c.err")"; continue; }
    if [ -f "$d/main.warn" ]; then
        cmp -s "$d/main.warn" "$W/c.err" || { t_fail "case/$b" "stderr '$(head -c 240 "$W/c.err")', want the lines of main.warn"; continue; }
    else
        [ ! -s "$W/c.err" ] || { t_fail "case/$b" "unexpected stderr: $(head -c 240 "$W/c.err")"; continue; }
    fi
    # determinism: a second build gives the same bytes
    # shellcheck disable=SC2086
    ( cd "$d" && env -i "$CANDIDATE" main.vtra -o "$W/prog2" $fl > /dev/null 2> /dev/null < /dev/null )
    cmp -s "$W/prog" "$W/prog2" || { t_fail "case/$b" "two builds differ"; continue; }
    if [ -f "$d/main.twin.vtra" ]; then
        rm -f "$W/twin"
        # shellcheck disable=SC2086
        ( cd "$d" && env -i "$CANDIDATE" main.twin.vtra -o "$W/twin" $fl > /dev/null 2> "$W/t.err" < /dev/null ) || { t_fail "case/$b" "the twin was rejected: $(head -c 200 "$W/t.err")"; continue; }
        cmp -s "$W/prog" "$W/twin" || { t_fail "case/$b" "the bytes differ from the single file twin"; continue; }
    fi
    if [ -f "$d/main.rc" ]; then
        ( cd "$W" && env -i timeout 5 ./prog > /dev/null 2> /dev/null < /dev/null ); prc=$?
        [ "$prc" = "$(cat "$d/main.rc")" ] && t_pass "case/$b" || t_fail "case/$b" "exit status $prc, want $(cat "$d/main.rc")"
    else t_pass "case/$b"; fi
done
# ---- the baseline: sampled cases of levels 1 to 4 at their level and at --lang 5
if CANDIDATE=$CANDIDATE PRIMITIVE=$PRIMITIVE QUICK=${QUICK:-1} QSTEP=${QSTEP:-24} sh "$HERE/unchanged_five.sh" > "$W/u5.out" 2>&1; then
    t_pass "unchanged/$(tail -n 1 "$W/u5.out" | tr -d '\n')"
else t_fail unchanged "$(grep -m 3 '^FAIL' "$W/u5.out" | tr '\n' ' ') $(tail -n 1 "$W/u5.out")"; fi
t_summary
