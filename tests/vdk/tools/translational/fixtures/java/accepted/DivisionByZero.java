public class DivisionByZero {
    static int f(int a, int b) { return a / b; }
    public static void main(String[] args) { f(10, 2); f(1, 0); System.exit(7); }
}
