#!/bin/sh
# map_names.sh : first mapping pass. Fills vetra_module and vetra_name of ledger rows whose source name exists as a public name of vetra/std (POSIX sh + awk).
# Usage: sh map_names.sh [-d LEDGERDIR] [-s STDDIR] LANG...      (default LEDGERDIR: <repo>/docs/std/ledger; STDDIR: <repo>/vetra/std)
# Index: every declaration ($fn:"name", $struct:Name, $enum:Name, $trait:Name, $type:Name, $const:...:name) of the .vtra files below STDDIR, attributed to the nearest
# ancestor folder that holds a vpi.vtra (the module, written relative to STDDIR); an explicit "$export: { ... };" list of that facade restricts the names, "$export: $all;" does not.
# Match rule: C rows: the vetra name c_<name> or <name>; the other languages: <name> (last component without scope); the match must be unique in the whole index
# (a name declared in two modules is ambiguous and is not mapped). Only rows with empty vetra_module and vetra_name are changed; status stays as it is (precise status: a later tool).
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../../../.." && pwd)
OUT=$REPO/docs/std/ledger; STD=$REPO/vetra/std
while getopts d:s: o; do case $o in d) OUT=$OPTARG ;; s) STD=$OPTARG ;; *) echo "usage: map_names.sh [-d LEDGERDIR] [-s STDDIR] LANG..." >&2; exit 2 ;; esac; done
shift $((OPTIND - 1))
[ "$#" -ge 1 ] || { echo "usage: map_names.sh [-d LEDGERDIR] [-s STDDIR] LANG..." >&2; exit 2; }
export LC_ALL=C
TMP=$(mktemp -d "${TMPDIR:-/tmp}/mapnames.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
( cd "$STD" && find . -name vpi.vtra | sed 's|^\./||; s|/vpi.vtra$||' | sort ) > "$TMP/modules"
: > "$TMP/index"
while read -r m; do
    # explicit export list of the facade (empty file: $all)
    awk '/^\$export:/ && /\$all/ { all = 1 } /^\$export:[ \t]*\{/ { inb = 1 } inb { t = t " " $0 } /\}[ \t]*;/ { if (inb) { inb = 0 } } END { if (all || t == "") exit 0; gsub(/^[^{]*\{|\}.*$/, "", t); n = split(t, a, /[, \t]+/); for (i = 1; i <= n; i++) if (a[i] != "") print a[i] }' "$STD/$m/vpi.vtra" > "$TMP/exp"
    find "$STD/$m" -name '*.vtra' | sort | while read -r f; do
        # only files whose nearest facade folder is this module
        d=$(dirname "$f"); nm=$d
        while [ "$nm" != "$STD" ] && [ ! -f "$nm/vpi.vtra" ]; do nm=$(dirname "$nm"); done
        [ "$nm" = "$STD/$m" ] || continue
        sed -n -E 's/^\$(pub )?(fn|struct|enum|trait|type|const|static)[:]"?([A-Za-z_][A-Za-z0-9_]*)"?.*/\3/p' "$f"
    done | sort -u | awk -v m="$m" -v ef="$TMP/exp" 'BEGIN { while ((getline l < ef) > 0) ex[l] = 1; ne = length(ex) } ne == 0 || ($1 in ex) { print $1 "\t" m }'
done < "$TMP/modules" >> "$TMP/index"
sort -u "$TMP/index" > "$TMP/index.s"
for L in "$@"; do
    f=$OUT/$L.tsv
    [ -f "$f" ] || { echo "map_names: no $f" >&2; continue; }
    awk -F'\t' -v OFS='\t' -v lang="$L" -v idx="$TMP/index.s" '
        BEGIN { while ((getline l < idx) > 0) { split(l, a, "\t"); cnt[a[1]]++; mod[a[1]] = a[2] } }
        NR == 1 { print; next }
        {
            if ($9 == "" && $10 == "" && $5 ~ /^(function|method|macro|constant|typedef|type|struct|class|enum|enumerator|variable|operator|intrinsic|trait)$/) {
                n = $4; sub(/^.*(::|\.)/, "", n); sub(/^(struct|union|enum) /, "", n)
                c1 = (lang == "c") ? "c_" n : n
                hit = ""
                if (cnt[c1] == 1) hit = c1; else if (lang == "c" && cnt[n] == 1) hit = n
                if (hit != "") { $9 = mod[hit]; $10 = hit; $13 = $13 (($13 != "") ? ";" : "") "map=exact_name" }
            }
            print
        }' "$f" > "$TMP/out.$L" && mv "$TMP/out.$L" "$f"
    echo "map_names: $L $(awk -F'\t' 'NR > 1 && $9 != ""' "$f" | wc -l) of $(($(wc -l < "$f") - 1)) rows mapped"
done
