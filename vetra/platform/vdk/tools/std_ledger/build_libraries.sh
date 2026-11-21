#!/bin/sh
# build_libraries.sh : build or extend the libraries ledgers docs/std/ledger/<language>_libraries.tsv and docs/std/ledger/topics.tsv (POSIX sh).
# Step 1 writes the rows of the libraries whose API was extracted or taken from the owner documents (raw/<language>_thirdparty.tsv, raw/python_library_knowledge.tsv).
# Step 2 asks build_pdf_inventory.sh --missing for the names of the owner documents that no ledger row covers and appends one index row per library (api=index-only)
# or one row of unit owner-documents per other name; names of topic, julia and other ecosystems go to topics.tsv.
HERE=$(cd "$(dirname "$0")" && pwd)
L=$(cd "$HERE/../../../../.." && pwd)/docs/std/ledger
RAW=$L/raw
export LC_ALL=C
TMP=$(mktemp -d "${TMPDIR:-/tmp}/libs.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
real() { # language raw files
    lang=$1; shift
    sh "$HERE/ledger_build.sh" "$lang" "$@" -o "$L/${lang}_libraries.tsv" || exit $?
}
real python "$RAW/python_thirdparty.tsv" "$RAW/python_library_knowledge.tsv"
real go "$RAW/go_thirdparty.tsv"
real rust "$RAW/rust_thirdparty.tsv"
sh "$HERE/build_pdf_inventory.sh" --missing "$TMP" || exit $?
for lang in python go rust javascript typescript c cpp java fortran; do
    m=$TMP/$lang.missing.tsv
    [ -f "$m" ] || continue
    extra=
    case $lang in python) extra="$RAW/python_thirdparty.tsv $RAW/python_library_knowledge.tsv" ;; go) extra=$RAW/go_thirdparty.tsv ;; rust) extra=$RAW/rust_thirdparty.tsv ;; esac
    # the index rows are kept as raw data so that a rebuild from the committed raw files gives the same ledger
    sort -u "$m" > "$RAW/${lang}_library_index.tsv"
    # shellcheck disable=SC2086
    sh "$HERE/ledger_build.sh" "$lang" $extra "$RAW/${lang}_library_index.tsv" -o "$L/${lang}_libraries.tsv" || exit $?
done
T=
for e in topic julia other; do [ -f "$TMP/$e.missing.tsv" ] && T="$T $TMP/$e.missing.tsv"; done
if [ -n "$T" ]; then
    # shellcheck disable=SC2086
    cat $T | sort -u > "$RAW/topic_index.tsv"
    sh "$HERE/ledger_build.sh" topic "$RAW/topic_index.tsv" -o "$L/topics.tsv" || exit $?
fi
