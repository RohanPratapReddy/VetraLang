# oracle_debug.awk : model of debug_tx_pad_uint/int/hex, json and xml text escaping and the case-insensitive glob of debug_redact_glob (MINSTD generator).
function nx() { seed = (seed * 16807) % 2147483647; return seed }
function jesc(s,   i, c, r) { r = ""; for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); if (c == "\"") r = r "\\\""; else if (c == "\\") r = r "\\\\"; else if (c == "\n") r = r "\\n"; else if (c == "\t") r = r "\\t"; else r = r c } return "\"" r "\"" }
function xesc(s,   i, c, r) { r = ""; for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); if (c == "<") r = r "&lt;"; else if (c == ">") r = r "&gt;"; else if (c == "&") r = r "&amp;"; else if (c == "\"") r = r "&quot;"; else r = r c } return r }
function pick(i,   t) { split("plain|a\"b|c\\d|x\ny|t\tab|<a&b>|say \"hi\" & <bye>|", t, "|"); return t[i + 1] }
function show(s) { gsub(/\n/, "~N", s); gsub(/\t/, "~T", s); return s }
function glob(p, t,   r, i, c) { r = "^"; for (i = 1; i <= length(p); i++) { c = tolower(substr(p, i, 1)); if (c == "*") r = r ".*"; else if (c == "?") r = r "."; else r = r c } r = r "$"; return tolower(t) ~ r }
BEGIN {
    seed = 555
    for (t = 0; t < 40; t++) {
        v = nx() * (2 ^ (nx() % 20)); w = nx() % 21; neg = nx() % 2; d = nx() % 16 + 1
        printf("uint %d %d %s\n", v, w, sprintf("%0" w "d", v))
        printf("int %d %s\n", neg ? -v : v, neg ? "-" sprintf("%d", v) : sprintf("%d", v))
        h = sprintf("%016x", v); printf("hex %d %d %s\n", v, d, substr(h, 17 - d))
    }
    for (i = 0; i < 8; i++) printf("json %s %s\n", show(pick(i)), show(jesc(pick(i))))
    for (i = 0; i < 8; i++) printf("xml %s %s\n", show(pick(i)), show(xesc(pick(i))))
    al = "abAB"
    for (t = 0; t < 300; t++) {
        pl = nx() % 6; tl = nx() % 7; p = ""; s = ""
        for (i = 0; i < pl; i++) { k = nx() % 6; p = p (k < 4 ? substr(al, k + 1, 1) : (k == 4 ? "*" : "?")) }
        for (i = 0; i < tl; i++) s = s substr(al, nx() % 4 + 1, 1)
        printf("glob [%s] [%s] %d\n", p, s, glob(p, s))
    }
}
