public class Arithmetic {
    static final int LIMIT = 40;
    static final long BIG = 0x123456789ABL;
    static int counter;
    static byte small = 100;
    static char letter = 'A';
    static short half;
    static boolean flag;
    static double ratio = 1.5;
    static float part;
    static long total;
    static int seed;
    static { seed = 17; for (int i = 0; i < 5; i++) seed = seed * 31 + i; }

    static int divide(int a, int b) { return a / b * 100 + a % b; }
    static long divide(long a, long b) { return a / b * 100 + a % b; }
    static int shifts(int a, int n) { return (a << n) ^ (a >> n) ^ (a >>> n); }
    static long shifts(long a, int n) { return (a << n) ^ (a >> n) ^ (a >>> n); }
    static int narrow(int v) { return (byte) v + 3 * (char) v + 7 * (short) v; }
    static int saturate(double d, float f) { return (int) d + (int) f + (int) ((long) d >>> 40) + (int) ((long) f >> 32); }
    static int compare(double a, double b, float c, float d, long e, long f) {
        int r = 0;
        if (a < b) r += 1; if (a > b) r += 2; if (a >= b) r += 4; if (a <= b) r += 8; if (a == b) r += 16;
        if (c < d) r += 32; if (c > d) r += 64; if (c != d) r += 128;
        if (e < f) r += 256; if (e == f) r += 512;
        return r;
    }
    static int select(int k) {
        switch (k) { case 0: return 5; case 1: return 9; case 2: return 11; case 3: k += 2; case 4: return k * 3; default: break; }
        switch (k) { case 100: return 1; case 5000: return 2; case -7: return 3; }
        return -1;
    }
    static int fibonacci(int n) { return n < 2 ? n : fibonacci(n - 1) + fibonacci(n - 2); }
    static int gcd(int a, int b) { while (b != 0) { int t = a % b; a = b; b = t; } return a; }
    static long mix(long h, long v) { return h * 1000003L + v; }
    static boolean odd(int v) { return (v & 1) != 0; }
    static int stack(int a, int b) { int x = a, y = b; x = y = x + y; counter += x; total += y++; return (a > b ? a : b) + x + y + counter++ + (int) total++; }

    public static void main(String[] args) {
        long h = seed;
        for (int i = -20; i < LIMIT; i++) {
            if (i != 0) h = mix(h, divide(i * 977, i));
            h = mix(h, divide(Integer_min(), i | 1));
            h = mix(h, divide(h, (long) (i | 1)));
            h = mix(h, divide(Long_min(), -1L));
            h = mix(h, shifts(i * 0x01234567, i));
            h = mix(h, shifts(h, i));
            h = mix(h, narrow(i * 40503));
            h = mix(h, saturate(i * 1e18, i * 3.5e9f));
            h = mix(h, saturate(0.0 / 0.0, -1.0f / 0.0f));
            h = mix(h, compare(i, 0.0 / (i - 3), i / 3.0f, 2.0f, h, h + (i & 1)));
            h = mix(h, select(i)) + select(5000) + select(100) + select(-7);
            h = mix(h, stack(i, 7));
            if (odd(i)) { small++; letter += 3; half -= 12345; flag = !flag; }
            part += i / 7.0f; ratio *= 1.01;
            h = mix(h, small + letter + half + (flag ? 1 : 0) + (long) (part * 100) + (long) (ratio * 1000));
            h ^= Float_bits(part * 3) + (long) -ratio;
        }
        h = mix(h, fibonacci(18)) + gcd(1071, 462) + BIG;
        long r = h % 251;
        System.exit((int) (r < 0 ? r + 251 : r));
    }
    static int Integer_min() { return -2147483648; }
    static long Long_min() { return -9223372036854775808L; }
    static long Float_bits(float f) { return (long) f; }
}
