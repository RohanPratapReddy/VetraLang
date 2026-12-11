// expect: exception handlers
class Handlers { static int f(int a) { try { return 1 / a; } catch (ArithmeticException e) { return 0; } } }
