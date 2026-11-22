#!/bin/sh
# run.sh : tests of platform/vvm/debugger/executor (docs/platform/vvm/39). Small by design: scripted sessions with expected transcripts, hooks-off equivalence, determinism, launcher flag, registry.
#   sessions/NAME.dbx    the script; header lines `# guest: source PATH` (a program of this tests tree, converted by the front end) or `# guest: listing PATH-WITHOUT-EXTENSION` (a .vbfs with .bind),
#                        `# flags: ...` (extra driver flags), `# status: N` (the exit status of the program, the same with and without the debugger), `# stderr: TEXT` (must appear on standard error)
#   sessions/NAME.expect the exact transcript (standard output); UPDATE=1 rewrites them (read them before committing)
# Scratch is on disk under ${TMPDIR:-/root/.tmp} and removed at the end. Environment: BOOT_COMPILER (skip the compiler build), UPDATE.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
RUN=$(mktemp -d "${TMPDIR:-/root/.tmp}/dbxtest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
trap 'exit 130' INT TERM
export LC_ALL=C
LOWDIR=$VETRA/tests/platform/vdk/lowering
passes=0; fails=0; skips=0
ok() { passes=$((passes+1)); [ -n "${VERBOSE:-}" ] && echo "ok $1"; return 0; }
bad() { fails=$((fails+1)); echo "FAIL $1"; }
# tools: compiler, front end converter, plain driver, driver with the debugger
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim" | tail -n 1) || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
sh "$VETRA/tests/platform/vdk/frontend/build_unit.sh" "$VETRA/tests/platform/vdk/frontend/convert_file.vtra" "$RUN/convert_file" || { echo "run.sh: converter build failed"; exit 1; }
CONVERT=$RUN/convert_file
mkdir "$RUN/dbxroot" && ln -s "$VETRA/platform/vvm/debugger/executor" "$RUN/dbxroot/executor"
FEATS=F1.01,F1.02,F1.03,F1.04,F1.05,F1.06,F1.07,F1.08,F1.09,F1.10,F1.11,F1.12,F1.20,F1.21,F1.22,F1.23,F1.24,F1.25,F1.26,F1.30,F1.31,F1.32,F1.33,F1.34,F2.01,F2.02,F2.03,F2.04,F2.05,F2.06,F2.07,F3.01,F3.02,F3.03,F3.04,F3.05,F3.06,F3.07,F5.01,F5.02,F6.01,F6.02,F6.03
build_driver() { # SOURCE OUTPUT : a level six root with the float features (the debugger sits beside the interpreter in the same root)
    t=${1%.vtra}.floatroot.vtra
    sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$1" > "$t" || return 2
    "$BOOT_COMPILER" "$t" -o "$2" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" --root cr="$VETRA/std/crypto" --root vdk="$VETRA/platform/vdk" \
        --root vvm="$VETRA/platform/vvm" --root sm="$VETRA/std/math" --root stdlib="$VETRA/std/core" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text" \
        --root dbx="${DBXROOT:-$RUN/dbxroot}" --lang 6 --feat $FEATS
    r=$?; rm -f "$t"; return $r
}
cp "$VETRA/tests/platform/vvm/vbf_interpreter/vbfx_main.vtra" "$RUN/plain_main.vtra"
build_driver "$RUN/plain_main.vtra" "$RUN/vbfx_plain" || { echo "run.sh: plain driver build failed"; exit 1; }
sh "$HERE/make_driver.sh" "$VETRA/tests/platform/vvm/vbf_interpreter/vbfx_main.vtra" "$RUN/debug_main.vtra" || { echo "run.sh: driver edit failed"; exit 1; }
build_driver "$RUN/debug_main.vtra" "$RUN/vbfx_debug" || { echo "run.sh: debug driver build failed"; exit 1; }
PLAIN=$RUN/vbfx_plain; DEBUG=$RUN/vbfx_debug
mkdir "$RUN/g"
# guest NAME-KEY: prepares $RUN/g/KEY.list and KEY.bind; sets GLIST and GBIND
prep_guest() { # kind path
    key=$(printf '%s' "$1 $2" | cksum | cut -d' ' -f1)
    GLIST=$RUN/g/$key.list; GBIND=$RUN/g/$key.bind
    [ -f "$GLIST" ] && return 0
    if [ "$1" = source ]; then
        src=$HERE/$2
        "$CONVERT" < "$src" > "$RUN/g/conv" 2> /dev/null; [ "$(head -n 1 "$RUN/g/conv" | cut -d' ' -f1)" = ok ] || return 1
        tail -n +2 "$RUN/g/conv" > "$GLIST"; awk -f "$LOWDIR/bindings.awk" "$src" > "$GBIND"
    else
        cp "$HERE/$2.vbfs" "$GLIST"; cp "$HERE/$2.bind" "$GBIND"
    fi
}
hdr() { sed -n "s/^# $2: *//p" "$1" | head -n 1; }
# 1 scripted sessions
nsess=0
for dbx in "$HERE"/sessions/*.dbx; do
    name=$(basename "$dbx" .dbx); nsess=$((nsess+1))
    g=$(hdr "$dbx" guest); fl=$(hdr "$dbx" flags); st=$(hdr "$dbx" status); se=$(hdr "$dbx" stderr)
    prep_guest "${g%% *}" "${g#* }" || { bad "$name: guest not prepared"; continue; }
    ( ulimit -v 4194304; cd "$HERE"; timeout 30 "$DEBUG" $fl --bindings="$GBIND" --debug="$dbx" "$GLIST" > "$RUN/out" 2> "$RUN/err"; echo $? > "$RUN/rc" )
    if [ -n "${UPDATE:-}" ]; then cp "$RUN/out" "$HERE/sessions/$name.expect"; fi
    [ "$(cat "$RUN/rc")" = "$st" ] && ok "$name: status $st" || bad "$name: status $(cat "$RUN/rc"), expected $st"
    cmp -s "$RUN/out" "$HERE/sessions/$name.expect" && ok "$name: transcript" || { bad "$name: transcript differs"; diff "$RUN/out" "$HERE/sessions/$name.expect" | head -6; }
    if [ -n "$se" ]; then grep -q "$se" "$RUN/err" && ok "$name: standard error" || bad "$name: standard error lacks '$se'"; fi
    # hooks off: the same program without the debugger has the same status
    plainflags=$(printf '%s' "$fl" | sed 's/--diag//')
    ( cd "$HERE"; timeout 30 "$PLAIN" $plainflags --bindings="$GBIND" "$GLIST" > "$RUN/pout" 2> "$RUN/perr"; echo $? > "$RUN/prc" )
    # a script that is stopped by its budget changes the run by design, the others must equal the plain run
    case $name in budget_*|abort_*|halt_*|terminate_*) ;; *) [ "$(cat "$RUN/prc")" = "$st" ] && ok "$name: hooks off, same status" || bad "$name: hooks off status $(cat "$RUN/prc")" ;; esac
done
[ "$nsess" -ge 30 ] && ok "sessions: $nsess scripts" || bad "sessions: only $nsess scripts"
# 2 hooks off equivalence: a script that only continues leaves status, standard output and standard error of the program unchanged (the transcript lines are removed from the output)
printf 'continue\n' > "$RUN/go.dbx"
for g in "source guests/power_loop.vtra" "source guests/power_float.vtra" "source guests/buffer_shift_left.vtra" "source guests/buffer_shift_right.vtra" "source guests/buffer_rotate_left.vtra" "source guests/buffer_rotate_right.vtra" "source guests/sum_loop.vtra" "source guests/memory_walk.vtra" "source guests/write_out.vtra" "source guests/callable_table.vtra" "listing ../../../vdk/lowering/cases/recursive_call" "listing ../../../vdk/lowering/cases/bounds_trap" "listing ../../../vdk/lowering/cases/call_indirect"; do
    prep_guest "${g%% *}" "${g#* }" || { bad "equivalence: guest $g"; continue; }
    for mode in interpret tiered auto; do
        extra=; [ $mode = tiered ] && extra="--tierup=1:2"
        ( cd "$HERE"; timeout 30 "$PLAIN" --exec-mode=$mode $extra --bindings="$GBIND" "$GLIST" > "$RUN/pout" 2> "$RUN/perr"; echo $? > "$RUN/prc" )
        ( cd "$HERE"; timeout 30 "$DEBUG" --exec-mode=$mode $extra --bindings="$GBIND" --debug="$RUN/go.dbx" "$GLIST" > "$RUN/dout" 2> "$RUN/derr"; echo $? > "$RUN/drc" )
        grep -v '^stop \|^trap kind=\|^dbx> \|^script end$\|^exit [0-9]* steps=' "$RUN/dout" > "$RUN/dfilt"
        [ "$(cat "$RUN/prc")" = "$(cat "$RUN/drc")" ] && cmp -s "$RUN/pout" "$RUN/dfilt" && cmp -s "$RUN/perr" "$RUN/derr" && ok "equivalence $mode: ${g#* }" || bad "equivalence $mode: ${g#* }"
    done
done
# 3 determinism: the transcript does not depend on address space layout (offsets, never pointers)
if command -v setarch > /dev/null 2>&1 && setarch -R true 2> /dev/null; then
    nd=0
    for dbx in "$HERE"/sessions/memory_read.dbx "$HERE"/sessions/backtrace_recursion.dbx "$HERE"/sessions/callable_describe.dbx "$HERE"/sessions/watch_frame_slot.dbx; do
        name=$(basename "$dbx" .dbx); g=$(hdr "$dbx" guest); prep_guest "${g%% *}" "${g#* }"
        ( cd "$HERE"; setarch -R "$DEBUG" --bindings="$GBIND" --debug="$dbx" "$GLIST" > "$RUN/o1" 2> /dev/null; env -i "$DEBUG" --bindings="$GBIND" --debug="$dbx" "$GLIST" > "$RUN/o2" 2> /dev/null )
        cmp -s "$RUN/o1" "$RUN/o2" && cmp -s "$RUN/o1" "$HERE/sessions/$name.expect" && nd=$((nd+1)) || bad "determinism: $name"
    done
    [ "$nd" = 4 ] && ok "determinism: 4 sessions equal with and without address space randomisation" || bad "determinism: $nd of 4"
else skips=$((skips+1)); echo "skip determinism: no setarch"; fi
# 4 the launcher flag
prep_guest source guests/sum_loop.vtra
LAUNCH="env VBFX_DRIVER=$DEBUG VBFX_TMP=$RUN sh $VETRA/platform/vvm/launcher/vbfx.sh"
$LAUNCH --exec-mode=interpret --bindings="$GBIND" --debug="$HERE/sessions/break_function_entry.dbx" "$GLIST" > "$RUN/o" 2> "$RUN/e"; rc=$?
[ "$rc" = 20 ] && cmp -s "$RUN/o" "$HERE/sessions/break_function_entry.expect" && ok "launcher: --debug runs the session" || bad "launcher --debug (status $rc)"
$LAUNCH --bindings="$GBIND" --debug="$HERE/sessions/break_function_entry.dbx" "$GLIST" > "$RUN/o" 2> "$RUN/e"; rc=$?
[ "$rc" = 20 ] && cmp -s "$RUN/o" "$HERE/sessions/break_function_entry.expect" && ok "launcher: --debug without a mode flag resolves to a mode that runs it" || bad "launcher --debug default mode (status $rc)"
$LAUNCH --bindings="$GBIND" --debug="$RUN/missing.dbx" "$GLIST" > "$RUN/o" 2> "$RUN/e"; rc=$?
[ "$rc" = 2 ] && grep -q "no such debug script" "$RUN/e" && ok "launcher: a missing script is refused (status 2)" || bad "launcher missing script (status $rc)"
$LAUNCH --exec-mode=native --bindings="$GBIND" --debug="$HERE/sessions/break_function_entry.dbx" "$GLIST" > "$RUN/o" 2> "$RUN/e"; rc=$?
[ "$rc" = 2 ] && grep -q ERR_VBFX_NATIVE_NO_DEBUG "$RUN/e" && ok "launcher: --debug with explicit native is refused (status 2)" || bad "launcher native with debug (status $rc)"
# 5 mutation of the runner: a changed transcript must be caught
cp "$HERE/sessions/break_pc.expect" "$RUN/wrong"; printf 'x' | dd of="$RUN/wrong" bs=1 seek=5 conv=notrunc 2> /dev/null
cmp -s "$RUN/wrong" "$HERE/sessions/break_pc.expect" && bad "mutation: a changed transcript was not caught" || ok "mutation: a changed transcript is caught"
# 5b mutation of the debugger sources (built into a scratch copy of the package): each wrong source must change a transcript
mutate() { # label file sed-expression session
    mroot=$RUN/mut_$1; mkdir -p "$mroot/dbxroot"; cp -r "$VETRA/platform/vvm/debugger/executor" "$mroot/dbxroot/executor"
    sed -i "$3" "$mroot/dbxroot/executor/$2"
    if cmp -s "$VETRA/platform/vvm/debugger/executor/$2" "$mroot/dbxroot/executor/$2"; then bad "mutation $1: the edit did not apply"; return; fi
    if DBXROOT="$mroot/dbxroot" build_driver "$RUN/debug_main.vtra" "$RUN/vbfx_mutant" 2> /dev/null; then
        d=$HERE/sessions/$4.dbx; g=$(hdr "$d" guest); prep_guest "${g%% *}" "${g#* }"
        ( cd "$HERE"; timeout 30 "$RUN/vbfx_mutant" --bindings="$GBIND" --debug="$d" "$GLIST" > "$RUN/mo" 2> /dev/null )
        cmp -s "$RUN/mo" "$HERE/sessions/$4.expect" && bad "mutation $1: not caught by $4" || ok "mutation $1: caught by $4"
    else bad "mutation $1: mutant did not build"; fi
}
mutate next_depth stepping/modes.vtra 's/depth == dbx_s\[DBX_S_TDEPTH\] \&\& dbx_is_working/depth >= dbx_s[DBX_S_TDEPTH] \&\& dbx_is_working/' step_over_call
mutate ignore_count breakpoints/table.vtra 's/dbx_bp_ign\[i\] <- dbx_bp_ign\[i\] - 1; //' break_ignore_count
mutate frame_base control_wire/hooks.vtra 's/dbx_frame_base(depth) + vx_a\[pc\]/dbx_frame_base(depth) + vx_b[pc]/' pack_step_elements
mutate watch_old watch/watches.vtra 's/dbx_w_old\[id - 1\] <- dbx_w_new\[id - 1\]; \$ret;/$ret;/' watch_frame_slot
# 6 registry and layout
if [ -z "${SKIP_REGISTRY:-}" ]; then
    sh "$VETRA/platform/vre/registry/tools/error_registry_check.sh" > "$RUN/reg" 2>&1 && ok "registry check is clean" || { bad "registry check"; head -5 "$RUN/reg"; }
fi
echo "passes=$passes fails=$fails skips=$skips"
[ "$fails" = 0 ]
