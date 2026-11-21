#!/bin/sh
# spec_ledger.sh : builds the requirements ledgers of the memory safety documents (POSIX sh + awk, deterministic, ids append only).
# Usage: sh spec_ledger.sh [-o OUTDIR] [-d DOCSDIR] [-v VETRADIR] [-p PREVDIR] [-e EVIDENCEFILE] [-c]
#   -o  output folder of memory_safety.tsv, vmem_store.tsv and coverage.md  (default <repo>/docs/engines/ledger)
#   -p  folder of the previous ledger whose ids are kept (default: the output folder when it already holds the files)
#   -e  a ready evidence index instead of scanning the source dirs listed in evidence_dirs.list
#   -c  also write coverage.md (coverage.sh)
# Columns: id doc section title kind requirement module status test notes. Rows of a previous ledger that no longer occur in the documents are kept at the end with the note "retired".
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../../../.." && pwd)
OUT=$REPO/docs/engines/ledger; DOCS=$REPO/docs/engines; VETRA=$REPO/vetra; PREV=; EVF=; COV=0
while getopts o:d:v:p:e:c o; do case $o in o) OUT=$OPTARG ;; d) DOCS=$OPTARG ;; v) VETRA=$OPTARG ;; p) PREV=$OPTARG ;; e) EVF=$OPTARG ;; c) COV=1 ;; *) echo "usage: spec_ledger.sh [-o OUTDIR] [-d DOCSDIR] [-v VETRADIR] [-p PREVDIR] [-e EVIDENCE] [-c]" >&2; exit 2 ;; esac; done
export LC_ALL=C
[ -n "$PREV" ] || PREV=$OUT
mkdir -p "$OUT" || exit 1
T=$(mktemp -d "${TMPDIR:-/tmp}/specledger.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
if [ -n "$EVF" ]; then cp "$EVF" "$T/evidence" || exit 1
else
    # shellcheck disable=SC2046
    sh "$HERE/evidence_index.sh" "$VETRA" $(grep -v '^#' "$HERE/evidence_dirs.list" | tr '\n' ' ') > "$T/evidence" || exit 1
fi
HDR=$(printf 'id\tdoc\tsection\ttitle\tkind\trequirement\tmodule\tstatus\ttest\tnotes')
build() {   # build PREFIX DOCFILE OUTFILE
    p=$1; d=$2; o=$3
    prevf=$PREV/$(basename "$o")
    [ -f "$prevf" ] || prevf=
    : > "$T/prev.empty"
    awk -v prefix="$p" -v doc="$d" -v prev="${prevf:-}" -f "$HERE/extract.awk" "$DOCS/$d" > "$T/cur.$p" || exit 1
    if [ -n "$prevf" ]; then
        awk -F'\t' -v doc="$d" 'FNR == NR { seen[$1] = 1; next } FNR > 1 && $2 == doc && !($1 in seen) { print }' "$T/cur.$p" "$prevf" > "$T/ret.$p"
    else : > "$T/ret.$p"; fi
    # retired rows are filled too, then marked
    cat "$T/cur.$p" "$T/ret.$p" > "$T/all.$p"
    awk -v rules="$HERE/status.table" -v idx="$T/evidence" -f "$HERE/fill.awk" "$T/all.$p" > "$T/filled.$p" || exit 1
    nret=$(wc -l < "$T/ret.$p" | tr -d ' ')
    total=$(wc -l < "$T/filled.$p" | tr -d ' ')
    { echo "$HDR"
      awk -F'\t' -v OFS='\t' -v nret="$nret" -v total="$total" 'NR > total - nret { $10 = ($10 == "" ? "retired" : $10 "; retired") } { print }' "$T/filled.$p"
    } > "$T/out.$p"
    mv "$T/out.$p" "$o"
}
build ms memory-safety.md "$OUT/memory_safety.tsv"
build vs vmem-compressed-succinct-store-note.md "$OUT/vmem_store.tsv"
[ "$COV" = 1 ] && sh "$HERE/coverage.sh" -o "$OUT"
exit 0
