public class StackShuffle {
  static int sf; int f; long lf; static long[] la = new long[3]; static int[] ia = new int[3];
  public static void main(String[] args) {
    int[] a = new int[3]; int i = 0;
    a[i++] = i++; a[i] += 5; a[--i] *= 2; int x = a[1]++ + ++a[2];
    StackShuffle o = new StackShuffle(); o.f += 3; o.f++; sf = sf++ + ++sf; o.lf += 5L; la[1]++; la[2] += la[1]++; ia[0] = ia[1] = 4;
    long y = o.lf++ + ++o.lf; double d = 1.5; d += d++;
    System.out.println(a[0] + " " + a[1] + " " + a[2] + " " + x + " " + o.f + " " + sf + " " + o.lf + " " + la[1] + la[2] + " " + ia[0] + ia[1] + " " + y + " " + d);
  }
}
