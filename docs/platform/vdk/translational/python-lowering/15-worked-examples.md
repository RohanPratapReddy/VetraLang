# WORKED EXAMPLES

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Words: [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md).
- **NOTE (what is measured)**: program outputs and `dis` listings were **recorded** on the dev host with CPython 3.14.4 (not 3.15; operands of some instructions differ there). The VBF listings and words are **hand-written lowering designs**; no lowering tool exists. For Sections 1 and 2 a throw-away script executed the hand-written functions and compared them with the Python definitions on sample inputs (including negative divisors, zero and the minimum `int64`), encoded them into words by the rules of doc 18 and split the words back into instructions by the continuation bit. That checks the design's internal consistency; it is **not** a VBF verifier run.
- **NOTE (listing order)**: blocks are numbered for reading; a writer applies the canonical block order and value numbering of vbf/9.

## 1. Integer loop: `gcd` (L1)

### 1.1 Source and recorded output

```python
def gcd(a: int, b: int) -> int:
    while b:
        a, b = b, a % b
    return a

print(gcd(1071, 462), gcd(-7, 3), -7 // 2, -7 % 3, divmod(7, -2))
```

```text
21 1 -4 2 (-4, -1)
```

### 1.2 Host bytecode (CPython 3.14.4)

```text
  2           RESUME                   0

  3   L1:     LOAD_FAST_BORROW         1 (b)
              TO_BOOL
              POP_JUMP_IF_FALSE       12 (to L2)
              NOT_TAKEN

  4           LOAD_FAST_LOAD_FAST     16 (b, a)
              LOAD_FAST_BORROW         1 (b)
              BINARY_OP                6 (%)
              STORE_FAST_STORE_FAST   16 (b, a)
              JUMP_BACKWARD           19 (to L1)

  5   L2:     LOAD_FAST_BORROW         0 (a)
              RETURN_VALUE
```

### 1.3 Lowered function

```text
type %t0 = i64
fn @e0 {
bb0(%v0: %t0, %v1: %t0):
  (bb1(%v0, %v1)) -> ctl : br
bb1(%v2: %t0, %v3: %t0):
  (%v3, #0, bb2(), bb5()) -> ctl : brcmp.ne.i
bb2():
  (%v3, #-1, bb3(), bb4()) -> ctl : brcmp.eq.i
bb3():
  (#0) -> %v4 : iconst.64
  (bb1(%v3, %v4)) -> ctl : br
bb4():
  (%v2, %v3) -> %v5 : srem.fl
  (bb1(%v3, %v5)) -> ctl : br
bb5():
  (%v2) -> ctl : ret
}
```

| Source | Lowered | Reason |
| :--- | :--- | :--- |
| `while b` | `brcmp.ne.i %v3, #0` | truth of an `int` |
| `a % b` | `srem.fl`; the loop condition proves `b != 0` | floor remainder, sign of the divisor |
| `b == -1` | separate block giving 0 | `srem.fl` traps for the minimum value by `-1`; Python gives 0 |
| `a, b = b, a % b` | block arguments of the back edge | parallel assignment |
| `LOAD_FAST_*`, `STORE_FAST_STORE_FAST`, `NOT_TAKEN` | nothing | absorbed (doc 10) |

### 1.4 Word run (8 instructions, 41 instruction words)

```text
0x04_00300A_00000000  # unit: lang 12, native_transpile, block 0, uid 0
0x84_3A3008_00000000  # container: exported function, entity 0
0x20_000000_FFFFFFFE  # $start, function 0
0x20_03E040_010C0001  # bb0: br
0x20_03E040_00000001  #   1
0x20_03E040_00000002  #   2
0x20_03E040_00000000  #   0
0x20_02E040_00000001  #   1
0x20_03E040_010C00F3  # bb1: brcmp.ne.i
0x20_03E040_00000003  #   3
0x20_03E040_00000000  #   0
0x20_03E040_00000000  #   0
0x20_03E040_00000002  #   2
0x20_03E040_00000000  #   0
0x20_03E040_00000005  #   5
0x20_02E040_00000000  #   0
0x20_03E040_010C00F2  # bb2: brcmp.eq.i
0x20_03E040_00000003  #   3
0x20_03E040_FFFFFFFD  #   0xFFFFFFFD
0x20_03E040_00000000  #   0
0x20_03E040_FFFFFFFD  #   0xFFFFFFFD
0x20_03E040_00000000  #   0
0x20_03E040_00000003  #   3
0x20_03E040_00000000  #   0
0x20_03E040_00000004  #   4
0x20_02E040_00000000  #   0
0x20_03E040_010C001B  # bb3: iconst.64
0x20_03E040_00000000  #   0
0x20_02E040_00000000  #   0
0x20_03E040_010C0001  # bb3: br
0x20_03E040_00000001  #   1
0x20_03E040_00000002  #   2
0x20_03E040_00000003  #   3
0x20_02E040_00000004  #   4
0x20_03E040_010C003D  # bb4: srem.fl
0x20_03E040_00000002  #   2
0x20_02E040_00000003  #   3
0x20_03E040_010C0001  # bb4: br
0x20_03E040_00000001  #   1
0x20_03E040_00000002  #   2
0x20_03E040_00000003  #   3
0x20_02E040_00000005  #   5
0x20_03E040_010C0000  # bb5: ret
0x20_02E040_00000002  #   2
0x20_000000_FFFFFFFF  # $end, function 0
```

The immediate `-1` shows rule W-IMM: each of its two chunks is `0xFFFFFFFF` and is written as `0xFFFFFFFD` followed by `0`.

### 1.5 Recovery words

```text
0x81_AFA07C_80000000  # RFBL row 0: the block
0x81_AF60A9_80000000  # RFNM row 0: name "gcd", role function
0x81_AF6080_80000000  # RFMP row 0: span map of @e0
0x81_AFA09D_80000000  # RFRC row 0: loop shape (item 0x0C00)
```

Each is followed in the record stream by its `py.rec` record (doc 18 Section 7.2); doc 13 Section 9.2 shows one in full.

## 2. Generator: `countdown` and `total` (L1)

### 2.1 Source and recorded output

```python
from collections.abc import Iterator

def countdown(n: int) -> Iterator[int]:
    while n > 0:
        yield n
        n -= 1

def total(n: int) -> int:
    s = 0
    for x in countdown(n):
        s = s * 10 + x
    return s

print(total(4))
```

```text
4321
```

### 2.2 Host bytecode of the generator

```text
   4           RETURN_GENERATOR
               POP_TOP
       L1:     RESUME                   0

   5   L2:     LOAD_FAST_BORROW         0 (n)
               LOAD_SMALL_INT           0
               COMPARE_OP             148 (bool(>))
               POP_JUMP_IF_FALSE       16 (to L3)
               NOT_TAKEN

   6           LOAD_FAST_BORROW         0 (n)
               YIELD_VALUE              0
               RESUME                   5
               POP_TOP

   7           LOAD_FAST_BORROW         0 (n)
               LOAD_SMALL_INT           1
               BINARY_OP               23 (-=)
               STORE_FAST               0 (n)
               JUMP_BACKWARD           22 (to L2)

   5   L3:     LOAD_CONST               1 (None)
               RETURN_VALUE

  --   L4:     CALL_INTRINSIC_1         3 (INTRINSIC_STOPITERATION_ERROR)
               RERAISE                  1
ExceptionTable:
  L1 to L4 -> L4 [0] lasti
```

### 2.3 Lowered resume function

```text
type %t0 = i32
type %t1 = i64
type %t2 = struct { %t0, %t1 }        # resume point, n
type %t3 = ptr<%t2>
type %t4 = i8
type %t5 = struct { %t4, %t1 }        # status, value
type %t6 = fn(%t3) -> %t5
fn @e1 {
bb0(%v0: %t3):
  (%v0, 0) -> %v1 : gep.field.p
  (%v1) -> %v2 : load.n
  (%v2, bb5(), #2, (#0, bb1()), (#1, bb2())) -> ctl : switch
bb1():
  (bb3()) -> ctl : br
bb2():
  (%v0, 1) -> %v3 : gep.field.p
  (%v3) -> %v4 : load.n
  (#1) -> %v5 : iconst.64
  (%v4, %v5) -> %v6 : sub.ovf.s
  (%v6, %v3) -> - : store.n
  (bb3()) -> ctl : br
bb3():
  (%v0, 1) -> %v7 : gep.field.p
  (%v7) -> %v8 : load.n
  (%v8, #0, bb4(), bb5()) -> ctl : brcmp.sgt.i
bb4():
  (%v1, #1) -> - : store.i
  (%t5) -> %v9 : zero
  (#0) -> %v10 : iconst.8
  (%v9, %v10, 0) -> %v11 : insert
  (%v11, %v8, 1) -> %v12 : insert
  (%v12) -> ctl : ret
bb5():
  (%v1, #2) -> - : store.i
  (%t5) -> %v13 : zero
  (#1) -> %v14 : iconst.8
  (%v13, %v14, 0) -> %v15 : insert
  (%v15) -> ctl : ret
}
```

Resume point 0 is the start, 1 is after the `yield`, any other value means finished. The `send` value is absent because the generator never reads it. `n -= 1` executes on resumption, after the `yield`, as in the reference.

### 2.4 Lowered consumer

```text
fn @e2 {
bb0(%v0: %t1):
  (%t2, 0) -> %v1 : alloca
  (%v1, 0) -> %v2 : gep.field.p
  (%v2, #0) -> - : store.i
  (%v1, 1) -> %v3 : gep.field.p
  (%v0, %v3) -> - : store.n
  (#0) -> %v4 : iconst.64
  (bb1(%v4)) -> ctl : br
bb1(%v5: %t1):
  (@e1, [%v1]) -> %v6 : call
  (%v6, 0) -> %v7 : extract
  (%v7, #0, bb3(), bb2()) -> ctl : brcmp.ne.i
bb2():
  (%v6, 1) -> %v8 : extract
  (#10) -> %v9 : iconst.64
  (%v5, %v9) -> %v10 : mul.ovf.s
  (%v10, %v8) -> %v11 : add.ovf.s
  (bb1(%v11)) -> ctl : br
bb3():
  (%v5) -> ctl : ret
}
```

The state lives in a frame slot because the generator does not escape. An optimising build may instead fuse both into one loop (doc 3 Section 4); the state struct form is the general one.

### 2.5 Word run of the resume function (24 instructions, 79 instruction words)

```text
0x04_00300A_00000001  # unit: block 0, uid 1
0x84_983008_00000001  # container: synchronous generator, entity 1
0x20_000001_FFFFFFFE  # $start, function 1
0x20_03E040_010C00AD  # bb0: gep.field.p
0x20_03E040_00000000  #   0
0x20_02E040_00000000  #   0
0x20_03E040_010C00AA  # bb0: load.n
0x20_02E040_00000001  #   1
0x20_03E040_010C0003  # bb0: switch
0x20_03E040_00000002  #   2
0x20_03E040_00000005  #   5
0x20_03E040_00000000  #   0
0x20_03E040_00000002  #   2
0x20_03E040_00000000  #   0
0x20_03E040_00000001  #   1
0x20_03E040_00000000  #   0
0x20_03E040_00000001  #   1
0x20_03E040_00000002  #   2
0x20_02E040_00000000  #   0
0x20_03E040_010C0001  # bb1: br
0x20_03E040_00000003  #   3
0x20_02E040_00000000  #   0
0x20_03E040_010C00AD  # bb2: gep.field.p
0x20_03E040_00000000  #   0
0x20_02E040_00000001  #   1
0x20_03E040_010C00AA  # bb2: load.n
0x20_02E040_00000003  #   3
0x20_03E040_010C001B  # bb2: iconst.64
0x20_03E040_00000001  #   1
0x20_02E040_00000000  #   0
0x20_03E040_010C0026  # bb2: sub.ovf.s
0x20_03E040_00000004  #   4
0x20_02E040_00000005  #   5
0x20_03E040_010C00AB  # bb2: store.n
0x20_03E040_00000006  #   6
0x20_02E040_00000003  #   3
0x20_03E040_010C0001  # bb2: br
0x20_03E040_00000003  #   3
0x20_02E040_00000000  #   0
0x20_03E040_010C00AD  # bb3: gep.field.p
0x20_03E040_00000000  #   0
0x20_02E040_00000001  #   1
0x20_03E040_010C00AA  # bb3: load.n
0x20_02E040_00000007  #   7
0x20_03E040_010C00FA  # bb3: brcmp.sgt.i
0x20_03E040_00000008  #   8
0x20_03E040_00000000  #   0
0x20_03E040_00000000  #   0
0x20_03E040_00000004  #   4
0x20_03E040_00000000  #   0
0x20_03E040_00000005  #   5
0x20_02E040_00000000  #   0
0x20_03E040_010C00AC  # bb4: store.i
0x20_03E040_00000001  #   1
0x20_02E040_00000001  #   1
0x20_03E040_010C0013  # bb4: zero
0x20_02E040_00000005  #   5
0x20_03E040_010C0018  # bb4: iconst.8
0x20_02E040_00000000  #   0
0x20_03E040_010C00BC  # bb4: insert
0x20_03E040_00000009  #   9
0x20_03E040_0000000A  #   10
0x20_02E040_00000000  #   0
0x20_03E040_010C00BC  # bb4: insert
0x20_03E040_0000000B  #   11
0x20_03E040_00000008  #   8
0x20_02E040_00000001  #   1
0x20_03E040_010C0000  # bb4: ret
0x20_02E040_0000000C  #   12
0x20_03E040_010C00AC  # bb5: store.i
0x20_03E040_00000001  #   1
0x20_02E040_00000002  #   2
0x20_03E040_010C0013  # bb5: zero
0x20_02E040_00000005  #   5
0x20_03E040_010C0018  # bb5: iconst.8
0x20_02E040_00000001  #   1
0x20_03E040_010C00BC  # bb5: insert
0x20_03E040_0000000D  #   13
0x20_03E040_0000000E  #   14
0x20_02E040_00000000  #   0
0x20_03E040_010C0000  # bb5: ret
0x20_02E040_0000000F  #   15
0x20_000001_FFFFFFFF  # $end, function 1
```

## 3. Class, pattern match and exception (L2)

### 3.1 Source and recorded output

```python
from dataclasses import dataclass

class Neg(Exception):
    pass

@dataclass
class Rect:
    w: int
    h: int

    def area(self) -> int:
        if self.w < 0 or self.h < 0:
            raise Neg("negative side")
        return self.w * self.h

def classify(r: Rect) -> int:
    match r:
        case Rect(w=0) | Rect(h=0):
            return 0
        case Rect(w=w, h=h) if w == h:
            return 1
        case _:
            return 2

def safe_area(r: Rect) -> int:
    try:
        return r.area()
    except Neg:
        return -1

print(safe_area(Rect(3, 4)), safe_area(Rect(-1, 4)), classify(Rect(0, 5)), classify(Rect(2, 2)), classify(Rect(2, 3)))
```

```text
12 -1 0 1 2
```

### 3.2 Host bytecode of `safe_area`

```text
  26           RESUME                   0

  27           NOP

  28   L1:     LOAD_FAST_BORROW         0 (r)
               LOAD_ATTR                1 (area + NULL|self)
               CALL                     0
       L2:     RETURN_VALUE

  --   L3:     PUSH_EXC_INFO

  29           LOAD_GLOBAL              2 (Neg)
               CHECK_EXC_MATCH
               POP_JUMP_IF_FALSE        6 (to L5)
               NOT_TAKEN
               POP_TOP

  30           LOAD_CONST               1 (-1)
               SWAP                     2
       L4:     POP_EXCEPT
               RETURN_VALUE

  29   L5:     RERAISE                  0

  --   L6:     COPY                     3
               POP_EXCEPT
               RERAISE                  1
ExceptionTable:
  L1 to L2 -> L3 [0]
  L3 to L4 -> L6 [1] lasti
  L5 to L6 -> L6 [1] lasti
```

### 3.3 Lowered shapes

```text
class Rect: id 1; fields w: i64 (field 0), h: i64 (field 1); methods area; generated __init__, __repr__, __eq__
class Neg:  base Exception; id assigned in the exception subtree
```

`safe_area` (schematic: `%e` types and runtime import uids are abbreviated):

```text
bb0(%v0: ptr<Rect>):
  (@area, [%v0], bb1(), bb2()) -> ctl : invoke          # result is the parameter of bb1
bb1(%v1: i64):
  (%v1) -> ctl : ret
bb2(%v2: ptr):
  (%v2) -> %v3 : exc.class
  (%v3, #ID_NEG, bb3(), bb4()) -> ctl : brcmp.eq.i      # a range test when Neg has subclasses
bb3():
  (#-1) -> %v4 : iconst.64
  (%v4) -> ctl : ret
bb4():
  (%v2) -> ctl : resume
```

`classify`:

```text
bb0(%v0):  w <- load field 0;  brcmp.eq.i w, 0 -> bb_zero, bb1
bb1:       h <- load field 1;  brcmp.eq.i h, 0 -> bb_zero, bb2       # or-pattern: second alternative
bb2:       brcmp.eq w, h -> bb_one, bb_two                            # captures bound, then guard
bb_zero:   ret 0
bb_one:    ret 1
bb_two:    ret 2
```

The class test of `Rect(...)` disappears: the subject's static type is `Rect` and it has no subclass.

Key words: invoke `0x20_03E040_010C0006`, `exc.class` `0x20_03E040_010C01F3`, `resume` `0x20_03E040_010C0008`, class container `0x84_283008_00000002`, `invoke` and `resume` followed by their operand words.

## 4. `asyncio` task group (L2)

### 4.1 Source and recorded output

```python
import asyncio

async def square(i: int) -> int:
    await asyncio.sleep(0)
    return i * i

async def main(n: int) -> int:
    async with asyncio.TaskGroup() as tg:
        tasks = [tg.create_task(square(i)) for i in range(n)]
    return sum(t.result() for t in tasks)

print(asyncio.run(main(5)))
```

```text
30
```

### 4.2 Host bytecode of `main`

```text
   8            RETURN_GENERATOR
                POP_TOP
        L1:     RESUME                   0

   9            LOAD_GLOBAL              0 (asyncio)
                LOAD_ATTR                2 (TaskGroup)
                PUSH_NULL
                CALL                     0
                COPY                     1
                LOAD_SPECIAL             3 (__aexit__)
                SWAP                     2
                SWAP                     3
                LOAD_SPECIAL             2 (__aenter__)
                CALL                     0
                GET_AWAITABLE            1
                LOAD_CONST               0 (None)
        L2:     SEND                     3 (to L5)
        L3:     YIELD_VALUE              1
        L4:     RESUME                   3
                JUMP_BACKWARD_NO_INTERRUPT 5 (to L2)
        L5:     END_SEND
        L6:     STORE_FAST               1 (tg)

  10            LOAD_GLOBAL              5 (range + NULL)
                LOAD_FAST_BORROW         0 (n)
                CALL                     1
                GET_ITER
                LOAD_FAST_AND_CLEAR      2 (i)
                SWAP                     2
        L7:     BUILD_LIST               0
                SWAP                     2
        L8:     FOR_ITER                28 (to L9)
                STORE_FAST_LOAD_FAST    33 (i, tg)
                LOAD_ATTR                7 (create_task + NULL|self)
                LOAD_GLOBAL              9 (square + NULL)
                LOAD_FAST_BORROW         2 (i)
                CALL                     1
                CALL                     1
                LIST_APPEND              2
                JUMP_BACKWARD           30 (to L8)
        L9:     END_FOR
                POP_ITER
       L10:     STORE_FAST               3 (tasks)
                STORE_FAST               2 (i)

   9   L11:     LOAD_CONST               0 (None)
                LOAD_CONST               0 (None)
                LOAD_CONST               0 (None)
                CALL                     3
                GET_AWAITABLE            2
                LOAD_CONST               0 (None)
       L12:     SEND                     3 (to L15)
       L13:     YIELD_VALUE              1
       L14:     RESUME                   3
                JUMP_BACKWARD_NO_INTERRUPT 5 (to L12)
       L15:     END_SEND
                POP_TOP

  11   L16:     LOAD_GLOBAL             11 (sum + NULL)
                LOAD_CONST               1 (<code object <genexpr> at 0x79d66e512120, file "<string>", line 11>)
                MAKE_FUNCTION
                LOAD_FAST_CHECK          3 (tasks)
                GET_ITER
                CALL                     0
                CALL                     1
                RETURN_VALUE

   9   L17:     CLEANUP_THROW
       L18:     JUMP_BACKWARD_NO_INTERRUPT 87 (to L5)

  --   L19:     SWAP                     2
                POP_TOP

  10            SWAP                     2
                STORE_FAST               2 (i)
                RERAISE                  0

   9   L20:     CLEANUP_THROW
       L21:     JUMP_BACKWARD_NO_INTERRUPT 29 (to L15)
       L22:     PUSH_EXC_INFO
                WITH_EXCEPT_START
                GET_AWAITABLE            2
                LOAD_CONST               0 (None)
       L23:     SEND                     4 (to L27)
       L24:     YIELD_VALUE              1
       L25:     RESUME                   3
                JUMP_BACKWARD_NO_INTERRUPT 5 (to L23)
       L26:     CLEANUP_THROW
       L27:     END_SEND
                TO_BOOL
                POP_JUMP_IF_TRUE         2 (to L30)
       L28:     NOT_TAKEN
       L29:     RERAISE                  2
       L30:     POP_TOP
       L31:     POP_EXCEPT
                POP_TOP
                POP_TOP
                POP_TOP
                JUMP_BACKWARD_NO_INTERRUPT 52 (to L16)

  --   L32:     COPY                     3
                POP_EXCEPT
                RERAISE                  1
       L33:     CALL_INTRINSIC_1         3 (INTRINSIC_STOPITERATION_ERROR)
                RERAISE                  1
ExceptionTable:
  L1 to L3 -> L33 [0] lasti
  L3 to L4 -> L17 [4]
  L4 to L6 -> L33 [0] lasti
  L6 to L7 -> L22 [2] lasti
  L7 to L10 -> L19 [4]
  L10 to L11 -> L22 [2] lasti
  L11 to L13 -> L33 [0] lasti
  L13 to L14 -> L20 [2]
  L14 to L18 -> L33 [0] lasti
  L19 to L20 -> L22 [2] lasti
  L20 to L21 -> L33 [0] lasti
  L22 to L24 -> L32 [4] lasti
  L24 to L25 -> L26 [7]
  L25 to L28 -> L32 [4] lasti
  L29 to L31 -> L32 [4] lasti
  L31 to L33 -> L33 [0] lasti

Disassembly of <code object <genexpr> at 0x79d66e512120, file "<string>", line 11>:
  11           RETURN_GENERATOR
               POP_TOP
       L1:     RESUME                   0
               LOAD_FAST                0 (.0)
       L2:     FOR_ITER                20 (to L3)
               STORE_FAST_LOAD_FAST    17 (t, t)
               LOAD_ATTR                1 (result + NULL|self)
               CALL                     0
               YIELD_VALUE              0
               RESUME                   5
               POP_TOP
               JUMP_BACKWARD           22 (to L2)
       L3:     END_FOR
               POP_ITER
               LOAD_CONST               0 (None)
               RETURN_VALUE

  --   L4:     CALL_INTRINSIC_1         3 (INTRINSIC_STOPITERATION_ERROR)
               RERAISE                  1
ExceptionTable:
  L1 to L4 -> L4 [0] lasti
```

### 4.3 Lowered shape (schematic)

```text
fncoro main(%n: i64) -> i64:
  scope <- task group open                                  (runtime import)
  invoke loop:
    for i in 0 .. n:  h <- async.spawn @square [i]          (inside scope)
                      append h to tasks
  normal edge:  async.await scope join                      (cancels the rest on first failure)
  unwind edge:  cancel scope; await; raise ExceptionGroup
  sum <- loop over tasks: add.ovf.s sum, result(h)          (generator expression fused into sum)
  ret sum

fncoro square(%i: i64) -> i64:
  yield-to-loop                                             (asyncio.sleep(0): one ready queue trip)
  %p <- mul.ovf.s %i, %i
  ret %p
```

Words of the key operations: `async.spawn` `0x20_13E040_010C00DA`, `async.await` `0x20_13E040_010C00DB`, coroutine container `0x84_983108_00000000`.

## 5. Refusal and `vm_bridge`

```python
def run(expr: str) -> int:
    return eval(expr)
```

`native_transpile`: `ERR_TRANSLATE_LOWERING_FORBIDDEN`, node `Call`, no module written. `vm_bridge` with a **runtime** string: refused as well (doc 9 Section 2).

```python
import numpy as np

def norm(x: list[float]) -> float:
    return float(np.linalg.norm(x))
```

`native_transpile` without the array opt-in: `ERR_PYL_ARRAYS_NOT_ENABLED`. `vm_bridge`: one payload.

```text
0x04_0F300A_00010000  # unit: vm_bridge, sealed provider, block 1
0x84_3A3008_00000000  # exported function
0x82_863031_00010000  # distribution slot 1
0x20_000000_FFFFFFFE  # $start
0x20_23E040_010C01F0  # frt.enter
0x20_22E040_00000001  #   domain 1
0x20_13E040_010C01F2  # pay.run
0x20_13E040_00000000  #   payload 0
0x20_13E040_00000001  #   one argument
0x20_12E040_00000000  #   %v0
0x20_23E040_010C01F1  # frt.leave
0x20_22E040_00000001  #   domain 1
0x20_03E040_010C0000  # ret
0x20_02E040_00000001  #   %v1
0x20_000000_FFFFFFFF  # $end
```

The error and unwind paths (marshaling failure, foreign exception, balancing `frt.leave`) are omitted from this listing.
