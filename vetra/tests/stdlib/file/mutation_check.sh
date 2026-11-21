#!/bin/sh
# mutation_check.sh : a deliberately wrong expectation must make the harness fail. For each listed case the expect file is copied
# with its first line damaged into a scratch suite; vtest.sh must fail on the damaged copy and pass on an exact copy.
# Needs BOOT_COMPILER (run.sh builds one when it is unset; this script does the same).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/mutcheck.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "mutation_check: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "mutation_check: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
CASES=${MUTATION_CASES:-"csv_tsv/csv_fuzz json_jsonl/json_fuzz json_jsonl/json_corpus archive_bundle/archive_writer excel/excel_diff media_formats/binfmt_diff"}
rc=0
for c in $CASES; do
    S=$RUN/suite_$(echo $c | tr / _); mkdir -p "$S/$(dirname $c)"
    cp "$HERE/$c.vtra" "$S/$c.vtra"
    cp "$HERE/$c.expect" "$S/$c.expect"
    sh "$VETRA/tests/tools/vtest.sh" "$S" "$c" > "$RUN/out_good" 2>&1 || { echo "FAIL $c: the exact expectation did not pass"; rc=1; continue; }
    awk 'NR==1{ n=length($0); if (n==0) { $0="x" } else { c=substr($0,n,1); $0=substr($0,1,n-1) (c=="0" ? "1" : "0") } } {print}' "$HERE/$c.expect" > "$S/$c.expect"
    if sh "$VETRA/tests/tools/vtest.sh" "$S" "$c" > "$RUN/out_bad" 2>&1; then echo "FAIL $c: a damaged expectation passed"; rc=1; else echo "ok mutation $c"; fi
done
exit $rc
