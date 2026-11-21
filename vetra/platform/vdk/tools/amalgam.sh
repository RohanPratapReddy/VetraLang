#!/bin/sh
# amalgam.sh : builds platform/vdk/compiler/unit/compiler.vtra from the nested part tree of platform/vdk/compiler/parts (POSIX sh + awk).
#
# Usage: sh amalgam.sh [--check] [--budget] [--dir DIR] [--order FILE] [--consts FILE] [--out FILE] [--arena-mb N] [--entry FUNCTION|none]
#   (no mode)  generate: check the parts, substitute constants, write the generated unit, print the symbol budget
#   --check    regenerate into a temporary file and compare it with the committed generated unit; exit 1 if it is stale or missing
#   --budget   run every check and print the budget, write nothing
#   --dir      directory of the part tree (<path>.vtra, nested folders allowed) and the default order and constants files   (default platform/vdk/compiler/parts)
#   --order    order file: one part path per line, nested like foundation/runtime/state or foundation.runtime.state (no extension; the leaf is the part name), '#' comments and blank lines ignored; the ONLY ordering authority
#   --consts   constants table for subst_consts.awk                                            (default <dir>/constants.tbl)
#   --out      generated unit                                                                  (default platform/vdk/compiler/unit/compiler.vtra)
#   --arena-mb the --arena-mb the primitive compiler will be given (default 48): sets the symbol ceiling and the source cap
#   --entry    the function the unit's appended `main` returns (called with argc and argv); `none` appends no main. Default: `dr_run` when the
#              committed part directory is used (no --dir), otherwise none, so test units add their own main
#
# Part header (leading '#' comment lines of every part file, before any code):
#   # PART <name>              required, equals the file name without .vtra
#   # LEVEL L0|L1|L2|L3|L4       optional language level the part is written in
#   # OWNER <agent-id>         optional
#   # REQUIRES <a>,<b>|none    required; every named part must come EARLIER in the order file
#   # PROVIDES <prefix>_*,...  required; every function, struct and buffer name of the part must match one pattern
# Checks: headers, order file (known, unique, requirements earlier), duplicate global names across parts, locals/parameters named like
# a global, PROVIDES prefixes. Budget: estimated live symbols (every global, field, parameter and local counts, see amalgam_check.awk)
# against the primitive compiler's table ceiling (16,384 at the default 17 MiB arena, 32,768 from --arena-mb 34) and the source size
# against the source region (4,194,304 bytes at 17 MiB, scaled by arena-mb/17 and rounded up to 4096).
# Exit status: 0 ok, 1 any check failed, 2 usage error. The generated unit starts with a 'generated, do not edit' header.

HERE=$(cd "$(dirname "$0")" && pwd)
BOOT=$(cd "$HERE/.." && pwd)
DIR=$BOOT/compiler/parts
ORDER=
CONSTS=
OUT=$BOOT/compiler/unit/compiler.vtra
MODE=generate
ARENA=48
EXTRA_ALLOW=
ENTRY=
DIR_GIVEN=

usage() { echo "usage: amalgam.sh [--check|--budget] [--dir DIR] [--order FILE] [--consts FILE] [--out FILE] [--arena-mb N] [--entry FUNCTION|none]" >&2; exit 2; }
while [ "$#" -gt 0 ]; do
    case $1 in
        --check) MODE=check ;;
        --budget) MODE=budget ;;
        --dir) [ "$#" -ge 2 ] || usage; DIR=$2; DIR_GIVEN=1; shift ;;
        --entry) [ "$#" -ge 2 ] || usage; ENTRY=$2; shift ;;
        --order) [ "$#" -ge 2 ] || usage; ORDER=$2; shift ;;
        --consts) [ "$#" -ge 2 ] || usage; CONSTS=$2; shift ;;
        --out) [ "$#" -ge 2 ] || usage; OUT=$2; shift ;;
        --arena-mb) [ "$#" -ge 2 ] || usage; ARENA=$2; shift ;;
        *) usage ;;
    esac
    shift
done
case $ARENA in ''|*[!0-9]*) echo "amalgam: --arena-mb needs a number" >&2; exit 2 ;; esac
[ "$ARENA" -ge 17 ] && [ "$ARENA" -le 64 ] || { echo "amalgam: --arena-mb must be in 17..64" >&2; exit 2; }
[ -n "$ORDER" ] || ORDER=$DIR/order.txt
[ -n "$CONSTS" ] || CONSTS=$DIR/constants.tbl
[ -f "$ORDER" ] || { echo "amalgam: error: order file not found: $ORDER" >&2; exit 1; }
[ -f "$CONSTS" ] || { echo "amalgam: error: constants table not found: $CONSTS" >&2; exit 1; }

TMP=$(mktemp -d "${TMPDIR:-/tmp}/amalgam.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM
ERRS=0
fail() { echo "amalgam: error: $*" >&2; ERRS=$((ERRS + 1)); }

# ---- order file -> $TMP/paths (one nested part path per line, folders separated by '/', '.' accepted as a separator),
#      $TMP/names (the leaf names: the part names every header, REQUIRES line and the generated unit use), $TMP/map (leaf TAB path)
awk '{ sub(/#.*/, ""); gsub(/[ \t\r]/, ""); gsub(/\./, "/"); if ($0 != "") print }' "$ORDER" > "$TMP/paths"
[ -s "$TMP/paths" ] || fail "order file lists no parts: $ORDER"
# a bare leaf name that has no file beside the order file is looked up in the nested tree (it must be unique there)
: > "$TMP/paths.resolved"
while read -r path; do
    case $path in
        */*|*[!a-z0-9_]*) echo "$path" >> "$TMP/paths.resolved" ;;
        *) if [ -f "$DIR/$path.vtra" ]; then echo "$path" >> "$TMP/paths.resolved"
           else
               found=$(cd "$DIR" && find . -name "$path.vtra" | sed 's|^\./||; s|\.vtra$||')
               case $found in
                   '') echo "$path" >> "$TMP/paths.resolved" ;;
                   *"
"*) fail "part name $path is ambiguous in $DIR: $(echo $found)" ;;
                   *) echo "$found" >> "$TMP/paths.resolved" ;;
               esac
           fi ;;
    esac
done < "$TMP/paths"
mv "$TMP/paths.resolved" "$TMP/paths"
awk '{ n = $0; sub(/^.*\//, "", n); printf "%s\t%s\n", n, $0 }' "$TMP/paths" > "$TMP/map"
cut -f1 "$TMP/map" > "$TMP/names"
dups=$(LC_ALL=C sort "$TMP/names" | uniq -d)
for d in $dups; do fail "part listed twice in the order file (the leaf name must be unique across folders): $d"; done
while read -r path; do
    case $path in *[!a-z0-9_/]*|[!a-z]*|*/|*//*|*/[!a-z]*) fail "bad part path '$path' (lowercase letters, digits, underscore; each folder and the part must start with a letter)" ;; esac
    [ -f "$DIR/$path.vtra" ] || fail "part file not found: $DIR/$path.vtra"
done < "$TMP/paths"
[ "$ERRS" -eq 0 ] || exit 1
pf() { awk -F'\t' -v n="$1" '$1 == n { print d "/" $2 ".vtra"; exit }' d="$DIR" "$TMP/map"; }

# ---- headers -> $TMP/meta, requirement order
: > "$TMP/meta"
idx=0
: > "$TMP/seen"
while read -r name; do
    idx=$((idx + 1))
    awk -v want="$name" -v file="$name.vtra" '
        /^[ \t]*$/ { next }
        /^#/ {
            if (match($0, /^# (PART|LEVEL|OWNER|REQUIRES|PROVIDES)[ \t]+/)) {
                key = $2; val = $0; sub(/^# [A-Z]+[ \t]+/, "", val); gsub(/[ \t\r]+$/, "", val)
                if (key in seen) printf "error: %s: header field %s repeated\n", file, key
                seen[key] = val
            }
            next
        }
        { exit }
        END {
            if (!("PART" in seen)) printf "error: %s: missing header field PART\n", file
            else if (seen["PART"] != want) printf "error: %s: PART is %s, expected %s\n", file, seen["PART"], want
            if (!("REQUIRES" in seen)) printf "error: %s: missing header field REQUIRES\n", file
            if (!("PROVIDES" in seen)) printf "error: %s: missing header field PROVIDES\n", file
            if (("LEVEL" in seen) && seen["LEVEL"] !~ /^L[0-4]$/) printf "error: %s: LEVEL must be L0, L1, L2, L3 or L4\n", file
            if ("PROVIDES" in seen) {
                n = split(seen["PROVIDES"], p, ",")
                for (i = 1; i <= n; i++) if (p[i] !~ /^[A-Za-z][A-Za-z0-9]*_(\*|[A-Za-z0-9_]+)$/) printf "error: %s: bad PROVIDES pattern %s\n", file, p[i]
            }
            req = ("REQUIRES" in seen) ? seen["REQUIRES"] : ""
            gsub(/[ \t]/, "", req); if (req == "none") req = ""
            printf "META\t%s\t%s\t%s\n", want, ("PROVIDES" in seen) ? seen["PROVIDES"] : "", req
        }' "$(pf "$name")" > "$TMP/hdr"
    grep '^error:' "$TMP/hdr" | while read -r line; do echo "amalgam: $line" >&2; done
    grep -q '^error:' "$TMP/hdr" && ERRS=$((ERRS + 1))
    awk -F'\t' '/^META/ { printf "part\t%s\t%s\n", $2, $3 }' "$TMP/hdr" >> "$TMP/meta"
    req=$(awk -F'\t' '/^META/ { print $4 }' "$TMP/hdr")
    for r in $(echo "$req" | tr ',' ' '); do
        if ! grep -qx "$r" "$TMP/names"; then fail "part $name requires unknown part $r"
        elif ! grep -qx "$r" "$TMP/seen"; then fail "part $name requires $r, which is not earlier in the order file"
        fi
    done
    echo "$name" >> "$TMP/seen"
done < "$TMP/names"

# ---- declarations, duplicates, budget
: > "$TMP/decls"
while read -r name; do
    awk -f "$HERE/decls.awk" -v label="$name" "$(pf "$name")" >> "$TMP/decls"
done < "$TMP/names"
case $ARENA in
    1[7-9]|2*|30|31|32|33) CEIL=16384 ;;
    *) CEIL=32768 ;;
esac
awk -f "$HERE/amalgam_check.awk" "$TMP/meta" "$TMP/decls" > "$TMP/check"
grep '^error:' "$TMP/check" | while read -r line; do echo "amalgam: $line" >&2; done
grep -q '^error:' "$TMP/check" && ERRS=$((ERRS + 1))
[ "$ERRS" -eq 0 ] || exit 1

# ---- substitute constants part by part and assemble
{
    echo "# generated, do not edit: produced by tools/amalgam.sh from the part files under compiler/parts;"
    echo "# change a part (or constants.tbl, order.txt) and run 'sh tools/amalgam.sh' again; 'amalgam.sh --check' proves this file is current."
    echo "# parts, in order: $(tr '\n' ' ' < "$TMP/names" | sed 's/ $//')"
} > "$TMP/unit"
while read -r name; do
    echo "# ---- part: $name ----" >> "$TMP/unit"
    awk -f "$HERE/subst_consts.awk" -v table="$CONSTS" "$(pf "$name")" >> "$TMP/unit" 2> "$TMP/subst.err" || {
        sed "s|^|amalgam: error: |" "$TMP/subst.err" >&2; ERRS=$((ERRS + 1)); }
done < "$TMP/names"
[ "$ERRS" -eq 0 ] || exit 1

# ---- the entry: `main` returns the entry function's result (parts cannot provide `main`: the part header grammar needs a prefix)
[ -n "$ENTRY" ] || { [ -n "$DIR_GIVEN" ] && ENTRY=none || ENTRY=dr_run; }
if [ "$ENTRY" != none ]; then
    case $ENTRY in *[!a-z0-9_]*|[!a-z]*) fail "bad --entry name '$ENTRY'" ;; esac
    grep -q "^\$fn:\"$ENTRY\"" "$TMP/unit" || fail "entry function not defined by any part: $ENTRY"
    {
        echo "# ---- entry ----"
        printf '$fn:"main"(int64 argc, ptr argv) -> int64 {\n    $ret %s(argc, argv);\n}\n' "$ENTRY"
    } >> "$TMP/unit"
fi
[ "$ERRS" -eq 0 ] || exit 1
PARTS=$(wc -l < "$TMP/names" | tr -d ' ')
LINES=$(wc -l < "$TMP/unit" | tr -d ' ')
BYTES=$(wc -c < "$TMP/unit" | tr -d ' ')
CAP=$(awk -v a="$ARENA" 'BEGIN { c = int(4194304 * a / 17); if (c % 4096) c = c - c % 4096 + 4096; printf "%d", c }')
TOTALS=$(sed -n 's/^TOTALS //p' "$TMP/check")
EST=$(echo "$TOTALS" | sed 's/.*estimated=//')
echo "amalgam: parts=$PARTS lines=$LINES bytes=$BYTES"
echo "amalgam: $TOTALS"
awk -v e="$EST" -v c="$CEIL" -v a="$ARENA" 'BEGIN { printf "amalgam: symbol budget: %d of %d live symbols (%.1f%%) at --arena-mb %d\n", e, c, 100 * e / c, a }'
echo "amalgam: source budget: $BYTES of $CAP bytes"
if [ "$EST" -gt "$CEIL" ]; then fail "over the symbol ceiling: $EST > $CEIL (use a larger --arena-mb or split the unit)"; fi
if [ "$BYTES" -gt "$CAP" ]; then fail "over the source region: $BYTES > $CAP bytes"; fi
if [ $((EST * 100)) -gt $((CEIL * 80)) ] && [ "$EST" -le "$CEIL" ]; then echo "amalgam: warning: symbol use is above 80% of the ceiling" >&2; fi
[ "$ERRS" -eq 0 ] || exit 1

case $MODE in
    budget) exit 0 ;;
    check)
        if [ ! -f "$OUT" ]; then echo "amalgam: error: generated unit missing: $OUT" >&2; exit 1; fi
        if cmp -s "$TMP/unit" "$OUT"; then echo "amalgam: generated unit is up to date"; exit 0; fi
        echo "amalgam: error: generated unit is stale: $OUT (run sh tools/amalgam.sh)" >&2
        exit 1 ;;
    *)
        mkdir -p "$(dirname "$OUT")" || exit 1
        cp "$TMP/unit" "$OUT" || exit 1
        echo "amalgam: wrote $OUT"
        exit 0 ;;
esac
