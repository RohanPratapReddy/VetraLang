#!/bin/sh
# extract_rust_crate.sh : approximate scan of the public API of a Rust crate from its source files (POSIX sh + awk).
# Usage: sh extract_rust_crate.sh CRATE_DIR LIBRARY_NAME CRATE_IDENT
# Output: raw rows "unit<TAB>name<TAB>kind<TAB>signature<TAB>arity<TAB>notes" (unit = crate::module path, methods under crate::module::Type).
# Scope of the scan: lines "pub fn|struct|enum|union|trait|const|static|type|mod|use ..." and "macro_rules!" with #[macro_export]; fns inside impl blocks (inherent impls) and trait bodies;
# visibility restricted forms (pub(crate), pub(super)) and test or bench folders are skipped. Attribute cfg gating is ignored.
export LC_ALL=C
D=$1; LIB=$2; ID=$3
[ -d "$D/src" ] || exit 0
( cd "$D/src" && find . -name '*.rs' | sed 's|^\./||' | sort ) | while read -r f; do
    awk -v F="$f" -v LIB="$LIB" -v ID="$ID" -v P="$D/src/$f" '
    function modpath(   m) { m = F; sub(/\.rs$/, "", m); if (m == "lib" || m == "main") m = ""; sub(/(^|\/)mod$/, "", m); gsub(/\//, "::", m); return (m == "" ? ID : ID "::" m) }
    function emit(u, n, k, s, a) { gsub(/\t/, " ", s); printf "%s\t%s\t%s\t%s\t%s\tlibrary=%s; source=crate-source-scan\n", u, n, k, s, a, LIB }
    function arity(sig,   p, inner, i, c, depth, n) {
        p = index(sig, "("); if (p == 0) return ""; depth = 0; inner = ""
        for (i = p; i <= length(sig); i++) { c = substr(sig, i, 1); if (c == "(") depth++; else if (c == ")") { depth--; if (depth == 0) break } if (depth >= 1 && i > p) inner = inner c }
        gsub(/ /, "", inner); if (inner == "") return 0; n = 1; depth = 0
        for (i = 1; i <= length(inner); i++) { c = substr(inner, i, 1); if (c ~ /[<\[(]/) depth++; else if (c ~ /[>\])]/) depth--; else if (c == "," && depth == 0 && i < length(inner)) n++ }
        return n
    }
    BEGIN { base = modpath(); depth = 0; sp = 0; stack[0] = base; ctxt[0] = "mod"; emit(base, base, "namespace", "", "") ; macroexp = 0 }
    {
        line = $0; sub(/\/\/.*$/, "", line)
        if (line ~ /#\[macro_export/) macroexp = 1
        if (line ~ /^[ \t]*#\[cfg\(test\)\]/) { skip_next = 1 }
        t = line; sub(/^[ \t]+/, "", t)
        cur = stack[sp]; ct = ctxt[sp]
        if (t ~ /^macro_rules! +[A-Za-z0-9_]+/ && macroexp) { n = t; sub(/^macro_rules! +/, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); emit(base, n, "macro", "macro_rules! " n, ""); macroexp = 0 }
        pubm = (t ~ /^pub[ \t]/)
        u = t; if (pubm) sub(/^pub[ \t]+/, "", u)
        isitem = 0
        if (ct == "mod" && pubm) {
            if (u ~ /^(unsafe |const |async |extern "[A-Za-z]+" |extern )*fn [A-Za-z0-9_]+/) { n = u; sub(/^.*fn /, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); emit(cur, n, "function", "pub " substr(t, 5, 200), arity(t)) }
            else if (u ~ /^(struct|union) [A-Za-z0-9_]+/) { n = u; sub(/^[a-z]+ /, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); emit(cur, n, "struct", "pub " substr(u, 1, 160), "") }
            else if (u ~ /^enum [A-Za-z0-9_]+/) { n = u; sub(/^enum /, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); emit(cur, n, "enum", "pub enum " n, ""); if (t ~ /\{[ \t]*$/) { sp++; stack[sp] = cur "::" n; ctxt[sp] = "enum"; dep[sp] = depth + 1 } }
            else if (u ~ /^(unsafe |auto )*trait [A-Za-z0-9_]+/) { n = u; sub(/^.*trait /, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); emit(cur, n, "trait", "pub trait " n, ""); if (t ~ /\{[ \t]*$/ || t ~ /\{/) { sp++; stack[sp] = cur "::" n; ctxt[sp] = "trait"; dep[sp] = depth + 1 } }
            else if (u ~ /^const [A-Za-z0-9_]+/) { n = u; sub(/^const /, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); emit(cur, n, "constant", "pub " substr(u, 1, 160), "") }
            else if (u ~ /^static (mut )?[A-Za-z0-9_]+/) { n = u; sub(/^static (mut )?/, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); emit(cur, n, "variable", "pub " substr(u, 1, 160), "") }
            else if (u ~ /^type [A-Za-z0-9_]+/) { n = u; sub(/^type /, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); emit(cur, n, "type", "pub " substr(u, 1, 160), "") }
            else if (u ~ /^mod [A-Za-z0-9_]+/) { n = u; sub(/^mod /, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); if (t ~ /\{[ \t]*$/) { sp++; stack[sp] = cur "::" n; ctxt[sp] = "mod"; dep[sp] = depth + 1 } else emit(cur "::" n, cur "::" n, "namespace", "", "") }
            else if (u ~ /^use /) { n = u; sub(/;.*$/, "", n); if (n ~ /::[A-Za-z0-9_]+$/ && n !~ /[{*]/) { nm = n; sub(/^.*::/, "", nm); if (nm ~ / as /) sub(/^.* as /, "", nm); emit(cur, nm, "type", "pub " substr(n, 1, 160), "") } }
        }
        else if (ct == "mod" && t ~ /^(unsafe )?impl[ <]/ && t !~ / for /) {
            n = t; sub(/^(unsafe )?impl(<[^>]*>)? */, "", n); sub(/[ <{(].*$/, "", n); sub(/^.*::/, "", n)
            if (t ~ /\{[ \t]*$/ || t ~ /\{/) { sp++; stack[sp] = cur "::" n; ctxt[sp] = "impl"; dep[sp] = depth + 1 }
        }
        else if (ct == "mod" && t ~ /^(unsafe )?impl[ <]/) {
            if (t ~ /\{/) { sp++; stack[sp] = cur; ctxt[sp] = "traitimpl"; dep[sp] = depth + 1 }
        }
        else if (ct == "impl" && pubm && u ~ /^(unsafe |const |async |extern "[A-Za-z]+" )*fn [A-Za-z0-9_]+/) { n = u; sub(/^.*fn /, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); emit(cur, n, "method", "pub " substr(t, 5, 200), arity(t)) }
        else if (ct == "impl" && pubm && u ~ /^const [A-Za-z0-9_]+/) { n = u; sub(/^const /, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); emit(cur, n, "constant", "pub " substr(u, 1, 160), "") }
        else if (ct == "trait" && t ~ /^(unsafe |async |const )*fn [A-Za-z0-9_]+/) { n = t; sub(/^.*fn /, "", n); sub(/[^A-Za-z0-9_].*$/, "", n); emit(cur, n, "method", substr(t, 1, 200), arity(t)) }
        else if (ct == "enum" && t ~ /^[A-Z][A-Za-z0-9_]*([ ,({=]|$)/) { n = t; sub(/[^A-Za-z0-9_].*$/, "", n); emit(cur, n, "enumerator", n, "") }
        o = gsub(/\{/, "{", line); c = gsub(/\}/, "}", line)
        depth += o - c
        while (sp > 0 && depth < dep[sp]) sp--
    }' "$D/src/$f"
done
