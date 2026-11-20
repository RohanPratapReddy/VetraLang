# assemble.awk : turns a readable .vasm text into the bytes of a .vmar container (POSIX awk; gawk and mawk). Deterministic: no clock,
# no paths, no host data in the output. Run through assemble.sh (sets LC_ALL=C, a scratch path and the table paths).
#
# Usage (normally via assemble.sh):
#   awk -f assemble.awk -v isa=<spec/isa.tbl> -v tmp=<scratch file prefix> input.vasm > output.vmar
#
# The accepted text is documented in spec/assembler.md. In short: directives start with a dot (.module .global .const .fn .end .exc
# .osr .ref .line .word .section .corrupt ...), every other line is an optional label "Name:" and an instruction "MNEMONIC operands".
# Hashes: the two SHA-256 fields are computed by the host's sha256sum on streams this program writes under the scratch prefix
# (an oracle independent of the Vetra code); CRC-32C is computed here.

function die(msg) { print "line " (CURLN ? CURLN : FNR) ": error: " msg > "/dev/stderr"; failed = 1; exit 1 }
function hexv(s,   i, c, v, d) {
    s = tolower(s); v = 0
    for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); d = index("0123456789abcdef", c) - 1; if (d < 0) die("bad hex digit in " s); v = v * 16 + d }
    return v
}
function pow2(n,   r, i) { r = 1; for (i = 0; i < n; i++) r *= 2; return r }

# ---- 32-bit bitwise helpers over nibble tables (awk has no portable bit operators)
function initbits(   i, j, a, b, x, p) {
    for (i = 0; i < 16; i++) for (j = 0; j < 16; j++) {
        x = 0; p = 1; a = i; b = j
        while (a > 0 || b > 0) { if ((a % 2) != (b % 2)) x += p; a = int(a / 2); b = int(b / 2); p *= 2 }
        XT[i * 16 + j] = x
    }
}
function xor32(a, b,   r, m, k) {
    r = 0; m = 1
    for (k = 0; k < 8; k++) { r += XT[(a % 16) * 16 + (b % 16)] * m; a = int(a / 16); b = int(b / 16); m *= 16 }
    return r
}
function crcinit(   n, k, c) {
    for (n = 0; n < 256; n++) {
        c = n
        for (k = 0; k < 8; k++) { if (c % 2) c = xor32(int(c / 2), 2197175160); else c = int(c / 2) }   # 0x82F63B78
        CT[n] = c
    }
}
# crc32c of the byte array BY[from .. from+n-1]
function crc32c(from, n,   c, i) {
    c = 4294967295
    for (i = 0; i < n; i++) c = xor32(int(c / 256), CT[xor32(c % 256, BY[from + i])])
    return xor32(c, 4294967295)
}

# ---- 64-bit literal parsing into (P64HI, P64LO); decimal, 0x hex, optional leading minus; wraps modulo 2^64
function parse64(s,   neg, i, c, d, hi, lo, base, carry, t) {
    neg = 0
    if (substr(s, 1, 1) == "-") { neg = 1; s = substr(s, 2) }
    hi = 0; lo = 0
    if (tolower(substr(s, 1, 2)) == "0x") {
        s = substr(s, 3)
        for (i = 1; i <= length(s); i++) {
            d = index("0123456789abcdef", tolower(substr(s, i, 1))) - 1
            if (d < 0) die("bad number " s)
            t = lo * 16 + d; carry = int(t / 4294967296); lo = t - carry * 4294967296
            hi = (hi * 16 + carry) % 4294967296
        }
    } else {
        for (i = 1; i <= length(s); i++) {
            c = substr(s, i, 1)
            if (c < "0" || c > "9") die("bad number " s)
            t = lo * 10 + (c + 0); carry = int(t / 4294967296); lo = t - carry * 4294967296
            hi = (hi * 10 + carry) % 4294967296
        }
    }
    if (neg) {
        hi = 4294967295 - hi; lo = 4294967295 - lo + 1
        if (lo >= 4294967296) { lo -= 4294967296; hi = (hi + 1) % 4294967296 }
    }
    P64HI = hi; P64LO = lo
}
function isnum(s) { return s ~ /^-?[0-9]+$/ || s ~ /^-?0[xX][0-9a-fA-F]+$/ }
function num(s,   neg, v) {
    if (!isnum(s)) die("number expected, got '" s "'")
    neg = 0
    if (substr(s, 1, 1) == "-") { neg = 1; s = substr(s, 2) }
    if (tolower(substr(s, 1, 2)) == "0x") v = hexv(substr(s, 3)); else v = s + 0
    return neg ? -v : v
}
function m8(x) { return ((x % 256) + 256) % 256 }
function u32(v) { v = v % 4294967296; if (v < 0) v += 4294967296; return v }

# ---- byte buffer helpers (BY is the output image, OUTN its length)
function put8(v) { BY[OUTN++] = v % 256 }
function put16(v) { v = u32(v) % 65536; put8(v); put8(int(v / 256)) }
function put32(v) { v = u32(v); put8(v); put8(int(v / 256)); put8(int(v / 65536)); put8(int(v / 16777216)) }
function put64(hi, lo) { put32(lo); put32(hi) }
function pad_to(a) { while (OUTN % a) put8(0) }

# section builders use a separate array per section: S[kind, i], SN[kind]
function sput8(k, v) { S[k, SN[k]++] = v % 256 }
function sput16(k, v) { v = u32(v) % 65536; sput8(k, v); sput8(k, int(v / 256)) }
function sput32(k, v) { v = u32(v); sput8(k, v); sput8(k, int(v / 256)); sput8(k, int(v / 65536)); sput8(k, int(v / 16777216)) }
function sput64(k, hi, lo) { sput32(k, lo); sput32(k, hi) }
function suleb(k, v) { while (v >= 128) { sput8(k, (v % 128) + 128); v = int(v / 128) } sput8(k, v) }
function ssleb(k, v,   b, more) {
    more = 1
    while (more) {
        b = v % 128; if (b < 0) b += 128
        v = (v - b) / 128
        if ((v == 0 && b < 64) || (v == -1 && b >= 64)) more = 0; else b += 128
        sput8(k, b)
    }
}

# ---- strings
function unescape(s,   out, i, c, n, h) {
    out = ""; n = length(s)
    for (i = 1; i <= n; i++) {
        c = substr(s, i, 1)
        if (c != "\\") { out = out c; continue }
        i++; c = substr(s, i, 1)
        if (c == "n") out = out "\n"; else if (c == "t") out = out "\t"; else if (c == "r") out = out "\r"
        else if (c == "\\") out = out "\\"; else if (c == "\"") out = out "\""
        else if (c == "0") out = out "\001NUL"
        else if (c == "x") { h = hexv(substr(s, i + 1, 2)); i += 2; out = out sprintf("\001%03d", h) }
        else die("bad escape \\" c)
    }
    return out
}
# bytes of an unescaped string: plain characters through ORD, markers \001NUL and \001ddd for raw bytes
function strbytes(s, k,   i, n, c) {
    n = length(s); i = 1
    while (i <= n) {
        c = substr(s, i, 1)
        if (c == "\001") {
            if (substr(s, i + 1, 3) == "NUL") { sput8(k, 0); i += 4 } else { sput8(k, substr(s, i + 1, 3) + 0); i += 4 }
        } else { sput8(k, ORD[c]); i++ }
    }
}
function strlen_b(s,   i, n, c, cnt) {
    n = length(s); i = 1; cnt = 0
    while (i <= n) { c = substr(s, i, 1); if (c == "\001") i += 4; else i++; cnt++ }
    return cnt
}
# quoted string at the start of text t (starting with a quote); sets QEND to the index after the closing quote, returns the raw body
function quoted(t,   i, n, c) {
    n = length(t)
    if (substr(t, 1, 1) != "\"") die("string expected")
    for (i = 2; i <= n; i++) {
        c = substr(t, i, 1)
        if (c == "\\") { i++; continue }
        if (c == "\"") { QEND = i + 1; return substr(t, 2, i - 2) }
    }
    die("unterminated string")
}
# string-table: returns the byte offset of the entry for the string (adds it when new); entry = u32 length + bytes
function stradd(s,   raw, off) {
    if (s in STROFF) return STROFF[s]
    off = SN[11] + 0
    sput32(11, strlen_b(s)); strbytes(s, 11)
    STROFF[s] = off
    return off
}

function tokenize(str, T,   n) {
    gsub(/,/, " ", str); gsub(/->/, " ", str)
    gsub(/^[ \t]+|[ \t]+$/, "", str)
    if (str == "") return 0
    n = split(str, T, /[ \t]+/)
    return n
}
function regnum(t,   v) {
    if (t !~ /^v[0-9]+$/) die("register expected, got '" t "'")
    return substr(t, 2) + 0
}
function kindnum(t) {
    if (t == "u8") return 0; if (t == "i8") return 1; if (t == "u16") return 2; if (t == "i16") return 3
    if (t == "u32") return 4; if (t == "i32") return 5; if (t == "i64") return 6; if (t == "f32") return 7; if (t == "f64") return 8
    return num(t)
}
function nativeid(t) {
    if (t == "open") return 0; if (t == "read") return 1; if (t == "write") return 2; if (t == "close") return 3
    if (t == "mmap") return 4; if (t == "exit") return 5
    return num(t)
}

BEGIN {
    LC = "C"
    initbits(); crcinit()
    for (i = 1; i < 256; i++) ORD[sprintf("%c", i)] = i
    # ---- instruction set table
    while ((getline line < isa) > 0) {
        sub(/#.*/, "", line)
        if (line ~ /^[ \t]*$/) continue
        n = split(line, fa, /[ \t]+/)
        k = 1; if (fa[1] == "") k = 2
        b = hexv(fa[k]); nm = fa[k + 1]
        opname[b] = nm; opbyte[nm] = b; opfmt[b] = fa[k + 2]; opwords[b] = fa[k + 3] + 0; opprof[b] = fa[k + 4]
        opA[b] = fa[k + 6]; opB[b] = fa[k + 7]; opC[b] = fa[k + 8]; opflow[b] = fa[k + 9]
        if (opfmt[b] ~ /X32/) ophasx[b] = 1
        if (opfmt[b] ~ /XCALL/) ophasc[b] = 1
        sub(/\+.*/, "", opfmt[b])
    }
    close(isa)
    mod_name = "module"; isa_rev = 1; prof_mask = 1; hdr_flags = 0; entry_fn = ""; arena_hint = 0; padfill = 0
    nfn = 0; cf = -1; nconst = 0; nglob = 0; SN[14] = 0; SN[11] = 0
    corrupt_code = 0; corrupt_content = 0
}

# ---------------------------------------------------------------- parsing
{
    line = $0
    # strip comments that are outside strings
    out = ""; instr = 0
    for (ci = 1; ci <= length(line); ci++) {
        ch = substr(line, ci, 1)
        if (instr) { out = out ch; if (ch == "\\") { ci++; out = out substr(line, ci, 1) } else if (ch == "\"") instr = 0; continue }
        if (ch == "\"") { instr = 1; out = out ch; continue }
        if (ch == "#") break
        out = out ch
    }
    line = out
    gsub(/^[ \t]+|[ \t]+$/, "", line)
    if (line == "") next
}

line ~ /^\.module/ {
    t = line; sub(/^\.module[ \t]*/, "", t)
    mod_name = unescape(quoted(t)); t = substr(t, QEND)
    n = split(t, fa, /[ \t]+/)
    for (i = 1; i <= n; i++) {
        if (fa[i] == "isa") isa_rev = num(fa[++i])
        else if (fa[i] == "profile") {
            m = split(fa[++i], pf, ",")
            prof_mask = 0
            for (j = 1; j <= m; j++) {
                if (pf[j] == "P0") prof_mask += 1; else if (pf[j] == "P1") prof_mask += 2
                else if (pf[j] == "P2") prof_mask += 4; else if (pf[j] == "PF") prof_mask += 8
                else if (pf[j] ~ /^mask=/) { prof_mask = num(substr(pf[j], 6)); break }
                else die("unknown profile " pf[j])
            }
        }
    }
    next
}
line ~ /^\.flags/ {
    n = split(line, fa, /[ \t]+/)
    for (i = 2; i <= n; i++) {
        if (fa[i] == "profile_data") hdr_flags += 1; else if (fa[i] == "signed") hdr_flags += 2
        else if (fa[i] == "debug") hdr_flags += 4; else if (fa[i] == "checked") hdr_flags += 8
        else if (fa[i] == "wide") hdr_flags += 16
        else if (fa[i] ~ /^raw=/) hdr_flags += num(substr(fa[i], 5))
        else die("unknown header flag " fa[i])
    }
    next
}
line ~ /^\.entry/ { split(line, fa, /[ \t]+/); entry_fn = fa[2]; next }
line ~ /^\.arena/ { split(line, fa, /[ \t]+/); arena_hint = num(fa[2]); next }
line ~ /^\.padding/ { split(line, fa, /[ \t]+/); padfill = (fa[2] == "illegal") ? 1 : 0; next }
line ~ /^\.corrupt/ {
    split(line, fa, /[ \t]+/)
    if (fa[2] == "crc") corrupt_crc[num(fa[3])] = 1
    else if (fa[2] == "codesha") corrupt_code = 1
    else if (fa[2] == "contentsha") corrupt_content = 1
    else die("unknown corruption " fa[2])
    next
}
line ~ /^\.header/ {          # raw header field overrides:  .header magic_byte0 0x00 | .header header_size N | .header section_count N | .header file_size N
    split(line, fa, /[ \t]+/); hdr_over[fa[2]] = num(fa[3]); next
}
line ~ /^\.section/ {         # .section KIND hex-bytes   (replaces or supplies a whole section; empty hex string allowed)
    t = line; sub(/^\.section[ \t]*/, "", t)
    split(t, fa, /[ \t]+/); k = num(fa[1]); raw_sec[k] = 1
    hx = fa[2]; if (hx == "\"\"") hx = ""
    rawhex[k] = hx
    next
}
line ~ /^\.global/ {
    t = line; sub(/^\.global[ \t]*/, "", t)
    split(t, fa, /[ \t]+/)
    gname[nglob] = fa[1]; gidx[fa[1]] = nglob
    if (fa[2] == "bytes") { gkind[nglob] = 0; gsize[nglob] = num(fa[3]); gdata[nglob] = "" }
    else if (fa[2] == "data") { sub(/^[^ \t]+[ \t]+data[ \t]*/, "", t); gkind[nglob] = 1; gdata[nglob] = unescape(quoted(t)); gsize[nglob] = strlen_b(gdata[nglob]) }
    else die("global kind must be bytes or data")
    nglob++
    next
}
line ~ /^\.const/ {
    t = line; sub(/^\.const[ \t]*/, "", t)
    split(t, fa, /[ \t]+/)
    cname[nconst] = fa[1]; cidx[fa[1]] = nconst; ckind[nconst] = fa[2]
    if (fa[2] == "i64" || fa[2] == "u64" || fa[2] == "f64" || fa[2] == "f32") cval[nconst] = fa[3]
    else if (fa[2] == "str" || fa[2] == "bin") { sub(/^[^ \t]+[ \t]+[a-z0-9]+[ \t]*/, "", t); cdata[nconst] = unescape(quoted(t)) }
    else if (fa[2] == "native") { cval[nconst] = fa[3]; ccap[nconst] = ""; for (i = 4; i < 20 && fa[i] != ""; i++) if (fa[i] == "cap") ccap[nconst] = num(fa[i + 1]) }
    else if (fa[2] == "raw") { craw1[nconst] = num(fa[3]); craw2[nconst] = fa[4]; craw3[nconst] = fa[5] }
    else die("unknown constant kind " fa[2])
    nconst++
    next
}
line ~ /^\.fn/ {
    t = line; sub(/^\.fn[ \t]*/, "", t)
    if (cf >= 0) die(".fn inside a function (missing .end)")
    cf = nfn++
    n = split(t, fa, /[ \t]+/)
    fid[cf] = (fa[1] == "auto") ? cf : num(fa[1])
    sub(/^[^ \t]+[ \t]*/, "", t); fname[cf] = unescape(quoted(t)); rest = substr(t, QEND)
    gsub(/^[ \t]+/, "", rest); fnames[cf] = fname[cf]; fnidx[fname[cf]] = cf
    n = split(rest, fa, /[ \t]+/)
    fregs[cf] = 0; fargc[cf] = 0; fnret[cf] = 0; fflags[cf] = 0; fic[cf] = 0; ninst[cf] = 0; pos[cf] = 0; nlines[cf] = 0; nexc[cf] = 0; nosr[cf] = 0; nref[cf] = 0
    fautowide[cf] = 1; fautoaddr[cf] = 1; osrmanual[cf] = 0; refmanual[cf] = 0
    for (i = 1; i <= n; i++) {
        if (fa[i] == "nregs") fregs[cf] = num(fa[++i]); else if (fa[i] == "argc") fargc[cf] = num(fa[++i])
        else if (fa[i] == "nret") fnret[cf] = num(fa[++i]); else if (fa[i] == "ic") fic[cf] = num(fa[++i])
        else if (fa[i] == "exc") fexcover[cf] = num(fa[++i]); else if (fa[i] == "refmap") frefover[cf] = num(fa[++i])
        else if (fa[i] == "osr") fosrover[cf] = num(fa[++i])
        else if (fa[i] == "codeoff") fcooff[cf] = num(fa[++i]); else if (fa[i] == "codelen") fcolen[cf] = num(fa[++i])
        else if (fa[i] == "nameoff") fnmoff[cf] = num(fa[++i]); else if (fa[i] == "rawflags") frawfl[cf] = num(fa[++i])
        else if (fa[i] == "flags") {
            m = split(fa[++i], ff, ",")
            for (j = 1; j <= m; j++) {
                if (ff[j] == "async") fflags[cf] += 1; else if (ff[j] == "checked") fflags[cf] += 2
                else if (ff[j] == "wide") { fflags[cf] += 4; fautowide[cf] = 0 } else if (ff[j] == "defer") fflags[cf] += 8
                else if (ff[j] == "leaf") fflags[cf] += 16; else if (ff[j] == "addr") { fflags[cf] += 32; fautoaddr[cf] = 0 }
                else if (ff[j] == "nowideflag") fautowide[cf] = 0; else if (ff[j] == "noaddrflag") fautoaddr[cf] = 0
                else die("unknown function flag " ff[j])
            }
        } else die("unknown .fn attribute " fa[i])
    }
    next
}
line ~ /^\.end/ { if (cf < 0) die(".end outside a function"); cf = -1; next }

cf < 0 { die("statement outside a function: " line) }

line ~ /^\.exc/ { n = split(line, fa, /[ \t]+/); e = nexc[cf]++; for (i = 2; i <= n; i++) excf[cf, e, i - 2] = fa[i]; next }
line ~ /^\.osrmap/ { osrmanual[cf] = 1; next }
line ~ /^\.osr[ \t]/ { e = nosr[cf]++; osrline[cf, e] = line; next }
line ~ /^\.refmap/ { refmanual[cf] = 1; next }
line ~ /^\.ref[ \t]/ { n = split(line, fa, /[ \t]+/); e = nref[cf]++; refpc[cf, e] = fa[2]; refhex[cf, e] = fa[3]; next }
line ~ /^\.line/ { n = split(line, fa, /[ \t]+/); e = nlines[cf]++; lnpos[cf, e] = pos[cf]; lnfile[cf, e] = num(fa[2]); lnline[cf, e] = num(fa[3]); lncol[cf, e] = num(fa[4]); next }
line ~ /^\.word/ {
    n = split(line, fa, /[ \t]+/)
    for (i = 2; i <= n; i++) { j = ninst[cf]++; itype[cf, j] = "word"; itxt[cf, j] = fa[i]; istart[cf, j] = pos[cf]; pos[cf] += 1 }
    next
}
line ~ /^\./ { die("unknown directive: " line) }

{
    # label and instruction
    while (line ~ /^[A-Za-z_][A-Za-z0-9_]*:/) {
        lbl = line; sub(/:.*/, "", lbl); sub(/^[A-Za-z_][A-Za-z0-9_]*:[ \t]*/, "", line)
        if ((cf SUBSEP lbl) in lab) die("duplicate label " lbl)
        lab[cf, lbl] = pos[cf]
    }
    if (line == "") next
    mn = line; sub(/[ \t].*/, "", mn); args = substr(line, length(mn) + 1)
    wide = 0
    if (mn ~ /\.W$/) { wide = 1; sub(/\.W$/, "", mn) }
    if (!(mn in opbyte)) die("unknown mnemonic " mn)
    b = opbyte[mn]
    len = opwords[b] + (wide ? 2 : 0)
    j = ninst[cf]++
    itype[cf, j] = "ins"; iop[cf, j] = b; iwide[cf, j] = wide; iargs[cf, j] = args; istart[cf, j] = pos[cf]; ilen[cf, j] = len; ifile[cf, j] = FNR
    pos[cf] += len
    if (wide && fautowide[cf]) { fflags[cf] += 4; fautowide[cf] = 0 }
    if (mn == "LEA_REG" && fautoaddr[cf]) { fflags[cf] += 32; fautoaddr[cf] = 0 }
}

# ---------------------------------------------------------------- encoding
function lookup_label(f, name,   v) {
    if ((f SUBSEP name) in lab) return lab[f, name]
    if (isnum(name)) return num(name)
    die("unknown label " name)
}
function fnref(name) {
    if (name in fnidx) return fnidx[name]
    if (isnum(name)) return num(name)
    die("unknown function " name)
}
function constref(name,   v) {
    if (substr(name, 1, 1) == "=") { name = substr(name, 2); if (!(name in cidx)) die("unknown constant " name); return cidx[name] }
    return num(name)
}
function globref(name) {
    if (name in gidx) return gidx[name]
    return num(name)
}
# the native call descriptor for a name is created on first use
function nativeconst(name,   key) {
    key = "native:" name
    if (key in autonat) return autonat[key]
    cname[nconst] = key; cidx[key] = nconst; ckind[nconst] = "native"; cval[nconst] = name; ccap[nconst] = ""
    autonat[key] = nconst
    return nconst++
}

function emitw(v) { CW[ncw++] = u32(v) }

# encode instruction j of function f; appends words to CW
function encode(f, j,   b, args, nt, T, ti, A, Bv, C, ext1, ext2, hasx, hasc, fmt, wide, w, hiA, hiB, hiC, tgt, off, rl, role, name, nextpc, want_x1, x1set, k, wcall, nr, cfl) {
    b = iop[f, j]; wide = iwide[f, j]; args = iargs[f, j]
    cfl = opflow[b]; CURLN = ifile[f, j]
    nt = tokenize(args, T); ti = 1
    fmt = opfmt[b]; A = 0; Bv = 0; C = 0; ext1 = 0; ext2 = 0; hasx = ophasx[b]; hasc = ophasc[b]; x1set = 0
    nextpc = istart[f, j] + ilen[f, j]
    maxreg = wide ? 65535 : 255
    # OSR_ENTRY: loop N [live ...]
    if (b == 181) {   # B5
        if (T[ti] != "loop") die("OSR_ENTRY needs 'loop N'")
        Bv = num(T[ti + 1]); ti += 2
        osrlive[f, j] = ""
        if (T[ti] == "live") { for (k = ti + 1; k <= nt; k++) osrlive[f, j] = osrlive[f, j] " " T[k] }
        ti = nt + 1
    } else {
        # fields in order A, B, C by role letters
        for (k = 1; k <= 3; k++) {
            role = (k == 1) ? opA[b] : (k == 2 ? opB[b] : opC[b])
            if (role == "-" || role == "X" || role == "?" || role == "W" || fmt == "Ax") continue
            if (cfl == "C" && k == 2) continue
            tok = (ti <= nt) ? T[ti] : ""
            if (role == "V") { if (tok ~ /^v[0-9]+$/) { val = regnum(tok); ti++ } else val = wide ? 65535 : 255 }
            else if (role == "I" && k == 3 && tok == "") val = 0
            else {
                if (tok == "") die(opname[b] ": missing operand")
                if (role == "D" || role == "S") val = regnum(tok)
                else if (role == "R") val = (tok ~ /^v/) ? regnum(tok) : num(tok)
                else if (role == "I") val = (opname[b] == "LOAD_X" || opname[b] == "STORE_X") ? kindnum(tok) : num(tok)
                else if (role == "K") val = constref(tok)
                else if (role == "G") val = globref(tok)
                else val = num(tok)
                ti++
            }
            if ((role == "D" || role == "S" || role == "R") && val > maxreg) die("register number " val " does not fit")
            if (k == 1) A = val; else if (k == 2) Bv = val; else C = val
        }
    }
    # branch targets and call targets
    # branch targets
    tgt = ""
    if (cfl == "C" || cfl == "J" || cfl == "F") { if (ti <= nt) { tgt = T[ti]; ti++ } else die(opname[b] ": missing branch target") }
    if (cfl == "K") { if (ti > nt) die("CALL_DIRECT needs a function"); Bv = fnref(T[ti]); ti++ }
    # XCALL words: "window N nret N flags N"
    wcall = 0; nr = 0; xfl = 0
    if (hasc) {
        while (ti <= nt) {
            if (T[ti] == "window") { wcall = num(T[ti + 1]); ti += 2 }
            else if (T[ti] == "nret") { nr = num(T[ti + 1]); ti += 2 }
            else if (T[ti] == "flags") { xfl = num(T[ti + 1]); ti += 2 }
            else break
        }
        ext2 = wcall * 65536 + nr * 256 + xfl
    }
    # first X32 operand
    if (hasx) {
        if (cfl == "F") { off = lookup_label(f, tgt) - nextpc; ext1 = u32(off) }
        else if (opname[b] == "LOAD_X" || opname[b] == "STORE_X") { if (ti > nt) die("missing offset"); ext1 = u32(num(T[ti])); ti++ }
        else if (opname[b] == "LOAD_GLOBAL") { if (ti <= nt) { ext1 = u32(num(T[ti])); ti++ } else ext1 = 4294967295 }
    }
    if (ti <= nt) die("extra operand '" T[ti] "' for " opname[b])
    # the base word
    if (fmt == "ABC") {
        hiA = (A < 0) ? 0 : int(A / 256); hiB = (Bv < 0) ? 0 : int(Bv / 256); hiC = (C < 0) ? 0 : int(C / 256)
        w = b * 16777216 + m8(A) * 65536 + m8(Bv) * 256 + m8(C)
        if (!wide && (hiA || hiB || hiC)) die("operand does not fit in 8 bits (use the .W form)")
    } else if (fmt == "ABx") {
        if (cfl == "C") { off = lookup_label(f, tgt) - nextpc; Bv = off; if (off < -32768 || off > 32767) die("branch offset out of range") }
        if (opname[b] == "LOAD_IMM") { if (Bv < -32768 || Bv > 32767) die("immediate out of 16-bit signed range") }
        else if (cfl != "C" && (Bv < 0 || Bv > 65535)) die("operand out of 16-bit range")
        hiA = int(A / 256); hiB = 0; hiC = 0
        if (!wide && hiA) die("operand does not fit in 8 bits (use the .W form)")
        w = b * 16777216 + (A % 256) * 65536 + (u32(Bv) % 65536)
    } else if (fmt == "Ax") {
        if (cfl == "J") { off = lookup_label(f, tgt) - nextpc; Bv = off }
        if (cfl == "K") { }
        hiA = hiB = hiC = 0
        if (wide) die("Ax instructions cannot be widened")
        if (cfl == "J") { if (off < -8388608 || off > 8388607) die("jump offset out of range"); w = b * 16777216 + (u32(off) % 16777216) }
        else w = b * 16777216 + (Bv % 16777216)
    } else {           # NONE
        hiA = hiB = hiC = 0; w = b * 16777216
    }
    if (wide) {
        if (cfl == "C") { }
        emitw(255 * 16777216); emitw(w); emitw(hiA + hiB * 256 + hiC * 65536)
    } else emitw(w)
    if (hasx) emitw(ext1)
    if (hasc) emitw(ext2)
}

function build_code(   f, j, k, addr, padn) {
    for (f = 0; f < nfn; f++) {
        while (ncw % 4) emitw(padfill ? 4261412864 : 0)      # 16-byte alignment of function bodies; 0xFE000000 when .padding illegal
        fcodeoff[f] = ncw
        for (j = 0; j < ninst[f]; j++) {
            if (itype[f, j] == "word") { emitw(num(itxt[f, j])); continue }
            encode(f, j)
        }
        fcodelen[f] = ncw - fcodeoff[f]
        if (fcodelen[f] != pos[f]) die("internal length mismatch in function " fname[f])
    }
}

function is_backedge(f, j,   b, cfl, T, nt, tgt) {
    b = iop[f, j]; cfl = opflow[b]
    if (cfl != "C" && cfl != "J" && cfl != "F") return 0
    nt = tokenize(iargs[f, j], T)
    tgt = T[nt]
    if (!((f SUBSEP tgt) in lab) && !isnum(tgt)) return 0
    return lookup_label(f, tgt) <= istart[f, j]
}

END {
    if (failed) exit 1
    if (cf >= 0) { print "error: missing .end" > "/dev/stderr"; exit 1 }
    # ---- native constants must exist before encoding: scan the instructions
    for (f = 0; f < nfn; f++) for (j = 0; j < ninst[f]; j++) {
        if (itype[f, j] == "ins" && iop[f, j] == 50) {   # 0x32 CALL_NATIVE
            nt = tokenize(iargs[f, j], T)
            if (T[1] !~ /^=/ && !isnum(T[1])) { nc = nativeconst(T[1]); iargs[f, j] = "=" cname[nc] " " substr(iargs[f, j], index(iargs[f, j], T[1]) + length(T[1])) }
        }
    }
    # entry function
    if (entry_fn == "") { entry_id = 0; for (f = 0; f < nfn; f++) if (fname[f] == "main") entry_id = f }
    else if (entry_fn in fnidx) entry_id = fnidx[entry_fn]; else entry_id = num(entry_fn)
    build_code()

    # ---- CODE section (kind 1)
    for (i = 0; i < ncw; i++) sput32(1, CW[i])

    # ---- DATA (14), CONSTS (2), GLOBALS (15), STRTAB (11)
    for (c = 0; c < nconst; c++) {
        kd = ckind[c]
        if (kd == "str" || kd == "bin") {
            while (SN[14] % 8) sput8(14, 0)
            cdoff[c] = SN[14]; cdlen[c] = strlen_b(cdata[c]); strbytes(cdata[c], 14)
            if (kd == "str") sput8(14, 0)
        }
    }
    for (g = 0; g < nglob; g++) if (gkind[g] == 1) { while (SN[14] % 8) sput8(14, 0); gdoff[g] = SN[14]; strbytes(gdata[g], 14) }
    for (c = 0; c < nconst; c++) {
        kd = ckind[c]
        if (kd == "i64" || kd == "u64") { parse64(cval[c]); sput8(2, kd == "i64" ? 0 : 1); sput8(2, 0); sput16(2, 0); sput32(2, 0); sput64(2, P64HI, P64LO) }
        else if (kd == "f64") { parse64(cval[c]); sput8(2, 2); sput8(2, 0); sput16(2, 0); sput32(2, 0); sput64(2, P64HI, P64LO) }
        else if (kd == "f32") { parse64(cval[c]); sput8(2, 3); sput8(2, 0); sput16(2, 0); sput32(2, 0); sput64(2, 0, P64LO) }
        else if (kd == "str" || kd == "bin") { sput8(2, kd == "str" ? 4 : 5); sput8(2, 0); sput16(2, 0); sput32(2, cdlen[c]); sput64(2, 0, cdoff[c]) }
        else if (kd == "native") {
            id = nativeid(cval[c])
            cap = (id <= 3) ? 1 : (id == 4 ? 2 : 3); ac = (id <= 2) ? 3 : 1; nrr = 1; if (id == 5) nrr = 0
            if (ccap[c] != "") cap = ccap[c]
            sput8(2, 11); sput8(2, cap); sput8(2, ac); sput8(2, nrr); sput32(2, id); sput64(2, 0, 0)
        }
        else if (kd == "raw") { sput8(2, craw1[c]); sput8(2, 0); sput16(2, 0); parse64(craw2[c]); sput32(2, P64LO); parse64(craw3[c]); sput64(2, P64HI, P64LO) }
    }
    for (g = 0; g < nglob; g++) {
        sput32(15, stradd(gname[g])); sput32(15, gkind[g]); sput64(15, 0, gsize[g]); sput64(15, 0, gkind[g] == 1 ? gdoff[g] : 0); sput64(15, 0, 0)
    }

    # ---- per-function tables: EXC (5), REFMAP (6), LINES (7), OSRMAP (9), then FUNCS (4)
    for (f = 0; f < nfn; f++) {
        nameoff[f] = stradd(fname[f])
        # EXC
        if (nexc[f] > 0) {
            fexc[f] = SN[5] + 0; sput32(5, nexc[f])
            for (e = 0; e < nexc[f]; e++) {
                sput32(5, lookup_label(f, excf[f, e, 0])); sput32(5, lookup_label(f, excf[f, e, 1])); sput32(5, lookup_label(f, excf[f, e, 2]))
                sput8(5, num(excf[f, e, 3])); sput8(5, num(excf[f, e, 4])); sput16(5, 0)
            }
        } else fexc[f] = 4294967295
        if (f in fexcover) fexc[f] = fexcover[f]
        # REFMAP
        nb = int((fregs[f] + 7) / 8)
        np = 0; delete SP
        if (!refmanual[f]) {
            for (j = 0; j < ninst[f]; j++) {
                if (itype[f, j] != "ins") continue
                b = iop[f, j]; cfl = opflow[b]
                if (cfl == "K" || cfl == "V" || b == 176 || b == 181 || is_backedge(f, j)) { SP[np] = istart[f, j]; SH[np] = ""; np++ }
            }
        } else for (e = 0; e < nref[f]; e++) { SP[np] = lookup_label(f, refpc[f, e]); SH[np] = refhex[f, e]; np++ }
        if (np > 0) {
            fref[f] = SN[6] + 0; sput32(6, np); prev = 0
            for (e = 0; e < np; e++) {
                suleb(6, SP[e] - prev); prev = SP[e]
                hx = SH[e]
                if (hx == "") for (q = 0; q < nb; q++) sput8(6, 0)
                else for (q = 1; q <= length(hx); q += 2) sput8(6, hexv(substr(hx, q, 2)))
            }
        } else fref[f] = 4294967295
        if (f in frefover) fref[f] = frefover[f]
        # LINES
        if (nlines[f] > 0) {
            fline[f] = SN[7] + 0; sput32(7, nlines[f]); pp = 0; pfile = 0; pline = 0
            for (e = 0; e < nlines[f]; e++) {
                suleb(7, lnpos[f, e] - pp); pp = lnpos[f, e]; ssleb(7, lnfile[f, e] - pfile); pfile = lnfile[f, e]
                ssleb(7, lnline[f, e] - pline); pline = lnline[f, e]; suleb(7, lncol[f, e]); sput8(7, 1)
            }
            hdr_dbg = 1
        } else fline[f] = 4294967295
        # OSRMAP
        no = 0
        if (!osrmanual[f]) {
            for (j = 0; j < ninst[f]; j++) if (itype[f, j] == "ins" && iop[f, j] == 181) {
                OL[no] = "auto"; OJ[no] = j; no++
            }
        }
        for (e = 0; e < nosr[f]; e++) { OL[no] = osrline[f, e]; no++ }
        if (no > 0) {
            fosr[f] = SN[9] + 0; sput32(9, no)
            for (e = 0; e < no; e++) {
                if (OL[e] == "auto") {
                    j = OJ[e]; nt = tokenize(iargs[f, j], T)
                    lid = num(T[2]); hdrpc = istart[f, j]; livestr = osrlive[f, j]
                } else {
                    nt = split(OL[e], T, /[ \t]+/)       # .osr loop ID header LABEL [live v0 v1:ref ...]
                    lid = num(T[3]); hdrpc = lookup_label(f, T[5]); livestr = ""
                    for (q = 7; q <= nt; q++) livestr = livestr " " T[q]
                }
                nl = split(livestr, LV, /[ \t]+/); cnt = 0; live2 = ""
                for (q = 1; q <= nl; q++) if (LV[q] != "") { cnt++; live2 = live2 " " LV[q] }
                sput32(9, lid); sput32(9, hdrpc); sput32(9, cnt)
                nl = split(live2, LV, /[ \t]+/)
                for (q = 1; q <= nl; q++) if (LV[q] != "") {
                    tk = LV[q]; kk = 0; rf = 0
                    if (index(tk, ":")) { kn = substr(tk, index(tk, ":") + 1); tk = substr(tk, 1, index(tk, ":") - 1); if (kn == "f64") kk = 1; else if (kn == "ref") { kk = 2; rf = 1 } else if (kn == "unit") kk = 3 }
                    sput16(9, regnum(tk)); sput8(9, kk); sput8(9, rf)
                }
            }
        } else fosr[f] = 4294967295
        if (f in fosrover) fosr[f] = fosrover[f]
    }
    for (f = 0; f < nfn; f++) {
        if (f in fnmoff) nameoff[f] = fnmoff[f]
        if (f in fcooff) fcodeoff[f] = fcooff[f]
        if (f in fcolen) fcodelen[f] = fcolen[f]
        if (f in frawfl) fflags[f] = frawfl[f]
        sput32(4, fid[f]); sput32(4, nameoff[f]); sput32(4, fcodeoff[f]); sput32(4, fcodelen[f])
        sput16(4, fregs[f]); sput8(4, fargc[f]); sput8(4, fnret[f]); sput32(4, fflags[f]); sput32(4, fic[f])
        sput32(4, fexc[f]); sput32(4, fline[f]); sput32(4, fref[f]); sput32(4, 4294967295); sput32(4, fosr[f])
        if (fflags[f] % 8 >= 4 && !(hdr_flags % 32 >= 16)) hdr_flags += 16
    }
    # META (16): module name, producer, dependency count
    sput32(16, strlen_b(mod_name)); strbytes(mod_name, 16)
    sput32(16, 11); strbytes("vetra-vasm1", 16); sput32(16, 0)
    if (hdr_dbg && !(int(hdr_flags / 4) % 2)) hdr_flags += 4

    # ---- raw section overrides
    for (k in raw_sec) {
        SN[k] = 0; hx = rawhex[k]
        for (q = 1; q <= length(hx); q += 2) sput8(k, hexv(substr(hx, q, 2)))
        present[k] = 1
    }
    # which sections exist: CODE always; FUNCS and the others when they have content
    for (k = 1; k <= 16; k++) if ((k in raw_sec) || SN[k] > 0 || k == 1 || k == 4) present[k] = 1
    present[1] = 1; present[4] = 1
    nsec = 0
    for (k = 1; k <= 16; k++) if (present[k]) { nsec++; seclist[nsec] = k }
    if ("section_count" in hdr_over) nsec_hdr = hdr_over["section_count"]; else nsec_hdr = nsec

    # ---- layout
    OUTN = 0
    for (i = 0; i < 128; i++) put8(0)
    tbl = 128
    for (i = 0; i < nsec * 32; i++) put8(0)
    pad_to(16)
    for (s = 1; s <= nsec; s++) {
        k = seclist[s]; pad_to(16)
        secoff[k] = OUTN; secsz[k] = SN[k] + 0
        for (i = 0; i < secsz[k]; i++) put8(S[k, i])
    }
    filesize = OUTN
    # crc of each section
    for (s = 1; s <= nsec; s++) { k = seclist[s]; seccrc[k] = crc32c(secoff[k], secsz[k]); if (k in corrupt_crc) seccrc[k] = xor32(seccrc[k], 1) }
    # section table
    OUTSAVE = OUTN; OUTN = tbl
    for (s = 1; s <= nsec; s++) {
        k = seclist[s]
        put32(k); put32(0); put64(0, secoff[k]); put64(0, secsz[k]); put32(seccrc[k]); put16(4); put16(0)
    }
    OUTN = OUTSAVE
    # header with zero hashes first: the content stream starts with header bytes 0..15 and 96..111
    OUTSAVE = OUTN; OUTN = 0
    magic[0] = 86; magic[1] = 77; magic[2] = 65; magic[3] = 82; magic[4] = 13; magic[5] = 10; magic[6] = 26; magic[7] = 0
    for (i = 0; i < 8; i++) put8(magic[i])
    put16(isa_rev); put16(prof_mask); put32(hdr_flags)
    put32(("header_size" in hdr_over) ? hdr_over["header_size"] : 128); put32(nsec_hdr)
    put64(0, ("file_size" in hdr_over) ? hdr_over["file_size"] : filesize)
    for (i = 0; i < 64; i++) put8(0)          # code and content sha256, patched below
    put32(entry_id); put32(0); put64(0, arena_hint)
    for (i = 0; i < 16; i++) put8(0)
    OUTN = OUTSAVE
    if ("magic_byte0" in hdr_over) BY[0] = hdr_over["magic_byte0"]
    # the hashes come from the host's sha256sum on two streams written to scratch files
    code_file = tmp ".code"; content_file = tmp ".content"
    printf "" > code_file
    for (i = 0; i < secsz[1]; i++) printf "%c", BY[secoff[1] + i] > code_file
    close(code_file)
    # content stream: header[0..15] + header[96..111] + per non-SIG section: kind u32, size u64, payload
    printf "" > content_file
    for (i = 0; i < 16; i++) printf "%c", BY[i] > content_file
    for (i = 96; i < 112; i++) printf "%c", BY[i] > content_file
    for (s = 1; s <= nsec; s++) {
        k = seclist[s]; if (k == 10) continue
        kk = k; for (i = 0; i < 4; i++) { printf "%c", kk % 256 > content_file; kk = int(kk / 256) }
        kk = secsz[k]; for (i = 0; i < 8; i++) { printf "%c", kk % 256 > content_file; kk = int(kk / 256) }
        for (i = 0; i < secsz[k]; i++) printf "%c", BY[secoff[k] + i] > content_file
    }
    close(content_file)
    cmd = "sha256sum < '" code_file "'"; cmd | getline sline; close(cmd)
    codesha = substr(sline, 1, 64)
    cmd = "sha256sum < '" content_file "'"; cmd | getline sline; close(cmd)
    contentsha = substr(sline, 1, 64)
    system("rm -f '" code_file "' '" content_file "'")
    for (i = 0; i < 32; i++) {
        v = hexv(substr(codesha, i * 2 + 1, 2)); if (corrupt_code && i == 0) v = (v + 1) % 256; BY[32 + i] = v
        v = hexv(substr(contentsha, i * 2 + 1, 2)); if (corrupt_content && i == 0) v = (v + 1) % 256; BY[64 + i] = v
    }
    for (i = 0; i < OUTN; i++) printf "%c", BY[i]
}
