public class Monitors {
  static int shared;
  public static void main(String[] args) throws Exception {
    Object lock = new Object();
    Thread[] ts = new Thread[4];
    for (int i = 0; i < ts.length; i++) { ts[i] = new Thread(() -> { for (int k = 0; k < 1000; k++) synchronized (lock) { shared++; } }); ts[i].start(); }
    for (Thread t : ts) t.join();
    System.out.println(shared);
  }
}
