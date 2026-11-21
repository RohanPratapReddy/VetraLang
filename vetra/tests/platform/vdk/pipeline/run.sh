#!/bin/sh
# run.sh : tests of platform/vdk/pipeline. Environment: BOOT_COMPILER (built from the committed unit when unset). Needs the generated dictionary.table of x86_64_linux_gnu (skipped when absent).
#   1 the chain driver builds; 2 each case program goes through the chain, runs, and equals the same program compiled by the bootstrap compiler (status and output);
#   3 an import closure is flattened and compiled; 4 a refused construct exits 1 with the registered code; 5 two builds are byte identical; 6 the blockers tool names the refused function.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
P=$VETRA/platform/vdk/pipeline
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/pipetest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
passes=0; fails=0
ok() { passes=$((passes+1)); echo "ok $1"; }
bad() { fails=$((fails+1)); echo "FAIL $1"; }
if [ ! -f "$VETRA/platform/vdk/dictionary/x86_64/linux/gnu/dictionary.table" ]; then echo "skip all: no generated dictionary.table"; exit 0; fi
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim" | tail -n 1) || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot; export BOOT_COMPILER
fi
if sh "$HERE/build_unit.sh" "$P/build_main.vtra" "$RUN/driver"; then ok "driver builds"; else bad "driver builds"; exit 1; fi
VDK_PIPELINE_BIN=$RUN/driver; export VDK_PIPELINE_BIN
runit() { ( timeout 10 "$1" < /dev/null > "$2" 2>&1; echo $? >> "$2" ) 2>/dev/null; }
for f in "$HERE"/cases/hello_status.vtra "$HERE"/cases/recursion_loop.vtra "$HERE"/cases/with_import/main.vtra; do
    n=$(basename "$f" .vtra); [ "$n" = main ] && n=import_closure
    if sh "$P/vdk_pipeline_build.sh" "$f" "$RUN/a.elf" 2> "$RUN/err"; then
        sh "$VETRA/tests/tools/boot_vpi.sh" "$f" -o "$RUN/ref.elf" --arena-mb 64 > /dev/null 2>&1
        runit "$RUN/a.elf" "$RUN/a.out"
        [ -x "$RUN/ref.elf" ] || { bad "case $n: no reference build"; continue; }
        runit "$RUN/ref.elf" "$RUN/r.out"
        if cmp -s "$RUN/a.out" "$RUN/r.out"; then ok "case $n equals the bootstrap compiler"; else bad "case $n differs: $(tr '\n' ' ' < "$RUN/a.out") vs $(tr '\n' ' ' < "$RUN/r.out")"; fi
        rm -f "$RUN/ref.elf"
    else bad "case $n refused: $(cat "$RUN/err")"; fi
done
sh "$P/vdk_pipeline_build.sh" "$HERE/cases/refused_assert.vtra" "$RUN/x.elf" 2> "$RUN/err"; rc=$?
if [ "$rc" -eq 1 ] && [ "$(cut -d' ' -f1,2 "$RUN/err")" = "err 9350" ] && [ ! -f "$RUN/x.elf" ]; then ok "refusal exit 1 code 9350"; else bad "refusal: rc $rc $(cat "$RUN/err")"; fi
sh "$P/vdk_pipeline_build.sh" "$HERE/cases/recursion_loop.vtra" "$RUN/b.elf" 2> /dev/null
sh "$P/vdk_pipeline_build.sh" "$HERE/cases/recursion_loop.vtra" "$RUN/c.elf" 2> /dev/null
if cmp -s "$RUN/b.elf" "$RUN/c.elf"; then ok "two builds are identical"; else bad "determinism"; fi
sh "$P/vdk_pipeline_blockers.sh" "$HERE/cases/refused_assert.vtra" > "$RUN/blk" 2>&1
if grep -q '^main|statement not in the converted subset' "$RUN/blk"; then ok "blockers names the function"; else bad "blockers: $(head -n 3 "$RUN/blk")"; fi
echo "pipeline tests: $passes passed, $fails failed"
[ "$fails" -eq 0 ]
