public class ObjectOps {
  interface Shape { int area(); default int twice() { return area() * 2; } }
  static class Base implements Shape { int w = 3; static int count; public int area() { return w; } private int hidden() { return 5; } int callHidden() { return hidden(); } }
  static class Derived extends Base { Derived() { super(); w = 4; count++; } @Override public int area() { return super.area() * w; } }
  static synchronized int sync(int x) { return x + 1; }
  public static void main(String[] args) {
    Base b = new Derived(); Shape s = b; Object o = b;
    System.out.println(b.area() + " " + s.twice() + " " + b.callHidden() + " " + Base.count + " " + (o instanceof Shape) + " " + (o instanceof Derived) + " " + sync(1));
    Derived d = (Derived) o; System.out.println(d.w);
    try { Object x = "str"; Integer i = (Integer) x; } catch (ClassCastException e) { System.out.println("cast"); }
    Object n = null; try { n.hashCode(); } catch (NullPointerException e) { System.out.println("npe"); }
  }
}
