# translate_to_hooks.awk : test tool of the back end layer. Translates a VALID program of the primitive language into the hook script that
# the driver (driver.vtra) feeds to the code generator, so that the image the back end produces can be compared with the primitive
# compiler's output for the same program. It is a minimal front end: tokens, a declaration pre-scan, precedence climbing, the typing
# rules of spec/primitive_language.md section 5 (only what selects code: signedness, shift kind, narrowing), block scopes for slots.
# It does no error checking; a program that is not valid is not a test input. POSIX awk (mawk and gawk), bytewise: run with LC_ALL=C.
# Usage: awk -f translate_to_hooks.awk program.vtra > program.hooks         (format of the script: docs/.vetra/tests/platform/vdk/compiler/backend/FORMAT.md)

function die(msg) { print "translate_to_hooks: " msg > "/dev/stderr"; failed = 1; exit 1 }

# ---------------------------------------------------------------- tokens
function hexpair(code) { return substr(HEXD, int(code / 16) + 1, 1) substr(HEXD, code % 16 + 1, 1) }
function isalpha_(c) { return c ~ /^[A-Za-z_]$/ }
function isdigit_(c) { return c ~ /^[0-9]$/ }
function isalnum_(c) { return c ~ /^[A-Za-z0-9_]$/ }
function addtok(kind, val) { ntok++; tkind[ntok] = kind; tval[ntok] = val }

# numhex(text) -> lowercase hexadecimal digits (no prefix, no leading zeros, "0" for zero) of a decimal, 0x or 0b literal with underscores
function numhex(t,   n, i, d, out, digs, nd, rem, cur, q, nz, h, s) {
    gsub(/_/, "", t)
    if (substr(t, 1, 2) == "0x") {
        h = tolower(substr(t, 3)); sub(/^0+/, "", h); return h == "" ? "0" : h
    }
    if (substr(t, 1, 2) == "0b") {
        s = substr(t, 3); while (length(s) % 4) s = "0" s
        h = ""
        for (i = 1; i <= length(s); i += 4) {
            n = substr(s, i, 1) * 8 + substr(s, i + 1, 1) * 4 + substr(s, i + 2, 1) * 2 + substr(s, i + 3, 1)
            h = h substr("0123456789abcdef", n + 1, 1)
        }
        sub(/^0+/, "", h); return h == "" ? "0" : h
    }
    nd = length(t)
    for (i = 1; i <= nd; i++) digs[i] = substr(t, i, 1) + 0
    out = ""
    while (1) {
        nz = 0
        for (i = 1; i <= nd; i++) if (digs[i] != 0) { nz = 1; break }
        if (!nz) break
        rem = 0
        for (i = 1; i <= nd; i++) { cur = rem * 10 + digs[i]; digs[i] = int(cur / 16); rem = cur % 16 }
        out = substr("0123456789abcdef", rem + 1, 1) out
    }
    return out == "" ? "0" : out
}

# hexval(h) -> the number of a short hexadecimal string (below 2^53)
function hexval(h,   i, v) { v = 0; for (i = 1; i <= length(h); i++) v = v * 16 + index("0123456789abcdef", substr(h, i, 1)) - 1; return v }

function lex(   i, n, c, c2, c3, j, s, hx, ch, code, raw) {
    n = length(src); i = 1
    while (i <= n) {
        c = substr(src, i, 1)
        if (c == " " || c == "\t" || c == "\n" || c == "\r") { i++; continue }
        if (c == "#") { while (i <= n && substr(src, i, 1) != "\n") i++; continue }
        if (c == "/" && substr(src, i + 1, 1) == "?") {
            i += 2
            while (i <= n && !(substr(src, i, 1) == "?" && substr(src, i + 1, 1) == "/")) i++
            i += 2; continue
        }
        if (c == "$") {
            j = i + 1
            while (j <= n && isalnum_(substr(src, j, 1))) j++
            addtok("KW", substr(src, i, j - i)); i = j; continue
        }
        if (isalpha_(c)) {
            j = i
            while (j <= n && isalnum_(substr(src, j, 1))) j++
            s = substr(src, i, j - i)
            addtok((s == "true" || s == "false") ? "KW" : "ID", s); i = j; continue
        }
        if (isdigit_(c)) {
            j = i
            while (j <= n && isalnum_(substr(src, j, 1))) j++
            addtok("INT", numhex(substr(src, i, j - i))); i = j; continue
        }
        if (c == "\"") {
            i++; hx = ""; ch = 0; raw = ""
            while (substr(src, i, 1) != "\"") {
                c = substr(src, i, 1)
                if (c == "\\") {
                    c2 = substr(src, i + 1, 1)
                    if (c2 == "n") code = 10
                    else if (c2 == "t") code = 9
                    else if (c2 == "r") code = 13
                    else if (c2 == "0") code = 0
                    else if (c2 == "x") { code = hexval(tolower(substr(src, i + 2, 2))); i += 2 }
                    else code = ORD[c2]
                    i += 2
                } else { code = ORD[c]; i++ }
                hx = hx hexpair(code); ch++; if (code > 0) raw = raw sprintf("%c", code)
            }
            i++
            addtok("STR", hx); tlen[ntok] = ch; traw[ntok] = raw; continue
        }
        c2 = substr(src, i, 2); c3 = substr(src, i, 3)
        if (c3 == "<&s" || c3 == ">&s") { addtok("OP", c3); i += 3; continue }
        if (c2 == "<-" || c2 == "->" || c2 == "<=" || c2 == ">=" || c2 == "==" || c2 == "!=" || c2 == "&&" || c2 == "||" || c2 == "//") {
            addtok("OP", c2); i += 2; continue
        }
        addtok("OP", c); i++
    }
    addtok("EOF", "")
}

# ---------------------------------------------------------------- helpers over the token cursor
function isop(v) { return tkind[p] == "OP" && tval[p] == v }
function iskw(v) { return tkind[p] == "KW" && tval[p] == v }
function expectop(v) { if (!isop(v)) die("expected " v " at token " p " (" tval[p] ")"); p++ }
function expectkw(v) { if (!iskw(v)) die("expected " v " at token " p " (" tval[p] ")"); p++ }
function isstruct(t) { return substr(t, 1, 2) == "S:" }
function nk(t) { return t == "uint8" ? 1 : (t == "bool" ? 2 : 0) }
function emit(line) { print line }
function typeof_name(n) { return (n in STRUCTS) ? "S:" n : n }

# ---------------------------------------------------------------- pre-scan: structs, buffers, functions
function prescan(   q, name, k, typ, size, off, label, np, rt, fname) {
    q = 1; bssend = 0; nfn = 0
    while (tkind[q] != "EOF") {
        if (tkind[q] == "KW" && tval[q] == "$struct") {
            name = tval[q + 2]; STRUCTS[name] = 1; k = 0; q += 4
            while (!(tkind[q] == "OP" && tval[q] == "}")) {
                FIELDIDX[name, tval[q + 1]] = k; FIELDTYPE[name, tval[q + 1]] = tval[q]; k++; q += 3
            }
            q++
        } else if (tkind[q] == "KW" && tval[q] == "$buf") {
            # $buf [ uint8 : INT ] name ;
            size = hexval(tval[q + 4]); name = tval[q + 6]
            off = int((bssend + 15) / 16) * 16
            BUFOFF[name] = off; bssend = off + size
            nbuf++; bufsize[nbuf] = size; bufoff[nbuf] = off
            q += 8
        } else if (tkind[q] == "KW" && tval[q] == "$fn") {
            fname = traw[q + 2]; nfn++; FNLABEL[fname] = nfn; FNNAME[nfn] = fname
            q += 4; np = 0
            while (!(tkind[q] == "OP" && tval[q] == ")")) {
                np++; q += 2
                if (tkind[q] == "OP" && tval[q] == ",") q++
            }
            q++
            rt = "void"
            if (tkind[q] == "OP" && tval[q] == "->") { rt = tval[q + 1]; q += 2 }
            FNRET[fname] = rt; FNNP[fname] = np
            # skip the body
            depth = 0
            while (1) {
                if (tkind[q] == "OP" && tval[q] == "{") depth++
                if (tkind[q] == "OP" && tval[q] == "}") { depth--; if (depth == 0) { q++; break } }
                q++
            }
        } else die("pre-scan: unexpected token " tval[q] " at " q)
    }
}

# ---------------------------------------------------------------- scopes of locals
function scope_open() { sdepth++; ndecl[sdepth] = 0 }
function scope_close(   k) {
    for (k = 1; k <= ndecl[sdepth]; k++) { delete LSLOT[decl[sdepth, k]]; delete LTYPE[decl[sdepth, k]] }
    sdepth--
}
function declare(name, typ, slot) { LSLOT[name] = slot; LTYPE[name] = typ; ndecl[sdepth]++; decl[sdepth, ndecl[sdepth]] = name }

# ---------------------------------------------------------------- expressions
function precof(op) {
    if (op == "||") return 1
    if (op == "&&") return 2
    if (op == "|") return 3
    if (op == "^") return 4
    if (op == "&") return 5
    if (op == "==" || op == "!=") return 6
    if (op == "<" || op == "<=" || op == ">" || op == ">=") return 7
    if (op == "<&s" || op == ">&s") return 8
    if (op == "+" || op == "-") return 9
    if (op == "*" || op == "//" || op == "%") return 10
    return 0
}

# apply(op, lt, rt) -> sets bopname, bflag, restype
function apply(op, lt, rt,   eff, both) {
    eff = lt; both = 0
    if (lt == "lit") { eff = rt; if (rt == "lit") { both = 1; eff = "int64" } }
    bflag = 0
    if (op == "+") { bopname = "ADD"; restype = eff; if (rt == "ptr") restype = "ptr" }
    else if (op == "-") {
        bopname = "SUB"; restype = eff
        if ((lt == "ptr" || isstruct(lt)) && (rt == "ptr" || isstruct(rt))) restype = "int64"
    }
    else if (op == "*") { bopname = "MUL"; restype = eff }
    else if (op == "&") { bopname = "AND"; restype = eff }
    else if (op == "|") { bopname = "OR"; restype = eff }
    else if (op == "^") { bopname = "XOR"; restype = eff }
    else if (op == "<&s") { bopname = "SHL"; restype = lt; return }
    else if (op == ">&s") { bopname = "SHR"; bflag = (lt == "int64" || lt == "lit") ? 1 : 0; restype = lt; return }
    else if (op == "==") { bopname = "EQ"; restype = "bool"; return }
    else if (op == "!=") { bopname = "NE"; restype = "bool"; return }
    else if (op == "<" || op == "<=" || op == ">" || op == ">=") {
        bopname = (op == "<") ? "LT" : (op == "<=") ? "LE" : (op == ">") ? "GT" : "GE"
        bflag = (eff == "int64") ? 1 : 0; restype = "bool"; return
    }
    else if (op == "//" || op == "%") { bopname = (op == "//") ? "DIV" : "MOD"; bflag = (eff == "int64") ? 1 : 0; restype = eff }
    else die("unknown operator " op)
    if (both && restype == "int64") restype = "lit"
}

function expr(minp,   lt, op, prec, rt) {
    unary(); lt = rtype
    while (1) {
        if (tkind[p] != "OP") break
        op = tval[p]; prec = precof(op)
        if (prec == 0 || prec < minp) break
        p++
        if (op == "&&") { emit("and_left"); expr(3); emit("and_right"); lt = "bool"; continue }
        if (op == "||") { emit("or_left"); expr(2); emit("or_right"); lt = "bool"; continue }
        emit("binary_begin"); expr(prec + 1); rt = rtype
        apply(op, lt, rt)
        emit("binary_end " bopname " " bflag)
        lt = restype
    }
    rtype = lt
}

function unary(   op, t) {
    if (tkind[p] == "OP" && (tval[p] == "-" || tval[p] == "!" || tval[p] == "~")) {
        op = tval[p]; p++; unary(); t = rtype
        if (op == "!") { emit("unary LNOT"); rtype = "bool"; return }
        if (t == "bool" || t == "uint8") t = "int64"
        emit("unary " (op == "-" ? "NEG" : "NOT")); rtype = t; return
    }
    primary()
}

function callargs(   n) {
    n = 0; expectop("(")
    if (!isop(")")) {
        while (1) { expr(1); emit("call_arg"); n++; if (isop(",")) { p++; continue }; break }
    }
    expectop(")")
    return n
}

function primary(   name, nm, n, t, kind, st, idx, slot) {
    if (tkind[p] == "INT") { emit("int " tval[p]); p++; rtype = "lit"; return }
    if (tkind[p] == "STR") { emit("string " (tval[p] == "" ? "-" : tval[p]) " " tlen[p]); p++; rtype = "ptr"; return }
    if (iskw("true")) { emit("bool 1"); p++; rtype = "bool"; return }
    if (iskw("false")) { emit("bool 0"); p++; rtype = "bool"; return }
    if (isop("(")) { p++; expr(1); expectop(")"); return }
    if (tkind[p] == "KW" && substr(tval[p], 1, 5) == "$sys_") {
        kind = toupper(substr(tval[p], 6)); p++
        n = callargs(); emit("sys " kind " " n); rtype = "int64"; return
    }
    if (tkind[p] != "ID") die("primary: unexpected token " tval[p] " at " p)
    name = tval[p]; p++
    if (isop("(")) {
        if (name == "load_u8" || name == "load_i64") {
            p++; expr(1); expectop(")"); emit(name); rtype = (name == "load_u8") ? "uint8" : "int64"; return
        }
        if (name == "store_u8" || name == "store_i64") {
            p++; expr(1); emit("store_begin"); expectop(","); expr(1); expectop(")")
            emit("store_end " (name == "store_u8" ? "U8" : "I64")); rtype = "void"; return
        }
        if (name == "addr_of") {
            p++; nm = tval[p]; p++; expectop(")"); emit("addr_of " LSLOT[nm]); rtype = "ptr"; return
        }
        n = callargs()
        emit("call " FNLABEL[name] " " n); rtype = FNRET[name]; return
    }
    if (isop(".")) {
        p++; idx = FIELDIDX[substr(LTYPE[name], 3), tval[p]]
        t = FIELDTYPE[substr(LTYPE[name], 3), tval[p]]; p++
        emit("field_load " LSLOT[name] " " idx); rtype = typeof_name(t); return
    }
    if (name in LSLOT) { emit("local_load " LSLOT[name]); rtype = LTYPE[name]; return }
    if (name in BUFOFF) { emit("buf_ref " BUFOFF[name]); rtype = "ptr"; return }
    die("unknown name " name)
}

# ---------------------------------------------------------------- statements
function block() { expectop("{"); scope_open(); while (!isop("}")) statement(); scope_close(); expectop("}") }

function statement(   name, typ, slot, t, idx, ft, st) {
    if (iskw("$var")) {
        p++; expectop(":"); typ = typeof_name(tval[p]); p++; name = tval[p]; p++; expectop("<-")
        expr(1); expectop(";")
        if (nk(typ)) emit("narrow " nk(typ))
        slot = nslots++; emit("slot_new " slot); emit("local_store " slot)
        declare(name, typ, slot); return
    }
    if (iskw("$if")) {
        emit("if_open")
        while (1) {
            p++; expectop("("); expr(1); expectop(")"); emit("if_test"); block()
            if (iskw("$else")) {
                p++; emit("if_else")
                if (iskw("$if")) continue
                block()
            }
            break
        }
        emit("if_close"); return
    }
    if (iskw("$while")) {
        p++; emit("while_open"); expectop("("); expr(1); expectop(")"); emit("while_test"); block(); emit("while_close"); return
    }
    if (iskw("$break")) { p++; expectop(";"); emit("break"); return }
    if (iskw("$continue")) { p++; expectop(";"); emit("continue"); return }
    if (iskw("$ret")) {
        p++
        if (!isop(";")) expr(1)
        expectop(";"); emit("ret " nk(curret)); return
    }
    if (tkind[p] == "ID" && tkind[p + 1] == "OP" && tval[p + 1] == "<-") {
        name = tval[p]; p += 2; expr(1); expectop(";")
        if (nk(LTYPE[name])) emit("narrow " nk(LTYPE[name]))
        emit("local_store " LSLOT[name]); return
    }
    if (tkind[p] == "ID" && tkind[p + 1] == "OP" && tval[p + 1] == "." && tkind[p + 3] == "OP" && tval[p + 3] == "<-") {
        name = tval[p]; st = substr(LTYPE[name], 3); idx = FIELDIDX[st, tval[p + 2]]; ft = FIELDTYPE[st, tval[p + 2]]
        p += 4; expr(1); expectop(";")
        if (nk(ft)) emit("narrow " nk(ft))
        emit("field_store " LSLOT[name] " " idx); return
    }
    expr(1); expectop(";")
}

# ---------------------------------------------------------------- declarations
function function_decl(   fname, np, typ, name, i, k, kinds) {
    expectkw("$fn"); expectop(":"); fname = traw[p]; p++
    expectop("("); np = 0
    sdepth = 0; scope_open(); nslots = 0
    emit("fn_name " FNLABEL[fname] " " fname)
    emit("fn_begin " FNLABEL[fname] " " (fname == "main" ? 1 : 0))
    while (!isop(")")) {
        typ = typeof_name(tval[p]); name = tval[p + 1]; p += 2
        emit("fn_param " np " " nk(typ)); declare(name, typ, np); np++
        if (isop(",")) p++
    }
    nslots = np
    expectop(")")
    curret = "void"
    if (isop("->")) { p++; curret = tval[p]; p++ }
    block()
    emit("fn_end " (curret == "void" ? 1 : 0))
    scope_close()
}

BEGIN {
    HEXD = "0123456789abcdef"
    for (i = 1; i < 256; i++) ORD[sprintf("%c", i)] = i
    ORD["\""] = 34; ORD["\\"] = 92
    src = ""; RS = "\001"
}
{ src = src $0 }
END {
    if (failed) exit 1
    lex()
    p = 1; prescan()
    emit("init")
    for (i = 1; i <= nbuf; i++) emit("buf_declare " bufsize[i] " " bufoff[i])
    p = 1
    while (tkind[p] != "EOF") {
        if (iskw("$struct")) { while (!isop("}")) p++; p++ }
        else if (iskw("$buf")) { while (!isop(";")) p++; p++ }
        else function_decl()
    }
    emit("finish")
}
