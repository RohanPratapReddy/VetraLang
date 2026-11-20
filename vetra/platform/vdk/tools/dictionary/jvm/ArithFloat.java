public class ArithFloat {
  static double f(double a, double b) { return a * b + a / (b + 1.0) - a % 3.0; }
  static float g(float a, float b) { return a * b + a / (b + 1.0f) - a % 3.0f; }
  public static void main(String[] args) {
    System.out.println(f(10.5, 2.25) + " " + g(10.5f, 2.25f));
    System.out.println(0.0 / 0.0 + " " + 1.0 / 0.0 + " " + -1.0 / 0.0);
    double n = Double.NaN; System.out.println((n < 1.0) + " " + (n > 1.0) + " " + (n == n) + " " + (n != n));
    System.out.println(-0.0 == 0.0);
    System.out.println(Math.sqrt(2.0) + " " + (float) Math.sqrt(2.0));
  }
}
