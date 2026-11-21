#!/bin/sh
# cmp_match_cross.sh : validity of the compressing Zstandard writer against an independent decoder. Builds cmp_match_dump, runs it, and for every CASE checks the frame with the system zstd tool: `zstd -t` (integrity), `zstd -dc` output equal to the source, with the raw content dictionary (-D) where the case has one. Prints one line per case and "cross: <n> cases, <f> failed"; SKIP and exit 0 when the zstd tool or xxd is missing. Environment: BOOT_COMPILER (a ready compiler; else the toolchain script builds it).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
command -v zstd >/dev/null 2>&1 && command -v xxd >/dev/null 2>&1 || { echo "cross: SKIP (no zstd tool or xxd)"; exit 0; }
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support_runtime/toolchain.sh") || { echo "cross: no compiler"; exit 1; }
export BOOT_COMPILER
T=$(mktemp -d "${TMPDIR:-/tmp}/matchcross.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$HERE/build_unit.sh" "$HERE/cmp_match_dump.vtra" "$T/dump" || { echo "cross: build failed"; exit 1; }
"$T/dump" > "$T/out" || { echo "cross: dump failed"; exit 1; }
n=0; f=0; name=
while IFS= read -r line; do
    tag=${line%% *}; rest=${line#* }
    case $tag in
    CASE) name=$rest ;;
    SRC) printf '%s' "$rest" | xxd -r -p > "$T/src" ;;
    DCT) if [ "$rest" = "-" ]; then rm -f "$T/dct"; else printf '%s' "$rest" | xxd -r -p > "$T/dct"; fi ;;
    FRM)
        n=$((n + 1))
        ok=1
        if [ "$rest" = "error" ]; then ok=0; else printf '%s' "$rest" | xxd -r -p > "$T/frm"; fi
        if [ $ok = 1 ]; then
            if [ -f "$T/dct" ]; then
                zstd -q -t -D "$T/dct" "$T/frm" 2>/dev/null || ok=0
                zstd -q -d -c -D "$T/dct" "$T/frm" 2>/dev/null | cmp -s - "$T/src" || ok=0
            else
                zstd -q -t "$T/frm" 2>/dev/null || ok=0
                zstd -q -d -c "$T/frm" 2>/dev/null | cmp -s - "$T/src" || ok=0
            fi
        fi
        if [ $ok = 1 ]; then echo "ok $name"; else echo "FAIL $name"; f=$((f + 1)); fi ;;
    esac
done < "$T/out"
echo "cross: $n cases, $f failed"
[ "$f" -eq 0 ] && [ "$n" -gt 0 ]
