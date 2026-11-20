public class Branches {
  static int cmp(int a, int b) { if (a == b) return 0; if (a < b) return -1; return 1; }
  static int loop(int n) { int s = 0; for (int i = 0; i < n; i++) { if (i % 3 == 0) continue; if (i > 50) break; s += i; } return s; }
  static String nul(Object o) { return o == null ? "null" : o instanceof String ? "string" : "other"; }
  static boolean same(Object a, Object b) { return a == b; }
  static int fcmp(float a, double b) { return a < b ? 1 : a > b ? 2 : 3; }
  static int lcmp(long a, long b) { return a < b ? 1 : a == b ? 2 : 3; }
  public static void main(String[] args) {
    System.out.println(cmp(3, 3) + " " + cmp(1, 2) + " " + cmp(5, 2) + " " + loop(100));
    System.out.println(nul(null) + nul("x") + nul(1) + same("a", "a") + fcmp(1f, 2.0) + lcmp(3, 3));
    int k = 0; while (k < 5) k += 2; do { k--; } while (k > 3); System.out.println(k);
  }
}
