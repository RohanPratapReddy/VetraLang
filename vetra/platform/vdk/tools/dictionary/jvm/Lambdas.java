import java.util.function.IntBinaryOperator;
import java.util.function.Supplier;
public class Lambdas {
  public static void main(String[] args) {
    int k = 3; IntBinaryOperator op = (a, b) -> a * b + k; Supplier<String> sup = () -> "lazy" + k; Runnable r = Lambdas::hello;
    System.out.println(op.applyAsInt(4, 5) + " " + sup.get()); r.run();
    String s = "a" + k + 'b' + 2.5 + true; System.out.println(s);
  }
  static void hello() { System.out.println("hello"); }
}
