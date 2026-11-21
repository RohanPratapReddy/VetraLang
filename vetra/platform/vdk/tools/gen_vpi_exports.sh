#!/bin/sh
# gen_vpi_exports.sh : writes the package surface of every vpi.vtra (like Python __init__.py): a marked block `# exports: begin` .. `# exports: end`
# placed after the `$module` lines with `$export: { ... };` (own part files: types, error constants, public constants, documented entry functions of
# docs/.vetra/<package>/INTERFACES.md) and `$reexport: { ... };` (a few main names per child package). Packages under 25 public names get `$export: $all;`.
# A vpi.vtra that already carries an `$export`/`$reexport` outside the marked block is left alone.
# Usage: sh gen_vpi_exports.sh [--dry-run] [--apply] [--check] [root ...]    (default: dry-run, roots std non_std engines platform cli of the vetra tree)
#   dry-run: print the blocks; --apply: rewrite the files; --check: exit 1 when a file differs from the generated surface.
# POSIX sh and awk; deterministic and idempotent.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
DOCV=$VETRA/../docs/.vetra
MODE=dry
ROOTS=
for a in "$@"; do case $a in --apply) MODE=apply ;; --check) MODE=check ;; --dry-run) MODE=dry ;; *) ROOTS="$ROOTS $a" ;; esac; done
[ -n "$ROOTS" ] || ROOTS="std non_std engines platform cli"
export LC_ALL=C
cd "$VETRA" || exit 2
TMP=$(mktemp -d "${TMPDIR:-/tmp}/genvpi.XXXXXX") || exit 2
trap 'rm -rf "$TMP"' EXIT
for r in $ROOTS; do find "$r" -name vpi.vtra -not -path '*/tests/*'; done | sort > "$TMP/list"
# deepest first so a child surface exists before its parent is composed
awk '{ n = gsub(/\//, "/"); print n "\t" $0 }' "$TMP/list" | sort -t "	" -k1,1nr -k2,2 | cut -f2 > "$TMP/order"
mkdir "$TMP/s"
BAD=0
while read -r pk; do
    d=$(dirname "$pk")
    key=$(echo "$d" | tr '/' '_')
    parts=""
    kids=""
    for m in $(sed -n 's/^[ \t]*\(\$pub[ \t]*\)\{0,1\}\$module[ \t]*:[ \t]*\([A-Za-z_][A-Za-z0-9_]*\)[ \t]*;.*/\2/p' "$pk"); do
        if [ -f "$d/$m.vtra" ]; then parts="$parts $d/$m.vtra"
        elif [ -f "$d/$m/vpi.vtra" ]; then kids="$kids $(echo "$d/$m" | tr '/' '_')"; fi
    done
    doc=/dev/null; [ -f "$DOCV/$d/INTERFACES.md" ] && doc=$DOCV/$d/INTERFACES.md
    own=/dev/null
    : > "$TMP/s/$key.kids"
    for k in $kids; do [ -f "$TMP/s/$k.pick" ] && { echo "$k" >> "$TMP/s/$key.kids"; }; done
    # shellcheck disable=SC2086
    awk -v doc="$doc" -v kidsfile="$TMP/s/$key.kids" -v sdir="$TMP/s" -v outpick="$TMP/s/$key.pick" '
    function add(kind, n) { if (n ~ /^_/ || n ~ /_impl$/ || (n in seen)) return; seen[n] = 1; cnt[kind]++; lst[kind, cnt[kind]] = n; total++ }
    BEGIN {
        while ((getline l < doc) > 0) { while (match(l, /`[A-Za-z_][A-Za-z0-9_]*[(`]/)) { t = substr(l, RSTART + 1, RLENGTH - 2); documented[t] = 1; l = substr(l, RSTART + RLENGTH - 1) } }
        close(doc)
    }
    /^\$/ {
        line = $0; sub(/^\$pub[ \t]+/, "", line)
        if (match(line, /^\$(struct|enum|trait|type)[: \t]+[A-Za-z_][A-Za-z0-9_]*/)) { t = substr(line, RSTART, RLENGTH); sub(/^[^ \t:]*[: \t]+/, "", t); add("T", t); next }
        if (match(line, /^\$fn:[ \t]*"[A-Za-z_][A-Za-z0-9_]*"/)) { t = substr(line, RSTART, RLENGTH); sub(/^[^"]*"/, "", t); sub(/"$/, "", t); add("F", t); next }
        if (match(line, /^\$const:[ \t]*[A-Za-z_][A-Za-z0-9_]*[ \t]+[A-Za-z_][A-Za-z0-9_]*[ \t]*<-/)) { t = substr(line, RSTART, RLENGTH); sub(/[ \t]*<-$/, "", t); sub(/^.*[ \t]/, "", t); add((t ~ /^(ERR|E)_/) ? "E" : "C", t) }
    }
    END {
        out = ""; n = 0
        for (i = 1; i <= cnt["T"]; i++) { out = out (n++ ? ", " : "") lst["T", i] }
        for (i = 1; i <= cnt["E"]; i++) { out = out (n++ ? ", " : "") lst["E", i] }
        for (i = 1; i <= cnt["C"]; i++) if (cnt["C"] <= 30 || (lst["C", i] in documented)) { out = out (n++ ? ", " : "") lst["C", i] }
        for (i = 1; i <= cnt["F"]; i++) if (lst["F", i] in documented) { out = out (n++ ? ", " : "") lst["F", i] }
        if (out == "") for (i = 1; i <= cnt["F"] && i <= 12; i++) { out = out (n++ ? ", " : "") lst["F", i] }
        # reexports: a few main names per child
        re = ""; rn = 0
        while ((getline k < kidsfile) > 0) {
            f = sdir "/" k ".pick"; c = 0
            while ((getline nm < f) > 0 && c < 4) { re = re (rn++ ? ", " : "") nm; c++ }
            close(f)
        }
        if (total < 25) mode = "all"; else mode = "list"
        print (total == 0 && rn > 0) ? "none" : mode > (outpick ".mode")
        close(outpick ".mode")
        # pick of this package for its parent: its own names, else its reexported names
        s = out; if (s == "") s = re
        m = split(s, a, ", "); for (i = 1; i <= m && i <= 4; i++) if (a[i] != "") print a[i] > outpick
        close(outpick)
        print out > (outpick ".own"); print re > (outpick ".re"); close(outpick ".own"); close(outpick ".re")
    }' $parts /dev/null
    [ -f "$TMP/s/$key.pick" ] || : > "$TMP/s/$key.pick"
done < "$TMP/order"
# render, compare, apply
while read -r pk; do
    d=$(dirname "$pk"); key=$(echo "$d" | tr '/' '_')
    mode=$(cat "$TMP/s/$key.pick.mode"); own=$(cat "$TMP/s/$key.pick.own"); re=$(cat "$TMP/s/$key.pick.re")
    # an existing surface outside the marked block: keep
    if awk '/^# exports: begin/{b=1} /^# exports: end/{b=0; next} !b && /^[ \t]*\$(export|reexport)[ \t]*:/ {f=1} END{exit !f}' "$pk"; then continue; fi
    {
        echo "# exports: begin"
        case $mode in
            all) echo '$export: $all;' ;;
            list) echo "$own" | awk -F', ' '{ l = "$export: {"; for (i = 1; i <= NF; i++) { w = " " $i (i < NF ? "," : ""); if (length(l w) > 130) { print l; l = "   " w } else l = l w } print l " };" }' ;;
        esac
        [ -n "$re" ] && echo "$re" | awk -F', ' '{ l = "$reexport: {"; for (i = 1; i <= NF; i++) { w = " " $i (i < NF ? "," : ""); if (length(l w) > 130) { print l; l = "   " w } else l = l w } print l " };" }'
        echo "# exports: end"
    } > "$TMP/block"
    [ "$mode" = none ] && [ -z "$re" ] && continue
    # new file: drop the old block, insert the new one after the last $module line (else after the $lang line)
    awk -v blk="$TMP/block" '
        { L[NR] = $0 }
        END {
            skip = 0; last = 0; lang = 0
            for (i = 1; i <= NR; i++) {
                if (L[i] ~ /^# exports: begin/) skip = 1
                if (!skip) { k++; K[k] = L[i]; if (L[i] ~ /^[ \t]*(\$pub[ \t]+)?\$module[ \t]*:/) last = k; if (!lang && L[i] ~ /^\$lang[ \t]*:/) lang = k }
                if (L[i] ~ /^# exports: end/) skip = 0
            }
            at = last ? last : lang
            for (i = 1; i <= k; i++) { print K[i]; if (i == at) { while ((getline b < blk) > 0) print b } }
            if (at == 0) while ((getline b < blk) > 0) print b
        }' "$pk" > "$TMP/new"
    # drop a blank line left doubled by a removed block
    cat -s "$TMP/new" > "$TMP/new2"
    case $MODE in
        dry) echo "== $pk"; cat "$TMP/block" ;;
        check) cmp -s "$TMP/new2" "$pk" || { echo "gen_vpi_exports: stale surface: $pk"; BAD=1; } ;;
        apply) cmp -s "$TMP/new2" "$pk" || cat "$TMP/new2" > "$pk" ;;
    esac
done < "$TMP/list"
exit $BAD
