#!/bin/sh
# error_registry_check.sh : checks the tree against the registry file err.vrg (POSIX sh + awk, deterministic).
#
# Usage: sh error_registry_check.sh [-r VETRA] [-d DOC] [-g FILE]
#   -r  the vetra directory to check   (default: the one that holds this tools directory)
#   -d  the conventions document       (default: ../docs/conventions/error-handling-and-diagnostics.md next to the vetra directory)
#   -g  the registry file              (default: platform/vre/registry/err.vrg of the vetra directory)
# Environment: REGISTRY_TOOL (a built registry_tool) or BOOT_COMPILER (see registry_common.sh).
# Violations, one line "<CODE> <detail>" (sorted); the last line is "error_registry_check: <n> violations". Exit 0 clean, 1 violations, 2 usage.
#   SAMENAME   two different names on one (namespace, local) pair of the registry
#   BANDOVERLAP  two bands of the band table overlap, or a band ends before it starts
#   MISSING    an error constant of the tree is not in the registry (name unknown, or its number differs from the row)
#   UNPARSED   an error constant whose value is not an integer literal and not an enum alias
#   OUTBAND    a registered number lies outside its band, or an assigned row sits in a reserved band
#   LOCALCODE  a registry row with local number zero, or a comment that calls an error number local or provisional (a module registers its band first)
#   VERIFY     err.vrg fails verification (status and index printed)
#   TABLE      the generated tables in the conventions document are missing or out of date
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
DOC=; REG=
while getopts r:d:g: o; do case $o in r) VETRA=$OPTARG ;; d) DOC=$OPTARG ;; g) REG=$OPTARG ;; *) echo "usage: error_registry_check.sh [-r VETRA] [-d DOC] [-g FILE]" >&2; exit 2 ;; esac; done
[ -n "$DOC" ] || DOC=$VETRA/../docs/conventions/error-handling-and-diagnostics.md
[ -n "$REG" ] || REG=$VETRA/platform/vre/registry/err.vrg
[ -d "$VETRA" ] && [ -f "$DOC" ] && [ -f "$REG" ] || { echo "error_registry_check.sh: missing tree, document or registry file" >&2; exit 2; }
export LC_ALL=C
. "$HERE/registry_common.sh"
V=$WORK/viol
: > "$V"
verify=$("$REGISTRY_TOOL" verify "$REG" 2>&1) || echo "VERIFY $verify" >> "$V"
if "$REGISTRY_TOOL" dump "$REG" > "$WORK/dump" 2>/dev/null; then
    sh "$HERE/extract_errors.sh" -r "$VETRA" -d "$DOC" > "$WORK/seed" || exit 2
    awk -F'\t' -v out="$V" '
    FILENAME == ARGV[1] {
        if ($1 == "N") { bs[$2 + 0] = $3 + 0; be[$2 + 0] = $4 + 0; bstat[$2 + 0] = $6 + 0; nb++ }
        if ($1 == "R") {
            key = $2 SUBSEP $3
            if (key in held && held[key] != $4) print "SAMENAME ns " $2 " local " $3 " " held[key] " " $4 >> out
            held[key] = $4; local[$4] = $3 + 0
            if ($3 + 0 == 0) print "LOCALCODE " $4 " local number zero" >> out
            rb[$4] = $17 + 0; rc[$4] = $2 * 4294967296 + $3; rs[$4] = $6 + 0
        }
        next
    }
    FILENAME == ARGV[2] {
        if ($1 == "C") { v = $6 + 0; if (v < 0) v = -v; if (!($5 in local) || local[$5] != v) print "MISSING " $3 ":" $4 " " $5 " " $6 >> out }
        if ($1 == "X") print "UNPARSED " $3 ":" $4 " " $5 " " $6 >> out
        next
    }
    END {
        prev = -1
        for (i = 0; i < nb; i++) {
            if (be[i] < bs[i]) print "BANDOVERLAP band " i " ends before it starts" >> out
            if (i > 0 && bs[i] <= pe) print "BANDOVERLAP bands " (i - 1) " and " i >> out
            pe = be[i]
        }
        for (n in rb) {
            b = rb[n]
            if (!(b in bs) || rc[n] < bs[b] || rc[n] > be[b]) print "OUTBAND " n " outside band " b >> out
            else if (bstat[b] == 1 && rs[n] == 0) print "OUTBAND " n " assigned in a reserved band " b >> out
        }
    }' "$WORK/dump" "$WORK/seed"
    # provisional wording in the comments of the files that hold error constants
    cut -f3 "$WORK/seed" | sed -n '/\.vtra$/p' | sort -u > "$WORK/efiles"
    ( cd "$VETRA" && while IFS= read -r f; do [ -f "$f" ] && grep -n -i -E '^[[:space:]]*#.*(local code|local slot|local number|are local until|provisional [^ ]* ?(E[0-9]+|band)|until the registry (owner )?allots)' "$f" | sed "s|^|$f:|"; done < "$WORK/efiles" ) | cut -c1-120 | sed 's|^|LOCALCODE |' >> "$V"
    # the generated tables of the document
    "$REGISTRY_TOOL" doctable "$REG" > "$WORK/table" 2>/dev/null
    awk '/<!-- err\.vrg table: end -->/ { on = 0 } on { print } /<!-- err\.vrg table: begin -->/ { on = 1; seen = 1 } END { if (!seen) exit 3 }' "$DOC" > "$WORK/doctable" || echo "TABLE markers missing in the document" >> "$V"
    cmp -s "$WORK/table" "$WORK/doctable" || echo "TABLE the generated tables are out of date" >> "$V"
else
    echo "VERIFY the text view of the registry cannot be produced" >> "$V"
fi
sort -u "$V" > "$WORK/sorted"
cat "$WORK/sorted"
n=$(wc -l < "$WORK/sorted" | tr -d ' ')
echo "error_registry_check: $n violations"
[ "$n" -eq 0 ]
