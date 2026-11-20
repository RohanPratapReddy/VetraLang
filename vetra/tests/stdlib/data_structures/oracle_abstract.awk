# oracle_abstract.awk : OrderedDict and Counter models (MINSTD generator) for rigor_abstract_containers.
function nx() { seed = (seed * 16807) % 2147483647; return seed }
function dump(   i, s) { s = ""; for (i = 1; i <= n; i++) s = s (i > 1 ? "," : "") K[i] ":" V[i]; return s == "" ? "-" : s }
function find(k,   i) { for (i = 1; i <= n; i++) if (K[i] == k) return i; return 0 }
function del(i,   j) { for (j = i; j < n; j++) { K[j] = K[j + 1]; V[j] = V[j + 1] } n-- }
BEGIN {
    seed = 99
    for (t = 0; t < 8; t++) {
        n = 0; cap = 16
        for (s = 0; s < 60; s++) {
            op = nx() % 4; k = nx() % 24; v = nx() % 1000; last = nx() % 2
            if (op == 0) { i = find(k); if (i) { V[i] = v; r = 1 } else if (n == cap) r = "E"; else { n++; K[n] = k; V[n] = v; r = 0 } }
            else if (op == 1) { i = find(k); if (!i) r = "E"; else { del(i); r = 0 } }
            else if (op == 2) { i = find(k); if (!i) r = "E"; else { kk = K[i]; vv = V[i]; del(i); if (last) { n++; K[n] = kk; V[n] = vv } else { for (j = n; j >= 1; j--) { K[j + 1] = K[j]; V[j + 1] = V[j] } n++; K[1] = kk; V[1] = vv } r = 0 } }
            else { if (n == 0) r = "E"; else { if (last) { i = n } else i = 1; r = K[i] ":" V[i]; del(i) } }
            printf("%d%s ", op, r)
            if (s % 12 == 11) printf("| %s\n", dump())
        }
        printf("end %d %s\n", n, dump())
    }
    for (t = 0; t < 8; t++) {
        c = 0; delete CK; delete CV
        for (s = 0; s < 40; s++) {
            k = nx() % 10; d = nx() % 9 - 3
            i = 0; for (j = 1; j <= c; j++) if (CK[j] == k) i = j
            if (!i) { c++; CK[c] = k; CV[c] = 0; i = c }
            CV[i] += d
        }
        tot = 0; pos = 0; for (j = 1; j <= c; j++) { tot += CV[j]; if (CV[j] > 0) pos += CV[j] }
        for (j = 1; j <= c; j++) used[j] = 0
        out = ""
        for (m = 1; m <= 3 && m <= c; m++) {
            b = 0; for (j = 1; j <= c; j++) if (!used[j] && (b == 0 || CV[j] > CV[b])) b = j
            used[b] = 1; out = out " " CK[b] ":" CV[b]
        }
        printf("counter %d %d %d%s\n", c, tot, pos, out)
    }
}
