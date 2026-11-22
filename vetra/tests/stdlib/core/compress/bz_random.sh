#!/bin/sh
# bz_random.sh : randomised bzip2 blocks, with the host bzip2 as the independent oracle. A stream with the randomised flag is made from a host stream:
#   X   random bytes without a run of four equal bytes (so the initial run length stage is the identity), the bytes the stream must decode to
#   S   X with bit 0 flipped at the positions of the randomisation of the reference (the table is the one of bzip_two/random_table.vtra, checked by bz_table.sh), per block
#   the host bzip2 compresses S; every block header of that stream is patched: the randomised flag is set and the block CRC replaced by the CRC of the X bytes of the
#   block (read from the host stream of that segment, which is an unrandomised stream of the same bytes); the combined CRC of the trailer is recomputed.
# Then the host bzip2 and the library decoder (bz_decode_tool.vtra) must both give back X byte for byte. Hostile streams: the flag set without the CRC patched
# (both must fail). Prints "bz_random: N cases, M failures". Environment: BOOT_COMPILER (required).
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
[ -x "${BOOT_COMPILER:-}" ] || { echo "bz_random.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
command -v bzip2 > /dev/null 2>&1 || { echo "SKIP(tool) bz_random: bzip2 missing"; exit 0; }
T=$(mktemp -d "${TMPDIR:-/tmp}/bzrandom.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$HERE/build_unit.sh" "$HERE/bz_decode_tool.vtra" "$T/dec" || { echo "bz_random: build failed"; exit 1; }
# the table from the committed .vtra file
sed -n '3,$p' "$HERE/../../../../std/core/compress/bzip_two/random_table.vtra" | sed 's/.*uint64:512\] compress_bz_rnums <- \[//' | tr -c '0-9' '\n' | grep . > "$T/rnums"
[ "$(wc -l < "$T/rnums")" -eq 512 ] || { echo "bz_random FAIL: table size"; exit 1; }
n=0; bad=0
# makex SEED N > file : random bytes without a run of four
makex() { awk -v seed="$1" -v n="$2" 'BEGIN { x = seed; a = -1; b = -2; c = -3
    for (i = 0; i < n; i++) { x = (x * 1664525 + 1013904223) % 4294967296; v = int(x / 16777216)
        if (v == a && v == b && v == c) v = (v + 1) % 256
        c = b; b = a; a = v; printf "%c", v } }' ; }
# maskit BLOCK < X > S : flips bit 0 where the reference randomisation of a block (state restarts every BLOCK bytes) says so
maskit() { od -An -v -tu1 -w1 | awk -v blk="$1" -v tbl="$T/rnums" 'BEGIN { while ((getline line < tbl) > 0) R[k++] = line } { i = NR - 1
        if (i % blk == 0) { rn = 0; rt = 0 }
        if (rn == 0) { rn = R[rt]; rt++; if (rt == 512) rt = 0 }
        rn--; v = $1; if (rn == 1) v = (v % 2 == 1) ? v - 1 : v + 1
        printf "%c", v }'; }
hasrun() { od -An -v -tu1 -w1 | awk 'BEGIN { c = 0 } { if ($1 == p) c++; else c = 1; p = $1; if (c >= 4) { print "run"; exit } }'; }
tohex() { od -An -v -tx1 | tr -d ' \n'; }
# patch HEXFILE CRCLIST : prints the patched stream as hex
patch() { awk -v crcs="$2" 'function h2b(h,  i, s) { s = ""; for (i = 1; i <= length(h); i++) s = s B[substr(h, i, 1)]; return s }
    function b2h(b,  i, s) { s = ""; for (i = 1; i <= length(b); i += 4) s = s H[substr(b, i, 4)]; return s }
    function rotl(v) { return (v * 2) % 4294967296 + int(v / 2147483648) }
    function bxor(a, b,  r, k, p) { r = 0; p = 1; for (k = 0; k < 32; k++) { if ((a % 2) != (b % 2)) r += p; a = int(a / 2); b = int(b / 2); p *= 2 } return r }
    function hex2num(h,  i, v) { v = 0; for (i = 1; i <= length(h); i++) v = v * 16 + index("0123456789abcdef", substr(h, i, 1)) - 1; return v }
    function num2bits(v,  i, s) { s = ""; for (i = 0; i < 32; i++) { s = (v % 2) s; v = int(v / 2) } return s }
    BEGIN { for (i = 0; i < 16; i++) { hx = substr("0123456789abcdef", i + 1, 1); b = ""; v = i; for (j = 0; j < 4; j++) { b = (v % 2) b; v = int(v / 2) } B[hx] = b; H[b] = hx }
        magic = "001100010100000101011001001001100101001101011001"; endm = "000101110111001001000101001110000101000010010000"
        nc = split(crcs, C, " ") }
    { bits = h2b($0); pos = 33; comb = 0
      for (k = 1; k <= nc; k++) {
        if (substr(bits, pos, 48) != magic) { print "ERR block " k " not found" > "/dev/stderr"; exit 1 }
        c = hex2num(C[k]); bits = substr(bits, 1, pos + 47) num2bits(c) "1" substr(bits, pos + 81)
        comb = bxor(rotl(comb), c)
        if (k < nc) { rest = substr(bits, pos + 82); i = index(rest, magic); if (i == 0) { print "ERR next block" > "/dev/stderr"; exit 1 } pos = pos + 81 + i }
        else { rest = substr(bits, pos + 82); i = index(rest, endm); if (i == 0) { print "ERR trailer" > "/dev/stderr"; exit 1 }
               tp = pos + 81 + i; bits = substr(bits, 1, tp + 47) num2bits(comb) substr(bits, tp + 80) }
      }
      print b2h(bits) }' "$1"; }
one() { # name seed n level
    name=$1; seed=$2; len=$3; lv=$4
    makex $seed $len > "$T/x"
    blk=$((100000 * lv - 19))
    maskit $blk < "$T/x" > "$T/s"
    if [ "$(hasrun < "$T/x")" = run ] || [ "$(hasrun < "$T/s")" = run ]; then echo "bz_random FAIL: $name data has a run of four"; bad=$((bad + 1)); n=$((n + 1)); return; fi
    bzip2 -$lv -c "$T/s" > "$T/s.bz2"
    crcs=""; off=0
    while [ "$off" -lt "$len" ]; do
        tail -c +$((off + 1)) "$T/x" | head -c $blk | bzip2 -$lv -c > "$T/seg.bz2"
        crcs="$crcs $(tail -c +11 "$T/seg.bz2" | head -c4 | od -An -tx1 | tr -d ' \n')"
        off=$((off + blk))
    done
    tohex < "$T/s.bz2" > "$T/h"
    patch "$T/h" "$crcs" > "$T/ph" || { echo "bz_random FAIL: $name patch"; bad=$((bad + 1)); n=$((n + 1)); return; }
    xxd -r -p "$T/ph" > "$T/r.bz2"
    n=$((n + 1))
    bzip2 -dc "$T/r.bz2" 2> /dev/null | cmp -s - "$T/x" || { echo "bz_random FAIL: $name host does not read back X"; bad=$((bad + 1)); return; }
    "$T/dec" < "$T/r.bz2" 2> /dev/null | cmp -s - "$T/x" || { echo "bz_random FAIL: $name library decoder"; bad=$((bad + 1)); }
    # hostile: the flag set but the CRC left alone: both readers must refuse (needs a flipped byte: the first one is at offset 617)
    [ "$len" -gt 700 ] || return
    n=$((n + 1))
    printf '%s' "$(tohex < "$T/s.bz2")" | awk '{ printf "%s%s%s", substr($0, 1, 28), substr("89abcdef01234567", index("0123456789abcdef", substr($0, 29, 1)), 1), substr($0, 30) }' | xxd -r -p > "$T/bad.bz2"
    "$T/dec" < "$T/bad.bz2" > /dev/null 2>&1 && { echo "bz_random FAIL: $name flag without CRC accepted"; bad=$((bad + 1)); }
    bzip2 -dc "$T/bad.bz2" > /dev/null 2>&1 && { echo "bz_random FAIL: $name host accepted flag without CRC"; bad=$((bad + 1)); }
}
one tiny_one 11 1 9
one tiny_five 12 5 9
one small 13 3000 9
one medium 14 100000 9
one blocks_two_exact 15 199962 1
one blocks_three 16 250000 1
one blocks_boundary_plus_one 17 99982 1
echo "bz_random: $n cases, $bad failures"
[ "$bad" -eq 0 ]
