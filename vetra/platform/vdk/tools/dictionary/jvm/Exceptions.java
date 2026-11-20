public class Exceptions {
  static int f(int x) { try { if (x < 0) throw new IllegalStateException("neg"); return 10 / x; } catch (ArithmeticException e) { return -1; } finally { System.out.println("finally " + x); } }
  public static void main(String[] args) {
    System.out.println(f(2) + " " + f(0));
    try { f(-1); } catch (IllegalStateException e) { System.out.println(e.getMessage()); }
    try { throw new Error("custom"); } catch (Throwable t) { System.out.println(t.getClass().getName()); }
  }
}
