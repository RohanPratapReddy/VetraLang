#!/bin/sh
# facades_to_vpi.sh : migrate the facade-plus-parts-folder form (<m>.vtra beside <m>/) to the directory package <m>/vpi.vtra
# (docs/conventions/modules-and-package-manager.md section 10). POSIX sh + awk.
# Usage: sh facades_to_vpi.sh [--apply | --check] [VETRA]
#   (default)  dry run: print one line per planned move, change nothing
#   --apply    move each facade to <m>/vpi.vtra and rewrite its head; idempotent (a module that already has <m>/vpi.vtra is skipped)
#   --check    exit 1 when a module of the migrated roots is still on the transitional form (the entry files named *_main stay)
# Rewrites in the moved facade: `$import: ./<m>/<c>;` and `$import: $<root>::<m>::<c>;` become `$module: <c>;` (`$pub $module` when a file
# outside the module imports <m>/<c> directly, so such importers keep working); deeper `./<m>/<c>/<d>` becomes `./<c>/<d>`; a sibling
# import `./<x>` becomes `../<x>` and `../<x>` becomes `../../<x>`. `$export` lines are copied unchanged, so the export surface is identical.
MODE=dry
case "${1:-}" in --apply) MODE=apply; shift;; --check) MODE=check; shift;; esac
HERE=$(cd "$(dirname "$0")" && pwd)
V=${1:-$(cd "$HERE/../../.." && pwd)}
cd "$V" || exit 2
LIST=$(mktemp "${TMPDIR:-/tmp}/f2pk.XXXXXX") || exit 2
IMPS=$(mktemp "${TMPDIR:-/tmp}/f2pk.XXXXXX") || exit 2
trap 'rm -f "$LIST" "$IMPS"' EXIT
find std platform non_std engines cli -path '*/src/*' -name '*.vtra' ! -path '*/tests/*' 2>/dev/null | LC_ALL=C sort | while read -r f; do
    d=${f%.vtra}; b=${d##*/}
    [ -d "$d" ] || continue
    case "$b" in *_main|main|vpi) continue;; esac
    grep -q "^$f\( \|$\)" "$HERE/facades_to_vpi.keep" 2>/dev/null && continue
    echo "$f"
done > "$LIST"
if [ "$MODE" = check ]; then
    [ -s "$LIST" ] && { sed 's/^/transitional facade: /' "$LIST"; exit 1; }
    echo "facades_to_vpi: 0 transitional facades"; exit 0
fi
# every import line of the tree: file<TAB>text
find . -type f -name '*.vtra' | sed 's|^\./||' | while read -r f; do grep -E '^[ 	]*(\$import|at )' "$f" | sed "s|^|$f	|"; done > "$IMPS"
n=0
while read -r f; do
    d=${f%.vtra}; m=${d##*/}
    if [ -f "$d/vpi.vtra" ]; then continue; fi
    n=$((n + 1))
    if [ "$MODE" = dry ]; then echo "would move $f -> $d/vpi.vtra"; continue; fi
    awk -F'\t' -v m="$m" -v fac="$f" -v own="/src/$m/" '
        $1 != fac && $1 !~ own { c = $2
            while (match(c, /[A-Za-z_][A-Za-z0-9_]*(::|\/)[A-Za-z_][A-Za-z0-9_]*/)) {
                t = substr(c, RSTART, RLENGTH); c = substr(c, RSTART + 1)
                split(t, x, /::|\//); if (x[1] == m) print x[2] }
        }' "$IMPS" | sort -u > "$LIST.pub"
    if [ -d .git ] || git -C "$V" rev-parse --git-dir >/dev/null 2>&1; then git mv "$f" "$d/vpi.vtra" 2>/dev/null || mv "$f" "$d/vpi.vtra"; else mv "$f" "$d/vpi.vtra"; fi
    awk -v m="$m" -v pubf="$LIST.pub" '
        BEGIN { while ((getline l < pubf) > 0) pub[l] = 1 }
        function mod(c, rest) { return (pub[c] ? "$pub " : "") "$module: " c ";" rest }
        /^\$import:/ {
            line = $0; rest = ""
            if (match(line, /;.*/)) { rest = substr(line, RSTART + 1); line = substr(line, 1, RSTART) }
            p = line; sub(/^\$import:[ \t]*/, "", p); sub(/;$/, "", p)
            if (p ~ ("^\\./" m "/[A-Za-z_][A-Za-z0-9_]*$")) { sub(/^.*\//, "", p); print mod(p, rest); next }
            if (p ~ ("^\\$[A-Za-z_]+::" m "::[A-Za-z_][A-Za-z0-9_]*$")) { sub(/^.*::/, "", p); print mod(p, rest); next }
            if (p ~ ("^\\./" m "/")) { sub("^\\./" m "/", "./", p); print "$import: " p ";" rest; next }
            if (p ~ /^\.\.\//) { print "$import: ../" p ";" rest; next }
            if (p ~ /^\.\/[A-Za-z_]/) { sub(/^\.\//, "../", p); print "$import: " p ";" rest; next }
        }
        { print }' "$d/vpi.vtra" > "$d/vpi.vtra.new" && mv "$d/vpi.vtra.new" "$d/vpi.vtra"
    echo "moved $f -> $d/vpi.vtra"
done < "$LIST"
rm -f "$LIST.pub"
echo "facades_to_vpi: $n module(s) $( [ $MODE = apply ] && echo migrated || echo planned )"
# Part files of a migrated module that import a sibling by the root-qualified form `$<root>::<m>::<part>` are rewritten to the relative form
# (`./<part>`, `../<part>` from a nested folder): through the facade the root-qualified form re-enters the package that is being initialised (import cycle).
if [ "$MODE" = apply ]; then
    find std platform non_std engines cli -path '*/src/*/vpi.vtra' ! -path '*/tests/*' | LC_ALL=C sort | while read -r vpi; do
        d=${vpi%/vpi.vtra}; m=${d##*/}
        case "$d" in */src/*/*) continue;; esac
        find "$d" -type f -name '*.vtra' > "$LIST.parts"; find "$d" -type f \( -name '*.vtra' -o -name '*.stamp' \) > "$LIST.todo"
        while read -r p; do
            [ "$p" = "$vpi" ] && continue
            awk -v m="$m" -v self="$p" -v dir="$d" -v partsf="$LIST.parts" '
                BEGIN { while ((getline l < partsf) > 0) have[l] = 1
                    rel = substr(self, length(dir) + 2); depth = gsub(/\//, "/", rel); pre = "./"; for (i = 0; i < depth; i++) pre = (i == 0 ? "" : pre) "../" }
                /^\$import:[ \t]*\$[A-Za-z_]+::/ {
                    q = $0; sub(/^\$import:[ \t]*\$[A-Za-z_]+::/, "", q)
                    if (index(q, m "::") == 1) {
                        r = substr(q, length(m) + 3); rest = ""
                        if (match(r, /;.*/)) { rest = substr(r, RSTART); r = substr(r, 1, RSTART - 1) }
                        if (r ~ /^[A-Za-z_][A-Za-z0-9_]*(::[A-Za-z_][A-Za-z0-9_]*)*$/) {
                            f = r; gsub(/::/, "/", f)
                            if ((dir "/" f ".vtra") in have || (dir "/" f "/vpi.vtra") in have) { print "$import: " pre f rest; next }
                        }
                    }
                }
                { print }' "$p" > "$p.new" && { cmp -s "$p" "$p.new" && rm -f "$p.new" || mv "$p.new" "$p"; }
        done < "$LIST.todo"
    done
    rm -f "$LIST.parts" "$LIST.todo"
fi
