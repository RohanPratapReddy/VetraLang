# doc_examples.awk : find, extract and classify the ```vetra blocks of markdown documents.
# Usage: awk -f doc_common.awk -f doc_examples.awk -v mode=dirs|index -v out=DIR -v kw=gate_keywords.table -v rungs=rungs.table FILE...
#   mode=dirs    print the directory of every block under DIR (the caller creates them)
#   mode=index   write every block to DIR/<doc stem>/<section dir>/<ordinal>.vtra and print one line per block:
#                  block-id|doc path|section id|ordinal|first line|last line|class|reason
# A block is a fenced block whose fence starts in column one and whose info string is vetra or vtra with an optional mark (fragment, eol, eol fragment, invalid; see tests/platform/vdk/frontend/corpus.sh); a fence indented under a list
# item is tracked as a fence (so headings inside it are not headings) but is not a block, and is counted on stderr as "indented".
# block-id = <section id>:<ordinal in section>. The written file holds the body lines, each ended by a newline, nothing else.
#
# Classes (exactly one per block; the first rule that applies wins). "Code" below is the body with comments removed (a # outside a
# string starts a comment).
#   pseudo     a line that is only "..."
#   gated      the code matches a row of gate_keywords.table; reason = the labels, comma separated; the gate is in the reason too as
#              "G<rung>" first, e.g. "G7:$stmac,$fn"; the manifest status is gated:<highest rung>
#   program    a top-level "$fn:" named main (a "$fn:" at the start of a line)
#   test       an item "$test:" anywhere
#   module     a top-level $import or $export, or a top-level $fn other than main
#   decl-only  top-level items exist and are all type, trait, constant or alias declarations
#   fragment   anything else: statements or expressions, or a block without top-level items (also an empty block)
function code_of(s,   n, i, c, q) {
    if (index(s, "#") == 0) return s
    n = length(s); q = 0
    for (i = 1; i <= n; i++) {
        c = substr(s, i, 1)
        if (c == "\\" && q) { i++; continue }
        if (c == "\"") q = !q
        else if (c == "#" && !q) return substr(s, 1, i - 1)
    }
    return s
}
function rank(r,   i) { for (i = 1; i <= nr; i++) if (rg[i] == r) return i; return 0 }
function load(   line, n, a, i, pat) {
    while ((getline line < kw) > 0) {
        if (line ~ /^#/ || line ~ /^[ \t]*$/) continue
        n = split(line, a, "|")
        pat = a[1]
        for (i = 2; i <= n - 2; i++) pat = pat "|" a[i]
        nk++; kre[nk] = pat; krg[nk] = a[n - 1]; klb[nk] = a[n]
    }
    close(kw)
    while ((getline line < rungs) > 0) {
        if (line ~ /^#/ || line ~ /^[ \t]*$/) continue
        split(line, a, "|"); nr++; rg[nr] = a[1]
    }
    close(rungs)
}
function classify(   i, j, ln, c, l, hit, best, br, labels, topfn, ismain, istest, isimp, isfn, items, decls, w, n, seen) {
    cls = "fragment"; reason = ""
    best = 0; labels = ""; topfn = 0; ismain = 0; istest = 0; isimp = 0; items = 0; decls = 0; hit = 0
    for (i = 1; i <= nb; i++) {
        ln = body[i]
        if (ln ~ /^[ \t]*\.\.\.[ \t]*$/) { cls = "pseudo"; reason = "ellipsis line " i; return }
    }
    for (i = 1; i <= nb; i++) {
        c = code_of(body[i])
        for (j = 1; j <= nk; j++) if (c ~ kre[j]) {
            if (!(j in seen)) { seen[j] = 1; hit = 1; if (rank(krg[j]) > best) { best = rank(krg[j]); br = krg[j] } }
        }
        if (c ~ /^\$fn:[ \t]*"?main"?([ \t(\[]|$)/ || c ~ /^\$fn:[ \t]*"main"/) ismain = 1
        else if (c ~ /^\$fn:/) topfn = 1
        if (c ~ /(^|[ \t])\$test:/) istest = 1
        if (c ~ /^\$(import|export)([ \t:{]|$)/) isimp = 1
        if (c ~ /^\$[a-z_]+[:( \t]/ && c !~ /^\$(var|let|val|buf|reg)[: \t]/ && c !~ /^\$@/ ) {
            items++
            w = c; sub(/^\$/, "", w); sub(/[^a-z_].*/, "", w)
            if (w ~ /^(struct|enum|trait|type|const|concept|alias|union)$/) decls++
        }
    }
    if (hit) {
        for (j = 1; j <= nk; j++) if (j in seen) labels = (labels == "") ? klb[j] : labels "," klb[j]
        cls = "gated"; reason = br ":" labels; return
    }
    if (ismain) { cls = "program"; reason = "top-level main"; return }
    if (istest) { cls = "test"; reason = "test items"; return }
    if (isimp || topfn) { cls = "module"; reason = isimp ? "import or export" : "top-level function"; return }
    if (items > 0 && items == decls) { cls = "decl-only"; reason = decls " declarations"; return }
    cls = "fragment"; reason = (nb == 0) ? "empty block" : "no top-level item"
}
BEGIN { load() }
FNR == 1 { dc_reset(); inblock = 0 }
{
    dc_line($0)
    if (dc_kind == "open") {
        if (dc_col0 && dc_info ~ /^(vetra|vtra)( (fragment|eol|invalid|eol fragment))?$/) {
            mark = dc_info; sub(/^(vetra|vtra) ?/, "", mark); gsub(/ /, "+", mark)
            inblock = 1; nb = 0; first = FNR; ord[dc_cur]++; sec = dc_cur; file = ""
            if (mode == "index") file = out "/" dc_stemname "/" dc_dirname(dc_cur) "/" ord[dc_cur] ".vtra"
            if (mode == "dirs") print out "/" dc_stemname "/" dc_dirname(dc_cur)
            if (mode == "index") printf "" > file
        } else if (!dc_col0 && dc_info ~ /^(vetra|vtra)/) indented++
    } else if (dc_kind == "code") {
        if (inblock) { nb++; body[nb] = $0; if (mode == "index") print $0 > file }
    } else if (dc_kind == "close") {
        if (inblock) {
            inblock = 0
            if (mode == "index") {
                close(file)
                classify()
                if (mark == "invalid") { cls = "invalid"; reason = "mark:invalid" } else if (mark != "") { reason = "mark:" mark ";" reason }
                printf "%s:%d|%s|%s|%d|%d|%d|%s|%s\n", sec, ord[sec], FILENAME, sec, ord[sec], first, FNR, cls, reason
            }
        }
    }
}
END {
    if (inblock) { print "unterminated block in " FILENAME > "/dev/stderr"; bad = 1 }
    if (indented > 0) printf "indented vetra fences (not blocks): %d\n", indented > "/dev/stderr"
    if (bad) exit 1
}
