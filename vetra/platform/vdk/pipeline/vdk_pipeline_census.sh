#!/bin/sh
# vdk_pipeline_census.sh [-j JOBS] [-o DIR] : which files of the compiler itself the chain compiles. Sets: compiler parts (compiler/parts, nested), front end packages (frontend/**), VBF packages (platform/vbf/**),
# and the whole compiler unit (compiler/unit/compiler.vtra). Each file goes through vdk_pipeline_build.sh (its import closure as one program). Outputs (stdout): one line per file
# "set|file|front|lower|reason" (front/lower: ok, err, skip), then per set totals and the ranked reasons. For a file that builds and has a main, the executable is run without input and
# compared with the same program compiled by the bootstrap compiler (status and standard output): column run: same, differ, skip.
# Environment: BOOT_COMPILER (required), VDK_PIPELINE_BIN (optional prebuilt driver). With -o DIR the products stay there.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
JOBS=4; OUT=
while getopts j:o: o; do case $o in j) JOBS=$OPTARG ;; o) OUT=$OPTARG ;; *) echo "usage: vdk_pipeline_census.sh [-j JOBS] [-o DIR]" >&2; exit 64 ;; esac; done
[ -x "${BOOT_COMPILER:-}" ] || { echo "vdk_pipeline_census.sh: BOOT_COMPILER is not executable" >&2; exit 64; }
export LC_ALL=C
if [ -z "$OUT" ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/vdkcensus.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; else mkdir -p "$OUT"; fi
BIN=${VDK_PIPELINE_BIN:-$OUT/driver}
if [ ! -x "$BIN" ]; then
    sh "$VETRA/tests/tools/boot_vpi.sh" "$HERE/build_main.vtra" -o "$BIN" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" \
        --root bt="$VETRA/platform/vdk/lib" --root fe="$VETRA/platform/vdk/frontend" --root vdk="$VETRA/platform/vdk" || { echo "census: driver build failed" >&2; exit 2; }
fi
export VDK_PIPELINE_BIN=$BIN HERE VETRA OUT
{ find "$VETRA/platform/vdk/compiler/parts" -name '*.vtra' ! -name vpi.vtra | sort | while read -r f; do echo "compiler_parts $f"; done
  find "$VETRA/platform/vdk/frontend" -name '*.vtra' | sort | while read -r f; do echo "frontend $f"; done
  find "$VETRA/platform/vbf" -name '*.vtra' | sort | while read -r f; do echo "vbf $f"; done
  echo "compiler_unit $VETRA/platform/vdk/compiler/unit/compiler.vtra"; } > "$OUT/list"
xargs -P "$JOBS" -L 1 sh "$HERE/census_one.sh" < "$OUT/list" > "$OUT/result.raw"
sort "$OUT/result.raw"
echo "---"
awk -F'|' '{ n[$1]++; if ($3 == "ok") fo[$1]++; if ($4 == "ok") lo[$1]++; if ($5 == "same") sm[$1]++; if ($5 == "differ") df[$1]++ }
    END { for (s in n) printf "total %s: files %d, front end ok %d, lowered %d, run same %d, run differ %d\n", s, n[s], fo[s], lo[s], sm[s], df[s] }' "$OUT/result.raw" | sort
echo "ranked reasons (front end and lowering refusals):"
awk -F'|' '$6 != "-" { r = $6; sub(/^line [0-9]+: /, "", r); print r }' "$OUT/result.raw" | sort | uniq -c | sort -rn | head -40
