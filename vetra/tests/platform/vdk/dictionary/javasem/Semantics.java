// Semantics.java : reference results of the integer, float and control constructs of the lowering dictionary computed with Java semantics (javac and java).
// Output lines: name width a b c = result   (unsigned decimal bit patterns for integers, %.6f for floats). The awk model of the test computes the same lines from the dictionary rows.
public class Semantics {
    static long[] E32 = {0, 1, 2, 3, 5, 7, 0x7f, 0x80, 0xff, 0x100, 0x7fff, 0x8000, 0xffff, 0x12345, 0x7fffffffL, 0x80000000L, 0xffffffffL};
    static long[] E64 = {0, 1, 2, 3, 5, 7, 0xff, 0x8000, 0xffffL, 0x7fffffffL, 0x80000000L, 0xffffffffL, 0x123456789abcdefL, 0x7fffffffffffffffL, 0x8000000000000000L, 0xffffffffffffffffL};
    static String u(long v, int w) { return w == 32 ? Long.toString(v & 0xffffffffL) : Long.toUnsignedString(v); }
    static void line(String n, int w, long a, long b, long c, long r) { System.out.println(n + " " + w + " " + u(a, w) + " " + u(b, w) + " " + u(c, w) + " = " + u(r, w)); }
    static long ru(long v, int w) { return w == 32 ? v & 0xffffffffL : v; }
    static long sat(boolean add, boolean sgn, long a, long b, int w) {
        if (w == 32) {
            if (sgn) { long r = add ? (int) a + (long) (int) b : (int) a - (long) (int) b; return r > Integer.MAX_VALUE ? Integer.MAX_VALUE : r < Integer.MIN_VALUE ? Integer.MIN_VALUE : r; }
            long x = a & 0xffffffffL, y = b & 0xffffffffL, r = add ? x + y : x - y; return add ? (r > 0xffffffffL ? 0xffffffffL : r) : (r < 0 ? 0 : r);
        }
        if (sgn) { try { return add ? Math.addExact(a, b) : Math.subtractExact(a, b); } catch (ArithmeticException e) { return (add ? (a < 0) : (a < 0)) ? Long.MIN_VALUE : Long.MAX_VALUE; } }
        if (add) { long r = a + b; return Long.compareUnsigned(r, a) < 0 ? -1L : r; }
        return Long.compareUnsigned(a, b) < 0 ? 0L : a - b;
    }
    public static void main(String[] args) {
        for (int w : new int[] {32, 64}) {
            long[] E = w == 32 ? E32 : E64;
            for (long a : E) for (long b : E) {
                long c = E[(int) ((a ^ b) & 7)];
                long r;
                line("add.wrap", w, a, b, 0, ru(a + b, w)); line("sub.wrap", w, a, b, 0, ru(a - b, w)); line("mul.wrap", w, a, b, 0, ru(a * b, w));
                line("and", w, a, b, 0, a & b); line("or", w, a, b, 0, a | b); line("xor", w, a, b, 0, a ^ b);
                int sh = (int) (b & (w - 1));
                line("shl.def", w, a, b, 0, ru(a << sh, w));
                line("lshr.def", w, a, b, 0, w == 32 ? (a & 0xffffffffL) >>> sh : a >>> sh);
                line("ashr.def", w, a, b, 0, w == 32 ? ru(((int) a) >> sh, w) : a >> sh);
                if (w == 32) { line("rotl", w, a, b, 0, ru(Integer.rotateLeft((int) a, sh), w)); line("rotr", w, a, b, 0, ru(Integer.rotateRight((int) a, sh), w)); }
                else { line("rotl", w, a, b, 0, Long.rotateLeft(a, sh)); line("rotr", w, a, b, 0, Long.rotateRight(a, sh)); }
                boolean eq = a == b, ult = Long.compareUnsigned(ru(a, w), ru(b, w)) < 0, slt = (w == 32) ? (int) a < (int) b : a < b;
                line("icmp.eq", w, a, b, 0, eq ? 1 : 0); line("icmp.ne", w, a, b, 0, eq ? 0 : 1);
                line("icmp.ult", w, a, b, 0, ult ? 1 : 0); line("icmp.ule", w, a, b, 0, (ult || eq) ? 1 : 0);
                line("icmp.ugt", w, a, b, 0, (!ult && !eq) ? 1 : 0); line("icmp.uge", w, a, b, 0, !ult ? 1 : 0);
                line("icmp.slt", w, a, b, 0, slt ? 1 : 0); line("icmp.sle", w, a, b, 0, (slt || eq) ? 1 : 0);
                line("icmp.sgt", w, a, b, 0, (!slt && !eq) ? 1 : 0); line("icmp.sge", w, a, b, 0, !slt ? 1 : 0);
                line("add.sat.s", w, a, b, 0, sat(true, true, a, b, w)); line("add.sat.u", w, a, b, 0, sat(true, false, a, b, w));
                line("sub.sat.s", w, a, b, 0, sat(false, true, a, b, w)); line("sub.sat.u", w, a, b, 0, sat(false, false, a, b, w));
                if (ru(b, w) != 0) {
                    line("udiv", w, a, b, 0, w == 32 ? Integer.divideUnsigned((int) a, (int) b) & 0xffffffffL : Long.divideUnsigned(a, b));
                    line("urem", w, a, b, 0, w == 32 ? Integer.remainderUnsigned((int) a, (int) b) & 0xffffffffL : Long.remainderUnsigned(a, b));
                    boolean ovf = w == 32 ? ((int) a == Integer.MIN_VALUE && (int) b == -1) : (a == Long.MIN_VALUE && b == -1);
                    if (!ovf) {
                        line("sdiv", w, a, b, 0, w == 32 ? ru((int) a / (int) b, w) : a / b); line("srem", w, a, b, 0, w == 32 ? ru((int) a % (int) b, w) : a % b);
                        line("sdiv.fl", w, a, b, 0, w == 32 ? ru(Math.floorDiv((int) a, (int) b), w) : Math.floorDiv(a, b)); line("srem.fl", w, a, b, 0, w == 32 ? ru(Math.floorMod((int) a, (int) b), w) : Math.floorMod(a, b));
                    }
                }
                long cin = c & 1;
                long s0 = ru(a + b, w), s1 = ru(s0 + cin, w);
                line("add.carry.sum", w, a, b, c, s1);
                line("add.carry.out", w, a, b, c, ((Long.compareUnsigned(ru(s0, w), ru(a, w)) < 0) || (Long.compareUnsigned(ru(s1, w), ru(s0, w)) < 0)) ? 1 : 0);
                long d0 = ru(a - b, w);
                line("sub.borrow.diff", w, a, b, c, ru(d0 - cin, w));
                line("sub.borrow.out", w, a, b, c, (Long.compareUnsigned(ru(a, w), ru(b, w)) < 0 || Long.compareUnsigned(ru(d0, w), cin) < 0) ? 1 : 0);
            }
            for (long a : E) {
                line("not", w, a, 0, 0, ru(~a, w)); line("neg.wrap", w, a, 0, 0, ru(-a, w));
                line("popcnt", w, a, 0, 0, w == 32 ? Integer.bitCount((int) a) : Long.bitCount(a));
                line("clz", w, a, 0, 0, w == 32 ? Integer.numberOfLeadingZeros((int) a) : Long.numberOfLeadingZeros(a));
                line("ctz", w, a, 0, 0, w == 32 ? Integer.numberOfTrailingZeros((int) a) : Long.numberOfTrailingZeros(a));
                line("bswap", w, a, 0, 0, w == 32 ? ru(Integer.reverseBytes((int) a), w) : Long.reverseBytes(a));
                line("bitrev", w, a, 0, 0, w == 32 ? ru(Integer.reverse((int) a), w) : Long.reverse(a));
            }
        }
        for (long a : E64) for (long b : E64) { line("mulhi.s", 64, a, b, 0, Math.multiplyHigh(a, b)); line("mulhi.u", 64, a, b, 0, Math.unsignedMultiplyHigh(a, b)); }
        double[] F = {0.0, 1.0, -1.0, 0.5, 1.5, -2.25, 3.0, 8.0, 100.0};
        for (double a : F) for (double b : F) {
            System.out.println(String.format("fadd 64 %.6f %.6f = %.6f", a, b, a + b)); System.out.println(String.format("fsub 64 %.6f %.6f = %.6f", a, b, a - b));
            System.out.println(String.format("fmul 64 %.6f %.6f = %.6f", a, b, a * b));
            if (b != 0 && b == Math.rint(b) * 1.0) System.out.println(String.format("fdiv 64 %.6f %.6f = %.6f", a, b, a / b));
            System.out.println(String.format("fadd 32 %.6f %.6f = %.6f", a, b, (double) ((float) a + (float) b)));
        }
        for (double a : F) { System.out.println(String.format("fsqrt 64 %.6f = %.6f", Math.abs(a), Math.sqrt(Math.abs(a)))); System.out.println(String.format("fptosi.sat 64 %.6f = %d", a * 1e12, (long) (a * 1e12))); }
        int[] S = {0, 1, 2, 3, 4, 5, 6, 7, 8, 100, 1000, 60000, -1};
        for (int a : S) {
            int dense = switch (a) { case 0 -> 11; case 1 -> 22; case 2 -> 5; case 3 -> 90; case 4 -> 7; case 5 -> 31; case 6 -> 64; case 7 -> 2; default -> -1; };
            int sparse = switch (a) { case 3 -> 11; case 100 -> 22; case 1000 -> 5; case 60000 -> 90; default -> -1; };
            System.out.println("switch.dense " + a + " = " + dense); System.out.println("switch.sparse " + a + " = " + sparse);
        }
    }
}
