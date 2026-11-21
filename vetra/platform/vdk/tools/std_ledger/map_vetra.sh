#!/bin/sh
# map_vetra.sh : first mapping pass of a ledger file onto the Vetra modules (POSIX sh + awk). Fills vetra_module and vetra_name where empty; status stays unmapped.
# Usage: sh map_vetra.sh LEDGER_FILE...
# Sources: python rows: the module table of docs/std/core/stdlib-coverage.md (python module -> code folder) with the names of the Python-to-Vetra tables of the module doc
#          and exact-name matches against the $export lists of the vpi.vtra files of that folder; other rows: area_modules.table (area -> module);
#          libraries rows: the function module table of the same document (library name found in the doc of the function module).
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
export LC_ALL=C
COV=$ROOT/docs/std/core/stdlib-coverage.md
STD=$ROOT/vetra/std
DOCS=$ROOT/docs/std
TMP=$(mktemp -d "${TMPDIR:-/tmp}/mapv.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
# python module -> doc, folder
awk -F'|' '/^\| `[A-Za-z_.0-9]+` \|/ && NF >= 6 { m = $2; gsub(/[ `]/, "", m); d = $3; gsub(/[ `]/, "", d); c = $4; gsub(/[ `]/, "", c); if (c != "-" && c != "" && d != "none" && d != "-") print m "\t" d "\t" c }' "$COV" | sort -u > "$TMP/pymods"
# function module table (section 5)
awk -F'|' '/^\| `[a-z_]+` \| [a-z_-]+\/std-/ { k = $2; gsub(/[ `]/, "", k); d = $3; gsub(/[ ]/, "", d); c = $4; gsub(/[ ]/, "", c); print k "\t" d "\t" c }' "$COV" > "$TMP/funmods"
# exports per folder
find "$STD" -name vpi.vtra | while read -r f; do
    d=${f#$STD/}; d=${d%/vpi.vtra}
    awk -v D="$d" '/^\$export:/ { on = 1 } on { line = $0; if (on == 1) sub(/^\$export: *\{?/, "", line); on = 2; e = (line ~ /\}/); sub(/\}.*$/, "", line); n = split(line, a, ","); for (i = 1; i <= n; i++) { g = a[i]; gsub(/[ \t]/, "", g); if (g != "") print D "\t" g } if (e) on = 0 }' "$f"
done | sort -u > "$TMP/exports"
for LED in "$@"; do
    awk -F'\t' -v OFS='\t' -v COV="$COV" -v DOCS="$DOCS" -v PYMODS="$TMP/pymods" -v FUNMODS="$TMP/funmods" -v EXPORTS="$TMP/exports" -v AREAS="$HERE/area_modules.table" '
    BEGIN {
        while ((getline l < PYMODS) > 0) { split(l, a, "\t"); pyd[a[1]] = a[2]; pyf[a[1]] = a[3] }
        while ((getline l < AREAS) > 0) { if (l ~ /^#/) continue; split(l, a, "\t"); am[a[1]] = a[2] }
        for (m in pyd) docset[pyd[m]] = 1
        for (D in docset) {
            df = DOCS "/" D
            while ((getline l < df) > 0) {
                if (l !~ /^\| `/) continue
                n = split(l, c, "|")
                if (n < 4) continue
                c1 = c[2]; c2 = c[3]
                if (!match(c1, /`[^`]+`/)) continue
                p = substr(c1, RSTART + 1, RLENGTH - 2)
                sub(/\(.*$/, "", p); sub(/^.*\./, "", p); gsub(/[^A-Za-z0-9_]/, "", p)
                if (!match(c2, /`[^`]+`/)) continue
                v = substr(c2, RSTART + 1, RLENGTH - 2)
                if (!match(v, /[A-Za-z_][A-Za-z0-9_]*/)) continue
                v = substr(v, RSTART, RLENGTH)
                if (p != "" && !((D SUBSEP p) in dm)) dm[D SUBSEP p] = v
            }
            close(df)
        }
        while ((getline l < EXPORTS) > 0) { split(l, a, "\t"); ex[a[1] SUBSEP a[2]] = 1 }
        nf = 0
        while ((getline l < FUNMODS) > 0) { split(l, a, "\t"); nf++; fk[nf] = a[1]; fd[nf] = a[2]; fc[nf] = a[3]; docfile = DOCS "/" a[2]; txt = ""; while ((getline ln < docfile) > 0) txt = txt " " ln; close(docfile); ftxt[nf] = tolower(txt) }
    }
    function modof(unit,   u, p) { u = unit; sub(/\.[A-Z].*$/, "", u); while (u != "") { if (u in pyf) return u; if (!sub(/\.[^.]*$/, "", u)) break } return "" }
    NR == 1 { print; next }
    {
        lang = $2; unit = $3; name = $4; area = $8; vm = $9; vn = $10
        if (vm == "") {
            if (lang == "python" && $12 == "" ) {
                m = modof(unit)
                if (m != "") { vm = pyf[m]; if ((pyd[m] SUBSEP name) in dm) vn = dm[pyd[m] SUBSEP name]; else if ((vm SUBSEP name) in ex) vn = name; else if ((vm SUBSEP tolower(m) "_" name) in ex) vn = tolower(m) "_" name }
            }
            if (vm == "" && $13 ~ /library=|library-knowledge/) {
                ln = unit; if (match($13, /library=[^;]+/)) ln = substr($13, RSTART + 8, RLENGTH - 8); ln = tolower(ln)
                if (!(ln in lm)) { lm[ln] = ""; for (i = 1; i <= nf; i++) if (index(ftxt[i], ln) > 0 && length(ln) > 2) { lm[ln] = fc[i]; break } }
                vm = lm[ln]
            }
            if (vm == "" && area != "other" && area in am) vm = am[area]
        }
        $9 = vm; $10 = vn; print
    }' "$LED" > "$TMP/out" && mv "$TMP/out" "$LED"
done
