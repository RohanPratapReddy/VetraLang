#!/bin/sh
# tests/platform/vdk/compiler/ladder/levels/run.sh : the conformance corpus of the language levels above the primitive level. Format: docs/.vetra/tests/platform/vdk/compiler/ladder/levels/FORMAT.md.
# Usage: sh run.sh [category ...]     Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler),
#   PRIMITIVE (reference), CASES (case root, default cases/), ENFORCE_MIN=1 (a category with fewer cases than its CATEGORY min fails),
#   QUICK=1 (every fourth case), TMPDIR. A CATEGORY key lang=N sets the default --lang of the category (1 when absent); <name>.same is a written-out twin. POSIX sh + coreutils + awk only. One line FAIL ladder_levels/<name>: <detail> per failure.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_levels
REF=$PRIMITIVE
[ -x "$REF" ] || { echo "FAIL ladder_levels: no executable reference compiler: $REF"; exit 99; }
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
[ -x "$CANDIDATE" ] || { echo "FAIL ladder_levels: no executable candidate: $CANDIDATE"; exit 99; }
CASES=${CASES:-$HERE/cases}
W=$T_DIR/w
mkdir -p "$W"

# flags_of <base> -> options of the case: the content of <base>.flags, with "--lang N" added unless the file names --lang; N is the lang= value of
# the CATEGORY file of the category being run (CATLANG, 1 when the file or the key is absent)
flags_of() {
    f=
    [ -f "$1.flags" ] && f=$(cat "$1.flags")
    case " $f " in *" --lang "*) ;; *) f="--lang ${CATLANG:-1} $f" ;; esac
    echo "$f"
}

# run_case <dir> <file> <name>: one case; the working directory is the case directory, the environment is empty
run_case() {
    d=$1; src=$2; nm=$3; base=${src%.vtra}
    cd "$d" || { t_fail "$nm" "cannot enter $d"; return; }
    fl=$(flags_of "$base")
    rm -f "$W/o" "$W/o2"
    if [ -f "$base.rej" ]; then
        # shellcheck disable=SC2086
        env -i "$CANDIDATE" "$src" -o "$W/o" $fl > "$W/c.out" 2> "$W/c.err" </dev/null; rc=$?
        IFS='	' read -r tag file line msg < "$base.rej"
        [ "$file" = "-" ] && file=$src
        want="[$tag] $msg ($file:$line)"
        [ "$rc" = 1 ] || { t_fail "$nm" "rejection expected, exit $rc"; return; }
        [ -e "$W/o" ] && { t_fail "$nm" "output file created for a rejected program"; return; }
        [ "$(cat "$W/c.err")" = "$want" ] || { t_fail "$nm" "diagnostic '$(head -c 200 "$W/c.err")', want '$want'"; return; }
        t_pass "$nm"; return
    fi
    if [ -f "$base.tok" ]; then
        # shellcheck disable=SC2086
        env -i "$CANDIDATE" "$src" -o "$W/o" $fl --dump-tokens > "$W/c.out" 2> "$W/c.err" </dev/null; rc=$?
        [ "$rc" = 0 ] && cmp -s "$W/c.out" "$base.tok" && { t_pass "$nm"; return; }
        t_fail "$nm" "token dump differs or exit $rc"; return
    fi
    if [ -f "$base.hex" ]; then
        # shellcheck disable=SC2086
        env -i "$CANDIDATE" "$src" -o "$W/o" $fl --dump-code > "$W/c.out" 2> "$W/c.err" </dev/null; rc=$?
        [ "$rc" = 0 ] && cmp -s "$W/c.out" "$base.hex" && { t_pass "$nm"; return; }
        t_fail "$nm" "code dump differs or exit $rc"; return
    fi
    # shellcheck disable=SC2086
    env -i "$CANDIDATE" "$src" -o "$W/o" $fl > "$W/c.out" 2> "$W/c.err" </dev/null; rc=$?
    [ "$rc" = 0 ] || { t_fail "$nm" "compile failed (exit $rc): $(head -c 200 "$W/c.err" | tr '\n' '|')"; return; }
    [ -s "$W/c.err" ] && { t_fail "$nm" "stderr not empty on success"; return; }
    # shellcheck disable=SC2086
    env -i "$CANDIDATE" "$src" -o "$W/o2" $fl > /dev/null 2>&1 </dev/null
    cmp -s "$W/o" "$W/o2" || { t_fail "$nm" "two compiles differ (not deterministic)"; return; }
    if [ -f "$base.twin" ]; then
        env -i "$REF" "$base.twin" -o "$W/tw" > /dev/null 2> "$W/tw.err" </dev/null \
            || { t_fail "$nm" "the level-0 twin was rejected by the primitive compiler: $(head -c 200 "$W/tw.err" | tr '\n' '|')"; return; }
        cmp -s "$W/o" "$W/tw" || { t_fail "$nm" "binary differs from the level-0 twin"; return; }
    fi
    if [ -f "$base.same" ]; then
        # the written-out twin of a method or overload case: compiled with <base>.same.flags (default --lang 1), the binary must be identical
        sf=; [ -f "$base.same.flags" ] && sf=$(cat "$base.same.flags")
        case " $sf " in *" --lang "*) ;; *) sf="--lang 1 $sf" ;; esac
        # shellcheck disable=SC2086
        env -i "$CANDIDATE" "$base.same" -o "$W/sm" $sf > /dev/null 2> "$W/sm.err" </dev/null \
            || { t_fail "$nm" "the written-out program was rejected: $(head -c 200 "$W/sm.err" | tr '\n' '|')"; return; }
        cmp -s "$W/o" "$W/sm" || { t_fail "$nm" "binary differs from the written-out program"; return; }
    fi
    if [ -f "$base.out" ] || [ -f "$base.rc" ] || [ -f "$base.err" ] || { [ ! -f "$base.twin" ] && [ ! -f "$base.same" ]; }; then
        args=; [ -f "$base.args" ] && args=$(cat "$base.args" | tr '\n' ' ')
        inp=/dev/null; [ -f "$base.in" ] && inp=$base.in
        ( ulimit -v 1048576; cd "$W" && cp o prog && chmod 755 prog && env -i timeout 5 ./prog $args > p.out 2> p.err < "$inp" ); prc=$?
        wantrc=0; [ -f "$base.rc" ] && wantrc=$(cat "$base.rc")
        [ "$prc" = "$wantrc" ] || { t_fail "$nm" "program exit $prc, want $wantrc"; return; }
        if [ -f "$base.out" ]; then cmp -s "$W/p.out" "$base.out" || { t_fail "$nm" "program output differs"; return; }
        else [ -s "$W/p.out" ] && { t_fail "$nm" "unexpected program output"; return; }; fi
        if [ -f "$base.err" ]; then cmp -s "$W/p.err" "$base.err" || { t_fail "$nm" "program stderr differs"; return; }; fi
    fi
    t_pass "$nm"
}

want_cats=$*
total=0
for cdir in "$CASES"/*/; do
    [ -d "$cdir" ] || continue
    cat=$(basename "$cdir")
    if [ -n "$want_cats" ]; then case " $want_cats " in *" $cat "*) ;; *) continue ;; esac; fi
    n=0
    CATLANG=1
    if [ -f "$cdir/CATEGORY" ]; then
        cl=$(sed -n 's/^lang=//p' "$cdir/CATEGORY" | head -n 1)
        case $cl in ''|*[!0-9]*) ;; *) CATLANG=$cl ;; esac
    fi
    for f in "$cdir"*.vtra "$cdir"*.case/main.vtra; do
        [ -f "$f" ] || continue
        case $f in *.twin.vtra) continue ;; esac
        n=$((n + 1)); total=$((total + 1))
        if [ -n "${QUICK:-}" ] && [ $((n % 4)) -ne 1 ]; then continue; fi
        d=$(dirname "$f"); b=$(basename "$f")
        nm=$cat/$(basename "$d")/$b
        case $d in *.case) ;; *) nm=$cat/$b ;; esac
        run_case "$d" "$b" "${nm%.vtra}"
    done
    if [ -n "${ENFORCE_MIN:-}" ] && [ -f "$cdir/CATEGORY" ]; then
        min=$(sed -n 's/^min=//p' "$cdir/CATEGORY")
        [ "$n" -ge "${min:-0}" ] || t_fail "$cat/count" "$n cases, the minimum is $min"
    fi
done
cd "$HERE" || exit 99
[ "$total" -eq 0 ] && echo "ladder_levels: no cases found under $CASES (the corpus is filled rung by rung)"
t_summary
