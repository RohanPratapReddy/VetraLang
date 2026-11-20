public class ArithLong {
  static long f(long a, long b) { return (a * b - (a ^ b)) / (b | 1L) + (a % 13); }
  public static void main(String[] args) {
    System.out.println(f(1L << 40, 12345L) + " " + f(-77L, 5L));
    System.out.println(Long.MAX_VALUE + 1L);
    System.out.println((1L << 63) >>> 60);
    System.out.println(-(1L << 62) >> 61);
    long x = 3L; x <<= 33; x |= 5L; x &= ~1L; x ^= 0xffL; System.out.println(x);
    System.out.println(Long.compare(5L, 9L) + " " + (5L < 9L) + " " + (9L == 9L));
  }
}
