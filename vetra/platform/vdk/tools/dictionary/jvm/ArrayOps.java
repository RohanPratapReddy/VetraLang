public class ArrayOps {
  public static void main(String[] args) {
    int[] a = new int[5]; long[] l = new long[3]; float[] f = new float[2]; double[] d = new double[2];
    byte[] b = new byte[4]; char[] c = new char[3]; short[] s = new short[3]; boolean[] z = new boolean[2]; String[] o = new String[2];
    for (int i = 0; i < a.length; i++) a[i] = i * i;
    l[1] = 1L << 40; f[1] = 1.5f; d[0] = -2.25; b[2] = (byte) 200; c[1] = 'x'; s[2] = (short) -5; z[1] = true; o[0] = "s";
    System.out.println(a[4] + " " + l[1] + " " + f[1] + " " + d[0] + " " + b[2] + " " + c[1] + " " + s[2] + " " + z[1] + " " + o[0] + " " + o[1]);
    int[][] m = new int[3][4]; m[2][3] = 9; int[][][] t = new int[2][3][4]; t[1][2][3] = 7; System.out.println(m[2][3] + t[1][2][3] + " " + m.length + m[0].length + t[0][0].length);
    try { a[5] = 1; } catch (ArrayIndexOutOfBoundsException e) { System.out.println("bounds"); }
    try { new int[-1].toString(); } catch (NegativeArraySizeException e) { System.out.println("negative"); }
    try { Object[] x = new String[1]; x[0] = 1; } catch (ArrayStoreException e) { System.out.println("store"); }
  }
}
