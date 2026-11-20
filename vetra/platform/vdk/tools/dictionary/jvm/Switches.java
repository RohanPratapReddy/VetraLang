public class Switches {
  static int dense(int x) { switch (x) { case 0: return 10; case 1: return 20; case 2: return 30; case 3: return 40; case 5: return 60; default: return -1; } }
  static int sparse(int x) { switch (x) { case 1: return 1; case 1000: return 2; case 100000: return 3; case -50: return 4; default: return 0; } }
  static int text(String s) { switch (s) { case "alpha": return 1; case "beta": return 2; case "gamma": return 3; default: return 0; } }
  static int fall(int x) { int r = 0; switch (x) { case 1: r += 1; case 2: r += 2; break; case 3: r += 4; default: r += 8; } return r; }
  public static void main(String[] args) {
    System.out.println(dense(2) + " " + dense(4) + " " + sparse(1000) + " " + sparse(7) + " " + text("beta") + " " + text("zzz") + " " + fall(1) + fall(3) + fall(9));
  }
}
