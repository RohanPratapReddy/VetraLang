# oracle_decorators.awk : independent model of dec_retry_delay_ms and the token bucket (MINSTD generator, exact in awk doubles). Output = expected rigor_decorators lines.
function nx() { seed = (seed * 16807) % 2147483647; return seed }
function delay(b, a,   d, i) { if (a == 0) return 0; d = b; for (i = 1; i < a; i++) { d *= 2; if (d >= 30000) return 30000 } return d > 30000 ? 30000 : d }
BEGIN {
    for (b = 0; b <= 5; b++) for (a = 0; a <= 20; a += 4) printf("delay %d %d %d\n", b * 997, a, delay(b * 997, a))
    seed = 777
    for (t = 0; t < 12; t++) {
        rate = nx() % 9 + 1; burst = nx() % 4; now = nx() % 5000
        if (burst == 0) cap = rate * 1000; else cap = burst * 1000
        milli = cap; last = now
        printf("bucket %d %d %d\n", rate, burst, now)
        for (s = 0; s < 40; s++) {
            dt = nx() % 1500; now += dt; op = nx() % 2
            if (now > last) { milli += (now - last) * rate; if (milli > cap) milli = cap; last = now }
            if (op == 0) { if (milli < 1000) st = 14061; else { milli -= 1000; st = 0 } printf("acq %d %d\n", st, milli) }
            else { if (milli >= 1000) w = 0; else w = int((1000 - milli + rate - 1) / rate); printf("wait %d\n", w) }
        }
    }
}
