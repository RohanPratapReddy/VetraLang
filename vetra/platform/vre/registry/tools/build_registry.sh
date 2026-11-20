#!/bin/sh
# build_registry.sh : regenerate err.vrg and the registry table of the conventions document (POSIX sh + awk).
# Usage: sh build_registry.sh [-r VETRA] [-d DOC] [-o FILE] [-w] [-s SEED]
#   -r  the vetra directory to scan   (default: the one that holds this tools directory)
#   -d  the conventions document      (default: ../docs/conventions/error-handling-and-diagnostics.md next to the vetra directory)
#   -o  the registry file to write    (default: platform/vre/registry/err.vrg of the vetra directory)
#   -w  also rewrite the text between the markers "err.vrg table: begin" and "err.vrg table: end" of the document
#   -s  keep the assigned seed text in this file (default: a scratch file)
# Pipeline: extract_errors.sh | assign_errors.awk | registry_tool build. A collision stops the run with the list printed by assign_errors.awk (status 3).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
DOC=; OUT=; WRITE=0; SEED=
while getopts r:d:o:ws: o; do case $o in r) VETRA=$OPTARG ;; d) DOC=$OPTARG ;; o) OUT=$OPTARG ;; w) WRITE=1 ;; s) SEED=$OPTARG ;; *) echo "usage: build_registry.sh [-r VETRA] [-d DOC] [-o FILE] [-w] [-s SEED]" >&2; exit 2 ;; esac; done
[ -n "$DOC" ] || DOC=$VETRA/../docs/conventions/error-handling-and-diagnostics.md
[ -n "$OUT" ] || OUT=$VETRA/platform/vre/registry/err.vrg
export LC_ALL=C
. "$HERE/registry_common.sh"
sh "$HERE/extract_errors.sh" -r "$VETRA" -d "$DOC" > "$WORK/raw" || exit 2
awk -f "$HERE/assign_errors.awk" "$WORK/raw" > "$WORK/seed" || exit 3
[ -z "$SEED" ] || cp "$WORK/seed" "$SEED"
"$REGISTRY_TOOL" build "$WORK/seed" "$WORK/out.vrg" || exit 1
"$REGISTRY_TOOL" verify "$WORK/out.vrg" > /dev/null || { echo "build_registry: the new file fails verification" >&2; exit 1; }
cp "$WORK/out.vrg" "$OUT"
if [ "$WRITE" -eq 1 ]; then
    "$REGISTRY_TOOL" doctable "$OUT" > "$WORK/table" || exit 1
    awk -v tf="$WORK/table" '
        /<!-- err\.vrg table: begin -->/ { print; while ((getline l < tf) > 0) print l; skip = 1; next }
        /<!-- err\.vrg table: end -->/ { skip = 0 }
        !skip { print }' "$DOC" > "$WORK/doc" && cp "$WORK/doc" "$DOC"
fi
echo "build_registry: wrote $OUT"
