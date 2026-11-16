#!/bin/sh
# check_layout.sh : verify the vetra tree against the tables of the scaffolding document (POSIX sh + awk + grep).
#
# Usage: sh check_layout.sh [-r VETRA] [-s SCAFFOLDING] [-c] [-W]
#   -r  the vetra directory to check            (default: the one that holds this tools directory)
#   -s  scaffolding document                    (default: ../docs/vetra/vetra-codebase-scaffolding.md next to the vetra directory)
#   -c  complete mode: every expected module file must exist (default: missing files are only counted)
#   -W  deny warnings: the warning codes PKORPHAN, PKLEGACY and PKOUTSIDE count as violations (default: printed on stderr as "warning <CODE> <path>")
# Checks (name rules over the whole tree: PYFILE, CFILE, KEBAB, STRAYROOT, EMPTYFILE, see check_layout.awk): EXTRAFILE (a module .vtra that no table names and that is not a part inside a module folder), EXTRADIR (unknown top-level
# folder), CASE (two paths equal ignoring case), DIGITS (a digit in a name inside the module folders and tests/, except the
# spec-mandated tokens of layout_digit_names.table), DMPREF (a file mentions the private notes folder), MISSING (with -c).
# Directory packages (the facade file pk.vtra, rules of bootstrap/tools/pk_rules.awk): PKAMBIG (<m>.vtra beside <m>/pk.vtra, or mod, index or lib beside
# pk.vtra), PKRESERVED (a folder or child named pk), PKMODMISSING and PKMODDUP ($module lines), PKHEADER (a $pkg header in a nested pk.vtra);
# warnings PKORPHAN, PKLEGACY, PKOUTSIDE (stderr; violations with -W).
# Exceptions: layout.allow. Output lines "<CODE> <path>", sorted; last line "check_layout: <n> violations, <m> expected files missing".
# Exit 0 clean, 1 violations, 2 usage error.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../.." && pwd)
AWK=${AWK:-awk}
export LC_ALL=C
SCAF=; COMPLETE=0; DENYW=0
while getopts r:s:cW o; do
    case $o in r) VETRA=$OPTARG ;; s) SCAF=$OPTARG ;; c) COMPLETE=1 ;; W) DENYW=1 ;; *) echo "usage: check_layout.sh [-r VETRA] [-s SCAFFOLDING] [-c] [-W]" >&2; exit 2 ;; esac
done
[ -n "$SCAF" ] || SCAF=$VETRA/../docs/vetra/vetra-codebase-scaffolding.md
[ -d "$VETRA" ] || { echo "check_layout.sh: no such directory: $VETRA" >&2; exit 2; }
[ -f "$SCAF" ] || { echo "check_layout.sh: no such scaffolding: $SCAF" >&2; exit 2; }
TMP=$(mktemp -d "${TMPDIR:-/tmp}/layout.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM
( cd "$VETRA" && find . -path ./.git -prune -o -mindepth 1 -type f -print | sed 's|^\./|f |' | sort
  cd "$VETRA" && find . -path ./.git -prune -o -mindepth 1 -type d -print | sed 's|^\./|d |; s|$|/|' | sort ) > "$TMP/inv"
( cd "$VETRA" && find . -path ./.git -prune -o -mindepth 1 -type f -empty -print | sed "s|^\./||" | sort ) > "$TMP/empty"
# files that mention the notes folder: the pattern is assembled so that this script does not mention it itself
PAT=$(printf '\\.d%s/' mp)
( cd "$VETRA" && grep -rIlE "$PAT" . 2>/dev/null | sed 's|^\./||' | sort ) > "$TMP/dmp"
$AWK -f "$HERE/check_layout.awk" -v scaf="$SCAF" -v inv="$TMP/inv" -v digits="$HERE/layout_digit_names.table" -v allow="$HERE/layout.allow" \
    -v dmp="$TMP/dmp" -v empty="$TMP/empty" -v complete="$COMPLETE" /dev/null > "$TMP/out"
grep -v '^#missing' "$TMP/out" > "$TMP/viol"
miss=$(sed -n 's/^#missing //p' "$TMP/out")
# directory packages: the rules of pk_rules.awk (PK_RULES overrides the location); skipped with a note when the file is absent
PKR=${PK_RULES:-$HERE/../../bootstrap/tools/pk_rules.awk}
if [ -f "$PKR" ]; then
    sed -n "s/^f //p" "$TMP/inv" > "$TMP/pkfiles"
    $AWK -f "$PKR" -v root="$VETRA" -v files="$TMP/pkfiles" /dev/null | $AWK -F"\t" -v deny="$DENYW" -v we="$TMP/pkwarn" '
        function code(id) { if (id ~ /AMBIGUOUS/) return "PKAMBIG"; if (id ~ /RESERVED/) return "PKRESERVED"; if (id ~ /MODULE_MISSING/) return "PKMODMISSING"
            if (id ~ /MODULE_DUPLICATE/) return "PKMODDUP"; if (id ~ /HEADER/) return "PKHEADER"; if (id ~ /ORPHAN/) return "PKORPHAN"; if (id ~ /LEGACY/) return "PKLEGACY"; return "PKOUTSIDE" }
        { line = code($2) " " $3; if ($1 == "ERR" || deny == 1) print line; else print line >> we }' >> "$TMP/viol"
    LC_ALL=C sort -o "$TMP/viol" "$TMP/viol"
    [ -s "$TMP/pkwarn" ] && sed "s/^/warning /" "$TMP/pkwarn" | sort -u >&2
else echo "check_layout: pk_rules.awk not found, directory-package rules skipped" >&2
fi
cat "$TMP/viol"
n=$(wc -l < "$TMP/viol" | tr -d ' ')
echo "check_layout: $n violations, $miss expected files missing"
[ "$n" -eq 0 ]
