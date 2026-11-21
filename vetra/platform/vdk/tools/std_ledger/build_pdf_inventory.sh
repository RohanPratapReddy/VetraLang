#!/bin/sh
# build_pdf_inventory.sh : join every name of the owner documents with the ledgers (POSIX sh + awk).
# Usage: sh build_pdf_inventory.sh                 write docs/std/ledger/pdf_inventory.tsv (rows of other writers stay; rows of the same pdf, name, kind and language are refreshed, new rows are appended)
#        sh build_pdf_inventory.sh --missing DIR   write DIR/<language>.missing.tsv: raw rows (ledger_build.sh format) for the names that no ledger row covers yet
# Names come from collect_pdf_names.sh. A name is covered by: the namespace row of a module, package, header, crate or library (unit = name); an exact unit.name (Intl.Collator);
# the best row of that name in the language ledger and its libraries ledger (type-like kinds first; unit globalThis, builtins, std and core preferred); the topic ledger for algorithm families;
# the row of unit owner-documents of the same language (names that no standard or library row of the ledgers carries).
HERE=$(cd "$(dirname "$0")" && pwd)
L=$(cd "$HERE/../../../../.." && pwd)/docs/std/ledger
export LC_ALL=C
MODE=inventory; MDIR=
if [ "$1" = "--missing" ]; then MODE=missing; MDIR=$2; mkdir -p "$MDIR"; fi
TMP=$(mktemp -d "${TMPDIR:-/tmp}/pdfinv.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
sh "$HERE/collect_pdf_names.sh" 2> "$TMP/collect.err" > "$TMP/names" || exit 1
EXIST=$L/pdf_inventory.tsv; [ -f "$EXIST" ] || EXIST=/dev/null
LEDGERS=
for f in "$L"/*.tsv; do
    case $(basename "$f") in pdf_inventory.tsv) continue ;; esac
    LEDGERS="$LEDGERS $f"
done
# shellcheck disable=SC2086
awk -F'\t' -v MODE="$MODE" -v MDIR="$MDIR" -v NAMES="$TMP/names" -v EXIST="$EXIST" -v OUT="$TMP/inv" '
function rank(k, u,   r) {
    r = (k == "class" || k == "struct" || k == "enum" || k == "trait" || k == "interface" || k == "type" || k == "template" || k == "typedef") ? 1 : (k == "macro" || k == "exception") ? 2 : (k == "function" || k == "algorithm" || k == "container" || k == "decorator") ? 3 : (k == "constant" || k == "variable" || k == "intrinsic" || k == "enumerator") ? 4 : (k == "namespace") ? 5 : 8
    if (u == "globalThis" || u == "builtins") r -= 0.5
    else if (u ~ /^std::[a-z_]+$/ || u == "std") r -= 0.4
    else if (u ~ /^core(::[a-z_]+)?$/) r -= 0.3
    return r
}
function resolve(eco, name, kind,   key, i) {
    key = eco SUBSEP name
    if (eco == "topic" || eco == "julia" || eco == "other") {
        if (("topic" SUBSEP name) in nsany) return nsany["topic" SUBSEP name]
        return ""
    }
    if (kind == "lib" && eco == "typescript") { if (("typescript" SUBSEP "lib:" name) in tslib) return tslib["typescript" SUBSEP "lib:" name] }
    if (kind == "library" || kind == "module" || kind == "package" || kind == "crate" || kind == "header" || kind == "tool" || kind == "lib") {
        if (key in ns) return ns[key]
        if (key in unitrow) return unitrow[key]
        if ((eco SUBSEP "<" name ">") in best) return best[eco SUBSEP "<" name ">"]
        if ((eco SUBSEP name) in odid) return odid[eco SUBSEP name]
        return ""
    }
    if ((eco SUBSEP name) in full) return full[eco SUBSEP name]
    if (key in best) return best[key]
    if (key in odid) return odid[key]
    return ""
}
FILENAME != cur { cur = FILENAME; srcno = (FILENAME == NAMES) ? 2 : (FILENAME == EXIST) ? 3 : 1; hdr = 1 }
srcno == 1 {
    if (hdr) { hdr = 0; next }
    id = $1; lang = $2; unit = $3; name = $4; kind = $5
    if (unit == "owner-documents") { odid[lang SUBSEP name] = id; idset[id] = 1; row[id] = $9 "\t" $10 "\t" $11; next }
    idset[id] = 1; row[id] = $9 "\t" $10 "\t" $11
    if (lang == "topic") { nsany["topic" SUBSEP name] = id; next }
    if (kind == "namespace" && unit == name && !((lang SUBSEP name) in ns)) ns[lang SUBSEP name] = id
    if (!((lang SUBSEP unit) in unitrow)) unitrow[lang SUBSEP unit] = id
    if (lang == "typescript" && unit == "lib" && kind == "namespace") tslib[lang SUBSEP "lib:" name] = id
    r = rank(kind, unit); key = lang SUBSEP name
    if (!(key in best) || r < brank[key]) { best[key] = id; brank[key] = r }
    key = lang SUBSEP unit "." name
    if (!(key in full)) full[key] = id
    next
}
srcno == 2 {
    pdf = $1; page = $2; name = $3; eco = $4; kind = $5
    nk++; kp[nk] = pdf; kg[nk] = page; kn[nk] = name; ke[nk] = eco; kk[nk] = kind
    mk = eco SUBSEP name SUBSEP kind; pdfs[mk] = (mk in pdfs) ? ((index(" " pdfs[mk] " ", " " pdf " ") ? pdfs[mk] : pdfs[mk] " " pdf)) : pdf
    next
}
srcno == 3 {
    if (hdr) { hdr = 0; next }
    ne++; erow[ne] = $0
    e = $9; lg = ""; if (match($9, /lang=[a-z]+/)) lg = substr($9, RSTART + 5, RLENGTH - 5); else if ($5 != "") { lg = $5; sub(/:.*$/, "", lg) }
    ekey[$1 SUBSEP $3 SUBSEP $4 SUBSEP lg] = ne
    next
}
END {
    if (MODE == "missing") {
        for (i = 1; i <= nk; i++) {
            eco = ke[i]; name = kn[i]; kind = kk[i]; mk = eco SUBSEP name SUBSEP kind
            if (resolve(eco, name, kind) != "" || (mk in done)) continue
            done[mk] = 1
            f = MDIR "/" eco ".missing.tsv"
            if (eco == "topic" || eco == "julia" || eco == "other") {
                if (kind == "algorithm") printf "%s\t%s\talgorithm\t%s\t\tsource=owner-document; pdf=%s\n", kp[i], name, name, pdfs[mk] > f
                else printf "%s\t%s\tnamespace\tlibrary %s\t\tsource=owner-document; ecosystem=%s; pdf=%s\n", name, name, name, eco, pdfs[mk] > f
                continue
            }
            if (kind == "library" || kind == "tool") printf "%s\t%s\tnamespace\tlibrary %s\t\tsource=library-knowledge-unverified; api=index-only; pdf=%s\n", name, name, name, pdfs[mk] > f
            else {
                k2 = (kind == "global") ? "variable" : (kind == "module" || kind == "package" || kind == "crate" || kind == "header" || kind == "lib") ? "namespace" : kind
                printf "owner-documents\t%s\t%s\t%s\t\tsource=owner-document; pdf=%s\n", name, k2, name, pdfs[mk] > f
            }
        }
        exit 0
    }
    print "pdf\tpage\tname\tkind\tledger_id\tvetra_module\tvetra_name\tstatus\tnotes" > OUT
    for (j = 1; j <= ne; j++) rowout[j] = erow[j]
    nadd = 0
    for (i = 1; i <= nk; i++) {
        eco = ke[i]; name = kn[i]; kind = kk[i]
        id = resolve(eco, name, kind)
        vm = ""; vn = ""; st = "missing_ledger"
        if (id != "") { split(row[id], rr, "\t"); vm = rr[1]; vn = rr[2]; st = rr[3] }
        line = kp[i] "\t" kg[i] "\t" name "\t" kind "\t" id "\t" vm "\t" vn "\t" st "\tlang=" eco
        key = kp[i] SUBSEP name SUBSEP kind SUBSEP eco
        if (key in ekey) rowout[ekey[key]] = line
        else if (!(key in addseen)) { addseen[key] = 1; nadd++; added[nadd] = line }
    }
    for (j = 1; j <= ne; j++) print rowout[j] > OUT
    for (j = 1; j <= nadd; j++) print added[j] > OUT
}' $LEDGERS "$TMP/names" "$EXIST" || exit 1
if [ "$MODE" = inventory ]; then
    mv "$TMP/inv" "$L/pdf_inventory.tsv"
    echo "build_pdf_inventory: $(($(wc -l < "$L/pdf_inventory.tsv") - 1)) rows, $(awk -F'\t' 'NR > 1 && $5 == ""' "$L/pdf_inventory.tsv" | wc -l) without ledger id -> $L/pdf_inventory.tsv" >&2
fi
