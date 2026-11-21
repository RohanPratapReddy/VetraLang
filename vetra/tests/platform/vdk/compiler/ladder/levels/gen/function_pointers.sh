#!/bin/sh
# gen/function_pointers.sh : the generated cases of the function_pointers category. Single source of truth of the files
# cases/function_pointers/generated_*.vtra and their .out / .rc: every expected value is computed here by awk from the handler
# formulas, never by a compiler.
#   dispatch programs : a table of N distinct handler functions (a $static table with an aggregate initializer, or a local array
#                       filled by assignments) is called through every index and the results are folded into a checksum
#                         c <- (c * 31 + handler_i(arguments of i)) % 1000003        for i = 0 .. N - 1
#                       the program prints c and exits with c % 251
#   handler formulas  : arguments 0:  (k * 37 + 11) % 1009
#                       arguments 1:  (x * (k % 7 + 1) + (k * 13) % 101) % 1009,                 called with x = i + 3
#                       arguments 7:  (a + 2b + 4c + 8d + 16e + 32f + 64g + k * 5) % 1009,        called with (i, i+1, ..., i+6)
# Usage: sh function_pointers.sh                    writes the files
#        REGEN_CHECK=1 sh function_pointers.sh      writes into a scratch directory and fails when the committed files differ
HERE=$(cd "$(dirname "$0")/.." && pwd)
export LC_ALL=C
OUT=$HERE/cases/function_pointers
if [ -n "${REGEN_CHECK:-}" ]; then
    OUT=$(mktemp -d "${TMPDIR:-/tmp}/genfnptr.XXXXXX") || exit 99
    trap 'rm -rf "$OUT"' EXIT
else
    mkdir -p "$OUT"
    rm -f "$OUT"/generated_*
fi
HELPER=$(sh "$HERE/gen/printing_helpers.sh")

# emit NAME MODE N NARGS : the program text, then the expectation computed by a separate awk model
emit() {
    name=$1 mode=$2 n=$3 nargs=$4
    {
        printf '%s\n' "$HELPER"
        awk -v mode="$mode" -v n="$n" -v na="$nargs" 'BEGIN {
            ty = "$fn("
            for (j = 0; j < na; j++) ty = ty (j ? ", " : "") "int64"
            ty = ty ") -> int64"
            for (k = 0; k < n; k++) {
                if (na == 0) {
                    printf "$fn:\"handler_%d\"() -> int64 { $ret (%d * 37 + 11) %% 1009; }\n", k, k
                } else if (na == 1) {
                    printf "$fn:\"handler_%d\"(int64 x) -> int64 { $ret (x * %d + %d) %% 1009; }\n", k, k % 7 + 1, (k * 13) % 101
                } else {
                    printf "$fn:\"handler_%d\"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f, int64 g) -> int64 {\n", k
                    printf "    $ret (a + b * 2 + c * 4 + d * 8 + e * 16 + f * 32 + g * 64 + %d) %% 1009;\n}\n", k * 5
                }
            }
            if (mode == "static") {
                printf "$static: Arr[%s:%d] table <- [", ty, n
                for (k = 0; k < n; k++) printf "%s&handler_%d", (k ? ", " : ""), k
                printf "];\n"
            }
            printf "$fn:\"main\"() -> int64 {\n"
            if (mode == "local") {
                printf "    $var: Arr[%s:%d] table;\n", ty, n
                for (k = 0; k < n; k++) printf "    table[%d] <- &handler_%d;\n", k, k
            }
            printf "    $var: int64 c <- 0;\n    $var: int64 i <- 0;\n    $while (i < %d) {\n", n
            if (na == 0) call = "table[i]()"
            else if (na == 1) call = "table[i](i + 3)"
            else call = "table[i](i, i + 1, i + 2, i + 3, i + 4, i + 5, i + 6)"
            printf "        c <- (c * 31 + %s) %% 1000003;\n        i <- i + 1;\n    }\n", call
            printf "    put_i64(c);\n    put_nl();\n    $ret c %% 251;\n}\n"
        }'
    } > "$OUT/$name.vtra"
    awk -v n="$n" -v na="$nargs" 'BEGIN {
        c = 0
        for (i = 0; i < n; i++) {
            k = i
            if (na == 0) r = (k * 37 + 11) % 1009
            else if (na == 1) r = ((i + 3) * (k % 7 + 1) + (k * 13) % 101) % 1009
            else {
                r = 0; w = 1
                for (j = 0; j < 7; j++) { r += (i + j) * w; w *= 2 }
                r = (r + k * 5) % 1009
            }
            c = (c * 31 + r) % 1000003
        }
        print c
        printf "%d\n", c % 251 > "/dev/stderr"
    }' > "$OUT/$name.out" 2> "$OUT/$name.rc.tmp"
    rc=$(cat "$OUT/$name.rc.tmp"); rm -f "$OUT/$name.rc.tmp"
    [ "$rc" = 0 ] || printf '%s\n' "$rc" > "$OUT/$name.rc"
}

emit generated_dispatch_table_every_handler static 200 1
emit generated_dispatch_local_array_every_handler local 200 1
emit generated_grid_singleton_table_no_arguments static 1 0
emit generated_grid_pair_table_single_argument local 2 1
emit generated_grid_odd_table_stack_arguments static 7 7
emit generated_grid_power_table_single_argument local 8 1
emit generated_grid_large_table_stack_arguments static 64 7
emit generated_grid_large_table_no_arguments local 64 0
emit generated_grid_odd_table_single_argument static 7 1
emit generated_grid_power_table_stack_arguments local 8 7

if [ -n "${REGEN_CHECK:-}" ]; then
    COMMITTED=$HERE/cases/function_pointers
    for f in "$OUT"/generated_*; do
        cmp -s "$f" "$COMMITTED/$(basename "$f")" || { echo "gen/function_pointers.sh: $(basename "$f") differs from the committed file"; exit 1; }
    done
    for f in "$COMMITTED"/generated_*; do
        [ -f "$OUT/$(basename "$f")" ] || { echo "gen/function_pointers.sh: $(basename "$f") is committed but not generated"; exit 1; }
    done
fi
