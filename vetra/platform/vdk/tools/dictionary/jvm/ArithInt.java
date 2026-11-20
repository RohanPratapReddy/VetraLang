public class ArithInt {
  static int f(int a, int b) { return (a + b) * (a - b) / (b | 1) % 7; }
  static int g(int a) { int x = a; x += 5; x -= 2; x *= 3; x <<= 2; x >>= 1; x >>>= 1; x ^= 0x55; x &= 0xff; x |= 0x100; x++; --x; return -x; }
  public static void main(String[] args) {
    System.out.println(f(100, 7) + " " + f(-9, 4) + " " + g(12) + " " + g(-3));
    System.out.println(Integer.MAX_VALUE + 1);
    System.out.println(Integer.MIN_VALUE / -1);
    System.out.println((byte) 200 + " " + (short) 70000 + " " + (char) 65);
    System.out.println(7 % -3 + " " + -7 % 3 + " " + (-8 >> 1) + " " + (-8 >>> 28));
  }
}
