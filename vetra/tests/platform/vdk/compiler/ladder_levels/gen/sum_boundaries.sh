#!/bin/sh
# gen/sum_boundaries.sh : the boundary cases of the category payload_enums that are too long to write by hand: an enum with the largest allowed number of
# variants (255) and its tag selected at both ends, an enum with the largest allowed number of payload fields (255) read at the last field, and the two
# programs one over the limit (256 variants, 256 fields) with the exact line of the diagnostic. Every expected value is computed here by shell and awk (the
# value of the last field and of the first variant payload are chosen constants; the lines follow from the layout of the generated text), never by a
# compiler. Usage: sh gen/sum_boundaries.sh      REGEN_CHECK=1 sh gen/sum_boundaries.sh   writes nothing and fails when a committed file differs.
HERE=$(cd "$(dirname "$0")/.." && pwd)
export LC_ALL=C
OUT=$HERE/cases/payload_enums
W=$(mktemp -d "${TMPDIR:-/tmp}/sumbound.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT

# variants N : the declaration of Big with N variants, one per line (even index tuple, odd index unit)
variants() {
    awk -v n="$1" 'BEGIN { print "$enum: Big {"; for (i = 0; i < n; i++) { if (i % 2 == 0) printf "    V%d(int64),\n", i; else printf "    V%d,\n", i } print "}" }'
}

{
    variants 255
    cat <<'EOT'
$fn:"main"() -> int64 {
    $var: Big e <- Big::V254(77);
    $var: Big f <- Big::V0(1);
    $var: int64 r <- 0;
    $match: e { Big::V254(v) => { r <- v; }, _ => { r <- 1; } }
    $match: f { Big::V0(v) => { r <- r + v; }, _ => { r <- r + 100; } }
    $ret r;
}
EOT
} > "$W/boundary_largest_variant_count_selects_the_first_and_the_last_variant.vtra"
echo 78 > "$W/boundary_largest_variant_count_selects_the_first_and_the_last_variant.rc"

{
    variants 256
    echo '$fn:"main"() -> int64 { $ret 0; }'
} > "$W/reject_variant_count_over_the_limit_reports_at_the_name_of_the_last_variant.vtra"
# the declaration has the header on line 1, variant i on line i + 2: the 256th (i = 255) is on line 257
printf 'ERR_BOOT_001\t-\t257\ta payload enum has at most 255 variants\n' > "$W/reject_variant_count_over_the_limit_reports_at_the_name_of_the_last_variant.rej"

{
    awk 'BEGIN {
        printf "$enum: Wide { A("
        for (i = 0; i < 255; i++) { if (i > 0) printf ", "; printf "int64" }
        print ") }"
        print "$fn:\"main\"() -> int64 {"
        printf "    $var: Wide w <- Wide::A("
        for (i = 1; i <= 255; i++) { if (i > 1) printf ", "; printf "%d", i }
        print ");"
        print "    $match: w {"
        printf "        Wide::A("
        for (i = 1; i <= 255; i++) { if (i > 1) printf ", "; printf "a%d", i }
        print ") => { $ret a255 - 200; }"
        print "    }"
        print "    $ret 0;"
        print "}"
    }'
} > "$W/boundary_largest_payload_field_count_reads_the_last_field.vtra"
echo 55 > "$W/boundary_largest_payload_field_count_reads_the_last_field.rc"

{
    awk 'BEGIN {
        print "$enum: E {"
        print "    A {"
        for (i = 0; i < 256; i++) printf "        int64 f%d;\n", i
        print "    }"
        print "}"
        print "$fn:\"main\"() -> int64 { $ret 0; }"
    }'
} > "$W/reject_payload_field_count_over_the_limit_reports_at_the_type_of_the_last_field.vtra"
# the header is line 1, the variant line 2, field i is on line i + 3: the 256th (i = 255) is on line 258
printf 'ERR_BOOT_001\t-\t258\ta variant has at most 255 payload fields\n' > "$W/reject_payload_field_count_over_the_limit_reports_at_the_type_of_the_last_field.rej"

bad=0
for f in "$W"/*; do
    n=$(basename "$f")
    if [ -n "${REGEN_CHECK:-}" ]; then
        cmp -s "$f" "$OUT/$n" || { echo "FAIL sum_boundaries: $n differs from the generator"; bad=1; }
    else
        cp "$f" "$OUT/$n"
    fi
done
[ "$bad" = 0 ] && echo "sum_boundaries: ok"
exit "$bad"
