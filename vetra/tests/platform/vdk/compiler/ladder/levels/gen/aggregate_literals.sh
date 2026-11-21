#!/bin/sh
# gen/aggregate_literals.sh : the generated cases of the aggregate_literals category. Single source of truth of the files
# cases/aggregate_literals/generated_*.vtra and their .out / .rc: every expected value is computed here by awk from the formulas below,
# never by a compiler. Each program builds literals, folds what it reads back into one number, prints it and exits with it modulo 251.
#   order      a struct of n fields (mixed widths and padding) written as a literal with the fields in every permutation (n = 2, 3, 4) or in
#              every rotation and reversed rotation (n = 5, 6); field i holds 3 i + 5; the fold is  c <- c * 7 + field_i  in declaration order
#   sequence   a struct of four int64 fields written in every permutation with the value of a counter-bumping call in each field: the field
#              written k-th receives k + 1 (side effects happen in source order); the result is the four fields as decimal digits
#   listorder  an array literal of n calls of the same counter function (n = 2 .. 5): element k holds k + 1; the result is the decimal digits
#   nesting    a chain of depth d (1 .. 4) of structs, each with w (1 .. 3) extra fields, nested literals written in reversed field order;
#              the fold adds every leaf times a position weight read through the chain of field selections
#   repeat     [v; N] for the element widths 1, 2, 4 and 8 bytes and N = 1, 2, 3, 7, 8, 9, 15, 16, 17, 31, 32, 100, 255, 256, 1000; the
#              fold is the sum of all elements, N * v
#   list       [e0, ..., e(n-1)] for the same widths and n = 1, 2, 3, 5, 8, 13, 40 with element i holding 3 i + 1; the fold is the sum
#   records    an array of n = 1, 2, 3, 6 struct literals of two shapes, fields rotated per element; the fold is a weighted sum of all fields
#   arrayfield a struct holding an array field and a counter, the array written as a list literal of n = 1 .. 8 elements; the fold is the sum
# Usage: sh aggregate_literals.sh                    writes the files
#        REGEN_CHECK=1 sh aggregate_literals.sh      writes into a scratch directory and fails when the committed files differ
HERE=$(cd "$(dirname "$0")/.." && pwd)
export LC_ALL=C
OUT=$HERE/cases/aggregate_literals
if [ -n "${REGEN_CHECK:-}" ]; then
    OUT=$(mktemp -d "${TMPDIR:-/tmp}/genlit.XXXXXX") || exit 99
    trap 'rm -rf "$OUT"' EXIT
else
    mkdir -p "$OUT"
    rm -f "$OUT"/generated_*
fi
HELPER=$(sh "$HERE/gen/printing_helpers.sh")

# finish NAME VALUE : the expectation files of a case whose program prints VALUE and exits with VALUE modulo 251 (the floor modulo of the language)
finish() {
    printf '%s\n' "$2" > "$OUT/$1.out"
    rc=$(awk -v v="$2" 'BEGIN { r = v % 251; if (r < 0) r += 251; printf "%d\n", r }')
    [ "$rc" = 0 ] || printf '%s\n' "$rc" > "$OUT/$1.rc"
}

# perms N : every permutation of 0 .. N-1, one per line, digits separated by spaces (lexicographic order)
perms() {
    awk -v n="$1" 'function rec(k,   i, s) {
        if (k == n) { s = ""; for (i = 0; i < n; i++) s = s (i ? " " : "") a[i]; print s; return }
        for (i = 0; i < n; i++) if (!used[i]) { used[i] = 1; a[k] = i; rec(k + 1); used[i] = 0 }
    } BEGIN { rec(0) }'
}

# rotations N : the N rotations and the N rotations of the reversed order of 0 .. N-1
rotations() {
    awk -v n="$1" 'BEGIN {
        for (r = 0; r < n; r++) { s = ""; for (i = 0; i < n; i++) s = s (i ? " " : "") (i + r) % n; print s }
        for (r = 0; r < n; r++) { s = ""; for (i = 0; i < n; i++) s = s (i ? " " : "") (n - 1 - ((i + r) % n)); print s }
    }'
}

# ---- order -------------------------------------------------------------------------------------------------------------------------
# field types in declaration order and the narrow type names used in the program: the pattern repeats with period six
TYPES="uint8 int64 int16 int32 uint8 int64"
order_case() {
    name=$1 n=$2 perm=$3
    {
        printf '%s\n' "$HELPER"
        awk -v n="$n" -v perm="$perm" -v types="$TYPES" 'BEGIN {
            split(types, ty, " ")
            printf "$struct:G {"
            for (i = 0; i < n; i++) printf " %s f%d;", ty[i + 1], i
            printf " }\n$fn:\"main\"() -> int64 {\n    $var: G g <- G { "
            m = split(perm, p, " ")
            for (k = 1; k <= m; k++) printf "%sf%d: %d", (k > 1 ? ", " : ""), p[k], 3 * p[k] + 5
            printf " };\n    $var: int64 c <- 0;\n"
            for (i = 0; i < n; i++) printf "    c <- c * 7 + g.f%d as int64;\n", i
            printf "    put_i64(c);\n    put_nl();\n    $ret c %% 251;\n}\n"
        }'
    } > "$OUT/$name.vtra"
    finish "$name" "$(awk -v n="$n" 'BEGIN { c = 0; for (i = 0; i < n; i++) c = c * 7 + 3 * i + 5; print c }')"
}
for n in 2 3 4; do
    idx=0
    perms "$n" | while IFS= read -r perm; do
        idx=$((idx + 1))
        tag=$(printf '%s' "$perm" | tr -d ' ')
        order_case "generated_order_${n}_fields_written_as_${tag}" "$n" "$perm"
    done
done
for n in 5 6; do
    rotations "$n" | while IFS= read -r perm; do
        tag=$(printf '%s' "$perm" | tr -d ' ')
        order_case "generated_order_${n}_fields_written_as_${tag}" "$n" "$perm"
    done
done

# ---- sequence ----------------------------------------------------------------------------------------------------------------------
perms 4 | while IFS= read -r perm; do
    tag=$(printf '%s' "$perm" | tr -d ' ')
    name=generated_sequence_four_calls_written_as_$tag
    {
        printf '%s\n' "$HELPER"
        awk -v perm="$perm" 'BEGIN {
            print "$struct:Q { int64 f0; int64 f1; int64 f2; int64 f3; }"
            print "$fn:\"next\"(&int64 c) -> int64 {\n    *c <- *c + 1;\n    $ret *c;\n}"
            print "$fn:\"main\"() -> int64 {\n    $var: int64 n <- 0;"
            m = split(perm, p, " ")
            printf "    $var: Q q <- Q { "
            for (k = 1; k <= m; k++) printf "%sf%d: next(&n)", (k > 1 ? ", " : ""), p[k]
            print " };"
            print "    $var: int64 c <- q.f0 * 1000 + q.f1 * 100 + q.f2 * 10 + q.f3;"
            print "    put_i64(c);\n    put_nl();\n    $ret c % 251;\n}"
        }'
    } > "$OUT/$name.vtra"
    finish "$name" "$(awk -v perm="$perm" 'BEGIN { m = split(perm, p, " "); for (k = 1; k <= m; k++) v[p[k]] = k; print v[0] * 1000 + v[1] * 100 + v[2] * 10 + v[3] }')"
done

# ---- listorder ---------------------------------------------------------------------------------------------------------------------
for n in 2 3 4 5; do
    name=generated_listorder_${n}_calls_in_source_order
    {
        printf '%s\n' "$HELPER"
        awk -v n="$n" 'BEGIN {
            print "$fn:\"next\"(&int64 c) -> int64 {\n    *c <- *c + 1;\n    $ret *c;\n}"
            print "$fn:\"main\"() -> int64 {\n    $var: int64 n <- 0;"
            printf "    $var: Arr[int64:%d] a <- [", n
            for (k = 0; k < n; k++) printf "%snext(&n)", (k ? ", " : "")
            print "];\n    $var: int64 c <- 0;"
            for (k = 0; k < n; k++) printf "    c <- c * 10 + a[%d];\n", k
            print "    put_i64(c);\n    put_nl();\n    $ret c % 251;\n}"
        }'
    } > "$OUT/$name.vtra"
    finish "$name" "$(awk -v n="$n" 'BEGIN { c = 0; for (k = 1; k <= n; k++) c = c * 10 + k; print c }')"
done

# ---- nesting -----------------------------------------------------------------------------------------------------------------------
for d in 1 2 3 4; do
    for w in 1 2 3; do
        name=generated_nesting_depth_${d}_width_$w
        {
            printf '%s\n' "$HELPER"
            awk -v d="$d" -v w="$w" 'BEGIN {
                # level 0 holds w + 1 leaves; level k > 0 holds the level below and w leaves
                printf "$struct:L0 {"
                for (j = 0; j <= w; j++) printf " int64 v%d;", j
                print " }"
                for (k = 1; k <= d; k++) {
                    printf "$struct:L%d { L%d inner; ", k, k - 1
                    for (j = 0; j < w; j++) printf "%s v%d;", (j % 2 ? "int32" : "int64"), j
                    print " }"
                }
                print "$fn:\"main\"() -> int64 {"
                printf "    $var: L%d g <- ", d
                lit(d)
                print ";\n    $var: int64 c <- 0;"
                chain = "g"
                for (k = d; k >= 1; k--) {
                    for (j = 0; j < w; j++) printf "    c <- c + g%s.v%d as int64 * %d;\n", sel(d, k), j, weight(k, j)
                }
                for (j = 0; j <= w; j++) printf "    c <- c + g%s.v%d * %d;\n", sel(d, 0), j, weight(0, j)
                print "    put_i64(c);\n    put_nl();\n    $ret c % 251;\n}"
            }
            function lit(k,   j, s) {
                s = ""
                if (k == 0) {
                    s = "L0 { "
                    for (j = w; j >= 0; j--) s = s "v" j ": " value(0, j) (j > 0 ? ", " : "")
                    printf "%s }", s
                    return
                }
                printf "L%d { ", k
                for (j = w - 1; j >= 0; j--) printf "v%d: %d, ", j, value(k, j)
                printf "inner: "
                lit(k - 1)
                printf " }"
            }
            function value(k, j) { return 10 * k + j + 1 }
            function weight(k, j) { return 1 + k * 4 + j }
            function sel(top, k,   s, i) { s = ""; for (i = top; i > k; i--) s = s ".inner"; return s }'
        } > "$OUT/$name.vtra"
        finish "$name" "$(awk -v d="$d" -v w="$w" 'BEGIN {
            c = 0
            for (k = 1; k <= d; k++) for (j = 0; j < w; j++) c += (10 * k + j + 1) * (1 + k * 4 + j)
            for (j = 0; j <= w; j++) c += (10 * 0 + j + 1) * (1 + 0 * 4 + j)
            print c
        }')"
    done
done

# ---- repeat and list ---------------------------------------------------------------------------------------------------------------
# WIDTHS : type name, element width, repeated value (fits the type), sign of the value
WIDTHS="uint8:200 uint16:60000 uint32:4000000000 int64:-5"
for ws in $WIDTHS; do
    ty=${ws%%:*}; v=${ws#*:}
    for n in 1 2 3 7 8 9 15 16 17 31 32 100 255 256 1000; do
        name=generated_repeat_${ty}_count_$n
        {
            printf '%s\n' "$HELPER"
            awk -v ty="$ty" -v v="$v" -v n="$n" 'BEGIN {
                print "$fn:\"main\"() -> int64 {"
                printf "    $var: Arr[%s:%d] a <- [%d; %d];\n", ty, n, v, n
                print "    $var: int64 i <- 0;\n    $var: int64 c <- 0;"
                printf "    $while (i < %d) {\n        c <- c + a[i] as int64;\n        i <- i + 1;\n    }\n", n
                print "    put_i64(c);\n    put_nl();\n    $ret c % 251;\n}"
            }'
        } > "$OUT/$name.vtra"
        finish "$name" "$(awk -v v="$v" -v n="$n" 'BEGIN { print n * v }')"
    done
    for n in 1 2 3 5 8 13 40; do
        name=generated_list_${ty}_length_$n
        {
            printf '%s\n' "$HELPER"
            awk -v ty="$ty" -v n="$n" 'BEGIN {
                print "$fn:\"main\"() -> int64 {"
                printf "    $var: Arr[%s:%d] a <- [", ty, n
                for (i = 0; i < n; i++) printf "%s%d", (i ? ", " : ""), 3 * i + 1
                print "];\n    $var: int64 i <- 0;\n    $var: int64 c <- 0;"
                printf "    $while (i < %d) {\n        c <- c + a[i] as int64;\n        i <- i + 1;\n    }\n", n
                print "    put_i64(c);\n    put_nl();\n    $ret c % 251;\n}"
            }'
        } > "$OUT/$name.vtra"
        finish "$name" "$(awk -v n="$n" 'BEGIN { c = 0; for (i = 0; i < n; i++) c += 3 * i + 1; print c }')"
    done
done

# ---- records -----------------------------------------------------------------------------------------------------------------------
for shape in 0 1; do
    for n in 1 2 3 6; do
        name=generated_records_shape_${shape}_count_$n
        {
            printf '%s\n' "$HELPER"
            awk -v shape="$shape" -v n="$n" 'BEGIN {
                if (shape == 0) print "$struct:P { uint8 a; int32 b; int64 c; }"
                else print "$struct:P { int64 c; uint8 a; int16 b; }"
                print "$fn:\"main\"() -> int64 {"
                printf "    $var: Arr[P:%d] r <- [", n
                for (i = 0; i < n; i++) {
                    printf "%sP { ", (i ? ", " : "")
                    o = i % 3
                    if (o == 0) printf "a: %d, b: %d, c: %d", i + 1, 10 * i + 2, 100 * i + 3
                    else if (o == 1) printf "c: %d, a: %d, b: %d", 100 * i + 3, i + 1, 10 * i + 2
                    else printf "b: %d, c: %d, a: %d", 10 * i + 2, 100 * i + 3, i + 1
                    printf " }"
                }
                print "];\n    $var: int64 i <- 0;\n    $var: int64 c <- 0;"
                printf "    $while (i < %d) {\n", n
                print "        c <- c + r[i].a as int64 + r[i].b as int64 * 3 + r[i].c * 7;\n        i <- i + 1;\n    }"
                print "    put_i64(c);\n    put_nl();\n    $ret c % 251;\n}"
            }'
        } > "$OUT/$name.vtra"
        finish "$name" "$(awk -v n="$n" 'BEGIN { c = 0; for (i = 0; i < n; i++) c += (i + 1) + (10 * i + 2) * 3 + (100 * i + 3) * 7; print c }')"
    done
done

# ---- arrayfield --------------------------------------------------------------------------------------------------------------------
for n in 1 2 3 4 5 6 7 8; do
    name=generated_arrayfield_length_$n
    {
        printf '%s\n' "$HELPER"
        awk -v n="$n" 'BEGIN {
            printf "$struct:H { int64 head; Arr[int32:%d] v; uint8 tail; }\n", n
            print "$fn:\"main\"() -> int64 {"
            printf "    $var: H h <- H { tail: 9, v: ["
            for (i = 0; i < n; i++) printf "%s%d", (i ? ", " : ""), 5 * i + 2
            print "], head: 17 };"
            print "    $var: int64 i <- 0;\n    $var: int64 c <- h.head + h.tail as int64;"
            printf "    $while (i < %d) {\n        c <- c + h.v[i] as int64;\n        i <- i + 1;\n    }\n", n
            print "    put_i64(c);\n    put_nl();\n    $ret c % 251;\n}"
        }'
    } > "$OUT/$name.vtra"
    finish "$name" "$(awk -v n="$n" 'BEGIN { c = 17 + 9; for (i = 0; i < n; i++) c += 5 * i + 2; print c }')"
done

if [ -n "${REGEN_CHECK:-}" ]; then
    COMMITTED=$HERE/cases/aggregate_literals
    for f in "$OUT"/generated_*; do
        cmp -s "$f" "$COMMITTED/$(basename "$f")" || { echo "gen/aggregate_literals.sh: $(basename "$f") differs from the committed file"; exit 1; }
    done
    for f in "$COMMITTED"/generated_*; do
        [ -f "$OUT/$(basename "$f")" ] || { echo "gen/aggregate_literals.sh: $(basename "$f") is committed but not generated"; exit 1; }
    done
    echo "gen/aggregate_literals.sh: the committed files are current"
fi
