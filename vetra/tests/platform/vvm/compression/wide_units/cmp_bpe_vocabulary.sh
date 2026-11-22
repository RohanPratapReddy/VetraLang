#!/bin/sh
# cmp_bpe_vocabulary.sh : checks the shipped docs vocabulary (data/docs_text.merges in wide_units, 32768 tokens) on held out docs (every seventh Markdown file of the repository starting at the third, never part of the training sample of train_vocabulary.sh; first 40000 bytes (the merge priority tokenizer rescans the sequence once per merge rank, so long texts are slow)). Checks: the file holds 32512 merges; the pair table opens (merge ids valid, no duplicate pair); the held out text tokenizes, the token list builds the vocabulary image, and decoding the ids gives the text back; the ratio is at least 3.5 bytes per token on held out prose; at least 1500 distinct tokens occur. Prints "vocab: <n> checks, <f> failed" and the measured ratio. Environment: BOOT_COMPILER.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
REPO=$(cd "$VETRA/.." && pwd)
F=$VETRA/platform/vvm/compression/wide_units/data/docs_text.merges
[ -f "$F" ] || { echo "vocab: no data file"; exit 1; }
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "vocab: no compiler"; exit 1; }
export BOOT_COMPILER
T=$(mktemp -d "${TMPDIR:-/tmp}/vocabcheck.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
n=0; f=0
chk() { n=$((n + 1)); if [ "$2" = "$3" ]; then echo "ok $1"; else echo "fail $1 (got $2 want $3)"; f=$((f + 1)); fi; }
sh "$HERE/build_unit.sh" "$HERE/check_vocabulary.vtra" "$T/check" || { echo "vocab: build failed"; exit 1; }
size=$(wc -c < "$F" | tr -d ' ')
chk merge_count "$((size / 8))" 32512
(cd "$REPO" && find docs -type f -name '*.md' | LC_ALL=C sort | awk 'NR % 7 == 3') > "$T/files"
(cd "$REPO" && while IFS= read -r p; do cat "$p"; done < "$T/files" | head -c 40000) > "$T/text"
(printf '\000\177\000\000' ; cat "$F"; cat "$T/text") > "$T/in"
"$T/check" < "$T/in" > "$T/out" 2>"$T/err"; rc=$?
chk run_status "$rc" 0
val() { awk -v k="$1" '$1 == k { print $2 }' "$T/out"; }
bytes=$(val bytes); tokens=$(val tokens)
chk text_bytes "$bytes" "$(wc -c < "$T/text" | tr -d ' ')"
chk image_builds "$(val image)" 1
chk round_trip_exact "$(val roundtrip)" 1
chk unit_is_two "$(val unit)" 2
ratio=$(awk -v b="$bytes" -v t="$tokens" 'BEGIN { printf "%.2f", b / t }')
ok=$(awk -v r="$ratio" 'BEGIN { print (r >= 3.5) ? 1 : 0 }')
chk ratio_at_least_three_and_a_half "$ok" 1
chk many_distinct_tokens "$(awk -v d="$(val distinct)" 'BEGIN { print (d >= 1500) ? 1 : 0 }')" 1
echo "info held out bytes=$bytes tokens=$tokens bytes_per_token=$ratio distinct=$(val distinct)"
echo "vocab: $n checks, $f failed"
[ "$f" = 0 ]
