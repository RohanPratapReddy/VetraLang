#!/bin/sh
# extract_java.sh : raw ledger rows of the public and protected API of the exported packages of the java.* modules of the default runtime.
# Usage: sh extract_java.sh [-m "MODULE ..."] [-R RAWDIR]     stdout: package TAB name TAB kind TAB signature TAB arity TAB notes (unsorted)
#   -m  modules to read (default: every java.* module of "java --list-modules")
#   -R  also write the raw lists RAWDIR/java_exports.txt (module TAB exported package) and RAWDIR/java_classes.txt (module TAB class)
# Sources: java --list-modules, java --describe-module (exports lines without "to"), jimage list <JAVA_HOME>/lib/modules, javap -protected -constants.
HERE=$(cd "$(dirname "$0")" && pwd)
MODS=; RAW=
while getopts m:R: o; do case $o in m) MODS=$OPTARG ;; R) RAW=$OPTARG ;; *) echo "usage: extract_java.sh [-m MODULES] [-R RAWDIR]" >&2; exit 2 ;; esac; done
JAVA=${JAVA:-java}
JH=$(dirname "$(dirname "$(readlink -f "$(command -v "$JAVA")")")")
[ -n "$MODS" ] || MODS=$($JAVA --list-modules | sed 's/@.*//' | grep '^java\.' | LC_ALL=C sort)
TMP=$(mktemp -d "${TMPDIR:-/tmp}/ledger_java.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
export LC_ALL=C
for m in $MODS; do
    $JAVA --describe-module "$m" | awk -v m="$m" '$1 == "exports" && NF == 2 { print m "\t" $2 }'
done | sort > "$TMP/exports"
jimage list "$JH/lib/modules" | awk '
    /^Module: / { m = $2; next }
    /\.class$/ { c = $1; sub(/\.class$/, "", c); if (c ~ /(^|\/)(module-info|package-info)$/ || c ~ /\$[0-9]/) next; p = c; sub(/\/[^\/]*$/, "", p); gsub(/\//, ".", p); gsub(/\//, ".", c); print m "\t" p "\t" c }' | sort > "$TMP/allclasses"
awk -F'\t' 'NR == FNR { e[$1 SUBSEP $2] = 1; next } ($1 SUBSEP $2) in e { print $1 "\t" $3 }' "$TMP/exports" "$TMP/allclasses" > "$TMP/classes"
if [ -n "$RAW" ]; then mkdir -p "$RAW"; cp "$TMP/exports" "$RAW/java_exports.txt"; cp "$TMP/classes" "$RAW/java_classes.txt"; fi
for m in $MODS; do
    awk -F'\t' -v m="$m" '$1 == m { print $2 }' "$TMP/classes" > "$TMP/args.$m"
    [ -s "$TMP/args.$m" ] || continue
    xargs -n 400 javap -protected -constants --module "$m" < "$TMP/args.$m" 2>/dev/null | awk -v module="$m" -f "$HERE/java_rows.awk"
done
