#!/bin/sh
# gen/switch.sh : the generated cases of the switch category (label tables and value sweeps). Single source of truth of the files
# cases/switch/generated_*.vtra and their .out: every expected value is computed here by awk from the table definition, never by a compiler.
# (The files sit next to the hand cases with the prefix generated_ because run.sh scans one directory per category.)
# Usage: sh switch.sh                    writes the files
#        REGEN_CHECK=1 sh switch.sh      writes into a scratch directory and fails when the committed files differ
HERE=$(cd "$(dirname "$0")/.." && pwd)
export LC_ALL=C
OUT=$HERE/cases/switch
if [ -n "${REGEN_CHECK:-}" ]; then
    OUT=$(mktemp -d "${TMPDIR:-/tmp}/genswitch.XXXXXX") || exit 99
    trap 'rm -rf "$OUT"' EXIT
fi
[ -n "${REGEN_CHECK:-}" ] || rm -f "$OUT"/generated_*.vtra "$OUT"/generated_*.out

HELPER='$buf[uint8:32] numbuf;
$fn:"put_i64"(int64 v) -> int64 {
    $var: int64 i <- 31;
    $var: int64 neg <- 0;
    $var: int64 q <- 0;
    $var: int64 r <- 0;
    $if (v == 0) {
        store_u8(numbuf + 31, 48);
        $ret $sys_write(1, numbuf + 31, 1);
    }
    $if (v < 0) { neg <- 1; }
    $while (v != 0) {
        q <- v // 10;
        r <- v - q * 10;
        $if (neg == 1) {
            $if (r != 0) { q <- q + 1; r <- r - 10; }
            r <- 0 - r;
        }
        store_u8(numbuf + i, 48 + r);
        i <- i - 1;
        v <- q;
    }
    $if (neg == 1) { store_u8(numbuf + i, 45); i <- i - 1; }
    $ret $sys_write(1, numbuf + i + 1, 31 - i);
}
$fn:"put_nl"() -> int64 {
    $ret $sys_write(1, "\n", 1);
}'

# emit NAME PARAMTYPE ARMS_AWK_PROGRAM SWEEP_FIRST SWEEP_LAST SWEEP_EXPR EXPECT_AWK [DRIVER]
#   ARMS_AWK_PROGRAM : awk BEGIN block printing the $case arms (and the else arm) of the switch inside pick(v)
#   SWEEP_EXPR       : text of the argument expression of pick, written with the loop variable j
#   EXPECT_AWK       : awk expression of j that gives the expected result
#   DRIVER           : while (default) or for
emit() {
    name=$1; ptype=$2; arms=$3; first=$4; last=$5; sweep=$6; expect=$7; driver=${8:-while}
    f=$OUT/generated_$name.vtra
    {
        printf '%s\n' "$HELPER"
        printf '$fn:"pick"(%s v) -> int64 {\n    $switch (v) {\n' "$ptype"
        awk "BEGIN { $arms }"
        printf '    }\n    $ret 0 - 2;\n}\n\n$fn:"main"() -> int64 {\n'
        if [ "$driver" = for ]; then
            printf '    $for (j in %s..=%s) {\n        put_i64(pick(%s)); put_nl();\n    }\n' "$first" "$last" "$sweep"
        else
            printf '    $var: int64 j <- %s;\n    $while (j <= %s) {\n        put_i64(pick(%s)); put_nl();\n        j <- j + 1;\n    }\n' "$first" "$last" "$sweep"
        fi
        printf '    $ret 0;\n}\n'
    } > "$f"
    awk "BEGIN { for (j = $first; j <= $last; j++) print ($expect) }" > "$OUT/generated_$name.out"
}

# dense table: label k gives 3k + 1, everything else minus one
emit table_dense_three_hundred int64 '
    for (k = 0; k < 300; k++) printf "        $case %d: {\n            $ret %d;\n        }\n", k, 3 * k + 1
    printf "        else: {\n            $ret 0 - 1;\n        }\n"' -2 301 j '(j >= 0 && j < 300) ? 3 * j + 1 : -1'

# sparse table: label 7k gives k + 1000, no else arm (the function falls to its last return, minus two)
emit table_sparse_multiples_of_seven_three_hundred int64 '
    for (k = 0; k < 300; k++) printf "        $case %d: {\n            $ret %d;\n        }\n", 7 * k, k + 1000' -3 2105 j '(j >= 0 && j % 7 == 0 && j / 7 < 300) ? j / 7 + 1000 : -2'

# range table: arm k covers 10k .. 10k + 4
emit table_ranges_three_hundred int64 '
    for (k = 0; k < 300; k++) printf "        $case %d..%d: {\n            $ret %d;\n        }\n", 10 * k, 10 * k + 4, k
    printf "        else: {\n            $ret 0 - 1;\n        }\n"' 0 3005 j '(j % 10 <= 4 && j / 10 < 300) ? int(j / 10) : -1'

# negative labels: label minus (3k + 1) gives k
emit table_negative_labels_three_hundred int64 '
    for (k = 0; k < 300; k++) printf "        $case %d: {\n            $ret %d;\n        }\n", -(3 * k + 1), k
    printf "        else: {\n            $ret 0 - 1;\n        }\n"' -905 5 j '(j < 0 && (-j - 1) % 3 == 0 && (-j - 1) / 3 < 300) ? (-j - 1) / 3 : -1'

# unsigned table at the top of the range: label 0xFFFFFFFFFFFFFFFF - 5k gives k; the sweep value is that top minus j
emit table_uint64_top_of_range_three_hundred uint64 '
    for (k = 0; k < 300; k++) printf "        $case 0xFFFFFFFFFFFF%04X: {\n            $ret %d;\n        }\n", 65535 - 5 * k, k
    printf "        else: {\n            $ret 0 - 1;\n        }\n"' 0 1600 '0xFFFFFFFFFFFFFFFF - j' '(j % 5 == 0 && j / 5 < 300) ? j / 5 : -1'

# arms with three labels each: 4a, 4a + 1 and 400 + a give a + 1
emit table_three_labels_per_arm_hundred_arms int64 '
    for (a = 0; a < 100; a++) printf "        $case %d, %d, %d: {\n            $ret %d;\n        }\n", 4 * a, 4 * a + 1, 400 + a, a + 1' 0 520 j '(j < 400 && j % 4 <= 1) ? int(j / 4) + 1 : ((j >= 400 && j < 500) ? j - 400 + 1 : -2)'

# labels beyond a sign-extended 32-bit immediate: 5000000000 + 7k gives k, the sweep starts three below the first label
emit table_wide_labels_three_hundred int64 '
    for (k = 0; k < 300; k++) printf "        $case %d: {\n            $ret %d;\n        }\n", 5000000000 + 7 * k, k
    printf "        else: {\n            $ret 0 - 1;\n        }\n"' 0 2150 '5000000000 - 3 + j' '((j - 3) >= 0 && (j - 3) % 7 == 0 && (j - 3) / 7 < 300) ? (j - 3) / 7 : -1'

# one thousand dense labels
emit table_dense_thousand int64 '
    for (k = 0; k < 1000; k++) printf "        $case %d: {\n            $ret %d;\n        }\n", k, (k * 37 + 11) % 251
    printf "        else: {\n            $ret 0 - 1;\n        }\n"' 0 1010 j '(j < 1000) ? (j * 37 + 11) % 251 : -1'

# ranges across zero: arm k covers -150 + 10k .. -150 + 10k + 4 (k = 0 .. 29)
emit table_ranges_across_zero_thirty int64 '
    for (k = 0; k < 30; k++) printf "        $case %d..%d: {\n            $ret %d;\n        }\n", -150 + 10 * k, -150 + 10 * k + 4, k
    printf "        else: {\n            $ret 0 - 1;\n        }\n"' -160 160 j '(j >= -150 && j <= 144 && (j + 150) % 10 <= 4) ? int((j + 150) / 10) : -1'

# the dense table again, driven by a $for loop
emit table_dense_driven_by_a_for_loop int64 '
    for (k = 0; k < 40; k++) printf "        $case %d: {\n            $ret %d;\n        }\n", k, k * k
    printf "        else: {\n            $ret 0 - 1;\n        }\n"' -3 45 j '(j >= 0 && j < 40) ? j * j : -1' for

# the same ranges as a table, tested with variable-free scrutinee type uint8 at both ends of its range
emit table_uint8_ranges uint8 '
    for (k = 0; k < 25; k++) printf "        $case %d..%d: {\n            $ret %d;\n        }\n", 10 * k + 3, 10 * k + 7, k + 1
    printf "        $case 250..255: {\n            $ret 99;\n        }\n"' 0 255 j '(j >= 250) ? 99 : (((j - 3) % 10 >= 0 && (j - 3) % 10 <= 4 && j >= 3 && j < 253) ? int((j - 3) / 10) + 1 : -2)'

if [ -n "${REGEN_CHECK:-}" ]; then
    bad=0
    for f in "$OUT"/generated_*; do
        cmp -s "$f" "$HERE/cases/switch/$(basename "$f")" || { echo "FAIL switch generator: $(basename "$f") differs"; bad=1; }
    done
    for f in "$HERE"/cases/switch/generated_*; do
        [ -f "$OUT/$(basename "$f")" ] || { echo "FAIL switch generator: stale file $(basename "$f")"; bad=1; }
    done
    exit $bad
fi
