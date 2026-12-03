# 17. Worked examples

All VBF listings, bytes and words in this chapter are **UNVERIFIED**: constructed by hand; no Vetra tool assembled, verified or executed them. The LLVM input is OBSERVED output of clang or opt 21.1.8 unless stated.

## 17.1 A loop with `phi`

Source (written for this set), compiled with `clang --target=x86_64-linux-gnu -O1 -fno-vectorize -fno-unroll-loops -S -emit-llvm`:

```c
int sum(const int *p, int n) {
  int s = 0;
  for (int i = 0; i < n; i++) s += p[i];
  return s;
}
```

```llvm
define dso_local i32 @sum(ptr noundef readonly captures(none) %0, i32 noundef %1) local_unnamed_addr #0 {
  %3 = icmp sgt i32 %1, 0
  br i1 %3, label %4, label %6
4:
  %5 = zext nneg i32 %1 to i64
  br label %8
6:
  %7 = phi i32 [ 0, %2 ], [ %13, %8 ]
  ret i32 %7
8:
  %9 = phi i64 [ 0, %4 ], [ %14, %8 ]
  %10 = phi i32 [ 0, %4 ], [ %13, %8 ]
  %11 = getelementptr inbounds nuw i32, ptr %0, i64 %9
  %12 = load i32, ptr %11, align 4, !tbaa !4
  %13 = add nsw i32 %12, %10
  %14 = add nuw nsw i64 %9, 1
  %15 = icmp eq i64 %14, %5
  br i1 %15, label %6, label %8, !llvm.loop !8
}
```

Dropped: `noundef`, `readonly`, `captures`, `nneg`, `inbounds nuw`, `nsw`, `nuw`, `!tbaa`, `!llvm.loop`. Types (ids illustrative): `t0` `i32`, `t1` `i64`, `t2` `i8`, `t3` `ptr<t2, 2>`, `t4` `fn(t3, t0) -> t0`.

Listing after canonical ordering (reverse postorder gives entry, `%4`, `%8`, `%6`):

```text
bb0(v0: t3, v1: t0):
  v2 = iconst.32 0
  brcmp.sgt.i v1, 0, bb1, bb3(v2)
bb1:
  v3 = zext t1 v1
  v4 = iconst.64 0
  br bb2(v2, v4)
bb2(v5: t0, v6: t1):            ; v5 is %10, v6 is %9: order fixed by the first edge (v2 < v4)
  v7 = gep.elem t0 v0, v6       ; ptr<i32>
  v8 = load.n v7
  v9 = add.wrap v8, v5
  v10 = add.i v6, 1
  brcmp.eq v10, v3, bb3(v9), bb2(v9, v10)
bb3(v11: t0):
  ret v11
```

The parameter order differs from the `phi` order of the input: it is decided by [`vbf/5`](../../../vbf/5-function-bodies-ssa-and-control-flow.md) Section 6.3, not by the producer.

Byte form of the body (`U` is the type id of `i32`, `T` of `i64`, one byte each here), 41 bytes:

```text
bb0  1A 00                       iconst.32 0
     FA 02 00 00 09 01 01        brcmp.sgt.i
bb1  79 T 02                     zext
     1B 00                       iconst.64 0
     01 01 02 03 01              br
bb2  8B 07 U 01                  gep.elem
     AA 01                       load.n
     20 01 04                    add.wrap
     C3 04 01                    add.i
     E8 01 08 00 02 02 02 01     brcmp.eq
bb3  00 01                       ret
```

Word form (function exported, uid 0; raw operand words abbreviated as `c:n` for `0x20_030000_n` and `f:n` for the final `0x20_020000_n`):

```text
0x84_3A8408_00100000  0x20_C00001_FFFFFFFE
0x20_030000_0120001A  f:00000000                                  iconst.32 0
0x20_030000_012000FA  c:00000001 c:00000000
                      c:00000001 c:00000000  c:00000003 c:00000001 f:00000002
0x20_030000_01200079  0x21_000000_50004000  f:00000001            zext to i64
0x20_030000_0120001B  f:00000000                                  iconst.64 0
0x20_030000_00010049  c:00000002 c:00000002 c:00000002 f:00000004  br bb2(v2, v4)
0x20_030000_0120008B  c:00000000 0x21_000000_40002000 f:00000006  gep.elem i32
0x20_030000_012000AA  f:00000007                                  load.n
0x20_030000_00000074  0x21_000000_40002000 c:00000008 f:00000005  $add_wrap
0x20_030000_012000C3  c:00000006 f:00000002                       add.i, zigzag(1) = 2
0x20_030000_012000E8  c:0000000A c:00000003
                      c:00000003 c:00000001 c:00000009
                      c:00000002 c:00000002 c:00000009 f:0000000A
0x20_030000_0001004D  f:0000000B                                  $ret
0x20_C00001_FFFFFFFF
```

Compare machine IR for the same input: chapter 12 Section 12.6.

## 17.2 Poison under speculation

Input: the `after` form of chapter 6 Section 6.5.

```text
bb0(v0: i1, v1: i32):
  v2 = add.i v1, 2147483647      ; wraps; nsw dropped; never traps
  v3 = iconst.32 0
  v4 = select v0, v2, v3
  ret v4
```

For `v0 = false` the result is 0 for every `v1`, as in both input forms.

## 17.3 `cmpxchg` with a stronger failure order

Input (written for this set; the operation line was accepted by the pinned verifier):

```llvm
define i32 @c(ptr %p) {
  %r = cmpxchg weak ptr %p, i32 0, i32 1 release acquire, align 4
  %o = extractvalue { i32, i1 } %r, 0
  ret i32 %o
}
```

```text
bb0(v0: ptr<i8,2>):
  v1 = ptrcast ptr<i32,2> v0
  v2 = iconst.32 0
  v3 = iconst.32 1
  v4 = atomic.cmpxchg v1, v2, v3, acqrel, acquire    ; success raised from release; weak became strong
  ret v4
```

Bytes: `BF R 01`, `1A 00`, `1A 01`, `9B 03 02 01 03 01`, `00 01` (`R` is the type id of `ptr<i32,2>`; the integer templates `s` are `SLEB`).

Words (`ORD` 3 gives header `0x030600`; `r` is the type row):

```text
0x20_030000_012000BF  0x20_030000_r  0x20_020000_00000000
0x20_030000_0120001A  0x20_020000_00000000
0x20_030000_0120001A  0x20_020000_00000002
0x20_030600_0120009B  0x20_030600_00000001  0x20_030600_00000002  0x20_030600_00000003
                      0x20_030600_00000003  0x20_020600_00000001
0x20_030000_0001004D  0x20_020000_00000004
```

A sequentially consistent `fence` would be the single word `0x20_220800_0001005C`.

## 17.4 A C++ landing pad

OBSERVED input (abridged) for a function with one local object that has a destructor and a `catch (int e)`:

```llvm
  invoke void @may() to label %10 unwind label %1
1:
  %2 = landingpad { ptr, i32 } cleanup catch ptr @_ZTIi
  %3 = extractvalue { ptr, i32 } %2, 1
  %4 = tail call i32 @llvm.eh.typeid.for.p0(ptr nonnull @_ZTIi)
  %5 = icmp eq i32 %3, %4
  br i1 %5, label %6, label %16
  ; %6: begin catch, read the int, end catch, continue at %10
  ; %16: invoke the destructor, then resume { ptr, i32 } %2
```

```text
     invoke may() -> bbN, bbP
bbP(x: ptr):                                  ; pad
     k   = exc.class x
     hit = icmp.eq k, <class id of _ZTIi>
     sel = select hit, 1, 0                   ; cleanup clause: selector 0 when nothing matches
     is  = icmp.eq sel, 1                     ; llvm.eh.typeid.for(@_ZTIi) is the constant 1
     brif is, bbCatch, bbCleanup
bbCatch:   obj = call frt_llvm_eh_begin_catch(x) ; load ; call frt_llvm_eh_end_catch() ; br ...
bbCleanup: invoke done() -> bbR, bbTerm
bbR:       resume x
```

The listing is not canonical (the redundant compare would be folded by the writer's rules) and is shown for structure.

## 17.5 Structure addressing

Input (written for this set), x86-64 layout: field offsets 0, 8, 16, size 24.

```llvm
%S = type { i8, i64, i32 }
  %q = getelementptr inbounds %S, ptr %p, i32 %i, i32 1
  %v = load i64, ptr %q, align 8
```

OBSERVED: `instcombine` inserts `sext i32 %i to i64`; the lowering does the same itself.

```text
  v2 = sext intptr v1
  v3 = gep.elem tS v0, v2          ; tS = struct @repr(C) (i8, i64, i32)
  v4 = gep.field.p v3, 1           ; ptr<i64>
  v5 = load.n v4                   ; align 8 is natural
```

If `%q` escaped (stored or passed), one `ptrcast ptr<i8,2>` would follow `v4`.

## 17.6 A refusal

```text
error E1-2733 ERR_LLVM_TARGET_INTRINSIC: kernel.bc: function @mix, block %body:
  call i32 @llvm.x86.sse2.pmovmskb.128(<16 x i8> %x)
  target specific intrinsic is not accepted at level L1; rebuild without target builtins,
  or request sealed translation (llvm_allow_sealed)
```
