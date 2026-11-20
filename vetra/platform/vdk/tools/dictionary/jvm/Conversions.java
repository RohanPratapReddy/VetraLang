public class Conversions {
  public static void main(String[] args) {
    int i = -123456; long l = 1L << 45; float f = 3.99f; double d = -2.5e10;
    System.out.println((long) i + " " + (float) i + " " + (double) i);
    System.out.println((int) l + " " + (float) l + " " + (double) l);
    System.out.println((int) f + " " + (long) f + " " + (double) f);
    System.out.println((int) d + " " + (long) d + " " + (float) d);
    System.out.println((byte) i + " " + (char) i + " " + (short) i);
    System.out.println((int) Float.NaN + " " + (long) Double.POSITIVE_INFINITY + " " + (int) -1e30);
  }
}
