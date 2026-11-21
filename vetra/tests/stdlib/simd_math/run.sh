#!/bin/sh
# run.sh : the gate of std/simd_math.
#   1. reference   the scalar kernels (vector.vtra .. fraction.vtra) with oracle_main.vtra, built natively, must print oracle.expect (an independent model of every kernel)
#   2. convert     every simd part, concatenated after the reference parts it calls, converts through the front end to verified VBF text (status line starts with ok)
#   3. equality    all kernels with the test data convert as one unit; the simd test unit (oracle_main.vtra with every _ref kernel replaced by its _simd kernel, printing through exec_kit.vtra)
#                  is built by the compiler chain (vdk_pipeline_build.sh: front end, verifier, lowering, x86_64 program), run, and its output compared with oracle.expect
# Environment: BOOT_COMPILER (a bootstrap compiler; built from the seed when unset).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
D=$VETRA/std/simd_math
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/simdmath.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
bad=0
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim" | tail -n 1) || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot; export BOOT_COMPILER
fi
PARTS="vector matrix tensor modular poly field numtheory decimal fraction"
body() { grep -v '^\$lang' "$1"; }
# the reference unit
{ echo '$lang: 1;'; echo '$import: $tk::testkit;'; for p in $PARTS; do body "$D/$p/core.vtra"; done; cat "$HERE/common.vtra"
  grep -v '^\$lang\|^\$import' "$HERE/oracle_main.vtra" | sed 's/smo_mulm_ref/smo_mul_ref/'; } > "$RUN/ref.vtra"
sh "$VETRA/tests/stdlib/support/text/build_unit.sh" "$RUN/ref.vtra" "$RUN/ref" || { echo "fail reference build"; exit 1; }
if "$RUN/ref" | cmp -s - "$HERE/oracle.expect"; then echo "ok reference equals oracle"; else echo "fail reference differs from oracle"; bad=$((bad + 1)); fi
# the front end converter
sh "$VETRA/tests/platform/vdk/frontend/build_unit.sh" "$VETRA/tests/platform/vdk/frontend/convert_file.vtra" "$RUN/cf" || { echo "fail converter build"; exit 1; }
conv() { # conv NAME FILES... : concatenated, converted, status must be ok
    n=$1; shift
    for f in "$@"; do case $f in *_simd) body "$D/${f%_simd}/simd.vtra" ;; *) body "$D/$f/core.vtra" ;; esac; done | "$RUN/cf" | head -n 1 > "$RUN/status"
    if [ "$(cut -d' ' -f1 "$RUN/status")" = ok ]; then echo "ok convert $n"; else echo "fail convert $n: $(cat "$RUN/status")"; bad=$((bad + 1)); fi
}
conv vector vector vector_simd
conv matrix matrix matrix_simd
conv tensor tensor tensor_simd
conv modular modular modular_simd
conv poly poly poly_simd
conv field field field_simd
conv numtheory numtheory numtheory_simd
conv decimal decimal decimal_simd
conv fraction numtheory fraction numtheory_simd fraction_simd
# the simd unit: kernels, the printing kit over the write call, data, the test body with every _ref kernel replaced by its _simd kernel; built by the compiler chain
# (front end, verifier, lowering, x86_64 program) and run
{ echo '$lang: 1;'; for p in $PARTS; do body "$D/$p/core.vtra"; body "$D/$p/simd.vtra"; done; cat "$HERE/exec_kit.vtra" "$HERE/common.vtra"
  grep -v '^\$lang\|^\$import' "$HERE/oracle_main.vtra" | sed 's/smo_mulm_ref/smo_mul_mont_simd/; s/smo_mul_ref/smo_mul_barrett_simd/; s/_ref(/_simd(/g'; } > "$RUN/simd.vtra"
{ for p in $PARTS; do body "$D/$p/core.vtra"; body "$D/$p/simd.vtra"; done; cat "$HERE/common.vtra"; } | "$RUN/cf" | head -n 1 > "$RUN/status"
if [ "$(cut -d' ' -f1 "$RUN/status")" = ok ]; then echo "ok convert all kernels and test data"; else echo "fail convert all kernels and test data: $(cat "$RUN/status")"; bad=$((bad + 1)); fi
if sh "$VETRA/platform/vdk/pipeline/vdk_pipeline_build.sh" "$RUN/simd.vtra" "$RUN/simd.elf" 2> "$RUN/chain.err"; then
    chmod +x "$RUN/simd.elf"
    if "$RUN/simd.elf" | cmp -s - "$HERE/oracle.expect"; then echo "ok simd program equals oracle"; else echo "fail simd program differs from oracle"; bad=$((bad + 1)); fi
else
    echo "fail simd program build: $(head -n 1 "$RUN/chain.err")"; bad=$((bad + 1))
fi
# the vector operation tests (widening, carry, gather, masked memory, atomics, floats): built by the compiler chain, run, compared
for pair in ops_main:ops.expect float_main:float_ops.expect; do
    m=${pair%%:*}; x=${pair#*:}
    { echo '$lang: 1;'; cat "$HERE/exec_kit.vtra"; body "$HERE/$m.vtra"; } > "$RUN/$m.vtra"
    if sh "$VETRA/platform/vdk/pipeline/vdk_pipeline_build.sh" "$RUN/$m.vtra" "$RUN/$m.elf" 2> "$RUN/chain.err"; then
        chmod +x "$RUN/$m.elf"
        if "$RUN/$m.elf" | cmp -s - "$HERE/$x"; then echo "ok $m equals $x"; else echo "fail $m differs from $x"; bad=$((bad + 1)); fi
    else echo "fail $m build: $(head -n 1 "$RUN/chain.err")"; bad=$((bad + 1)); fi
done
echo "simd_math: $bad failures"
[ "$bad" -eq 0 ]
