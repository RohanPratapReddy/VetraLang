# assign_errors.awk : turn the extractor seed into the assigned registry seed (namespaces, module ids, band table). Reads the seed on stdin.
# Rules: a constant keeps namespace 0 when its number lies in a non-reserved band of the master table and no other name holds that number in
# namespace 0 (modules that declare a band over the number are served first, then the modules in path order); every other constant gets the
# namespace of its module (module ids are dense from 1 in the order of the sorted module paths). The local number is the absolute value of the
# constant. A name that two modules define with the same number is one row of the first module; a name with different numbers, or two names on one
# (namespace, local) pair, is a collision: it is listed on stderr and the run fails (status 3).
# Output (tab separated): M id path / N start end owner status label / R ns local name module status sev act retry ring hot exit cat tt ta tp band (rows sorted by code; band is the zero based index of the N line).
function absv(v) { return v < 0 ? -v : v }
function dband(x,   i) { for (i = 1; i <= nd; i++) if (!dres[i] && x >= dlo[i] && x <= dhi[i]) return i; return 0 }
BEGIN { FS = "\t"; OFS = "\t" }
$1 == "D" { nd++; dlo[nd] = $2 + 0; dhi[nd] = $3 + 0; dres[nd] = ($4 == "-"); down[nd] = $4 }
$1 == "B" { nb++; bm[nb] = $2; blo[nb] = $5 + 0; bhi[nb] = $6 + 0 }
$1 == "C" { nc++; cm[nc] = $2; cf[nc] = $3; cl[nc] = $4; cn[nc] = $5; cv[nc] = $6 + 0; mods[$2] = 1 }
END {
    # module ids
    for (m in mods) list[++nm] = m
    for (i = 2; i <= nm; i++) { t = list[i]; for (j = i - 1; j >= 1 && list[j] > t; j--) list[j + 1] = list[j]; list[j + 1] = t }
    for (i = 1; i <= nm; i++) mid[list[i]] = i
    # declared bands that cover a constant of their module
    for (i = 1; i <= nc; i++) for (k = 1; k <= nb; k++) if (bm[k] == cm[i] && absv(cv[i]) >= blo[k] && absv(cv[i]) <= bhi[k]) sdecl[i] = 1
    # one row per name; a name with two numbers is a collision
    for (i = 1; i <= nc; i++) {
        n = cn[i]
        if (n in nameloc) { if (nameloc[n] != absv(cv[i])) { printf "collision name %s: %s=%d (%s) and %d (%s)\n", n, n, nameloc[n], nameline[n], absv(cv[i]), cm[i] ":" cl[i] > "/dev/stderr"; bad = 1 } else dup[i] = 1; continue }
        nameloc[n] = absv(cv[i]); nameline[n] = cm[i] ":" cl[i]
    }
    # namespace zero claims: bands declared over the number first, then the rest
    for (pass = 1; pass <= 2; pass++) for (i = 1; i <= nc; i++) {
        if (dup[i] || done[i]) continue
        x = absv(cv[i])
        if (pass == 1 && !sdecl[i]) continue
        if (!dband(x)) continue
        if (!(x in occ)) { occ[x] = cn[i]; ns0[i] = 1; done[i] = 1 }
        else if (occ[x] == cn[i]) { ns0[i] = 1; done[i] = 1 }
    }
    for (i = 1; i <= nc; i++) {
        if (dup[i]) continue
        x = absv(cv[i]); ns = ns0[i] ? 0 : mid[cm[i]]
        key = ns SUBSEP x
        if (key in held && held[key] != cn[i]) { printf "collision pair ns %d local %d: %s and %s\n", ns, x, held[key], cn[i] > "/dev/stderr"; bad = 1 }
        held[key] = cn[i]
        rows++; rns[rows] = ns; rloc[rows] = x; rname[rows] = cn[i]; rmod[rows] = mid[cm[i]]; rsign[rows] = cv[i] < 0 ? "-" : "+"
    }
    if (bad) exit 3
    # band table: the master bands in numeric order, then one band per module namespace
    for (i = 1; i <= nd; i++) ord[i] = i
    for (i = 2; i <= nd; i++) { t = ord[i]; for (j = i - 1; j >= 1 && dlo[ord[j]] > dlo[t]; j--) ord[j + 1] = ord[j]; ord[j + 1] = t }
    for (i = 1; i <= nd; i++) { bidx[ord[i]] = i - 1; blab[i - 1] = down[ord[i]]; bstart[i - 1] = dlo[ord[i]]; bend[i - 1] = dhi[ord[i]]; bown[i - 1] = 0; bstat[i - 1] = dres[ord[i]] ? 1 : 0 }
    for (i = 1; i <= nm; i++) { k = nd + i - 1; bstart[k] = i * 4294967296 + 1; bend[k] = i * 4294967296 + 4294967295; bown[k] = i; bstat[k] = 0; blab[k] = list[i] }
    nbands = nd + nm
    # scaffolding rows: one reserved row at the start of every reserved master band
    for (i = 1; i <= nd; i++) if (dres[i]) { rows++; rns[rows] = 0; rloc[rows] = dlo[i]; rname[rows] = "BAND_RESERVED_" dlo[i]; rmod[rows] = 0; rres[rows] = 1 }
    for (i = 1; i <= rows; i++) { rkey[i] = rns[i] * 4294967296 + rloc[i]; srt[i] = i }
    for (i = 2; i <= rows; i++) { t = srt[i]; for (j = i - 1; j >= 1 && rkey[srt[j]] > rkey[t]; j--) srt[j + 1] = srt[j]; srt[j + 1] = t }
    for (i = 1; i <= nm; i++) print "M", i, list[i]
    for (k = 0; k < nbands; k++) print "N", bstart[k], bend[k], bown[k], bstat[k], blab[k]
    for (q = 1; q <= rows; q++) {
        i = srt[q]; n = rname[i]
        sev = 2; act = 0; retry = 0; ring = 3; hot = 4; ext = 1; tt = 2; ta = 1; tp = 2
        if (n ~ /(FATAL|PANIC|CORRUPT|TAMPER|UNRECOVERABLE|SEAL)/) { sev = 3; act = 2; ext = 70; tt = 12; ta = 4; tp = 12 }
        if (n ~ /(SEAL|TAMPER)/) { hot = 6; tt = 14; ta = 10 }
        if (n ~ /(TIMEOUT|AGAIN|BUSY|TRANSIENT|UNAVAILABLE|RETRY|WOULD_BLOCK)/ && sev < 3) { retry = 2; act = 4; tt = 8; ta = 8; tp = 4 }
        if (n ~ /(DEPRECATED|WARN)/ && sev < 3) { sev = 1; tt = 2; ta = 2; tp = 1 }
        if (n ~ /(USAGE|BAD_FLAG|BAD_ARG)/ && sev < 3) ext = 64
        st = rres[i] ? 1 : 0
        if (st) { sev = 0; act = 0; retry = 0; hot = 0; ext = 0; tt = 0; ta = 0; tp = 0 }
        cat = 0
        if (rmod[i] > 0) { split(list[rmod[i]], parts, "/"); cat = (parts[1] == "platform") ? 1 : (parts[1] == "std") ? 2 : (parts[1] == "cli") ? 3 : (parts[1] == "engines") ? 4 : (parts[1] == "engine_controls") ? 5 : (parts[1] == "non_std") ? 6 : 0 }
        bi = 0
        if (rns[i] == 0) { for (b = 1; b <= nd; b++) if (rloc[i] >= dlo[b] && rloc[i] <= dhi[b]) { bi = bidx[b]; break } }
        else bi = nd + rns[i] - 1
        print "R", rns[i], rloc[i], n, rmod[i], st, sev, act, retry, ring, hot, ext, cat, tt, ta, tp, bi
    }
}
