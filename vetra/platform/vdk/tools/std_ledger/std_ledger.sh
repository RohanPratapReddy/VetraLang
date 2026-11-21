#!/bin/sh
# std_ledger.sh : (re)generate docs/std/ledger/<language>.tsv for c, cpp, java and fortran (POSIX sh + awk; the extractors call clang, gcc, java, javap, jimage).
# Usage: sh std_ledger.sh [-o OUTDIR] [-r REPORTDIR] [-R RAWDIR] [-l C_HEADER_LIST] [-p CPP_HEADER_LIST] [-m "JAVA MODULES"] [-j JOBS] [-x EXTRA_RAW_DIR] LANG...   (LANG: c cpp java fortran all)
#   -o  ledger directory                  (default: <repo>/docs/std/ledger)
#   -r  report directory for the rows with area "other"   (default: OUTDIR/reports)
#   -R  raw data directory (java lists, extra rows)       (default: OUTDIR/raw)
# The ledger is append-only: rows of an existing OUTDIR/<lang>.tsv keep their position and ids, new entities are appended at the end (merge.awk).
# Extra rows: RAWDIR/extra_<lang>.tsv (raw rows: unit, name, kind, signature, arity, notes) are merged like extracted rows when the file exists.
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../../../.." && pwd)
OUT=$REPO/docs/std/ledger; REP=; RAW=; CLIST=; JMODS=; JOBS=4; CPPLIST=
while getopts o:r:R:l:m:j:p: o; do
    case $o in o) OUT=$OPTARG ;; r) REP=$OPTARG ;; R) RAW=$OPTARG ;; l) CLIST=$OPTARG ;; m) JMODS=$OPTARG ;; j) JOBS=$OPTARG ;; p) CPPLIST=$OPTARG ;;
        *) echo "usage: std_ledger.sh [-o OUTDIR] [-r REPORTDIR] [-R RAWDIR] [-l C_HEADER_LIST] [-m MODULES] [-j JOBS] LANG..." >&2; exit 2 ;; esac
done
shift $((OPTIND - 1))
[ "$#" -ge 1 ] || { echo "usage: std_ledger.sh [options] LANG... (c cpp java fortran all)" >&2; exit 2; }
[ -n "$REP" ] || REP=$OUT/reports
[ -n "$RAW" ] || RAW=$OUT/raw
LANGS=$*; [ "$LANGS" = all ] && LANGS="c cpp java fortran"
export LC_ALL=C
mkdir -p "$OUT" "$REP" "$RAW" || exit 99
TMP=$(mktemp -d "${TMPDIR:-/tmp}/ledger.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
for L in $LANGS; do
    case $L in
        c) sh "$HERE/extract_c.sh" -j "$JOBS" ${CLIST:+"$CLIST"} > "$TMP/raw" || exit 1 ;;
        cpp) sh "$HERE/extract_cpp.sh" ${CPPLIST:+"$CPPLIST"} > "$TMP/raw" || exit 1 ;;
        java) sh "$HERE/extract_java.sh" ${JMODS:+-m "$JMODS"} -R "$RAW" > "$TMP/raw" || exit 1 ;;
        fortran) sh "$HERE/extract_fortran.sh" > "$TMP/raw" || exit 1 ;;
        *) echo "std_ledger.sh: unknown language $L" >&2; exit 2 ;;
    esac
    [ -f "$RAW/extra_$L.tsv" ] && cat "$RAW/extra_$L.tsv" >> "$TMP/raw"
    sh "$HERE/ledger_build.sh" "$L" "$TMP/raw" -o "$OUT/$L.tsv" 2>&1 | grep -v "^ledger_build: $L" >&2
    awk -F'\t' '$8 == "other" { print $3 "\t" $4 "\t" $5 }' "$OUT/$L.tsv" | sort > "$REP/other_$L.tsv"
    echo "std_ledger: $L $(($(wc -l < "$OUT/$L.tsv") - 1)) rows, $(wc -l < "$REP/other_$L.tsv") with area other"
done
