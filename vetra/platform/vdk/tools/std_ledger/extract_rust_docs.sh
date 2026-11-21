#!/bin/sh
# extract_rust_docs.sh : dump the public API of the Rust standard crates from the rustdoc HTML of the installed rust-docs component (POSIX sh + awk).
# Usage: sh extract_rust_docs.sh [HTML_DIR]   (default: <rustc sysroot>/share/doc/rust/html)
# Output (stdout): raw rows "unit<TAB>name<TAB>kind<TAB>signature<TAB>arity<TAB>notes" for the crates std, core, alloc and proc_macro.
export LC_ALL=C
H=${1:-$(rustc --print sysroot)/share/doc/rust/html}
[ -d "$H/std" ] || { echo "extract_rust_docs.sh: no rustdoc html under $H" >&2; exit 2; }
for crate in alloc core proc_macro std; do
    [ -d "$H/$crate" ] || continue
    ( cd "$H/$crate" && find . -name '*.html' ! -name 'all.html' ! -name 'index.html' ! -path '*/core_arch/*' | sed 's|^\./||' | sort ) | while read -r f; do
        printf '%s\t%s\n' "$crate" "$f"
    done
    ( cd "$H/$crate" && find . -name index.html ! -path '*/core_arch/*' | sed 's|^\./||' | sort ) | while read -r f; do
        printf '%s\t%s\n' "$crate" "$f"
    done
done | awk -F'\t' -v H="$H" '
function dec(s) { gsub(/&lt;/, "<", s); gsub(/&gt;/, ">", s); gsub(/&quot;/, "\"", s); gsub(/&#39;/, "\47", s); gsub(/&nbsp;/, " ", s); gsub(/&amp;/, "\\&", s); return s }
function strip(s) { gsub(/<[^>]*>/, "", s); gsub(/§/, "", s); s = dec(s); gsub(/[ \t\r\n]+/, " ", s); sub(/^ /, "", s); sub(/ $/, "", s); return s }
function arity(sig,   p, q, inner, n, i, c, depth) {
    p = index(sig, "("); if (p == 0) return ""
    depth = 0; inner = ""
    for (i = p; i <= length(sig); i++) { c = substr(sig, i, 1); if (c == "(") depth++; else if (c == ")") { depth--; if (depth == 0) break } if (depth >= 1 && i > p) inner = inner c }
    gsub(/[ ]/, "", inner); if (inner == "") return 0
    n = 1; depth = 0
    for (i = 1; i <= length(inner); i++) { c = substr(inner, i, 1); if (c ~ /[<\[(]/) depth++; else if (c ~ /[>\])]/) depth--; else if (c == "," && depth == 0 && i < length(inner)) n++ }
    return n
}
function emit(u, n, k, s, a, no) { printf "%s\t%s\t%s\t%s\t%s\t%s\n", u, n, k, s, a, no }
{
    crate = $1; f = $2
    if (f ~ /(^|\/)index\.html$/) {
        d = f; sub(/\/?index\.html$/, "", d); gsub(/\//, "::", d)
        u = crate; if (d != "") u = crate "::" d
        emit(u, u, "namespace", "", "", "")
        next
    }
    n = split(f, parts, "/"); file = parts[n]; dir = ""
    for (i = 1; i < n; i++) dir = dir "::" parts[i]
    unit = crate dir
    base = file; sub(/\.html$/, "", base)
    t = base; sub(/\..*$/, "", t); name = substr(base, length(t) + 2)
    if (t == "primitive") { unit = crate "::primitive" } 
    kind = (t == "struct" ? "struct" : t == "enum" ? "enum" : t == "trait" ? "trait" : t == "fn" ? "function" : t == "constant" ? "constant" : t == "static" ? "variable" : t == "type" ? "type" : t == "macro" ? "macro" : t == "union" ? "struct" : t == "attr" ? "macro" : t == "derive" ? "macro" : t == "primitive" ? "type" : t == "keyword" ? "constant" : t == "attribute" ? "macro" : "")
    if (kind == "") next
    if (unit ~ /::arch(::|$)/) { emit(unit, name, kind, name, "", "platform intrinsic page; signature not extracted"); next }
    path = H "/" crate "/" f
    RS_save = RS; RS = "\001"
    if ((getline page < path) <= 0) { close(path); RS = RS_save; next }
    close(path); RS = RS_save
    unstable = (substr(page, 1, 12000) ~ /class="stab unstable"/) ? "unstable" : ""
    hs = ""
    p1 = index(page, "<pre class=\"rust item-decl\"><code>")
    if (p1 > 0) { hs = substr(page, p1, 6000); p2 = index(hs, "</code></pre>"); if (p2 > 0) hs = substr(hs, 1, p2); hs = strip(hs); if (length(hs) > 300) hs = substr(hs, 1, 300) }
    if (kind == "function") emit(unit, name, kind, hs, arity(hs), unstable)
    else emit(unit, name, kind, (hs == "" ? name : hs), "", unstable)
    # member region: before trait implementations
    cut = length(page)
    m1 = index(page, "id=\"trait-implementations-list\""); if (m1 > 0 && m1 < cut) cut = m1
    m2 = index(page, "id=\"synthetic-implementations-list\""); if (m2 > 0 && m2 < cut) cut = m2
    m3 = index(page, "id=\"blanket-implementations-list\""); if (m3 > 0 && m3 < cut) cut = m3
    m4 = index(page, "id=\"implementors-list\""); if (m4 > 0 && m4 < cut) cut = m4
    s = substr(page, 1, cut)
    cu = unit "::" name
    delete seen
    gsub(/<(section|span) id="(method|tymethod|associatedconstant|associatedtype|variant|structfield)\.[A-Za-z0-9_]+"/, "\002&", s)
    nch = split(s, chs, "\002")
    for (ci = 2; ci <= nch; ci++) {
        tag = chs[ci]; match(tag, /^<(section|span) id="[^"]*"/); chunk = substr(tag, RLENGTH + 1, 1500); tag = substr(tag, 1, RLENGTH); sub(/^[^"]*"/, "", tag); sub(/"$/, "", tag)
        mk = tag; sub(/\..*$/, "", mk); mn = substr(tag, length(mk) + 2)
        if ((mk, mn) in seen) continue
        seen[mk, mn] = 1
        sig = ""
        if (match(chunk, /<h[34] class="code-header">/)) {
            sig = substr(chunk, RSTART); e = index(sig, "</h"); sig = strip(substr(sig, 1, e - 1))
        } else if (match(chunk, /<code>/)) { sig = substr(chunk, RSTART); e = index(sig, "</code>"); sig = strip(substr(sig, 1, e)) }
        nt = (chunk ~ /class="stab unstable"/) ? "unstable" : ""
        mkind = (mk == "method" || mk == "tymethod") ? "method" : (mk == "associatedconstant") ? "constant" : (mk == "associatedtype") ? "type" : (mk == "variant") ? "enumerator" : "property"
        emit(cu, mn, mkind, sig == "" ? mn : sig, (mkind == "method") ? arity(sig) : "", nt (mk == "tymethod" ? (nt == "" ? "required" : ";required") : ""))
    }
}'
