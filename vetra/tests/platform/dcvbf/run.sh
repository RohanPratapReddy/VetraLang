#!/bin/sh
# run.sh : build the bootstrap compiler, compile check.vtra against std/core, platform/vbf and platform/dcvbf and run it in this folder (the fixtures are read from here).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/dcvtest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot; export BOOT_COMPILER
fi
sh "$HERE/../../tools/boot_vpi.sh" "$HERE/check.vtra" -o "$RUN/check" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" --root dcv="$VETRA/platform/dcvbf" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support_text" || { echo "run.sh: build failed"; exit 1; }
cd "$HERE" && "$RUN/check" < /dev/null || exit 1
sh "$HERE/../../tools/boot_vpi.sh" "$HERE/check_result.vtra" -o "$RUN/check_result" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" --root dcv="$VETRA/platform/dcvbf" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support_text" || { echo "run.sh: result build failed"; exit 1; }
"$RUN/check_result" < /dev/null || exit 1
sh "$HERE/../../tools/boot_vpi.sh" "$HERE/check_fill.vtra" -o "$RUN/check_fill" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" --root dcv="$VETRA/platform/dcvbf" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support_text" || { echo "run.sh: fill build failed"; exit 1; }
"$RUN/check_fill" < /dev/null || exit 1
BUILD_RIGOR() { sh "$HERE/../../tools/boot_vpi.sh" "$1" -o "$2" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" --root dcv="$VETRA/platform/dcvbf" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support_text" --root fe="$VETRA/platform/vdk/frontend"; }
BUILD_RIGOR "$HERE/check_rigor.vtra" "$RUN/check_rigor" || { echo "run.sh: rigor build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_rigor" < /dev/null) > "$RUN/rigor.out" || { grep -v '^ok ' "$RUN/rigor.out"; echo "run.sh: rigor failed"; exit 1; }
echo "ok rigor: $(grep -c '^ok ' "$RUN/rigor.out") checks"
# mutation check: a wrong expected checksum must make the rigor pass fail
mkdir "$RUN/mut" && sed 's/0xe53431ef02d78995/0xe53431ef02d78996/' "$HERE/check_rigor.vtra" > "$RUN/mut/check_rigor.vtra"
BUILD_RIGOR "$RUN/mut/check_rigor.vtra" "$RUN/mut/bin" || { echo "run.sh: mutant build failed"; exit 1; }
if (cd "$HERE" && "$RUN/mut/bin" < /dev/null) > /dev/null 2>&1; then echo "FAIL mutation: wrong expectation was accepted"; exit 1; fi
echo "ok mutation rejected"
# revision 2.1 and 2.2 recovery rows, queries and the inode link table
BUILD_RIGOR "$HERE/check_rows.vtra" "$RUN/check_rows" || { echo "run.sh: rows build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_rows" < /dev/null) > "$RUN/rows.out"; ST=$?
grep -v '^ok ' "$RUN/rows.out"
[ "$ST" -eq 0 ] || { echo "run.sh: rows failed"; exit 1; }
echo "check_rows ok: $(grep -c '^ok ' "$RUN/rows.out") checks"
mkdir "$RUN/mutr" && sed 's/"0203000209020302010401010100"/"0203000209020302010401010101"/' "$HERE/check_rows.vtra" > "$RUN/mutr/check_rows.vtra"
BUILD_RIGOR "$RUN/mutr/check_rows.vtra" "$RUN/mutr/bin" || { echo "run.sh: rows mutant build failed"; exit 1; }
if (cd "$HERE" && "$RUN/mutr/bin" < /dev/null) > /dev/null 2>&1; then echo "FAIL rows mutant passed"; exit 1; fi
echo "ok rows mutant rejected"
# the inode format: streaming emitter, writer, reader, check 18 with every inode link rule, printer, layout script, strip, queries, refactoring primitives, worked examples, sweeps, mutants
BUILD_RIGOR "$HERE/check_inode.vtra" "$RUN/check_inode" || { echo "run.sh: inode build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_inode" < /dev/null) > "$RUN/inode.out"; ST=$?
grep -v '^ok ' "$RUN/inode.out"
[ "$ST" -eq 0 ] || { echo "run.sh: inode checks failed"; exit 1; }
echo "check_inode ok: $(grep -c '^ok ' "$RUN/inode.out") checks"
# the recompile check on the grown converter subset, RRES and the RMAP uid map
BUILD_RIGOR "$HERE/check_ext.vtra" "$RUN/check_ext" || { echo "run.sh: ext build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_ext" < /dev/null) > "$RUN/ext.out"; ST=$?
grep -v '^ok ' "$RUN/ext.out"
[ "$ST" -eq 0 ] || { echo "run.sh: ext checks failed"; exit 1; }
echo "check_ext ok: $(grep -c '^ok ' "$RUN/ext.out") checks"
# alternative source forms (RALT, RDER) and the recompile check of every alternative
BUILD_RIGOR "$HERE/check_alt.vtra" "$RUN/check_alt" || { echo "run.sh: alt build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_alt" < /dev/null) > "$RUN/alt.out"; ST=$?
grep -v '^ok ' "$RUN/alt.out"
[ "$ST" -eq 0 ] || { echo "run.sh: alt checks failed"; exit 1; }
echo "check_alt ok: $(grep -c '^ok ' "$RUN/alt.out") checks"
# instantiation provenance and the class descriptor table (RINS)
BUILD_RIGOR "$HERE/check_ins.vtra" "$RUN/check_ins" || { echo "run.sh: ins build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_ins" < /dev/null) > "$RUN/ins.out"; ST=$?
grep -v '^ok ' "$RUN/ins.out"
[ "$ST" -eq 0 ] || { echo "run.sh: ins checks failed"; exit 1; }
echo "check_ins ok: $(grep -c '^ok ' "$RUN/ins.out") checks"
# the function catalog on DCVBF modules (platform/dcvbf/catalog): identification, alternatives, derivative source
# the function index is a generated file (not tracked): build it from the CSV when absent
IDX=$VETRA/../docs/adv-math-calc/calculus/grad/derivatives-function-index.table
[ -f "$IDX" ] || sh "$VETRA/platform/vbf/function_catalog/cli/build_index.sh" -o "$IDX" 2>/dev/null || { echo "run.sh: index build failed"; exit 1; }
BUILD_RIGOR "$HERE/check_catalog.vtra" "$RUN/check_catalog" || { echo "run.sh: catalog build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_catalog" < /dev/null) > "$RUN/catalog.out"; ST=$?
grep -v '^ok ' "$RUN/catalog.out"
[ "$ST" -eq 0 ] || { echo "run.sh: catalog checks failed"; exit 1; }
echo "check_catalog ok: $(grep -c '^ok ' "$RUN/catalog.out") checks"
