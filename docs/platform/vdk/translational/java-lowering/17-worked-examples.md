# WORKED EXAMPLES: SOURCE, BYTECODE, VBF AND 64-BIT WORDS

- **NOTE**: the sources, `javap` listings and program outputs are **real** (`javac 25.0.5.1`, `--release 25 -proc:none`, class file major 69, 2026-12-03). The VBF text and the word listings are **hand lowered** according to this folder and generated into words by a script from the same rules; **no tool has produced or verified a VBF module from them**. Block and value numbers are illustrative: a writer renumbers canonically. Words with sub-domain `0104` are proposed (`JP-W1`); operand words follow proposal `JP-W2`.
- **NOTE (reading)**: a line is one 64-bit word `0xCC_HHHHHH_PPPPPPPP`. Value, block, constant and field operands are the number plus 1.

## 1. A loop over an array

```java
public class Sum {
    static long sumSq(int[] a) { long s = 0; for (int x : a) s += (long) x * x; return s; }
    public static void main(String[] args) { System.out.println("sum_sq=" + sumSq(new int[]{1,2,3,4,5})); }
}
```

Output on the JDK: `sum_sq=55`. Class file: 1013 bytes, SHA-256 starting `57ec207a8170db85`.

```text
 0: lconst_0     1: lstore_1     2: aload_0      3: astore_3     4: aload_3      5: arraylength
 6: istore 4     8: iconst_0     9: istore 5    11: iload 5     13: iload 4     15: if_icmpge 40
18: aload_3     19: iload 5     21: iaload      22: istore 6    24: lload_1     25: iload 6
27: i2l         28: iload 6     30: i2l         31: lmul        32: ladd        33: lstore_1
34: iinc 5,1    37: goto 11     40: lload_1     41: lreturn
```

`main` uses `getstatic System.out`, `newarray int`, `dup`/`iastore`, `invokestatic sumSq`, `invokedynamic makeConcatWithConstants:(J)String`, `invokevirtual println`.

VBF text:

```text
bb0(%v0: ptr<int[]>):
  (#0)                     -> %v1  : iconst.64          # s
  ()                       -> %v2  : zero
  (%v0, %v2)               -> %v3  : icmp.eq
  (%v3, bb4(), bb1())      -> ctl  : brif               # a == null
bb1:
  (%v0, #1)                -> %v4  : gep.field.p        # length
  (%v4)                    -> %v5  : load.n
  (#0)                     -> %v6  : iconst.32          # i
  (bb2(%v1, %v6))          -> ctl  : br
bb2(%v7: i64, %v8: i32):                                # s, i
  (%v8, %v5, bb5(), bb3()) -> ctl  : brcmp.sge
bb3:
  (%v0, #2)                -> %v9  : gep.field.p        # elements
  (%t_i32, %v9, %v8)       -> %v10 : gep.elem           # index proven: 0 <= i < length
  (%t_i32, %v10, relaxed)  -> %v11 : atomic.load
  (%v11)                   -> %v12 : sext
  (%v12, %v12)             -> %v13 : mul.wrap
  (%v7, %v13)              -> %v14 : add.wrap
  (#1)                     -> %v15 : iconst.32
  (%v8, %v15)              -> %v16 : add.wrap           # compact form add.i
  ()                       -> ctl  : frt.poll
  (bb2(%v14, %v16))        -> ctl  : br
bb4:
  (@throw_npe, [])         -> -    : call
  ()                       -> ctl  : unreachable
bb5:
  (%v7)                    -> ctl  : ret
```

Notes: the synthetic locals of the enhanced `for` (slots 3 to 6) vanish; the array reference needs no root slot because the caller roots arguments (file 9); the index check is removed by the loop proof.

Words (97 words plus the owner and delimiters; branch arguments are derived and not written):

```text
0x84_381000_00100001  ; owner: method, entity uid 1
0x20_000001_FFFFFFFE  ; $start
# bb0
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000001  ; bb0
0x20_030000_0000006C  ; const ($const)
0x21_030000_40004000  ; type i64
0x20_030000_00000002  ; %v1
0x20_020000_00000001  ; cnst 0
0x20_030000_00000128  ; zero ($zeroed)
0x84_181010_00100002  ; entity
0x20_020000_00000003  ; %v2
0x20_030000_00010013  ; icmp.eq ($eq)
0x84_181010_00100002  ; entity
0x20_030000_00000004  ; %v3
0x20_030000_00000001  ; %v0
0x20_020000_00000003  ; %v2
0x20_030000_01040020  ; brif
0x20_030000_00000004  ; %v3
0x20_030000_00000005  ; bb4
0x20_020000_00000002  ; bb1
# bb1
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000002  ; bb1
0x20_030000_01040007  ; gep.field
0x20_030000_00000005  ; %v4
0x84_181010_00100002  ; entity
0x20_030000_00000001  ; %v0
0x20_020000_00000002  ; field 1
0x20_030000_01040000  ; load
0x21_030000_40002000  ; type i32
0x20_030000_00000006  ; %v5
0x20_020000_00000005  ; %v4
0x20_030000_0000006C  ; const ($const)
0x21_030000_40002000  ; type i32
0x20_030000_00000007  ; %v6
0x20_020000_00000002  ; cnst 1
0x20_030000_00010049  ; br ($jmp)
0x20_020000_00000003  ; bb2
# bb2 loop head: params v7=s v8=i
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000003  ; bb2
0x20_030000_01040021  ; brcmp
0x20_030000_00010015  ; predicate $gte
0x21_030000_40002000  ; type i32
0x20_030000_00000009  ; %v8
0x20_030000_00000006  ; %v5
0x20_030000_00000006  ; bb5
0x20_020000_00000004  ; bb3
# bb3 body
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000004  ; bb3
0x20_030000_01040007  ; gep.field
0x20_030000_0000000A  ; %v9
0x84_181010_00100002  ; entity
0x20_030000_00000001  ; %v0
0x20_020000_00000003  ; field 2
0x20_030000_01040008  ; gep.elem
0x20_030000_0000000B  ; %v10
0x21_030000_40002000  ; type i32
0x20_030000_0000000A  ; %v9
0x20_020000_00000009  ; %v8
0x20_030000_01040002  ; atomic.load
0x21_030000_40002000  ; type i32
0x20_030000_0000000C  ; %v11
0x20_020000_0000000B  ; %v10
0x20_030000_0000011C  ; widen ($cast_int)
0x21_030000_40004000  ; type i64
0x21_030000_40002000  ; type i32
0x20_030000_0000000D  ; %v12
0x20_020000_0000000C  ; %v11
0x20_030000_00000076  ; mul.wrap ($mul_wrap)
0x21_030000_40004000  ; type i64
0x20_030000_0000000E  ; %v13
0x20_030000_0000000D  ; %v12
0x20_020000_0000000D  ; %v12
0x20_030000_00000074  ; add.wrap ($add_wrap)
0x21_030000_40004000  ; type i64
0x20_030000_0000000F  ; %v14
0x20_030000_00000008  ; %v7
0x20_020000_0000000E  ; %v13
0x20_030000_0000006C  ; const ($const)
0x21_030000_40002000  ; type i32
0x20_030000_00000010  ; %v15
0x20_020000_00000003  ; cnst 2
0x20_030000_00000074  ; add.wrap ($add_wrap)
0x21_030000_40002000  ; type i32
0x20_030000_00000011  ; %v16
0x20_030000_00000009  ; %v8
0x20_020000_00000010  ; %v15
0x20_120000_01040032  ; frt.poll
0x20_030000_00010049  ; br ($jmp)
0x20_020000_00000003  ; bb2
# bb5 exit
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000006  ; bb5
0x20_030000_0001004D  ; ret ($ret)
0x20_020000_00000008  ; %v7
# bb4 null
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000005  ; bb4
0x20_030000_0001009B  ; call ($call)
0x21_030000_00000000  ; type void
0x84_381000_00100002  ; entity
0x20_020000_00000134  ; unreachable ($unreachable)
0x20_000001_FFFFFFFF  ; $end
```

## 2. Exceptions, division and `finally`

```java
static int safeDiv(int a, int b) {
    try { return a / b; }
    catch (ArithmeticException e) { return -1; }
    finally { done(); }
}
static void done() {}
```

The whole program (`Guard`, with the methods of Section 3) printed `-1 42 n=5 -2147483648` for `safeDiv(7,0)`, `adder(2).applyAsInt(40)`, `label(5)`, `safeDiv(Integer.MIN_VALUE, -1)`.

```text
 0: iload_0   1: iload_1   2: idiv      3: istore_2   4: invokestatic done   7: iload_2   8: ireturn
 9: astore_2 10: iconst_m1 11: istore_3 12: invokestatic done  15: iload_3  16: ireturn
17: astore 4 19: invokestatic done      22: aload 4   24: athrow
Exception table:  [0,4) -> 9 ArithmeticException;  [0,4) -> 17 any;  [9,12) -> 17 any;  [17,19) -> 17 any
```

VBF text:

```text
bb0(%v0: i32, %v1: i32):
  (#0)                        -> %v2 : iconst.32
  (%v1, %v2, bb2(), bb1())    -> ctl : brcmp.eq
bb1:
  (#-1)                       -> %v3 : iconst.32
  (%v1, %v3)                  -> %v4 : icmp.eq
  (#1)                        -> %v5 : iconst.32
  (%v4, %v5, %v1)             -> %v6 : select          # divisor, never -1 when negating
  (%v0, %v6)                  -> %v7 : sdiv
  (%v2, %v0)                  -> %v8 : sub.wrap        # -a
  (%v4, %v8, %v7)             -> %v9 : select
  (@done, [])                 -> -   : call            # finally copy; outside the range
  (%v9)                       -> ctl : ret
bb2:                                                   # inside range [0,4)
  (@new_arithmetic, [])       -> %v10 : invoke bb3(), bb4()
bb3:
  (bb5(%v10))                 -> ctl : br              # explicit throw inside the range
bb4(%v11: ptr):                                        # pad
  (bb5(%v11))                 -> ctl : br
bb5(%v12: ptr):                                        # dispatch
  (%v12)                      -> %v13 : exc.class
  (%v13, bb7(), #id_AE: bb6()) -> ctl : switch
bb6:
  (@done, [])                 -> -   : call
  (#-1)                       -> %v14 : iconst.32
  (%v14)                      -> ctl : ret
bb7:                                                   # any: handler 17
  (@done, [])                 -> -   : call
  (%v12)                      -> ctl : resume
```

The ranges `[9,12)` and `[17,19)` cover only stack moves and constants, which cannot throw, so they produce no edges. A call to `done` never needs an `invoke` here because no entry covers offsets 4, 12 or 19.

Words (100):

```text
0x84_381000_00100003  ; owner: method, entity uid 3
0x20_000001_FFFFFFFE  ; $start
# bb0 params v0=a v1=b
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000001  ; bb0
0x20_030000_0000006C  ; const ($const)
0x21_030000_40002000  ; type i32
0x20_030000_00000003  ; %v2
0x20_020000_00000002  ; cnst 1
0x20_030000_01040021  ; brcmp
0x20_030000_00010013  ; predicate $eq
0x21_030000_40002000  ; type i32
0x20_030000_00000002  ; %v1
0x20_030000_00000003  ; %v2
0x20_030000_00000003  ; bb2
0x20_020000_00000002  ; bb1
# bb1 divide
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000002  ; bb1
0x20_030000_0000006C  ; const ($const)
0x21_030000_40002000  ; type i32
0x20_030000_00000004  ; %v3
0x20_020000_00000004  ; cnst 3
0x20_030000_00010013  ; icmp.eq ($eq)
0x21_030000_40002000  ; type i32
0x20_030000_00000005  ; %v4
0x20_030000_00000002  ; %v1
0x20_020000_00000004  ; %v3
0x20_030000_0000006C  ; const ($const)
0x21_030000_40002000  ; type i32
0x20_030000_00000006  ; %v5
0x20_020000_00000003  ; cnst 2
0x20_030000_00010040  ; select ($cmov)
0x21_030000_40002000  ; type i32
0x20_030000_00000007  ; %v6
0x20_030000_00000005  ; %v4
0x20_030000_00000006  ; %v5
0x20_020000_00000002  ; %v1
0x20_030000_01040010  ; sdiv.trunc
0x21_030000_40002000  ; type i32
0x20_030000_00000008  ; %v7
0x20_030000_00000001  ; %v0
0x20_020000_00000007  ; %v6
0x20_030000_00000075  ; sub.wrap ($sub_wrap)
0x21_030000_40002000  ; type i32
0x20_030000_00000009  ; %v8
0x20_030000_00000003  ; %v2
0x20_020000_00000001  ; %v0
0x20_030000_00010040  ; select ($cmov)
0x21_030000_40002000  ; type i32
0x20_030000_0000000A  ; %v9
0x20_030000_00000005  ; %v4
0x20_030000_00000009  ; %v8
0x20_020000_00000008  ; %v7
0x20_030000_0001009B  ; call ($call)
0x21_030000_00000000  ; type void
0x84_381000_00100004  ; entity
0x20_030000_0001004D  ; ret ($ret)
0x20_020000_0000000A  ; %v9
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000003  ; bb2
0x20_030000_01040022  ; invoke
0x84_281010_00100005  ; entity
0x20_030000_0000000B  ; %v10
0x84_381000_00100005  ; entity
0x20_030000_00000004  ; bb3
0x20_020000_00000005  ; bb4
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000004  ; bb3
0x20_030000_00010049  ; br ($jmp)
0x20_020000_00000006  ; bb5
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000005  ; bb4
0x20_030000_00010049  ; br ($jmp)
0x20_020000_00000006  ; bb5
# bb5 dispatch, param v12=ex
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000006  ; bb5
0x20_030000_01040033  ; exc.class
0x20_030000_0000000E  ; %v13
0x20_020000_0000000D  ; %v12
0x20_030000_00010026  ; switch ($switch)
0x20_030000_0000000E  ; %v13
0x20_030000_00000001  ; count 1
0x20_030000_00000008  ; bb7
0x20_030000_00000005  ; cnst 4
0x20_020000_00000007  ; bb6
# bb6 catch ArithmeticException
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000007  ; bb6
0x20_030000_0001009B  ; call ($call)
0x21_030000_00000000  ; type void
0x84_381000_00100004  ; entity
0x20_030000_0000006C  ; const ($const)
0x21_030000_40002000  ; type i32
0x20_030000_0000000F  ; %v14
0x20_020000_00000004  ; cnst 3
0x20_030000_0001004D  ; ret ($ret)
0x20_020000_0000000F  ; %v14
# bb7 finally and rethrow
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000008  ; bb7
0x20_030000_0001009B  ; call ($call)
0x21_030000_00000000  ; type void
0x84_381000_00100004  ; entity
0x20_030000_01040023  ; resume
0x20_020000_0000000D  ; %v12
0x20_000001_FFFFFFFF  ; $end
```

`-2147483648 / -1`: `%v4` is true, `%v6` is 1, `%v7` is `MIN`, `%v8` is `MIN`, result `MIN`, and `sdiv` never sees `-1`.

## 3. Monitors, lambdas and concatenation

```java
private int count;
private static final Object LOCK = new Object();
void bump() { synchronized (LOCK) { count++; } }
static java.util.function.IntUnaryOperator adder(int k) { return x -> x + k; }
static String label(int n) { return "n=" + n; }
```

```text
bump:   getstatic LOCK, dup, astore_1, monitorenter, aload_0, dup, getfield count, iconst_1, iadd,
        putfield count, aload_1, monitorexit, goto 26; 21: astore_2, aload_1, monitorexit, aload_2, athrow; 26: return
        Exception table: [6,18) -> 21 any;  [21,24) -> 21 any
adder:  iload_0, invokedynamic #0 applyAsInt:(I)IntUnaryOperator, areturn
lambda$adder$0 (private static synthetic): iload_1, iload_0, iadd, ireturn
label:  iload_0, invokedynamic #1 makeConcatWithConstants:(I)String, areturn
static{}: new Object, dup, invokespecial <init>, putstatic LOCK, return
BootstrapMethods:  0 LambdaMetafactory.metafactory (I)I, REF_invokeStatic Guard.lambda$adder$0:(II)I, (I)I
                   1 StringConcatFactory.makeConcatWithConstants "n=\u0001"
```

`bump` (outline): guard for `Guard` (trigger `getstatic`); load `LOCK`; root it; `invoke` or `call` `frt_java_monitor(lock, 1)` (`0x20_130000_0001009B` or `0x20_130000_01040022`); inside range `[6,18)`: null check of `this`, `atomic.load` of `count`, `add.wrap`, `atomic.store`; the null check is the only instruction that can throw and `this` is proven non-null, so the only throwing operation in the range is `monitorexit` itself; normal exit `frt_java_monitor(lock, 2)`; the self-covering entry `[21,24)` is dropped because nothing in it other than the exit can throw, and a failing exit of a held monitor cannot happen. The increment is not atomic, exactly as in Java.

`adder`: the synthesized class `Guard$$L0` has one field `k`.

```text
bb0(%v0: i32):
  (@record_L0)                  -> %v1 : gaddr
  (@frt_java_new, [%v1])        -> %v2 : call
  (%t_L0, %v2)                  -> %v3 : ptrcast
  (%v3, #1)                     -> %v4 : gep.field.p
  (%t_i32, %v4, %v0)            -> eff : store          # unpublished object
  (release)                     -> eff : fence          # final field freeze
  (%v2)                         -> ctl : ret
```

Words (26):

```text
0x84_381000_00100006  ; owner: method, entity uid 6
0x20_000001_FFFFFFFE  ; $start
0x20_030000_0001004B  ; label ($label)
0x20_020000_00000001  ; bb0
0x20_030000_00010087  ; addr ($addr)
0x20_030000_00000002  ; %v1
0x84_B81000_00100008  ; entity
0x20_030000_0001009B  ; call ($call)
0x84_281010_00100007  ; entity
0x20_030000_00000003  ; %v2
0x83_CA1318_80000000  ; import
0x20_020000_00000002  ; %v1
0x20_030000_01040009  ; ptrcast
0x20_030000_00000004  ; %v3
0x84_281010_00100007  ; entity
0x20_020000_00000003  ; %v2
0x20_030000_01040007  ; gep.field
0x20_030000_00000005  ; %v4
0x84_281010_00100007  ; entity
0x20_030000_00000004  ; %v3
0x20_020000_00000002  ; field 1
0x20_030000_01040001  ; store
0x21_030000_40002000  ; type i32
0x20_030000_00000005  ; %v4
0x20_020000_00000001  ; %v0
0x20_020400_0001005C  ; fence ($fence)
0x20_030000_0001004D  ; ret ($ret)
0x20_020000_00000003  ; %v2
0x20_000001_FFFFFFFF  ; $end
```

The method `applyAsInt(this, x)` of `Guard$$L0` loads `k` and calls `lambda$adder$0(k, x)`; it is reached through the interface table. `label` calls a generated function for recipe `"n=\u0001"` that formats the `int`, allocates a string of length `2 + digits` and copies.

`static{}` allocates the lock, so `Guard` cannot be initialized at build time; its guard runs before `main`.

## 4. Records, sealed types and pattern `switch`

```java
sealed interface Shape permits Square, Rect {}
record Square(int side) implements Shape {}
record Rect(int w, int h) implements Shape {}
static int area(Shape s) {
    return switch (s) {
        case Square(var d) -> d * d;
        case Rect(var w, var h) when w == 0 -> h;
        case Rect(var w, var h) -> w * h;
    };
}
```

`area(new Square(3)) + area(new Rect(2, 5))` printed `19`.

```text
 aload_0, dup, invokestatic Objects.requireNonNull, pop, astore_1, iconst_0, istore_2
  9: aload_1, iload_2, invokedynamic #0 typeSwitch:(Shape;I)I
 16: lookupswitch { 0: 54, 1: 93, default: 44 }
 44: new MatchException, dup, aconst_null, aconst_null, invokespecial, athrow
 54: checkcast Square, astore_3, ... invokevirtual side() ...   80: iconst_1, istore_2, goto 9
 93: checkcast Rect, ...  invokedynamic #1 typeSwitch:(II)I  tableswitch -1..1 { -1: 183, 0: 144, 1: 183, default: 223 }
228: ireturn
229: astore_1, new MatchException, dup, aload_1, invokevirtual Throwable.toString, aload_1, invokespecial, athrow
Exception table: [60,63) [101,104) [150,153) [189,192) -> 229 java/lang/Throwable
BootstrapMethods: 0 SwitchBootstraps.typeSwitch (Square, Rect);  1 typeSwitch (two Dynamic int class constants);
                  2 ConstantBootstraps.primitiveClass;   NestMembers: Rect, Square, Shape
```

Observation: `javac 25` emits, for the nested record pattern with `int` components, a second `typeSwitch` over **primitive class** dynamic constants. This is the shape of a pattern on a primitive component even without preview features, so the bootstrap list must accept `primitiveClass` labels when the component type is the same primitive (an exact match that always succeeds), while primitive type patterns that convert remain preview and refused.

Lowering: `typeSwitch #0` becomes a function returning -1 for null, 0 if the target is a `Square` and the restart index is 0, 1 if it is a `Rect` and the restart index is at most 1, otherwise 2; both record classes are final, so each test is one pointer compare of `klass`. The `lookupswitch` is `$switch` (`0x20_030000_00010026`). The accessor calls are devirtualized direct calls, each an `invoke` because of the four ranges; their pads lead to the block that constructs `MatchException`. `typeSwitch #1` matches an `int` component against the `int` label: constant 0 for restart 0, and the `when` guard failure restarts at 1.

## 5. A fused block

```vetra
$lang_block <- { $lang: "java", $kind: "body", $capture: [&xs], $out: [total: int64] } {
    long t = 0;
    for (int x : xs) t = Math.addExact(t, (long) x * x);
    total = t;
}
```

(Property spelling is that of engine Part 21; the example shows lowering, not header syntax.) Generated unit: `final class Vtj_<hash> { record R(long total) {} static R run(int[] xs) { ... } }`. The boundary stub copies the slice into an `int[]` (marshal class C), invokes `run`, converts an `ArithmeticException` to `Err(ForeignError::Managed{..})`, and writes `total`.
