public class Constants {
  public static void main(String[] args) {
    int a = -1, b = 5, c = 100, d = 30000, e = 100000; long l0 = 0, l1 = 1, l2 = 123456789012L; float f0 = 0f, f1 = 1f, f2 = 2f, f3 = 3.25f; double d0 = 0, d1 = 1, d2 = 6.02e23;
    System.out.println(a + b + c + d + e + " " + (l0 + l1 + l2) + " " + (f0 + f1 + f2 + f3) + " " + (d0 + d1 + d2) + " " + "text" + 'c' + true + (Object) null);
    int v0 = 0, v1 = 1, v2 = 2, v3 = 3, v4 = 4, v5 = 5; int w = v0 + v1 + v2 + v3 + v4 + v5; long wl = w; double wd = wl; float wf = (float) wd; Object wo = "z";
    System.out.println(w + " " + wl + " " + wd + " " + wf + " " + wo);
  }
}
