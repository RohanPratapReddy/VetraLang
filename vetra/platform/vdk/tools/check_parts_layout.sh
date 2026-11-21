#!/bin/sh
# check_parts_layout.sh : checks the nested layout of the bootstrap compiler part tree (POSIX sh + awk).
#
# Usage: sh check_parts_layout.sh [--write] [--dir DIR]
#   (no mode)  check; exit 1 on any finding
#   --write    (re)write the vpi.vtra module list of every folder of the tree from the files it holds, then check
#   --dir      part tree (default platform/vdk/compiler/parts)
# Checks: every part listed in order.txt exists; every .vtra file of the tree is listed in order.txt or in unlisted.txt (no orphans);
# the leaf names are unique; the REQUIRES line of every listed part names only parts listed above it (amalgam.sh checks the same, repeated
# here so the layout check stands alone); every folder holding parts or part folders has a vpi.vtra whose `$module:` lines are exactly
# the .vtra files and sub-folders beside it, and an `$export` statement.
HERE=$(cd "$(dirname "$0")" && pwd)
DIR=$(cd "$HERE/../compiler/parts" && pwd)
WRITE=
while [ "$#" -gt 0 ]; do
    case $1 in
        --write) WRITE=1 ;;
        --dir) [ "$#" -ge 2 ] || { echo "usage: check_parts_layout.sh [--write] [--dir DIR]" >&2; exit 2; }; DIR=$(cd "$2" && pwd); shift ;;
        *) echo "usage: check_parts_layout.sh [--write] [--dir DIR]" >&2; exit 2 ;;
    esac
    shift
done
TMP=$(mktemp -d "${TMPDIR:-/tmp}/partslayout.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
ERRS=0
fail() { echo "check_parts_layout: $*" >&2; ERRS=$((ERRS + 1)); }
clean() { awk '{ sub(/#.*/, ""); gsub(/[ \t\r]/, ""); gsub(/\./, "/"); if ($0 != "") print }' "$1"; }

clean "$DIR/order.txt" > "$TMP/listed"
[ -f "$DIR/unlisted.txt" ] && clean "$DIR/unlisted.txt" > "$TMP/unlisted" || : > "$TMP/unlisted"
( cd "$DIR" && find . -name '*.vtra' ! -name vpi.vtra | sed 's|^\./||; s|\.vtra$||' | LC_ALL=C sort ) > "$TMP/files"
while read -r p; do [ -f "$DIR/$p.vtra" ] || fail "listed in order.txt but missing: $p"; done < "$TMP/listed"
while read -r p; do
    grep -qx "$p" "$TMP/listed" || grep -qx "$p" "$TMP/unlisted" || fail "orphan part (in neither order.txt nor unlisted.txt): $p"
done < "$TMP/files"
sed 's|^.*/||' "$TMP/files" | LC_ALL=C sort | uniq -d | while read -r d; do echo "check_parts_layout: leaf name used twice: $d" >&2; done
[ -z "$(sed 's|^.*/||' "$TMP/files" | LC_ALL=C sort | uniq -d)" ] || ERRS=$((ERRS + 1))

# REQUIRES only earlier parts (leaf names)
sed 's|^.*/||' "$TMP/listed" > "$TMP/leaves"
: > "$TMP/seen"
while read -r p; do
    leaf=${p##*/}
    req=$(awk '/^# REQUIRES/ { v = $0; sub(/^# REQUIRES[ \t]+/, "", v); gsub(/[ \t\r]/, "", v); print v; exit }' "$DIR/$p.vtra" 2>/dev/null)
    [ -n "$req" ] || fail "no REQUIRES line: $p"
    if [ "$req" != none ]; then
        for r in $(echo "$req" | tr ',' ' '); do grep -qx "$r" "$TMP/seen" || fail "$p requires $r, which is not listed above it"; done
    fi
    echo "$leaf" >> "$TMP/seen"
done < "$TMP/listed"

# folders: every directory that holds a part (directly or below)
( cd "$DIR" && find . -name '*.vtra' ! -name vpi.vtra | sed 's|^\./||; s|/[^/]*$||' | LC_ALL=C sort -u | awk '{ n = split($0, a, "/"); d = ""; for (i = 1; i <= n; i++) { d = (d == "" ? a[i] : d "/" a[i]); print d } }' | LC_ALL=C sort -u ) > "$TMP/dirs"
echo . >> "$TMP/dirs"
while read -r d; do
    if [ "$d" = . ]; then dd=$DIR; else dd=$DIR/$d; fi
    ( cd "$dd" && for f in *.vtra; do [ -f "$f" ] && [ "$f" != vpi.vtra ] && echo "${f%.vtra}"; done ) 2>/dev/null > "$TMP/mods.files"
    ( cd "$dd" && for s in */; do [ -d "$s" ] && echo "${s%/}"; done ) 2>/dev/null | while read -r s; do
        sub=$s; [ "$d" = . ] || sub=$d/$s
        grep -q "^$sub\$\|^$sub/" "$TMP/dirs" && echo "$s"
    done > "$TMP/mods.dirs"
    cat "$TMP/mods.files" "$TMP/mods.dirs" | LC_ALL=C sort > "$TMP/mods.want"
    [ -s "$TMP/mods.want" ] || continue
    if [ -n "$WRITE" ]; then
        rel=$d; [ "$d" = . ] && rel=parts
        {
            echo '$lang: 1;'
            echo "# bootstrap compiler part tree: module $rel. The modules below are the part files and sub-folders beside this file; the generated unit joins the parts in order.txt order."
            while read -r m; do echo "\$pub \$module: $m;"; done < "$TMP/mods.want"
            echo '$export: $all;'
        } > "$dd/vpi.vtra"
    fi
    if [ ! -f "$dd/vpi.vtra" ]; then fail "folder without vpi.vtra: $d"; continue; fi
    sed 's/#.*//' "$dd/vpi.vtra" | sed -n 's/^[ \t]*\(\$pub\(([a-z]*)\)\{0,1\}[ \t]\{1,\}\)\{0,1\}\$module[ \t]*:[ \t]*\([A-Za-z0-9_]*\)[ \t]*;.*/\3/p' | LC_ALL=C sort > "$TMP/mods.have"
    if ! cmp -s "$TMP/mods.want" "$TMP/mods.have"; then
        fail "module list of $d/vpi.vtra differs from its folder: $(diff "$TMP/mods.have" "$TMP/mods.want" | grep '^[<>]' | tr '\n' ' ')"
    fi
    grep -q '^[ \t]*\$export' "$dd/vpi.vtra" || fail "no \$export statement: $d/vpi.vtra"
done < "$TMP/dirs"
if [ "$ERRS" -eq 0 ]; then echo "check_parts_layout: ok ($(wc -l < "$TMP/listed" | tr -d ' ') parts, $(wc -l < "$TMP/dirs" | tr -d ' ') modules)"; exit 0; fi
echo "check_parts_layout: $ERRS finding(s)" >&2
exit 1
