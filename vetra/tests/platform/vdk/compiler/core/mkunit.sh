#!/bin/sh
# mkunit.sh : builds the primitive-level program for a unit test of a subset of the bootstrap compiler parts (POSIX sh + awk).
#
# Usage: sh mkunit.sh -o OUT.vtra [-p part,part,...] [-d PARTS_DIR] [-q] FILE...
#   -o   the complete program to write
#   -p   the parts to include (default: every part of order.txt); the parts they require are added, transitively, and the result is
#        kept in order.txt order, so any part can be tested with only what it needs
#   -d   the directory of part files (default: platform/vdk/compiler/parts, or $PARTS_DIR)
#   -q   do not print the amalgam report
#   FILE test source files, appended in the given order after the generated unit; constant names in them are substituted with
#        constants.tbl (the test mains are valid primitive-level programs only after that step)
# The subset is assembled with tools/amalgam.sh (headers, order, duplicate names and the symbol budget are checked) in a private
# scratch directory. The amalgam report goes to standard error. Exit status: 0 ok, 1 a check or the assembly failed, 2 usage.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
TOOLS=${BOOTSTRAP_TOOLS:-$ROOT/platform/vdk/tools}
DIR=${PARTS_DIR:-$ROOT/platform/vdk/compiler/parts}
OUT=
PARTS=
QUIET=
usage() { echo "usage: mkunit.sh -o OUT.vtra [-p part,part,...] [-d PARTS_DIR] [-q] FILE..." >&2; exit 2; }
while [ "$#" -gt 0 ]; do
    case $1 in
        -o) [ "$#" -ge 2 ] || usage; OUT=$2; shift ;;
        -p) [ "$#" -ge 2 ] || usage; PARTS=$2; shift ;;
        -d) [ "$#" -ge 2 ] || usage; DIR=$2; shift ;;
        -q) QUIET=1 ;;
        --) shift; break ;;
        -*) usage ;;
        *) break ;;
    esac
    shift
done
[ -n "$OUT" ] || usage
TMP=$(mktemp -d "${TMPDIR:-/tmp}/mkunit.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM

. "$HERE/partlib.sh"
awk '{ sub(/#.*/, ""); gsub(/[ \t\r]/, ""); gsub(/\./, "/"); sub(/^.*\//, ""); if ($0 != "") print }' "$DIR/order.txt" > "$TMP/all"
# requirement closure, in order.txt order
for n in $(cat "$TMP/all"); do
    awk -v n="$n" '/^# REQUIRES/ { v = $0; sub(/^# REQUIRES[ \t]+/, "", v); gsub(/[ \t\r]/, "", v); if (v != "none") { gsub(/,/, " ", v); print n ": " v } }' "$(part_file "$DIR" "$n")"
done > "$TMP/reqs"
if [ -z "$PARTS" ]; then
    cp "$TMP/all" "$TMP/want"
else
    echo "$PARTS" | tr ',' '\n' > "$TMP/want"
    changed=1
    while [ "$changed" -eq 1 ]; do
        changed=0
        while read -r line; do
            n=${line%%:*}
            grep -qx "$n" "$TMP/want" || continue
            for r in ${line#*: }; do
                grep -qx "$r" "$TMP/want" || { echo "$r" >> "$TMP/want"; changed=1; }
            done
        done < "$TMP/reqs"
    done
fi
: > "$TMP/order.txt"
while read -r n; do grep -qx "$n" "$TMP/want" && echo "$n" >> "$TMP/order.txt"; done < "$TMP/all"
for n in $(cat "$TMP/want"); do grep -qx "$n" "$TMP/all" || { echo "mkunit: unknown part: $n" >&2; exit 1; }; done
mkdir "$TMP/dir"
cp "$TMP/order.txt" "$TMP/dir/order.txt"
cp "$DIR/constants.tbl" "$TMP/dir/constants.tbl"
for n in $(cat "$TMP/order.txt"); do cp "$(part_file "$DIR" "$n")" "$TMP/dir/$n.vtra"; done
if [ -n "$QUIET" ]; then
    sh "$TOOLS/amalgam.sh" --dir "$TMP/dir" --out "$TMP/unit.vtra" --arena-mb 48 >/dev/null || exit 1
else
    sh "$TOOLS/amalgam.sh" --dir "$TMP/dir" --out "$TMP/unit.vtra" --arena-mb 48 >&2 || exit 1
fi
cp "$TMP/unit.vtra" "$TMP/result.vtra"
for f in "$@"; do
    [ -f "$f" ] || { echo "mkunit: no such file: $f" >&2; exit 1; }
    awk -f "$TOOLS/subst_consts.awk" -v table="$DIR/constants.tbl" "$f" >> "$TMP/result.vtra" || { echo "mkunit: constant substitution failed for $f" >&2; exit 1; }
done
cp "$TMP/result.vtra" "$OUT"
