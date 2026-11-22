#!/bin/sh
# tests/platform/vvm/interpreter/source_operators/run.sh : layer "source_operators" = operator programs run FROM SOURCE in the VBF interpreter. The interpreter machine of this
# folder compiles level zero only, so the level one and above operators (`**` with a run time exponent, float `**`, the in place buffer shift and rotate) cannot reach it as source.
# The cheapest honest way: the front end converter (tests/platform/vdk/frontend/convert_file) turns the source into a VBF listing, bindings.awk gives the entry and imports, and the VBF
# executor driver (tests/platform/vvm/vbf_interpreter/vbfx_main.vtra) runs the listing in every mode. Cases: cases/NAME.vtra with the expected standard output NAME.out and exit status
# NAME.rc, both written by hand or computed by an independent model (see the first comment lines of each case). Per case: the listing converts and verifies; interpret, tiered with the
# thresholds 1 and infinity, and auto give the expected output and status; native (the lowering through the dictionary, when it exists and accepts the program: the float power has no
# native form and is refused by design, those cases skip native with the reason) gives the same. Then mutation checks: a changed expectation and a changed operator must be detected.
# Environment: BOOT_COMPILER (a ready bootstrap compiler), SOURCE_OPERATORS_ONLY (a case name glob), as the other layers PRIMITIVE and VMTOOL.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init source_operators
CASES=$HERE/cases
D=$T_DIR
RUN=$D/tools; mkdir -p "$RUN"
if [ -z "${BOOT_COMPILER:-}" ]; then
    "$PRIMITIVE" "$T_ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 > "$D/bootlog" 2>&1 || { t_fail build "bootstrap compiler: $(head -c 200 "$D/bootlog" | tr '\n' '|')"; t_summary; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
# the tools: the front end converter, the lowering driver and the VBF executor driver (the same builds as tests/platform/vvm/vbf_interpreter/tools_env.sh)
V=$T_ROOT
FEATS=F1.01,F1.02,F1.03,F1.04,F1.05,F1.06,F1.07,F1.08,F1.09,F1.10,F1.11,F1.12,F1.20,F1.21,F1.22,F1.23,F1.24,F1.25,F1.26,F1.30,F1.31,F1.32,F1.33,F1.34,F2.01,F2.02,F2.03,F2.04,F2.05,F2.06,F2.07,F3.01,F3.02,F3.03,F3.04,F3.05,F3.06,F3.07,F5.01,F5.02,F6.01,F6.02,F6.03
sh "$V/tests/platform/vdk/frontend/build_unit.sh" "$V/tests/platform/vdk/frontend/convert_file.vtra" "$RUN/convert_file" > "$D/toolslog" 2>&1 || { t_fail build "converter: $(head -c 300 "$D/toolslog" | tr "\n" "|")"; t_summary; exit 1; }
CONVERT=$RUN/convert_file
LOWDIR=$V/tests/platform/vdk/lowering
sh "$LOWDIR/build_unit.sh" "$LOWDIR/lower_file.vtra" "$RUN/lower_file" > "$D/toolslog" 2>&1 || { t_fail build "lowering driver: $(head -c 300 "$D/toolslog" | tr "\n" "|")"; t_summary; exit 1; }
LOWER=$RUN/lower_file; export LOWER
sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$V/tests/platform/vvm/vbf_interpreter/vbfx_main.vtra" > "$RUN/vbfx_main.vtra"
"$BOOT_COMPILER" "$RUN/vbfx_main.vtra" -o "$RUN/vbfx" --arena-mb 64 --root sc="$V/std/core" --root vbf="$V/platform/vbf" --root cr="$V/std/crypto" --root vdk="$V/platform/vdk" --root vvm="$V/platform/vvm" --root sm="$V/std/math" --root stdlib="$V/std/core" --root bt="$V/platform/vdk/lib" --root tk="$V/tests/stdlib/support/text" --lang 6 --feat $FEATS > "$D/toolslog" 2>&1 || { t_fail build "executor driver: $(head -c 300 "$D/toolslog" | tr "\n" "|")"; t_summary; exit 1; }
VBFX=$RUN/vbfx
conv() { # SOURCE NAME : listing in $D/NAME.list, bindings in $D/NAME.bind; returns 1 when the front end refuses the source
    "$CONVERT" < "$1" > "$D/$2.conv" 2> /dev/null
    [ "$(head -n 1 "$D/$2.conv" | cut -d' ' -f1)" = ok ] || return 1
    tail -n +2 "$D/$2.conv" > "$D/$2.list"
    awk -f "$LOWDIR/bindings.awk" "$1" > "$D/$2.bind"
}
runmode() { # NAME flags... : run the listing; stdout in $D/o, status in $D/rc
    n=$1; shift
    ( ulimit -v 4194304; cd "$D"; timeout "${T_TIMEOUT:-60}" "$VBFX" "$@" --bindings="$D/$n.bind" "$D/$n.list" > "$D/o" 2> "$D/e"; echo $? > "$D/rc" )
}
for src in "$CASES"/${SOURCE_OPERATORS_ONLY:-*}.vtra; do
    [ -f "$src" ] || continue
    name=$(basename "$src" .vtra)
    if ! conv "$src" "$name"; then t_fail "$name.convert" "$(head -n 1 "$D/$name.conv" | cut -c1-200)"; continue; fi
    t_pass "$name.convert"
    want=$(cat "$CASES/$name.rc")
    for mode in "interpret:--exec-mode=interpret" "tiered_one:--exec-mode=tiered --tierup=1:2" "tiered_infinite:--exec-mode=tiered --tierup=1000000000:2000000000" "auto:--exec-mode=auto"; do
        flags=${mode#*:}
        runmode "$name" $flags
        if [ "$(cat "$D/rc")" = "$want" ] && cmp -s "$D/o" "$CASES/$name.out"; then t_pass "$name.${mode%%:*}"
        else t_fail "$name.${mode%%:*}" "status $(cat "$D/rc") want $want, output $(cmp "$D/o" "$CASES/$name.out" 2>&1 | head -n 1 | cut -c1-120) $(head -c 160 "$D/e" | tr '\n' '|')"; fi
    done
    if sh "$LOWDIR/lower_listing.sh" "$D/$name.list" "$D/$name.bind" "$D/$name.elf" 2> "$D/lerr"; then
        ( ulimit -v 4194304; cd "$D"; timeout "${T_TIMEOUT:-60}" "$D/$name.elf" > "$D/o" 2> "$D/e"; echo $? > "$D/rc" )
        if [ "$(cat "$D/rc")" = "$want" ] && cmp -s "$D/o" "$CASES/$name.out"; then t_pass "$name.native"; else t_fail "$name.native" "status $(cat "$D/rc") want $want"; fi
    else
        t_skip "$name.native" "$(head -n 1 "$D/lerr" | cut -c1-120)"
    fi
done
# mutation checks: the expectation and the program are both load bearing
if [ -f "$CASES/buf_ops_byte.vtra" ] && [ -z "${SOURCE_OPERATORS_ONLY:-}" ]; then
    sed 's/^2349475607635895542$/2349475607635895543/' "$CASES/buf_ops_byte.out" > "$D/wrong.out"
    runmode buf_ops_byte --exec-mode=interpret
    cmp -s "$D/o" "$D/wrong.out" && t_fail mutation.expectation "a changed expectation was not detected" || t_pass mutation.expectation
    sed 's/ b <<&r= n;/ b >>\&r= n;/' "$CASES/buf_ops_byte.vtra" > "$D/mut.vtra"
    if conv "$D/mut.vtra" mut; then
        runmode mut --exec-mode=interpret
        cmp -s "$D/o" "$CASES/buf_ops_byte.out" && t_fail mutation.operator "a changed buffer operator gave the same output" || t_pass mutation.operator
    else t_fail mutation.operator "the mutated program does not convert"; fi
    sed 's/\$ret b \*\* e;/$ret b * e;/' "$CASES/pow_runtime_wide.vtra" > "$D/mut2.vtra"
    if conv "$D/mut2.vtra" mut2; then
        runmode mut2 --exec-mode=interpret
        cmp -s "$D/o" "$CASES/pow_runtime_wide.out" && t_fail mutation.power "a changed power operator gave the same output" || t_pass mutation.power
    else t_fail mutation.power "the mutated program does not convert"; fi
fi
t_summary
