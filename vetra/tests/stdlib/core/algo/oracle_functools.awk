# oracle_functools.awk : model of ft_next_combination (count and checksum over all index sets), ft_lru_call (hits, misses, residents) and ft_reduce (sum, product mod, max).
function nx() { seed = (seed * 16807) % 2147483647; return seed }
function rec(pos, start, n, k,   i, save) {
    if (pos == k) { cnt++; sum = (sum * 31 + code) % 1000003; return }
    for (i = start; i < n; i++) { save = code; code = (code * 17 + i + 1) % 1000003; rec(pos + 1, i + 1, n, k); code = save }
}
BEGIN {
    for (n = 0; n <= 8; n++) for (k = 1; k <= n; k++) {
        cnt = 0; sum = 0; code = 0; rec(0, 0, n, k)
        printf("comb %d %d %d %d\n", n, k, cnt, sum)
    }
    seed = 4242
    for (t = 0; t < 10; t++) {
        range = 4 + nx() % 12; hits = 0; miss = 0; used = 0; clock = 0
        delete key; delete stamp
        for (s = 0; s < 120; s++) {
            k = nx() % range; clock++; found = -1
            for (i = 0; i < used; i++) if (key[i] == k) found = i
            if (found >= 0) { stamp[found] = clock; hits++; continue }
            miss++
            if (used < 8) { v = used; used++ } else { v = 0; for (i = 1; i < used; i++) if (stamp[i] < stamp[v]) v = i }
            key[v] = k; stamp[v] = clock
        }
        printf("lru %d %d %d\n", range, hits, miss)
    }
    for (t = 0; t < 10; t++) {
        n = 1 + nx() % 9; s = 0; mx = -1000000
        for (i = 0; i < n; i++) { x = nx() % 2001 - 1000; arr[i] = x; s += x; if (x > mx) mx = x }
        printf("reduce %d %d %d\n", n, s, mx)
    }
}
