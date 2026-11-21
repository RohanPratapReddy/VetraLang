#!/bin/sh
# tests/platform/vdk/compiler/aggregate/stress/run.sh : adversarial stress layer of language level 1c (by-value structs, aggregate and array literals,
# static data, function pointers, enums). Format: docs/.vetra/tests/platform/vdk/compiler/aggregate/stress/FORMAT.md. POSIX sh + coreutils + awk (gawk-compatible string handling of NUL bytes).
# Usage: sh run.sh [family ...]     Families: structs big params fnptr enum expr recur diag limits hand fuzz chain (default: all).
# Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler), PRIMITIVE, STRESS_SCALE (percent of the
# generated program counts, default 100), STRESS_FUZZ_N (fuzz iterations, default 20000), STRESS_FUZZ_SEED (default 20260101), STRESS_CORRUPT
# (non-empty: every expectation is corrupted, used by selftest.sh), TMPDIR.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
GEN=$HERE/gen
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init aggregate_stress
REF=$PRIMITIVE
[ -x "$REF" ] || { echo "FAIL aggregate_stress: no executable reference compiler: $REF"; exit 99; }
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
[ -x "$CANDIDATE" ] || { echo "FAIL aggregate_stress: no executable candidate: $CANDIDATE"; exit 99; }
SCALE=${STRESS_SCALE:-100}
FUZZ_N=${STRESS_FUZZ_N:-20000}
FUZZ_SEED=${STRESS_FUZZ_SEED:-20260101}
WANT=$*
CASES=$T_DIR/cases
W=$T_DIR/w
ALT=$T_DIR/alt
mkdir -p "$CASES" "$W" "$ALT"
want() { [ -z "$WANT" ] && return 0; case " $WANT " in *" $1 "*) return 0 ;; esac; return 1; }
cnt() { echo $(($1 * SCALE / 100 > 0 ? $1 * SCALE / 100 : 1)); }

generate() { # generate <family> <awk file> <count> <seed> [prelude]
    fam=$1; mkdir -p "$CASES/$fam"
    awk -f "$GEN/prng.awk" -f "$GEN/$2" -v OUT="$CASES/$fam" -v COUNT="$3" -v SEED0="$4" -v PRELUDE="$GEN/prelude.vtra" -v CORRUPT="${STRESS_CORRUPT:-}" \
        || t_fail "generate/$fam" "the generator failed"
}

# diag_ok <stderr file>: one line of the diagnostic shape
diag_ok() { [ "$(wc -l < "$1")" = 1 ] && awk 'NR == 1 { exit !($0 ~ /^\[ERR_BOOT_[0-9][0-9][0-9]\] .+ \(.+:[0-9]+\)$/) }' "$1"; }

# compile <dir> <src> <out> : the standard compile; sets RC
compile() { ( cd "$1" && env -i timeout 120 "$CANDIDATE" "$2" -o "$3" --lang 1 > "$W/c.out" 2> "$W/c.err" < /dev/null ); RC=$?; }

# run_case <dir> <src> <name>
run_case() {
    d=$1; src=$2; nm=$3; base=${src%.vtra}
    rm -f "$W/o" "$W/o2" "$W/prog"
    compile "$d" "$src" "$W/o"
    if [ -f "$d/$base.rej" ]; then
        IFS='	' read -r tag file line msg < "$d/$base.rej"
        [ "$file" = "-" ] && file=$src
        want="[$tag] $msg ($file:$line)"
        [ "$RC" = 1 ] || { t_fail "$nm" "rejection expected, exit $RC"; return; }
        [ -e "$W/o" ] && { t_fail "$nm" "output file created for a rejected program"; return; }
        [ "$(cat "$W/c.err")" = "$want" ] || { t_fail "$nm" "diagnostic '$(head -c 200 "$W/c.err")', want '$want'"; return; }
        [ -s "$W/c.out" ] && { t_fail "$nm" "standard output not empty on rejection"; return; }
        t_pass "$nm"; return
    fi
    if [ -f "$d/$base.rejmsg" ]; then
        IFS='	' read -r tag msg < "$d/$base.rejmsg"
        [ "$RC" = 1 ] || { t_fail "$nm" "rejection expected, exit $RC"; return; }
        [ -e "$W/o" ] && { t_fail "$nm" "output file created for a rejected program"; return; }
        diag_ok "$W/c.err" || { t_fail "$nm" "malformed diagnostic: $(head -c 200 "$W/c.err")"; return; }
        case $(cat "$W/c.err") in "[$tag] $msg ("*) t_pass "$nm" ;; *) t_fail "$nm" "diagnostic '$(head -c 200 "$W/c.err")', want [$tag] $msg" ;; esac
        return
    fi
    if [ -f "$d/$base.tol" ]; then
        case $RC in
            0) [ -s "$W/o" ] || { t_fail "$nm" "accepted but no output"; return; }; t_pass "$nm" ;;
            1) [ -e "$W/o" ] && { t_fail "$nm" "output file created for a rejected program"; return; }
               diag_ok "$W/c.err" && t_pass "$nm" || t_fail "$nm" "malformed diagnostic: $(head -c 200 "$W/c.err")" ;;
            *) t_fail "$nm" "compiler exit $RC (crash or hang)" ;;
        esac
        return
    fi
    [ "$RC" = 0 ] || { t_fail "$nm" "compile failed (exit $RC): $(head -c 200 "$W/c.err" | tr '\n' '|')"; return; }
    [ -s "$W/c.err" ] && { t_fail "$nm" "stderr not empty on success"; return; }
    # determinism: a second compile from another working directory (absolute source path) gives the same bytes
    ( cd "$ALT" && env -i timeout 120 "$CANDIDATE" "$d/$src" -o "$W/o2" --lang 1 > /dev/null 2>&1 < /dev/null )
    cmp -s "$W/o" "$W/o2" || { t_fail "$nm" "compiles from two working directories differ (not deterministic)"; return; }
    cp "$W/o" "$W/prog"; chmod 755 "$W/prog"
    ( ulimit -v 2097152; cd "$W" && env -i timeout 30 ./prog > p.out 2> p.err < /dev/null ); prc=$?
    wantrc=0; [ -f "$d/$base.rc" ] && wantrc=$(cat "$d/$base.rc")
    [ "$prc" = "$wantrc" ] || { t_fail "$nm" "program exit $prc, want $wantrc: $(head -c 100 "$W/p.err" | tr '\n' '|')"; return; }
    if [ -f "$d/$base.out" ]; then
        cmp -s "$W/p.out" "$d/$base.out" || { t_fail "$nm" "program output differs: $(diff "$W/p.out" "$d/$base.out" | head -n 4 | tr '\n' '|' | head -c 300)"; return; }
    fi
    t_pass "$nm"
}

run_family() {
    fam=$1
    for f in "$CASES/$fam"/*.vtra "$CASES/$fam"/*.case/main.vtra; do
        [ -f "$f" ] || continue
        d=$(dirname "$f"); b=$(basename "$f")
        case $d in *.case) nm=$fam/$(basename "$d") ;; *) nm=$fam/${b%.vtra} ;; esac
        run_case "$d" "$b" "$nm"
    done
}

if want structs; then generate structs gen_structs.awk "$(cnt 400)" 1; run_family structs; fi
if want big;     then generate big gen_big.awk 1 7; run_family big; fi
if want params;  then generate params gen_params.awk 1 7; run_family params; fi
if want fnptr;   then generate fnptr gen_fnptr.awk "$(cnt 300)" 1000; run_family fnptr; fi
if want enum;    then generate enum gen_enum.awk "$(cnt 500)" 2000; run_family enum; fi
if want expr;    then generate expr gen_expr.awk "$(cnt 300)" 3000; run_family expr; fi
if want recur;   then generate recur gen_recur.awk "$(cnt 60)" 4000; run_family recur; fi
if want diag;    then generate diag gen_diag.awk "$(cnt 3)" 5000; run_family diag; fi
if want limits;  then generate limits gen_limits.awk 1 1; run_family limits; fi
if want hand; then
    mkdir -p "$CASES/hand"
    cp "$GEN/fuzz_seed_mixed.vtra" "$CASES/hand/seed_mixed.vtra"
    # hand computed: sum of the table 1 + 2 + 3 + 4 = 10; the pointer store makes a.z = twice(77) but arr[1] holds b with z = 77; Blue = 100; 187
    echo 187 > "$CASES/hand/seed_mixed.rc"
    run_family hand
fi

# ---- fuzz: byte-level mutants of valid sources, truncations of every length, garbage; the compiler must exit 0 or 1, never crash or hang,
# print exactly one diagnostic line and create no output file on an error, and be deterministic on accepted mutants.
fuzz_one() { # fuzz_one <file> <label>
    rm -f "$W/fo"
    ( cd "$W" && env -i timeout 20 "$CANDIDATE" "$1" -o "$W/fo" --lang 1 > "$W/f.out" 2> "$W/f.err" < /dev/null ); frc=$?
    FUZZ_RUN=$((FUZZ_RUN + 1))
    case $frc in
        0) [ -s "$W/fo" ] || { t_fail "fuzz/$2" "accepted but no output"; cp "$1" "$T_DIR/fuzz_fail_$FUZZ_RUN.vtra"; return; }
           [ -s "$W/f.err" ] && { t_fail "fuzz/$2" "stderr not empty on success"; return; }
           FUZZ_OK=$((FUZZ_OK + 1))
           if [ $((FUZZ_OK % 8)) -eq 0 ]; then
               ( cd "$ALT" && env -i timeout 20 "$CANDIDATE" "$1" -o "$W/fo2" --lang 1 > /dev/null 2>&1 < /dev/null )
               cmp -s "$W/fo" "$W/fo2" || t_fail "fuzz/$2" "accepted mutant compiles differently twice"
           fi ;;
        1) FUZZ_REJ=$((FUZZ_REJ + 1))
           [ -e "$W/fo" ] && { t_fail "fuzz/$2" "output file created for a rejected program"; return; }
           diag_ok "$W/f.err" || t_fail "fuzz/$2" "malformed diagnostic: $(head -c 200 "$W/f.err" | tr '\n' '|')"
           [ -s "$W/f.out" ] && t_fail "fuzz/$2" "standard output on rejection" ;;
        *) t_fail "fuzz/$2" "compiler exit $frc (signal or hang)"; cp "$1" "$T_DIR/fuzz_fail_$FUZZ_RUN.vtra" ;;
    esac
}
if want fuzz; then
    FUZZ_RUN=0; FUZZ_OK=0; FUZZ_REJ=0
    mkdir -p "$T_DIR/seeds"
    cp "$GEN/fuzz_seed_mixed.vtra" "$T_DIR/seeds/mixed.vtra"
    # seed programs of the other families, generated here when the family did not run
    mkdir -p "$T_DIR/seedgen"
    for pair in "gen_structs.awk structs" "gen_fnptr.awk fnptr" "gen_enum.awk enum" "gen_expr.awk expr"; do
        set -- $pair
        awk -f "$GEN/prng.awk" -f "$GEN/$1" -v OUT="$T_DIR/seedgen" -v COUNT=2 -v SEED0=90000 -v PRELUDE="$GEN/prelude.vtra" > /dev/null 2>&1
    done
    for f in "$T_DIR/seedgen"/*.vtra; do cp "$f" "$T_DIR/seeds/"; done
    awk -f "$GEN/prng.awk" -f "$GEN/gen_diag.awk" -v OUT="$T_DIR/seedgen" -v COUNT=1 -v SEED0=90000 > /dev/null 2>&1
    for f in "$T_DIR/seedgen"/diag_*.vtra; do cp "$f" "$T_DIR/seeds/"; done
    ls "$T_DIR/seeds"/*.vtra > "$T_DIR/seeds.list"
    NSEED=$(wc -l < "$T_DIR/seeds.list")
    i=0
    while [ "$i" -lt "$FUZZ_N" ]; do
        i=$((i + 1))
        s=$(( (i % NSEED) + 1 ))
        src=$(sed -n "${s}p" "$T_DIR/seeds.list")
        if [ $((i % 17)) -eq 0 ]; then
            awk -f "$GEN/prng.awk" -f "$GEN/mutate.awk" -v SEED=$((FUZZ_SEED + i)) -v GARBAGE=1 -v OUTF="$W/fm.vtra"
        else
            mm=$(( (i % 5) + 1 )); [ $((i % 29)) -eq 0 ] && mm=30
            awk -f "$GEN/prng.awk" -f "$GEN/mutate.awk" -v SEED=$((FUZZ_SEED + i)) -v SRC="$src" -v MAXMUT=$mm -v OUTF="$W/fm.vtra"
        fi
        fuzz_one "$W/fm.vtra" "iteration=$i"
    done
    # truncation of the hand seed at every length (each prefix is a truncated source)
    len=$(wc -c < "$GEN/fuzz_seed_mixed.vtra")
    k=0
    while [ "$k" -lt "$len" ]; do
        head -c "$k" "$GEN/fuzz_seed_mixed.vtra" > "$W/fm.vtra"
        fuzz_one "$W/fm.vtra" "truncated=$k"
        k=$((k + 1))
    done
    echo "fuzz: $FUZZ_RUN compiles ($FUZZ_OK accepted, $FUZZ_REJ rejected, $((FUZZ_RUN - FUZZ_OK - FUZZ_REJ)) other)"
fi

# ---- fixed point of the bootstrap chain
if want chain && [ -z "${STRESS_NO_CHAIN:-}" ]; then
    if sh "$ROOT/platform/vdk/compiler/build_chain.sh" > "$T_DIR/chain.out" 2>&1; then t_pass "chain/fixed_point"; else t_fail "chain/fixed_point" "build_chain.sh failed: $(tail -n 3 "$T_DIR/chain.out" | tr '\n' '|')"; fi
fi
t_summary
