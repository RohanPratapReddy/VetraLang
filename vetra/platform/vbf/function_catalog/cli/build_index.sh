#!/bin/sh
# build_index.sh : build the function index file from the hex cells of columns 43 and 44 of a registry CSV (docs/platform/vbf/31). POSIX sh + awk + sort + sha256sum, no timestamps: the same CSV gives the same bytes.
# Usage: sh build_index.sh [-c CSV] [-o INDEX] [-b BUILD_MAIN] [-f FORMS]
#   -c  the registry CSV   (default: docs/adv-math-calc/calculus/grad/derivatives-unified.csv)
#   -o  the index file     (default: derivatives-function-index.table beside the CSV)
#   -f  keep the extracted cells (the input of identify_main tsv) in this file
#   -b  a built cli/build_main (default: built with the bootstrap compiler, BOOT_COMPILER or built from the committed seed; roots sc, vbf)
# Steps: extract_forms.awk (the converted cells) | build_main (module decode, canonical verify, semantic hashes) | assemble_index.awk | sort | footer digest.
# Statistics (rows, forms, distinct hashes, collisions) go to standard error.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
ROOT=$(cd "$VETRA/.." && pwd)
CSV=$ROOT/docs/adv-math-calc/calculus/grad/derivatives-unified.csv; OUT=; BM=; KEEP=
while getopts c:o:b:f: o; do case $o in c) CSV=$OPTARG ;; o) OUT=$OPTARG ;; b) BM=$OPTARG ;; f) KEEP=$OPTARG ;; *) echo "usage: build_index.sh [-c CSV] [-o INDEX] [-b BUILD_MAIN] [-f FORMS]" >&2; exit 2 ;; esac; done
[ -f "$CSV" ] || { echo "build_index.sh: no such file: $CSV" >&2; exit 2; }
[ -n "$OUT" ] || OUT=$(dirname "$CSV")/derivatives-function-index.table
export LC_ALL=C
W=$(mktemp -d "${TMPDIR:-/tmp}/fnindex.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT
trap 'exit 130' INT TERM
if [ -z "$BM" ]; then
    . "$HERE/build_tool.sh"
    BM=$W/build_main
    build_tool "$HERE/build_main.vtra" "$BM" "$W" || { echo "build_index.sh: build failed" >&2; exit 1; }
fi
awk -f "$HERE/extract_forms.awk" "$CSV" > "$W/forms.tsv" || { echo "build_index.sh: extract failed" >&2; exit 1; }
[ -z "$KEEP" ] || cp "$W/forms.tsv" "$KEEP"
"$BM" < "$W/forms.tsv" > "$W/hashes.txt" || { echo "build_index.sh: hash step failed" >&2; exit 1; }
cat "$W/forms.tsv" "$W/hashes.txt" | awk -v out="$W/part" -f "$HERE/assemble_index.awk" > "$W/counts" || exit 1
set -- $(grep '^COUNTS' "$W/counts")
sort "$W/part.h" > "$W/part.hs"; sort "$W/part.p" > "$W/part.ps"; sort "$W/part.d" > "$W/part.ds" 2>/dev/null || : > "$W/part.ds"
{ echo "VFIDX 1 7 $2 $3 $4"; cat "$W/part.hs" "$W/part.ps" "$W/part.ds"; } > "$W/body"
D=$(sha256sum "$W/body" | cut -d' ' -f1)
{ cat "$W/body"; echo "Z $D"; } > "$W/final"
cp "$W/final" "$OUT"
echo "index: $OUT $(wc -c < "$OUT") bytes" >&2
