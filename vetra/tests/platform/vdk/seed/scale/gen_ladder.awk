# gen_ladder.awk : deterministic generator of valid Vetra-0 programs of a chosen size, with an independently computed exit status.
# POSIX awk only (no gawk extensions); a private Park-Miller generator, so the output does not depend on the awk's random numbers (byte-identical output verified with gawk, mawk and busybox awk).
#
# Program shape: nb buffers, nf functions  f_<i>() -> int64  and main, which sums every function result and returns the sum % 256.
# Each function declares lp locals (x, y1, ...), runs small statements of three kinds (string literal read, buffer store, buffer load)
# and returns x. The generator tracks the content of every buffer cell and the value of x, so the expected exit status of the
# compiled program is known without running anything.
#
# Variables (-v name=value):
#   seed      generator seed                                  (default 1)
#   nf        number of functions                             (default 1000)
#   lines     target number of source lines                   (default 5000; at least 5 lines per function are always written)
#   lp        locals per function, >= 1                       (default 2)
#   nb        number of $buf objects (uint8:4096 each)        (default 64)
#   sd        string-literal reads per 100 lines              (default 50  = 500 per 1,000 lines)
#   bd        $buf references per 100 lines                   (default 30  = within 20..40)
#   fixups    if > 0: exact number of string + buffer references (the patch records that stay pending to the end); overrides sd and bd
#   order     "last" (main after the functions: backward calls) or "first" (main first: every call is a forward call)
#   syms      if > 0: pad main with unused locals so the program has exactly this many symbols (must be >= the natural count)
#   expfile   file receiving the expected exit status (decimal)
#   statfile  file receiving   key=value  statistics (strings, bufrefs, fwd, syms, lines, string_bytes)
function rnd(n,   t) {
    st = (st * 16807) % 2147483647
    t = st % n
    return t
}
function emit_function(i, nlines, ns, nbf,    nbody, k, total, j, kind, line, per, extra, c, lit, ch, bk, bo, bv, cnt, pos) {
    # layout: header, decl line, nbody body lines, $ret, closing brace   (nlines = nbody + 4)
    nbody = nlines - 4
    total = ns + nbf
    printf "$fn:\"f_%d\"() -> int64 {\n", i
    c0 = rnd(100)
    x = c0
    line = "    $var: int64 x <- " c0 ";"
    for (j = 1; j < lp; j++) line = line " $var: int64 y" j " <- 0;"
    print line
    # body statements, kinds drawn so that the remaining counts are used up exactly
    cnt = 0
    for (k = 0; k < nbody; k++) {
        line = "   "
        per = int((total * (k + 1)) / nbody) - int((total * k) / nbody)
        if (per == 0) { c = 1 + rnd(9); x += c; line = line " x <- x + " c ";" }
        for (j = 0; j < per; j++) {
            if (ns > 0 && (nbf == 0 || rnd(ns + nbf) < ns)) {
                ch = 1 + rnd(26)
                lit = substr(alpha, ch, 1) sprintf("%07d", strcount) "k"
                strcount++
                strbytes += length(lit) + 1
                x += 64 + ch
                line = line " x <- x + load_u8(\"" lit "\");"
                ns--
            } else {
                bk = rnd(nb); bo = rnd(64)
                if (rnd(2) == 0) {
                    bv = rnd(256)
                    mem[bk, bo] = bv
                    line = line " store_u8(bf_" bk " + " bo ", " bv ");"
                } else {
                    x += mem[bk, bo] + 0
                    line = line " x <- x + load_u8(bf_" bk " + " bo ");"
                }
                bufrefs++
                nbf--
            }
        }
        print line
    }
    printf "    $ret x;\n}\n"
    sumx += x
}
BEGIN {
    if (seed == "") seed = 1
    if (nf == "") nf = 1000
    if (lines == "") lines = 5000
    if (lp == "") lp = 2
    if (nb == "") nb = 64
    if (sd == "") sd = 50
    if (bd == "") bd = 30
    if (fixups == "") fixups = 0
    if (order == "") order = "last"
    if (syms == "") syms = 0
    nf += 0; lines += 0; lp += 0; nb += 0; fixups += 0; syms += 0; sd += 0; bd += 0
    if (lp < 1) lp = 1
    st = (seed % 2147483646) + 1
    alpha = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    strcount = 0; strbytes = 0; bufrefs = 0; sumx = 0
    fwd = (order == "first") ? nf : 0

    natural = 1 + 1 + nf * lp + nf + nb          # main, s, locals, functions, buffers
    pad = 0
    if (syms > 0) {
        if (syms < natural) { print "gen_ladder: syms " syms " below the natural count " natural > "/dev/stderr"; exit 2 }
        pad = syms - natural
    }
    mainlines = 4 + int((nf + 9) / 10) + int((pad + 24) / 25)
    flines = lines - nb - mainlines
    if (flines < 5 * nf) flines = 5 * nf
    if (fixups > 0) {
        tref = fixups
        tstr = int(tref * 5 / 8); tbuf = tref - tstr
    } else {
        tstr = int(lines * sd / 100); tbuf = int(lines * bd / 100)
    }
    for (i = 0; i < nb; i++) printf "$buf[uint8:4096] bf_%d;\n", i

    if (order == "first") emit_main()
    cum = 0; cs = 0; cb = 0
    for (i = 1; i <= nf; i++) {
        nl = int(i * flines / nf) - int((i - 1) * flines / nf)
        if (nl < 5) nl = 5
        cum += nl
        ts = int(tstr * cum / flines); tb = int(tbuf * cum / flines)
        if (i == nf) { ts = tstr; tb = tbuf }
        emit_function(i, nl, ts - cs, tb - cb)
        cs = ts; cb = tb
    }
    if (order != "first") emit_main()
    print (sumx % 256) > expfile
    close(expfile)
    printf "strings=%d\nbufrefs=%d\nfwd=%d\nsyms=%d\nstring_bytes=%d\norder=%s\n", strcount, bufrefs, fwd, natural + pad, strbytes, order > statfile
    close(statfile)
}
function emit_main(   k, j, line) {
    printf "$fn:\"main\"() -> int64 {\n    $var: int64 s <- 0;\n"
    for (k = 1; k <= pad; k += 25) {
        line = "   "
        for (j = k; j < k + 25 && j <= pad; j++) line = line " $var: int64 p" j " <- 0;"
        print line
    }
    for (k = 1; k <= nf; k += 10) {
        line = "    s <- s"
        for (j = k; j < k + 10 && j <= nf; j++) line = line " + f_" j "()"
        print line ";"
    }
    printf "    $ret s %% 256;\n}\n"
}
