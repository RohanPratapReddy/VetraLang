#!/bin/sh
# xz_filters.sh [--check|--write] : the xz filter and block tests from the host xz as the independent oracle.
#   fixtures   branch heavy data (filtdata.awk) compressed by the host xz with Delta, every branch converter, filter chains, several blocks and every check;
#              xz_filters.vtra decodes them and must print OK, the length and the CRC-32 (taken from the gzip trailer of the original bytes);
#              hostile block headers (unknown filter id, chain not ending in LZMA2, LZMA2 first, bad properties, truncated header) are built here with their CRC-32
#   crosscheck our writer (xz_filter_emit.vtra, filters and block sizes) is read back by the host xz and compared byte for byte; the host test mode (xz -t) too
#   --write    regenerate xz_filters.vtra and xz_filters.expect;  --check (default) compares them with the committed files and runs the crosscheck
# Environment: BOOT_COMPILER (required for the crosscheck). Prints "xz_filters: N cases, M failures".
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
MODE=${1:---check}
T=$(mktemp -d "${TMPDIR:-/tmp}/xzfilters.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
command -v xz > /dev/null 2>&1 || { echo "SKIP(tool) xz_filters: xz missing"; exit 0; }
hexle32() { od -An -tx1 | tr -d ' \n' | awk '{ print substr($0,7,2) substr($0,5,2) substr($0,3,2) substr($0,1,2) }'; }
tohex() { od -An -tx1 -v | tr -d ' \n'; }
crc32le() { xxd -r -p | gzip -n -c | tail -c8 | head -c4 | od -An -tx1 | tr -d ' \n'; }
data() { awk -v kind="$1" -v n="$2" -f "$HERE/filtdata.awk"; }
ROWS=$T/rows; EXP=$T/expect; : > "$ROWS"; : > "$EXP"
fixture() { # id kind n xzargs...
    id=$1; k=$2; n=$3; shift 3
    data "$k" "$n" > "$T/d"
    xz -c "$@" "$T/d" > "$T/x" || { echo "xz_filters: host xz failed for $id"; exit 1; }
    xz -dc "$T/x" | cmp -s - "$T/d" || { echo "xz_filters: host round trip failed for $id"; exit 1; }
    echo "$id|$(tohex < "$T/x")" >> "$ROWS"
    echo "$id OK $n $(crc32le_data < "$T/d")" >> "$EXP"
}
crc32le_data() { gzip -n -c | tail -c8 | head -c4 | hexle32; }
for d in 1 2 4 7 256; do fixture "delta_$d" delta 3000 --check=crc32 --delta=dist=$d --lzma2=preset=6; done
fixture x86 x86 3000 --check=crc32 --x86 --lzma2=preset=6
fixture x86_start x86 3000 --check=crc32 --x86=start=16 --lzma2=preset=6
fixture ppc ppc 3000 --check=crc32 --powerpc --lzma2=preset=6
fixture ia64 ia64 3000 --check=crc32 --ia64 --lzma2=preset=6
fixture arm arm 3000 --check=crc32 --arm --lzma2=preset=6
fixture arm_start arm 3000 --check=crc32 --arm=start=4096 --lzma2=preset=6
fixture thumb thumb 3000 --check=crc32 --armthumb --lzma2=preset=6
fixture sparc sparc 3000 --check=crc32 --sparc --lzma2=preset=6
fixture arm64 arm64 3000 --check=crc32 --arm64 --lzma2=preset=6
fixture riscv riscv 3000 --check=crc32 --riscv --lzma2=preset=6
fixture chain_three x86 3000 --check=crc64 --delta=dist=2 --x86 --lzma2=preset=3
fixture chain_four x86 3000 --check=sha256 --delta=dist=1 --delta=dist=3 --x86 --lzma2=preset=1
fixture blocks_delta delta 3000 --check=crc64 --delta=dist=2 --lzma2=preset=6 --block-size=1000
fixture blocks_x86 x86 3000 --check=sha256 --x86 --lzma2=preset=6 --block-size=700
fixture blocks_plain x86 3000 --check=none --lzma2=preset=6 --block-size=1024
fixture blocks_arm64 arm64 3000 --check=crc32 --arm64 --lzma2=preset=0 --block-size=999
# hostile headers: stream header (check crc32), a block header made from the filter bytes, junk body
SH=fd377a585a0000016922de36
blockhdr() { # nf filterbytes-hex
    f=$2; len=$(( 2 + ${#f} / 2 )); total=$(( (len + 4 + 3) / 4 * 4 )); sz=$(( total / 4 - 1 ))
    padn=$(( total - 4 - len )); pad=$(printf '%*s' $((padn * 2)) '' | tr ' ' 0)
    h=$(printf '%02x%02x%s%s' $sz $(( $1 - 1 )) "$f" "$pad")
    echo "$h$(printf '%s' "$h" | crc32le)"
}
hostile() { # id status nf filterbytes
    echo "$1|$SH$(blockhdr "$3" "$4")0100000000000000" >> "$ROWS"
    echo "$1 $2 0 00000000" >> "$EXP"
}
L=210116
hostile h_unknown_filter ERR_COMP_UNSUPPORTED_ARCHIVE_METHOD 2 "5500$L"
hostile h_unknown_filter_id_twelve ERR_COMP_UNSUPPORTED_ARCHIVE_METHOD 2 "0c00$L"
hostile h_unknown_filter_last ERR_COMP_UNSUPPORTED_ARCHIVE_METHOD 1 "5500"
hostile h_delta_last ERR_COMP_CORRUPT_HEADER_OR_MAGIC 1 "030100"
hostile h_lzma2_first ERR_COMP_CORRUPT_HEADER_OR_MAGIC 2 "${L}030100"
hostile h_lzma2_twice ERR_COMP_CORRUPT_HEADER_OR_MAGIC 2 "$L$L"
hostile h_four_lzma2_not_last ERR_COMP_CORRUPT_HEADER_OR_MAGIC 4 "030100030100${L}030100"
hostile h_delta_props_size ERR_COMP_CORRUPT_HEADER_OR_MAGIC 2 "03020000$L"
hostile h_branch_props_size ERR_COMP_CORRUPT_HEADER_OR_MAGIC 2 "040100$L"
hostile h_arm_misaligned_start ERR_COMP_CORRUPT_HEADER_OR_MAGIC 2 "070402000000$L"
hostile h_truncated_props ERR_COMP_CORRUPT_HEADER_OR_MAGIC 2 "0710$L"
hostile h_dictionary_byte_high ERR_COMP_CORRUPT_HEADER_OR_MAGIC 1 "210129"
hostile h_lzma2_props_size ERR_COMP_CORRUPT_HEADER_OR_MAGIC 1 "21020016"
# the unit
{
    echo '$lang: 1;'
    echo '# xz_filters : decodes xz streams made by the host xz with Delta, branch converters, filter chains and several blocks, and hostile block headers; generated by xz_filters.sh, do not edit.'
    echo '$import: $ck::ckit;'
    echo '$import: $sc::compress::lzma::xz;'
    echo '$import: $sc::compress::lzma::decoder;'
    echo '$buf[uint8:16384] vin;'
    echo '$buf[uint8:16384] vout;'
    echo '$static: CompLzma vlz;'
    echo '$fn:"row"(str id, str hex) {'
    echo '    $var: uint64 n <- ck_unhex(hex, vin[0:16384]);'
    echo '    $var: uint64 ol <- 0;'
    echo '    $var: int64 st <- compress_xz_decompress(&vlz, vin[0:n], vout[0:16384], 0, 0, &ol);'
    echo '    ck_report(id, st, vout[0:ol]);'
    echo '    $ret;'
    echo '}'
    echo '$fn:"main"() -> int64 {'
    echo '    tk_init();'
    while IFS='|' read -r id hex; do echo "    row(\"$id\", \"$hex\");"; done < "$ROWS"
    echo '    $ret tk_finish();'
    echo '}'
} > "$T/xz_filters.vtra"
cp "$EXP" "$T/xz_filters.expect"
bad=0; n=$(wc -l < "$ROWS")
if [ "$MODE" = "--write" ]; then
    cp "$T/xz_filters.vtra" "$HERE/xz_filters.vtra"; cp "$T/xz_filters.expect" "$HERE/xz_filters.expect"
else
    cmp -s "$T/xz_filters.vtra" "$HERE/xz_filters.vtra" && cmp -s "$T/xz_filters.expect" "$HERE/xz_filters.expect" || { echo "xz_filters FAIL: committed fixtures differ from the regenerated ones"; bad=$((bad + 1)); }
fi
# crosscheck: our writer against the host reader
if [ -x "${BOOT_COMPILER:-}" ]; then
    sh "$HERE/build_unit.sh" "$HERE/xz_filter_emit.vtra" "$T/emit" || { echo "xz_filters: emit build failed"; exit 1; }
    emit_case() { # kind n fid fprop block preset check hostargs...
        k=$1; len=$2; fid=$3; fp=$4; bl=$5; pr=$6; ck=$7; shift 7
        data "$k" "$len" > "$T/in"
        { echo "$fid $fp $bl $pr $ck"; cat "$T/in"; } | "$T/emit" > "$T/c" || { echo "xz_filters FAIL: writer $k $len $fid $fp $bl"; bad=$((bad + 1)); n=$((n + 1)); return; }
        n=$((n + 1))
        xz -t "$T/c" 2> /dev/null && xz "$@" -dc < "$T/c" 2> /dev/null | cmp -s - "$T/in" || { echo "xz_filters FAIL: host read of $k $len $fid $fp $bl"; bad=$((bad + 1)); }
    }
    for len in 0 1 5 16 17 1000 3000 12000; do
        for ck in 0 1 4 10; do
            emit_case x86 $len 0 0 0 6 $ck
            emit_case x86 $len 0 0 500 3 $ck
            emit_case x86 $len 4 0 0 6 $ck
            emit_case x86 $len 4 16 700 6 $ck
            emit_case delta $len 3 1 0 6 $ck
            emit_case delta $len 3 2 1000 6 $ck
            emit_case delta $len 3 256 0 1 $ck
            emit_case arm $len 7 0 0 6 $ck
            emit_case arm $len 7 4096 999 6 $ck
            emit_case thumb $len 8 0 0 6 $ck
            emit_case ppc $len 5 0 777 6 $ck
            emit_case ia64 $len 6 0 0 6 $ck
            emit_case sparc $len 9 0 0 6 $ck
            emit_case arm64 $len 10 0 1500 2 $ck
        done
    done
fi
echo "xz_filters: $n cases, $bad failures"
[ "$bad" -eq 0 ]
