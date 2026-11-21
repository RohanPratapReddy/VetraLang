#!/bin/sh
# fill_hex_cache.sh [-j JOBS] [-b BATCH] [-o DIR] [CSV] : convert every distinct segment text of columns 41 and 42 with the front end, collect the VBF module bytes as hex, then refresh the
# hex columns (43, 44) of the CSV through derivative_segments.sh -x.
# Steps: derivative_segments.sh -f lists the segment texts; sort -u; wrap_forms.awk wraps each text as one unit (function over float64 variables); hex_convert_main.vtra (built once with
# BOOT_COMPILER, or with the bootstrap compiler built from the committed unit when BOOT_COMPILER is unset) converts BATCH units per process, JOBS processes in parallel, and prints one
# line per unit; a batch whose line count differs is converted again unit by unit. Hex of a unit the front end refuses is never written: such a segment keeps none.
# Outputs in DIR (default: a temporary folder removed at the end): cache (hex<TAB>text), refused (message<TAB>text), report (rates and top reasons).
# Environment: BOOT_COMPILER (optional), HEXCONV (a built hex_convert_main binary, optional).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
JOBS=$(nproc 2> /dev/null || echo 4); BATCH=400; OUT=
while getopts j:b:o: o; do case $o in j) JOBS=$OPTARG ;; b) BATCH=$OPTARG ;; o) OUT=$OPTARG ;; *) echo "usage: fill_hex_cache.sh [-j JOBS] [-b BATCH] [-o DIR] [CSV]" >&2; exit 64 ;; esac; done
shift $((OPTIND - 1))
CSV=${1:-$VETRA/../docs/adv-math-calc/calculus/grad/derivatives-unified.csv}
export LC_ALL=C
if [ -z "$OUT" ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/hexcache_XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; else mkdir -p "$OUT"; fi
if [ -z "${HEXCONV:-}" ] || [ ! -x "$HEXCONV" ]; then
    if [ ! -x "${BOOT_COMPILER:-}" ]; then
        PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$OUT/prim" | tail -n 1) || { echo "fill_hex_cache.sh: primitive build failed" >&2; exit 2; }
        "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$OUT/boot" --arena-mb 64 || { echo "fill_hex_cache.sh: compiler build failed" >&2; exit 2; }
        BOOT_COMPILER=$OUT/boot; export BOOT_COMPILER
    fi
    HEXCONV=$OUT/hexconv
    sh "$VETRA/tests/tools/boot_vpi.sh" "$HERE/hex_convert_main.vtra" -o "$HEXCONV" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" \
        --root bt="$VETRA/platform/vdk/lib" --root fe="$VETRA/platform/vdk/frontend" --root vdk="$VETRA/platform/vdk" || { echo "fill_hex_cache.sh: converter build failed" >&2; exit 2; }
fi
export HEXCONV HERE OUT
# the list of segment texts (the run only reads the CSV; its own output goes to a scratch file)
cp "$CSV" "$OUT/csv.tmp" && sh "$HERE/derivative_segments.sh" -f "$OUT/forms.raw" "$OUT/csv.tmp" || exit 2
sort -u "$OUT/forms.raw" > "$OUT/forms"
rm -f "$OUT/csv.tmp" "$OUT/forms.raw"
rm -rf "$OUT/chunks"; mkdir "$OUT/chunks"
split -l "$BATCH" -d -a 5 "$OUT/forms" "$OUT/chunks/c"
cat > "$OUT/one.sh" <<'EOS'
#!/bin/sh
# one.sh CHUNK : convert one chunk; writes CHUNK.res (one result line per segment text, same order)
c=$1
awk -f "$HERE/wrap_forms.awk" "$c" > "$c.units"
"$HEXCONV" < "$c.units" > "$c.res" 2> /dev/null
if [ "$(wc -l < "$c.res")" -ne "$(wc -l < "$c")" ]; then
    : > "$c.res"
    while IFS= read -r line; do
        printf '%s\n' "$line" | awk -f "$HERE/wrap_forms.awk" | "$HEXCONV" 2> /dev/null | head -n 1 >> "$c.res"
        [ "$(wc -l < "$c.res")" -eq 0 ] && echo "err 0 converter produced no line" >> "$c.res"
    done < "$c"
fi
EOS
find "$OUT/chunks" -type f -name 'c[0-9]*' ! -name '*.*' | LC_ALL=C sort | xargs -P "$JOBS" -n 1 sh "$OUT/one.sh"   # the filter is on the file name: a dot in the folder name must not matter
cat "$OUT"/chunks/c*.res > "$OUT/results"
paste -d '\t' "$OUT/results" "$OUT/forms" | awk -F '\t' -v ok="$OUT/cache" -v bad="$OUT/refused" '
    substr($1, 1, 3) == "ok " { print substr($1, 4) "\t" $2 > ok; next }
    { m = $1; sub(/^err [0-9]+ /, "", m); print m "\t" $2 > bad }'
touch "$OUT/cache" "$OUT/refused"
total=$(wc -l < "$OUT/forms"); okn=$(wc -l < "$OUT/cache")
{ echo "segment texts: $total converted: $okn refused: $((total - okn))"
  echo "top refusal messages:"; cut -f1 "$OUT/refused" | sort | uniq -c | sort -rn | head -12
  echo "functions called in refused texts whose refusal is an unknown function:"
  awk -F '\t' '$1 ~ /call of an unknown function/ { t = $2; while (match(t, /[A-Za-z_][A-Za-z0-9_]*\(/)) { print substr(t, RSTART, RLENGTH - 1); t = substr(t, RSTART + RLENGTH) } }' "$OUT/refused" | sort | uniq -c | sort -rn | head -20; } > "$OUT/report"
sh "$HERE/derivative_segments.sh" -x "$OUT/cache" "$CSV" || exit 2
cat "$OUT/report"
if [ -n "${KEEP:-}" ]; then :; fi
