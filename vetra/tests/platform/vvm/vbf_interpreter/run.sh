#!/bin/sh
# run.sh : tests of platform/vvm/vbf_interpreter (docs/platform/vvm/37). All scratch is on disk under ${TMPDIR:-/root/.tmp} and removed at the end.
#   1 modes_vectors: policy rows, policy table, resolution order, launcher flags and environment, XMOD, VMAR header fields
#   2 vector fixtures (vec_fixtures.c: an independent scalar implementation of docs/platform/vbf/27, every vector operation), number theory fixtures (nt_fixtures.c, 52 listings over widths 8 to 64) and float math
#     fixtures (fm_fixtures.c: 43 operations against the C library, tolerance per operation, the exact ones bit for bit)
#   3 the mode matrix: every program of corpus.list and of the lowering programs.list is compiled by the bootstrap compiler (oracle, when it compiles the program) and by the lowering (native); the
#     front end listing runs in interpret, tiered with the thresholds 1 and infinity, auto and through the launcher (native, cached ELF); standard output, standard error and exit status must equal
#     the reference (the oracle, else the native lowering) in every mode
#   4 hand written fixtures (fixtures/*.vbfs): lowering refusal and the tiered fallback, the launcher refusals
#   5 mutation checks: wrong interpreter sources (built into a scratch copy of the tree) must be caught by the matrix; a mutated module must differ from its reference
# Environment: BOOT_COMPILER, MATRIX_STEP (use every n-th program, default 1), TMPDIR.
RUN=$(mktemp -d "${TMPDIR:-/root/.tmp}/vbfxtest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
trap 'exit 130' INT TERM
. "$(dirname "$0")/tools_env.sh"
export LC_ALL=C
passes=0; fails=0; skips=0
ok() { passes=$((passes+1)); [ -n "${VERBOSE:-}" ] && echo "ok $1"; return 0; }
bad() { fails=$((fails+1)); echo "FAIL $1"; }
runout() { # binary-or-command... : stdout in $RUN/o, stderr in $RUN/e, status in $RUN/rc
    ( cd "$RUN" && ulimit -v 2097152; timeout 20 "$@" > "$RUN/o" 2> "$RUN/e"; echo $? > "$RUN/rc" ) 2>/dev/null
}
same() { [ "$(cat "$RUN/rc")" = "$1" ] && cmp -s "$RUN/o" "$2" && cmp -s "$RUN/e" "$3"; }
# 1
build_unit_float "$HERE/modes_vectors.vtra" "$RUN/modes_vectors" || { echo "run.sh: modes_vectors build failed"; exit 1; }
"$RUN/modes_vectors" > "$RUN/mv.out" 2>&1; mrc=$?
n=$(grep -c '^ok ' "$RUN/mv.out"); [ "$mrc" = 0 ] && ok "modes_vectors ($n checks)" || { bad "modes_vectors"; grep -v '^ok ' "$RUN/mv.out" | head -5; }
passes=$((passes + n - 1))
# 2 fixtures
if command -v cc > /dev/null 2>&1; then
    mkdir "$RUN/vec" "$RUN/nt"
    cc -O0 -ffp-contract=off -o "$RUN/vec_fix" "$HERE/vec_fixtures.c" -lm && "$RUN/vec_fix" "$RUN/vec" || bad "vec_fixtures.c"
    nv=0; nvf=0
    for v in "$RUN"/vec/*.vbfs; do
        b=${v%.vbfs}; name=$(basename "$b"); [ "$name" = xtarget_int ] && continue
        runout "$VBFX" --verify=read --bindings="$b.bind" "$v"
        if [ "$(cat "$RUN/rc")" = 0 ] && cmp -s "$RUN/o" "$b.out"; then nv=$((nv+1)); else nvf=$((nvf+1)); bad "vector fixture $name"; fi
    done
    [ "$nv" -ge 60 ] && ok "vector fixtures: $nv listings equal the independent oracle" || bad "vector fixtures: only $nv equal"
    cc -O1 -o "$RUN/nt_fix" "$HERE/nt_fixtures.c" -lm && "$RUN/nt_fix" "$RUN/nt" || bad "nt_fixtures.c"
    nn=0
    for v in "$RUN"/nt/*.vbfs; do
        b=${v%.vbfs}; name=$(basename "$b")
        runout "$VBFX" --verify=read --bindings="$b.bind" "$v"
        if [ "$(cat "$RUN/rc")" = 0 ] && cmp -s "$RUN/o" "$b.out"; then nn=$((nn+1)); else bad "number theory fixture $name"; fi
    done
    [ "$nn" -ge 52 ] && ok "number theory fixtures: $nn listings equal the independent oracle" || bad "number theory fixtures: only $nn equal"
    mkdir "$RUN/fm"
    cc -O1 -o "$RUN/fm_fix" "$HERE/fm_fixtures.c" -lm && "$RUN/fm_fix" gen "$RUN/fm" 2> /dev/null || bad "fm_fixtures.c"
    nf=0
    for v in "$RUN"/fm/*.vbfs; do
        b=${v%.vbfs}; name=$(basename "$b")
        runout "$VBFX" --verify=read --bindings="$b.bind" "$v"
        if [ "$(cat "$RUN/rc")" = 0 ] && "$RUN/fm_fix" check "$RUN/o" "$b.out" "$(cat "$b.tol")"; then nf=$((nf+1)); else bad "float math fixture $name"; fi
    done
    f1=$(ls "$RUN"/fm/*.vbfs | head -n 1); runout "$VBFX_CORE" --verify=read --bindings="${f1%.vbfs}.bind" "$f1"
    [ "$(cat "$RUN/rc")" = 120 ] && grep -q ERR_VBFX_UNSUPPORTED_OP "$RUN/e" && ok "the core driver (no float module) refuses a float math operation at decode" || bad "core driver float refusal"
    [ "$nf" -ge 40 ] && ok "float math fixtures: $nf operations equal the C library within their tolerance (exact operations bit for bit)" || bad "float math fixtures: only $nf equal"
    # a wrong expectation must be caught
    cp "$RUN/nt/nt_gcd_w64.out" "$RUN/wrong.out"; printf 'x' | dd of="$RUN/wrong.out" bs=1 seek=3 conv=notrunc 2> /dev/null
    runout "$VBFX" --verify=read --bindings="$RUN/nt/nt_gcd_w64.bind" "$RUN/nt/nt_gcd_w64.vbfs"
    cmp -s "$RUN/o" "$RUN/wrong.out" && bad "mutation: a changed expectation was not caught" || ok "mutation: a changed expectation is caught"
else skips=$((skips+1)); echo "skip fixtures: no C compiler"; fi
# 3 the mode matrix
mkdir "$RUN/ref"
total=0; good=0; idx=0; step=${MATRIX_STEP:-1}
cat "$HERE/corpus.list" > "$RUN/all.list"
cat "$LOWDIR/programs.list" >> "$RUN/all.list"
sort -u "$RUN/all.list" > "$RUN/list.sorted"
mkdir "$RUN/m"
while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    idx=$((idx+1)); [ $((idx % step)) = 0 ] || continue
    src=$VETRA/tests/$rel; dir=$(dirname "$src"); w=$RUN/m
    "$CONVERT" < "$src" > "$w/conv" 2>/dev/null; [ "$(head -n 1 "$w/conv" | cut -d' ' -f1)" = ok ] || { bad "matrix $rel: front end refused"; continue; }
    tail -n +2 "$w/conv" > "$w/list"; awk -f "$LOWDIR/bindings.awk" "$src" > "$w/bind"
    refkind=oracle
    if ( cd "$dir" && "$BOOT_COMPILER" "$src" -o "$w/ref.elf" --lang 1 > /dev/null 2>&1 ); then :; else
        refkind=native; sh "$LOWDIR/lower_listing.sh" "$w/list" "$w/bind" "$w/ref.elf" 2>/dev/null || { bad "matrix $rel: no reference"; continue; }
    fi
    runout "$w/ref.elf"; cp "$RUN/o" "$w/ref.o"; cp "$RUN/e" "$w/ref.e"; refrc=$(cat "$RUN/rc")
    total=$((total+1)); allok=1
    if [ "$refkind" = oracle ]; then
        sh "$LOWDIR/lower_listing.sh" "$w/list" "$w/bind" "$w/nat.elf" 2>/dev/null && { runout "$w/nat.elf"; same "$refrc" "$w/ref.o" "$w/ref.e" || { allok=0; echo "  native differs: $rel"; }; }
    fi
    for mode in "interpret:--exec-mode=interpret" "tiered_one:--exec-mode=tiered --tierup=1:2" "tiered_infinite:--exec-mode=tiered --tierup=1000000000:2000000000" "auto:--exec-mode=auto"; do
        flags=${mode#*:}
        runout "$VBFX" $flags --bindings="$w/bind" "$w/list"
        same "$refrc" "$w/ref.o" "$w/ref.e" || { allok=0; echo "  ${mode%%:*} differs: $rel (status $(cat "$RUN/rc") reference $refrc)"; }
    done
    if [ $((total % 4)) = 0 ]; then
        mkdir -p "$RUN/cache"
        runout env VBFX_DRIVER="$VBFX" VBFX_LOWER="$LOWER" VBFX_TMP="$RUN" sh "$VETRA/platform/vvm/launcher/vbfx.sh" --exec-mode=native --native-cache="$RUN/cache" --bindings="$w/bind" "$w/list"
        same "$refrc" "$w/ref.o" "$w/ref.e" || { allok=0; echo "  launcher native differs: $rel"; }
    fi
    if [ "$allok" = 1 ]; then good=$((good+1)); ok "matrix $rel"; else bad "matrix $rel"; fi
done < "$RUN/list.sorted"
[ "$total" -ge 100 ] && ok "mode matrix covers $total programs ($good equal in every mode)" || bad "mode matrix covers only $total programs"
# 4 hand written fixtures and the launcher rules
F=$HERE/fixtures
runout "$VBFX" --verify=read --exec-mode=interpret --bindings="$F/fma_blocker.bind" "$F/fma_blocker.vbfs"; [ "$(cat "$RUN/rc")" = 7 ] && ok "fma fixture runs in interpret" || bad "fma fixture in interpret"
runout "$VBFX" --verify=read --exec-mode=tiered --tierup=1:2 --diag --bindings="$F/fma_blocker.bind" "$F/fma_blocker.vbfs"
[ "$(cat "$RUN/rc")" = 7 ] && grep -q 'refused=1' "$RUN/e" && ok "tiered: the function the lowering refuses is refused once and keeps running" || bad "tiered refusal event"
runout "$VBFX" --verify=read --exec-mode=auto --resolve-only --bindings="$F/fma_blocker.bind" "$F/fma_blocker.vbfs"
[ "$(cat "$RUN/o")" = tiered ] && grep -q 'reason=no_native' "$RUN/e" && ok "auto never resolves to native with a refused operation" || bad "auto with blockers"
LAUNCH="env VBFX_DRIVER=$VBFX VBFX_LOWER=$LOWER VBFX_TMP=$RUN sh $VETRA/platform/vvm/launcher/vbfx.sh"
runout $LAUNCH --verify=read --exec-mode=native --native-cache="$RUN/c2" --bindings="$F/fma_blocker.bind" "$F/fma_blocker.vbfs"
[ "$(cat "$RUN/rc")" = 7 ] && grep -q 'fallback=tiered reason=lowering 9345' "$RUN/e" && ok "explicit native refused by the lowering falls back to tiered" || bad "native fallback"
runout $LAUNCH --verify=read --exec-mode=native --exec-fallback=off --native-cache="$RUN/c3" --bindings="$F/fma_blocker.bind" "$F/fma_blocker.vbfs"
[ "$(cat "$RUN/rc")" = 2 ] && grep -q '^err 9345' "$RUN/e" && ok "explicit native with --exec-fallback=off exits with the lowering error" || bad "native fallback off"
runout $LAUNCH --exec-mode=native --native-build=off --native-cache="$RUN/c4" --bindings="$LOWDIR/cases/recursive_call.bind" "$LOWDIR/cases/recursive_call.vbfs"
[ "$(cat "$RUN/rc")" = 66 ] && grep -q ERR_VBFX_NO_NATIVE_IMAGE "$RUN/e" && ok "native without a cached image and --native-build=off is refused (status 66)" || bad "no native image"
runout $LAUNCH --exec-mode=native --native-cache="$RUN/c5" --bindings="$LOWDIR/cases/recursive_call.bind" "$LOWDIR/cases/recursive_call.vbfs"; r1=$(cat "$RUN/rc")
runout $LAUNCH --exec-mode=native --native-build=off --native-cache="$RUN/c5" --bindings="$LOWDIR/cases/recursive_call.bind" "$LOWDIR/cases/recursive_call.vbfs"
[ "$r1" = 55 ] && [ "$(cat "$RUN/rc")" = 55 ] && ok "native: the first run builds the ELF into the cache, the second runs it with --native-build=off" || bad "native cache"
runout "$VBFX" --exec-mode=native --trace --bindings="$LOWDIR/cases/recursive_call.bind" "$LOWDIR/cases/recursive_call.vbfs"
[ "$(cat "$RUN/rc")" = 2 ] && grep -q ERR_VBFX_NATIVE_NO_DEBUG "$RUN/e" && ok "native with a debug flag is refused" || bad "native with debug flag"
runout "$VBFX" --exec-mode=auto --trace --resolve-only --bindings="$LOWDIR/cases/recursive_call.bind" "$LOWDIR/cases/recursive_call.vbfs"
[ "$(cat "$RUN/o")" = interpret ] && ok "auto with a debug flag resolves to interpret" || bad "auto with debug flag"
VVM_EXEC_MODE=tiered runout "$VBFX" --resolve-only --bindings="$LOWDIR/cases/recursive_call.bind" "$LOWDIR/cases/recursive_call.vbfs"
[ "$(cat "$RUN/o")" = tiered ] && ok "environment VVM_EXEC_MODE sets the mode" || bad "environment mode"
VVM_EXEC_MODE=tiered runout "$VBFX" --exec-mode=interpret --resolve-only --bindings="$LOWDIR/cases/recursive_call.bind" "$LOWDIR/cases/recursive_call.vbfs"
[ "$(cat "$RUN/o")" = interpret ] && ok "the flag beats the environment" || bad "flag over environment"
printf 'small_code_bytes 10\nsmall_function_count 1\nlarge_code_bytes 100000000\n' > "$RUN/pol.tbl"
runout "$VBFX" --exec-policy="$RUN/pol.tbl" --exec-mode=auto --resolve-only --bindings="$LOWDIR/cases/recursive_call.bind" "$LOWDIR/cases/recursive_call.vbfs"
[ "$(cat "$RUN/o")" = tiered ] && ok "--exec-policy replaces the thresholds (the same module is no longer small)" || bad "exec policy file"
runout "$VBFX" --exec-mode=fast --bindings="$LOWDIR/cases/recursive_call.bind" "$LOWDIR/cases/recursive_call.vbfs"
[ "$(cat "$RUN/rc")" = 2 ] && ok "an unknown --exec-mode value is refused (status 2)" || bad "bad exec mode"
# a verification failure is refused in every mode
sed 's/: sub.i/: srem.fl/' "$LOWDIR/cases/recursive_call.vbfs" | sed 's/(%v0, #1) -> %v1 : srem.fl/(%v0, %v0, %v0) -> %v1 : srem.fl/' > "$RUN/bad.vbfs"
for m in interpret tiered auto; do runout "$VBFX" --exec-mode=$m --bindings="$LOWDIR/cases/recursive_call.bind" "$RUN/bad.vbfs"; [ "$(cat "$RUN/rc")" = 120 ] && ok "a module the verifier refuses is refused in mode $m" || bad "verification in mode $m"; done
# 5 mutation checks: a sample of the corpus with its references (every twelfth program and every program about traps)
sel=0; k=0
while IFS= read -r rel; do
    k=$((k+1)); pick=0
    case $rel in *trap*|*bounds*|*div*|*signed*|*compar*|*load*|*cast*|*shift*) pick=1 ;; esac
    [ $((k % 5)) = 1 ] && pick=1
    [ "$pick" = 1 ] && [ "$sel" -lt 150 ] || continue
    src=$VETRA/tests/$rel; dir=$(dirname "$src"); w=$RUN/m
    "$CONVERT" < "$src" > "$w/conv" 2>/dev/null; [ "$(head -n 1 "$w/conv" | cut -d' ' -f1)" = ok ] || continue
    sel=$((sel+1))
    tail -n +2 "$w/conv" > "$RUN/ref/$sel.l"; awk -f "$LOWDIR/bindings.awk" "$src" > "$RUN/ref/$sel.b"
    if ( cd "$dir" && "$BOOT_COMPILER" "$src" -o "$w/ref.elf" --lang 1 > /dev/null 2>&1 ); then :; else sh "$LOWDIR/lower_listing.sh" "$RUN/ref/$sel.l" "$RUN/ref/$sel.b" "$w/ref.elf" 2>/dev/null || { sel=$((sel-1)); continue; }; fi
    runout "$w/ref.elf"; cp "$RUN/o" "$RUN/ref/$sel.o"; cp "$RUN/e" "$RUN/ref/$sel.e"; cp "$RUN/rc" "$RUN/ref/$sel.rc"
done < "$RUN/list.sorted"
mutants=0; caught=0
cp -r "$VETRA/platform/vvm" "$RUN/mutvvm"
mutate() { # name file sed-expression
    cp "$VETRA/platform/vvm/vbf_interpreter/$2" "$RUN/mutvvm/vbf_interpreter/$2"; sed -i "$3" "$RUN/mutvvm/vbf_interpreter/$2"
    cmp -s "$VETRA/platform/vvm/vbf_interpreter/$2" "$RUN/mutvvm/vbf_interpreter/$2" && { bad "mutant $1 did not change the source"; return; }
    if ! VVM_ROOT="$RUN/mutvvm" build_unit_float "$HERE/vbfx_main.vtra" "$RUN/mutx" > /dev/null 2>&1; then bad "mutant $1 did not build"; return; fi
    mutants=$((mutants+1)); diffs=0; k=1
    while [ "$k" -le "$sel" ]; do
        if [ -f "$RUN/ref/$k.l" ]; then
            runout timeout 3 "$RUN/mutx" --exec-mode=interpret --bindings="$RUN/ref/$k.b" "$RUN/ref/$k.l"
            same "$(cat "$RUN/ref/$k.rc")" "$RUN/ref/$k.o" "$RUN/ref/$k.e" || diffs=$((diffs+1))
        fi
        k=$((k+1))
    done
    [ "$diffs" -gt 0 ] && { caught=$((caught+1)); ok "mutant $1 is caught ($diffs programs differ)"; } || bad "mutant $1 survived"
    cp "$VETRA/platform/vvm/vbf_interpreter/$2" "$RUN/mutvvm/vbf_interpreter/$2"
}
mutate add_becomes_sub base/exec.vtra 's/\$if (sub == 0) { \$ret (x + y) \& m; }/$if (sub == 0) { $ret (x - y) \& m; }/'
mutate signed_less_becomes_greater base/exec.vtra 's/\$if (sub == 6) { \$ret (sx < sy) as uint64; }/$if (sub == 6) { $ret (sx > sy) as uint64; }/'
mutate trap_status_changes base/mem.vtra 's/\$sys_exit(1);/$sys_exit(2);/'
mutate floor_remainder_becomes_quotient base/exec.vtra 's/\$ret (sx % sy) as uint64 \& m;/$ret (sx \/\/ sy) as uint64 \& m;/'
mutate edge_copy_skipped base/exec.vtra 's/vx_vs\[s + q\] <- vx_tmp\[tp + q\]; q += 1;/q += 1;/'
mutate load_width_wrong base/decode.vtra 's/vx_emit(pc, VXO_LOAD, 0, dst, vx_av(i, pj), 0, 0, w, vx_mask(w), vx_size(rt) as int64);/vx_emit(pc, VXO_LOAD, 0, dst, vx_av(i, pj), 0, 0, w, vx_mask(w), 1);/'
[ "$mutants" -ge 4 ] && [ "$caught" = "$mutants" ] && ok "mutation checks: $caught of $mutants wrong interpreters caught" || bad "mutation checks: $caught of $mutants caught"
# 6 the native tier (tier.vtra, native.vtra): code installed and entered through an indirect call
N=$HERE/fixtures
nconv() { "$CONVERT" < "$1" > "$RUN/nc" 2>/dev/null; tail -n +2 "$RUN/nc" > "$2"; awk -f "$LOWDIR/bindings.awk" "$1" > "$3"; }
nconv "$N/native_marker.vtra" "$RUN/nm.l" "$RUN/nm.b"
runout "$VBFX" --exec-mode=interpret --bindings="$RUN/nm.b" "$RUN/nm.l"; [ "$(cat "$RUN/rc")" = 0 ] && ok "marker function in interpret: every call sees the arena (result 0)" || bad "marker interpret"
runout "$VBFX" --exec-mode=tiered --tierup=10:100 --diag --bindings="$RUN/nm.b" "$RUN/nm.l"
[ "$(cat "$RUN/rc")" = 90 ] && grep -q 'installed=1 native_calls=90' "$RUN/e" && ok "marker function in tiered: the 90 calls after the threshold ran in machine code (the local object lives on the machine stack: result 90)" || bad "marker tiered"
runout "$VBFX" --exec-mode=tiered --tierup=1:2 --diag --bindings="$RUN/nm.b" "$RUN/nm.l"
[ "$(cat "$RUN/rc")" = 99 ] && ok "marker function with threshold 1: 99 native calls" || bad "marker threshold one"
runout "$VBFX" --exec-mode=tiered --tierup=10:100 --native-install=off --diag --bindings="$RUN/nm.b" "$RUN/nm.l"
[ "$(cat "$RUN/rc")" = 0 ] && grep -q 'installed=0 native_calls=0' "$RUN/e" && ok "native install off: the simulated cell keeps the interpreter" || bad "native install off"
nconv "$N/native_data_blocked.vtra" "$RUN/nd.l" "$RUN/nd.b"
runout "$VBFX" --exec-mode=interpret --bindings="$RUN/nd.b" "$RUN/nd.l"; ref=$(cat "$RUN/rc"); cp "$RUN/o" "$RUN/nd.o"
runout "$VBFX" --exec-mode=tiered --tierup=2:4 --diag --bindings="$RUN/nd.b" "$RUN/nd.l"
[ "$(cat "$RUN/rc")" = "$ref" ] && grep -q 'installed=0 native_calls=0' "$RUN/e" && grep -q 'refused=1' "$RUN/e" && ok "a function that addresses data is refused by the closure rule and keeps running in the interpreter (tier down)" || bad "data blocked"
sed "s/FIBN/30/" "$N/native_fib.vtra" > "$RUN/nf.vtra"; nconv "$RUN/nf.vtra" "$RUN/nf.l" "$RUN/nf.b"
runout "$VBFX" --exec-mode=interpret --bindings="$RUN/nf.b" "$RUN/nf.l"; ref=$(cat "$RUN/rc")
t0=$(date +%s%N); "$VBFX" --exec-mode=interpret --bindings="$RUN/nf.b" "$RUN/nf.l" > /dev/null 2>&1; t1=$(date +%s%N)
runout "$VBFX" --exec-mode=tiered --tierup=10:100 --diag --bindings="$RUN/nf.b" "$RUN/nf.l"; trc=$(cat "$RUN/rc")
t2=$(date +%s%N); "$VBFX" --exec-mode=tiered --tierup=10:100 --bindings="$RUN/nf.b" "$RUN/nf.l" > /dev/null 2>&1; t3=$(date +%s%N)
[ "$trc" = "$ref" ] && ok "fib: tiered equals interpret" || bad "fib tiered result"
[ $(( (t3 - t2) * 2 )) -lt $(( t1 - t0 )) ] && ok "fib(30): tiered at least twice as fast as interpret (interpret $(( (t1 - t0) / 1000000 )) ms, tiered $(( (t3 - t2) / 1000000 )) ms)" || bad "fib tiered not faster ($(( (t1 - t0) / 1000000 )) ms against $(( (t3 - t2) / 1000000 )) ms)"
# 7 hooks and the step budget
runout "$VBFX" --exec-mode=interpret --bindings="$RUN/nf.b" "$RUN/nf.l"; cp "$RUN/o" "$RUN/h0.o"; h0=$(cat "$RUN/rc")
runout "$VBFX" --exec-mode=interpret --hook-count --bindings="$RUN/nf.b" "$RUN/nf.l"
[ "$(cat "$RUN/rc")" = "$h0" ] && cmp -s "$RUN/o" "$RUN/h0.o" && grep -Eq 'hooks: insn=[1-9][0-9]* call=[1-9][0-9]* ret=[1-9][0-9]* trap=0' "$RUN/e" && ok "hooks attached: same result, events counted" || bad "hooks attached"
cp "$RUN/e" "$RUN/h1.e"; runout "$VBFX" --exec-mode=interpret --hook-count --bindings="$RUN/nf.b" "$RUN/nf.l"; cmp -s "$RUN/e" "$RUN/h1.e" && ok "hook event counts are deterministic" || bad "hook determinism"
runout "$VBFX" --exec-mode=interpret --max-steps=5000 --bindings="$RUN/nf.b" "$RUN/nf.l"
[ "$(cat "$RUN/rc")" = 124 ] && grep -q ERR_VBFX_STEP_LIMIT "$RUN/e" && ok "step budget: the run stops with the registered code (status 124)" || bad "step budget"
runout "$VBFX" --exec-mode=interpret --max-steps=2000000000 --bindings="$RUN/nf.b" "$RUN/nf.l"; [ "$(cat "$RUN/rc")" = "$h0" ] && ok "a budget that is not reached changes nothing" || bad "budget not reached"
# 8 vbf_pack --exec-mode
build_unit_float "$VETRA/platform/vvm/launcher/vbf_pack.vtra" "$RUN/vbf_pack" > /dev/null 2>&1
if [ -x "$RUN/vbf_pack" ]; then
    printf 'VMAR\r\n\032\000\001\000\001\000\000\000\000\000\200\000\000\000\000\000\000\000\200\000\000\000\000\000\000\000' > "$RUN/img.vmar"
    dd if=/dev/zero bs=1 count=96 >> "$RUN/img.vmar" 2> /dev/null
    "$RUN/vbf_pack" --exec-mode=tiered --exec-profile=startup "$RUN/img.vmar" "$RUN/img2.vmar" && runout "$VBFX" --image-header="$RUN/img2.vmar" --resolve-only --bindings="$RUN/nf.b" "$RUN/nf.l"
    [ "$(cat "$RUN/o")" = tiered ] && grep -q 'source=header' "$RUN/e" && ok "vbf_pack --exec-mode=tiered: the launcher resolves it from the header" || bad "vbf_pack round trip"
    "$RUN/vbf_pack" --exec-mode=fast "$RUN/img.vmar" "$RUN/img3.vmar" 2> /dev/null; [ "$?" = 2 ] && ok "vbf_pack refuses an unknown mode" || bad "vbf_pack bad mode"
    runout "$VBFX" --image-header="$RUN/img2.vmar" --exec-mode=interpret --resolve-only --bindings="$RUN/nf.b" "$RUN/nf.l"; [ "$(cat "$RUN/o")" = interpret ] && ok "the flag beats the packed header" || bad "flag over header"
else bad "vbf_pack did not build"; fi
# 9 the launcher chooses the build: core driver for a module without float math, float driver otherwise
runout env VBFX_DRIVER="$VBFX" VBFX_DRIVER_CORE="$VBFX_CORE" VBFX_LOWER="$LOWER" VBFX_TMP="$RUN" sh "$VETRA/platform/vvm/launcher/vbfx.sh" --exec-mode=interpret --bindings="$RUN/nf.b" "$RUN/nf.l"
[ "$(cat "$RUN/rc")" = "$h0" ] && ok "launcher with a core driver runs an integer module" || bad "launcher core"
if [ -n "${f1:-}" ]; then
    runout env VBFX_DRIVER="$VBFX" VBFX_DRIVER_CORE="$VBFX_CORE" VBFX_TMP="$RUN" sh "$VETRA/platform/vvm/launcher/vbfx.sh" --verify=read --exec-mode=interpret --bindings="${f1%.vbfs}.bind" "$f1"
    [ "$(cat "$RUN/rc")" = 0 ] && ok "launcher falls to the float driver for a module with float math" || bad "launcher float fallback"
fi
echo "vbf_interpreter tests: $passes passed, $fails failed, $skips skipped"
[ "$fails" = 0 ]
