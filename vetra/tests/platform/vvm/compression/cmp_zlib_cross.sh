#!/bin/sh
# cmp_zlib_cross.sh : cross check of the zlib port (container_unpack/zlib_exact) against zlib itself, through git: a loose object of git is the zlib stream (compress2 at core.compression) of "blob <len>" NUL content. The dump unit prints the inputs and the sha256 and length of the zlib stream the port makes at every level 0..9 (default strategy, memLevel 8, 32 KiB window); this script stores the same inputs with `git hash-object -w` under every compression level and compares the object files byte for byte (by digest and length). Level 0 is not compared: the stored block sizes of zlib depend on the output buffer chunks of the caller (git uses 4096, Python 16384), the port writes blocks of 65535 bytes as compress2 with one large buffer. Exit 0 only when all 72 cases (levels 1..9, eight inputs) agree. Skipped (exit 0, message) when git or xxd is missing. Environment: BOOT_COMPILER, TMPDIR.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
command -v git > /dev/null 2>&1 && command -v xxd > /dev/null 2>&1 || { echo "zlib cross: skipped (git or xxd missing)"; exit 0; }
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "zlib cross: no compiler"; exit 1; }
export BOOT_COMPILER
T=$(mktemp -d "${TMPDIR:-/tmp}/zlibcross.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$HERE/build_unit.sh" "$HERE/cmp_zlib_dump.vtra" "$T/dump.bin" > "$T/build.log" 2>&1 || { echo "zlib cross: build failed"; cat "$T/build.log"; exit 1; }
"$T/dump.bin" > "$T/dump.out" 2> "$T/dump.err" || { echo "zlib cross: dump run failed"; cat "$T/dump.err"; exit 1; }
git init -q "$T/repo" > /dev/null 2>&1 || { echo "zlib cross: git init failed"; exit 1; }
good=0; bad=0
while read -r tag a b c d; do
    case $tag in
        input) printf '%s' "$b" | xxd -r -p > "$T/in.$a" ;;
        zlib)
            [ "$b" = 0 ] && continue
            rm -rf "$T/repo/.git/objects"; mkdir -p "$T/repo/.git/objects/pack" "$T/repo/.git/objects/info"
            oid=$(git -C "$T/repo" -c core.compression="$b" -c core.looseCompression="$b" hash-object -w --stdin < "$T/in.$a")
            f="$T/repo/.git/objects/$(echo "$oid" | cut -c1-2)/$(echo "$oid" | cut -c3-)"
            len=$(wc -c < "$f"); sum=$(sha256sum < "$f" | cut -d' ' -f1)
            if [ "$len" = "$c" ] && [ "$sum" = "$d" ]; then good=$((good + 1)); else bad=$((bad + 1)); echo "zlib cross: input $a level $b differs (port $c bytes, zlib $len bytes)"; fi ;;
        error) bad=$((bad + 1)); echo "zlib cross: port error input $a level $b" ;;
    esac
done < "$T/dump.out"
echo "zlib cross: $good cases equal, $bad differ"
[ "$bad" -eq 0 ] && [ "$good" -eq 72 ]
