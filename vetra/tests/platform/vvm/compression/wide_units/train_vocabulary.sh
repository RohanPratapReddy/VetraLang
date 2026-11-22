#!/bin/sh
# train_vocabulary.sh [OUT] [VOCAB] : trains the shipped docs vocabulary (default 32768 tokens) with the incremental trainer of wide_units over a deterministic sample of the repository docs (every seventh Markdown file in byte order of the path, first 4000000 bytes) and writes the merge list (8 bytes per merge, left u32 and right u32 little endian) to OUT (default: the data file next to the module). Prints the corpus size, merge count and time. The held out files for the check (cmp_bpe_vocabulary.sh) are every seventh file starting at the third, so they never overlap the training sample. Environment: BOOT_COMPILER (else the cached toolchain). Not part of the gate (minutes of run time).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
REPO=$(cd "$VETRA/.." && pwd)
OUT=${1:-$VETRA/platform/vvm/compression/wide_units/data/docs_text.merges}
VOCAB=${2:-32768}
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "no compiler"; exit 1; }
export BOOT_COMPILER
T=$(mktemp -d "${TMPDIR:-/tmp}/trainvocab.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$HERE/build_unit.sh" "$HERE/train_vocabulary.vtra" "$T/train" || { echo "build failed"; exit 1; }
(cd "$REPO" && find docs -type f -name '*.md' | LC_ALL=C sort | awk 'NR % 7 == 1') > "$T/files"
(printf '%s\n' "$VOCAB"; cd "$REPO" && while IFS= read -r f; do cat "$f"; done < "$T/files" | head -c 4000000) > "$T/in"
echo "corpus bytes: $(($(wc -c < "$T/in") - ${#VOCAB} - 1)) from $(wc -l < "$T/files") files"
start=$(date +%s)
"$T/train" < "$T/in" > "$T/out" || { echo "training failed"; exit 1; }
echo "merges: $(($(wc -c < "$T/out") / 8)) seconds: $(($(date +%s) - start))"
cp "$T/out" "$OUT"
