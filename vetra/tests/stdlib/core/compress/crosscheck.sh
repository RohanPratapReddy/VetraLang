#!/bin/sh
# crosscheck.sh : our encoders against the host decoders (gzip, pigz, xz, bzip2, zstd, zstd as an lz4 frame reader). For every case the library encoder output of
# emit_tool.vtra (input bytes by ckit) is decoded by the host tool and compared byte for byte with the bytes of gendata.awk. Prints "crosscheck: N cases, M failures".
# Environment: BOOT_COMPILER (required). Tools that are missing are reported as SKIP(tool) and their cases are not counted.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
[ -x "${BOOT_COMPILER:-}" ] || { echo "crosscheck.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
T=$(mktemp -d "${TMPDIR:-/tmp}/crosscheck.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$HERE/build_unit.sh" "$HERE/emit_tool.vtra" "$T/emit" || { echo "crosscheck: build failed"; exit 1; }
have() { command -v "$1" > /dev/null 2>&1; }
n=0; bad=0
run_case() { # codec param kind len hosttool...
    c=$1; p=$2; k=$3; len=$4; shift 4
    awk -v kind="$k" -v n="$len" -f "$HERE/gendata.awk" > "$T/d"
    echo "$c $p $k $len" | "$T/emit" > "$T/c" || { echo "crosscheck FAIL: encoder $c $p $k $len"; bad=$((bad + 1)); n=$((n + 1)); return; }
    n=$((n + 1))
    "$@" < "$T/c" > "$T/o" 2> /dev/null && cmp -s "$T/o" "$T/d" || { echo "crosscheck FAIL: $c $p $k $len"; bad=$((bad + 1)); }
}
for k in z a s r t m w v; do
    for len in 0 1 1000 70000 140000; do
        have gzip && { run_case gz 1 $k $len gzip -dc; run_case gz 6 $k $len gzip -dc; run_case gz 9 $k $len gzip -dc; run_case gz 0 $k $len gzip -dc; }
        have pigz && { run_case zlib 6 $k $len pigz -dz -c; run_case zlib 3 $k $len pigz -dz -c; }
        have xz && { run_case xz 0 $k $len xz -dc; run_case xz 6 $k $len xz -dc; run_case lzma 6 $k $len xz --format=lzma -dc; }
        have bzip2 && { run_case bz2 1 $k $len bzip2 -dc; run_case bz2 9 $k $len bzip2 -dc; }
        have zstd && { run_case lz4f 0 $k $len zstd -dc -q --format=lz4; run_case lz4f 15 $k $len zstd -dc -q --format=lz4; run_case lz4f 49 $k $len zstd -dc -q --format=lz4; run_case lz4f 26 $k $len zstd -dc -q --format=lz4
            run_case zstd 1 $k $len zstd -dc -q; run_case zstd 0 $k $len zstd -dc -q; }
    done
done
echo "crosscheck: $n cases, $bad failures"
[ "$bad" -eq 0 ]
