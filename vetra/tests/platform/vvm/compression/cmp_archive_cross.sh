#!/bin/sh
# cmp_archive_cross.sh : the solid archive against system tools. Builds cmp_archive_dump, recreates its corpus on disk, and checks: file, directory and byte counts of the archive header equal what find, wc and du report; the master header magic, version and stream count by od; the archive is smaller than the corpus; and (reported, not gated by a threshold) the size next to `tar | zstd -19` and the sum of per file `zstd -19`. Prints one line per check and "cross: <n> checks, <f> failed". SKIP and exit 0 without zstd, tar, xxd or od. Not part of the default gate. Environment: BOOT_COMPILER.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
for t in zstd tar xxd od find wc; do command -v $t >/dev/null 2>&1 || { echo "cross: SKIP (no $t)"; exit 0; }; done
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "cross: no compiler"; exit 1; }
export BOOT_COMPILER
T=$(mktemp -d "${TMPDIR:-/tmp}/archivecross.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$HERE/build_unit.sh" "$HERE/cmp_archive_dump.vtra" "$T/dump" || { echo "cross: build failed"; exit 1; }
"$T/dump" > "$T/out" || { echo "cross: dump failed"; exit 1; }
n=0; f=0
chk() { n=$((n + 1)); if [ "$2" = "$3" ]; then echo "ok $1"; else echo "fail $1 (got $2 want $3)"; f=$((f + 1)); fi; }
mkdir "$T/corpus"
while IFS= read -r line; do
    tag=${line%% *}; rest=${line#* }
    case $tag in
    ENTRY)
        kind=${rest%% *}; rest=${rest#* }; mode=${rest%% *}; rest=${rest#* }; path=${rest%% *}; data=${rest#* }
        if [ "$kind" = 1 ]; then mkdir -p "$T/corpus/$path"; else mkdir -p "$T/corpus/$(dirname "$path")"; if [ "$data" = "-" ]; then : > "$T/corpus/$path"; else printf '%s' "$data" | xxd -r -p > "$T/corpus/$path"; fi; fi ;;
    ARCHIVE)
        asize=${rest%% *}; printf '%s' "${rest#* }" | xxd -r -p > "$T/archive" ;;
    ERROR) echo "cross: dump error $rest"; exit 1 ;;
    esac
done < "$T/out"
[ -f "$T/archive" ] || { echo "cross: no archive"; exit 1; }
nfiles=$(find "$T/corpus" -type f | wc -l | tr -d ' ')
ndirs=$(find "$T/corpus" -mindepth 1 -type d | wc -l | tr -d ' ')
bytes=$(find "$T/corpus" -type f -exec cat {} + | wc -c | tr -d ' ')
chk archive_file_length "$(wc -c < "$T/archive" | tr -d ' ')" "$asize"
chk magic_bytes "$(od -An -tx1 -N4 "$T/archive" | tr -d ' \n')" "5653415a"
chk version_and_stream_count "$(od -An -tu1 -j4 -N1 "$T/archive" | tr -d ' ')-$(od -An -tu1 -j7 -N1 "$T/archive" | tr -d ' ')" "1-4"
chk directory_count_with_root "$(od -An -tu4 -j8 -N4 "$T/archive" | tr -d ' ')" "$((ndirs + 1))"
chk file_count "$(od -An -tu4 -j12 -N4 "$T/archive" | tr -d ' ')" "$nfiles"
chk live_count "$(od -An -tu4 -j88 -N4 "$T/archive" | tr -d ' ')" "$nfiles"
chk total_bytes "$(od -An -tu8 -j72 -N8 "$T/archive" | tr -d ' ')" "$bytes"
[ "$asize" -lt "$bytes" ] && chk smaller_than_the_corpus 1 1 || chk smaller_than_the_corpus 0 1
solid=$(cd "$T/corpus" && tar --sort=name -cf - . 2>/dev/null | zstd -19 -q -c | wc -c | tr -d ' ')
each=0
for p in $(cd "$T/corpus" && find . -type f); do s=$(zstd -19 -q -c "$T/corpus/$p" | wc -c | tr -d ' '); each=$((each + s)); done
echo "info archive=$asize tar_zstd19=$solid per_file_zstd19=$each corpus=$bytes"
echo "cross: $n checks, $f failed"
[ "$f" = 0 ]
