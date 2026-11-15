#!/bin/sh
# gen/arrays.sh : the generated cases of the arrays category. Single source of truth of the files cases/arrays/generated_*.vtra and
# their .out / .rc / .err: every expected value is computed here by awk from the element kind and the length, never by a compiler.
# (The files sit next to the hand cases with the prefix generated_ because run.sh scans one directory per category.)
#   value programs : an array of KIND with N elements is filled with  v(i) = ((i * 37 + 11) % M - H)  cast to KIND, then the program prints
#                    the first element, the last element and the sum of all elements read back through checked indexing
#   trap programs  : a read or a store at an index that is not below N (N, N + 1, 2^31, 2^32, 2^63, 2^64 - 1) prints the bounds trap
#                    on standard error and exits 1, after the output that was written before it
# Usage: sh arrays.sh                    writes the files
#        REGEN_CHECK=1 sh arrays.sh      writes into a scratch directory and fails when the committed files differ
HERE=$(cd "$(dirname "$0")/.." && pwd)
export LC_ALL=C
OUT=$HERE/cases/arrays
if [ -n "${REGEN_CHECK:-}" ]; then
    OUT=$(mktemp -d "${TMPDIR:-/tmp}/genarrays.XXXXXX") || exit 99
    trap 'rm -rf "$OUT"' EXIT
fi
[ -n "${REGEN_CHECK:-}" ] || rm -f "$OUT"/generated_*.vtra "$OUT"/generated_*.out "$OUT"/generated_*.rc "$OUT"/generated_*.err
HELPER=$(sh "$HERE/gen/printing_helpers.sh")

# kind size modulus offset
KINDS='uint8 1 251 0
int8 1 251 125
uint16 2 65521 0
int16 2 65521 32760
uint32 4 1000003 0
int32 4 1000003 500001
int64 8 1000003 500001
uint64 8 1000003 0'

echo "$KINDS" | while read -r kind size mod off; do
    for n in 1 2 3 5 8 9 15 16 17 63 64 65 255 256 1000 MAX; do
        [ "$n" = MAX ] && n=$((65536 / size))
        [ $((n * size)) -le 65536 ] || continue
        name=generated_${kind}_value_sweep_$n
        f=$OUT/$name.vtra
        {
            printf '%s\n' "$HELPER"
            printf '$fn:"main"() -> int64 {\n    $var: Arr[%s:%d] a;\n    $var: int64 i <- 0;\n    $var: int64 t <- 0;\n' "$kind" "$n"
            printf '    $while (i < %d) {\n        a[i] <- ((i * 37 + 11) %% %d - %d) as %s;\n        i <- i + 1;\n    }\n' "$n" "$mod" "$off" "$kind"
            printf '    i <- 0;\n    $while (i < %d) {\n        t <- t + (a[i] as int64);\n        i <- i + 1;\n    }\n' "$n"
            printf '    put_i64(a[0] as int64);\n    put_nl();\n    put_i64(a[%d] as int64);\n    put_nl();\n    put_i64(t);\n    put_nl();\n    $ret 0;\n}\n' $((n - 1))
        } > "$f"
        awk -v n="$n" -v m="$mod" -v h="$off" 'BEGIN {
            t = 0
            for (i = 0; i < n; i++) { v = (i * 37 + 11) % m - h; if (i == 0) first = v; last = v; t += v }
            print first; print last; print t }' > "$OUT/$name.out"
    done
done

echo "$KINDS" | while read -r kind size mod off; do
    for n in 1 4 9; do
        for idx in $n $((n + 1)) 2147483648 4294967296 9223372036854775808 18446744073709551615; do
            for form in read store; do
                name=generated_${kind}_trap_${form}_length_${n}_index_$idx
                f=$OUT/$name.vtra
                {
                    printf '%s\n' "$HELPER"
                    printf '$fn:"main"() -> int64 {\n    $var: Arr[%s:%d] a;\n    $var: uint64 i <- %s;\n    put_i64(7);\n    put_nl();\n' "$kind" "$n" "$idx"
                    if [ "$form" = read ]; then
                        printf '    put_i64(a[i] as int64);\n'
                    else
                        printf '    a[i] <- 1 as %s;\n' "$kind"
                    fi
                    printf '    put_i64(8);\n    $ret 0;\n}\n'
                } > "$f"
                printf '7\n' > "$OUT/$name.out"
                printf 'vetra: runtime trap (bounds)\n' > "$OUT/$name.err"
                printf '1\n' > "$OUT/$name.rc"
            done
        done
    done
done
if [ -n "${REGEN_CHECK:-}" ]; then
    for f in "$OUT"/generated_*; do cmp -s "$f" "$HERE/cases/arrays/$(basename "$f")" || { echo "gen/arrays.sh: $(basename "$f") differs from the committed file"; exit 1; }; done
    [ "$(ls "$OUT" | wc -l)" = "$(ls "$HERE"/cases/arrays/generated_* | wc -l)" ] || { echo "gen/arrays.sh: file count differs"; exit 1; }
fi
