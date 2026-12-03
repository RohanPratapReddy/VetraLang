# 12. Worked examples

- **NOTE (evidence)**: the programs were compiled and run on the development host with gcc 15.2.0 and clang 21.1.8 (**MEASURED** 2026-12-03). No translational front end exists: the listings, bytes and words below were **derived by hand and by a throwaway encoding script**, and no verifier has accepted them. Turning them into golden files is task CCL-T01.

## 12.1 C: source

The file is 850 bytes with LF line ends.

```c
#include <stdint.h>
#include <stdio.h>
#include <string.h>
struct acc { int32_t n; unsigned flags : 3; unsigned seen : 5; int64_t total; };
static int32_t add_sat(int32_t a, int32_t b) {
    int64_t w = (int64_t)a + b;
    if (w > INT32_MAX) return INT32_MAX;
    if (w < INT32_MIN) return INT32_MIN;
    return (int32_t)w;
}
int32_t sum_items(struct acc *st, const int32_t *p, size_t n) {
    for (size_t i = 0; i < n; i++) {
        st->total += p[i];
        st->n = add_sat(st->n, p[i]);
        st->seen = st->seen + 1;
    }
    return st->n;
}
int main(void) {
    int32_t a[4] = {5, -2, 2147483647, 7};
    struct acc s; memset(&s, 0, sizeof s);
    int32_t r = sum_items(&s, a, 4);
    printf("%d %lld %u\n", r, (long long)s.total, (unsigned)s.seen);
    printf("%zu %zu\n", sizeof s, __builtin_offsetof(struct acc, total));
    return 0;
}
```

Both compilers print (`-std=c17 -O2`):

```text
2147483647 2147483657 4
16 8
```

Record layout reported by the provider: `n` at 0, `flags` at byte 4 bits 0 to 2, `seen` at byte 4 bits 3 to 7, `total` at 8; size 16, alignment 8.

## 12.2 C: decisions visible in the result

| Source | Lowering |
| :--- | :--- |
| two bit-fields in byte 4 | one `i8` field |
| `w = (int64_t)a + b` | `sext` twice and a 64-bit add (profile `$release`: wrap; `$dev`: `add.ovf.s`) |
| `p[i]` read twice with a store between | two loads: no type-based alias assumption |
| `st->seen + 1` | extract (`lshr.i 3`), widen to `int`, add, truncate, shift back, keep the low bits |
| `INT32_MAX`, `INT32_MIN` | evaluated by the provider; immediates |
| `printf`, `memset` in `main` | L0 boundary calls and `memset` operation (`main` is not listed) |

## 12.3 C: types and entities

| Row | Type | Byte form | Word form (head, operands) |
| :-: | :--- | :--- | :--- |
| t0 | `i32` | `01 20` | `0x20_030000_01013101` `0x21_000000_40002000` |
| t1 | `i8` | `01 08` | `0x20_030000_01013101` `0x21_000000_40000800` |
| t2 | `i64` | `01 40` | `0x20_030000_01013101` `0x21_000000_40004000` |
| t3 | `struct acc`, C layout, nominal `(t0, t1, t2)` | `07 81 00 03 00 01 02` | `0x20_030000_01013107` `0x84_180410_80000003` then `0x20_030000_00000081` `0x20_030000_00000000` `0x20_030000_00000003` `0x20_030000_00000000` `0x20_030000_00000001` `0x20_020000_00000002` |
| t4 | `ptr(t3, 2)` | `03 03 02` | `0x20_030000_01013103` `0x20_030000_00000003` `0x20_020000_00000002` |
| t5 | `ptr(t0, 2)` | `03 00 02` | `0x20_030000_01013103` `0x20_030000_00000000` `0x20_020000_00000002` |
| t6 | `fn(t4, t5, t2) -> t0` | `0B 03 04 05 02 00` | `0x20_030000_0101310B` `0x84_380410_80000006` `0x20_030000_00000003` `0x20_030000_00000004` `0x20_030000_00000005` `0x20_030000_00000002` `0x20_020000_00000000` |
| t7 | `fn(t0, t0) -> t0` | `0B 02 00 00 00` | `0x20_030000_0101310B` `0x84_380410_80000007` `0x20_030000_00000002` `0x20_030000_00000000` `0x20_030000_00000000` `0x20_020000_00000000` |

`TYPS` payload: 31 bytes. Entities: `e0 = sum_items` (exported, word `0x84_3A0408_00100000`), `e1 = add_sat` (internal, word `0x84_380408_00100001`). Byte form: `ENTY` `02 00 06 00 07`, `EXPT` `01 00 01`. Unit word `0x04_030410_00010000`.

## 12.4 C: textual listing

```text
vbf 2.4
features vmem spec
module version 0.0.0 profile release opt 1 ptr-width 64 endian little lang 1
type %t0 = i32
type %t1 = i8
type %t2 = i64
type %t3 = struct{layout c nominal}(%t0, %t1, %t2)
type %t4 = ptr<%t3, 2>
type %t5 = ptr<%t0, 2>
type %t6 = fn(%t4, %t5, %t2) -> %t0
type %t7 = fn(%t0, %t0) -> %t0
entity @e0 : fn %t6
entity @e1 : fn %t7
export @e0

fn @e0 {
bb0(%v0: %t4, %v1: %t5, %v2: %t2):
    (#0) -> %v3 : iconst.64
    (bb1(%v3)) -> ctl : br
bb1(%v4: %t2):
    (%v4, %v2, bb2(), bb3()) -> ctl : brcmp.ult
bb2():
    (%v0, #2) -> %v5 : gep.field.p
    (%v5) -> %v6 : load.n
    (%v1, %v4) -> %v7 : gep.elem.pu
    (%v7) -> %v8 : load.n
    (%t2, %v8) -> %v9 : sext
    (%v6, %v9) -> %v10 : add.wrap
    (%v10, %v5) -> - : store.n
    (%v0, #0) -> %v11 : gep.field.p
    (%v11) -> %v12 : load.n
    (%v7) -> %v13 : load.n
    (@e1, [%v12, %v13]) -> %v14 : call
    (%v14, %v11) -> - : store.n
    (%v0, #1) -> %v15 : gep.field.p
    (%v15) -> %v16 : load.n
    (%v16, #3) -> %v17 : lshr.i
    (%t0, %v17) -> %v18 : zext
    (%v18, #1) -> %v19 : add.i
    (%t1, %v19) -> %v20 : trunc
    (%v20, #3) -> %v21 : shl.i
    (%v16, #7) -> %v22 : and.i
    (%v22, %v21) -> %v23 : or
    (%v23, %v15) -> - : store.n
    (%v4, #1) -> %v24 : add.i
    (bb1(%v24)) -> ctl : br
bb3():
    (%v0, #0) -> %v25 : gep.field.p
    (%v25) -> %v26 : load.n
    (%v26) -> ctl : ret
}

fn @e1 {
bb0(%v0: %t0, %v1: %t0):
    (%t2, %v0) -> %v2 : sext
    (%t2, %v1) -> %v3 : sext
    (%v2, %v3) -> %v4 : add.wrap
    (%v4, #2147483647, bb1(), bb2()) -> ctl : brcmp.sgt.i
bb1():
    (#2147483647) -> ctl : ret.i
bb2():
    (%v4, #-2147483648, bb3(), bb4()) -> ctl : brcmp.slt.i
bb3():
    (#-2147483648) -> ctl : ret.i
bb4():
    (%t0, %v4) -> %v5 : trunc
    (%v5) -> ctl : ret
}
```

The pointer `p` carries no length in C, so no `bounds` is written; the protection is that of the memory-safety engine (chapter 4). In `$dev` the accesses are the same and the additions that can overflow use the checked forms.

## 12.5 C: byte form of `FLOW` (133 bytes)

```text
57 1b 00 01 01 01 01 ea 01 03 00 04 ad 05 02 aa
01 af 06 03 aa 01 7a 02 01 20 04 01 ab 01 06 ad
0b 00 aa 01 aa 06 c0 01 02 02 01 ab 01 04 ad 0f
01 aa 01 ca 01 03 79 00 01 c3 01 01 78 01 01 c9
01 03 c6 06 07 41 01 02 ab 01 09 c3 14 01 01 06
01 ad 19 00 aa 01 00 01 2c 7a 02 02 7a 02 02 20
02 01 fa 01 ff ff ff ff 07 00 04 0c ff ff ff ff
07 f8 01 80 80 80 80 78 00 04 0c 80 80 80 80 78
78 00 01 00 01
```

`0x57` = 87 bytes of `sum_items`, `0x2c` = 44 bytes of `add_sat`.

## 12.6 C: word form

One instruction per line: head, then operand words.

`add_sat`:

```text
0x84_380408_00100001                                  function e1
0x20_C00002_FFFFFFFE                                  $start (container scope 2)
0x20_030000_0101007A 0x21_000000_40004000 0x20_020000_00000000            %2 sext t2 %0
0x20_030000_0101007A 0x21_000000_40004000 0x20_020000_00000001            %3 sext t2 %1
0x20_030000_00000074 0x21_000000_40004000 0x20_030000_00000002 0x20_020000_00000003   %4 $add_wrap i64
0x20_030000_010100FA 0x20_030000_00000004 0x20_030000_BFFFFFFE 0x20_030000_00000003
    0x20_030000_00000001 0x20_030000_00000000 0x20_030000_00000002 0x20_020000_00000000   brcmp.sgt.i %4, INT32_MAX, bb1, bb2
0x20_030000_0101000C 0x20_030000_BFFFFFFE 0x20_020000_00000003            ret.i INT32_MAX
0x20_030000_010100F8 0x20_030000_00000004 0x20_030000_BFFFFFFF 0x20_030000_00000003
    0x20_030000_00000003 0x20_030000_00000000 0x20_030000_00000004 0x20_020000_00000000   brcmp.slt.i %4, INT32_MIN, bb3, bb4
0x20_030000_0101000C 0x20_030000_BFFFFFFF 0x20_020000_00000003            ret.i INT32_MIN
0x20_030000_01010078 0x21_000000_40002000 0x20_020000_00000004            %5 trunc t0 %4
0x20_030000_0001004D 0x20_020000_00000005                                 $ret %5
0x20_C00002_FFFFFFFF                                  $end
```

`INT32_MAX` has zigzag `0xFFFFFFFE`, split into `0xBFFFFFFE` and `0x00000003`.

`sum_items`:

```text
0x84_3A0408_00100000  0x20_C00001_FFFFFFFE
0x20_030000_0101001B 0x20_020000_00000000                                  %3 iconst.64 0
0x20_030000_00010049 0x20_030000_00000001 0x20_030000_00000001 0x20_020000_00000003    $jmp bb1(%3)
0x20_030000_010100EA 0x20_030000_00000004 0x20_030000_00000002 0x20_030000_00000002
    0x20_030000_00000000 0x20_030000_00000003 0x20_020000_00000000                      brcmp.ult %4,%2, bb2, bb3
0x20_030000_010100AD 0x20_030000_00000000 0x20_020000_00000002             %5 gep.field.p %0,2
0x20_030000_010100AA 0x20_020000_00000005                                  %6 load.n %5
0x20_030000_010100AF 0x20_030000_00000001 0x20_020000_00000004             %7 gep.elem.pu %1,%4
0x20_030000_010100AA 0x20_020000_00000007                                  %8 load.n %7
0x20_030000_0101007A 0x21_000000_40004000 0x20_020000_00000008             %9 sext t2 %8
0x20_030000_00000074 0x21_000000_40004000 0x20_030000_00000006 0x20_020000_00000009    %10 $add_wrap i64
0x20_030000_010100AB 0x20_030000_0000000A 0x20_020000_00000005             store.n %10,%5
0x20_030000_010100AD 0x20_030000_00000000 0x20_020000_00000000             %11 gep.field.p %0,0
0x20_030000_010100AA 0x20_020000_0000000B                                  %12 load.n %11
0x20_030000_010100AA 0x20_020000_00000007                                  %13 load.n %7
0x20_030000_0001009B 0x84_380408_00100001 0x20_030000_00000002 0x20_030000_0000000C 0x20_020000_0000000D   %14 $call e1(%12,%13)
0x20_030000_010100AB 0x20_030000_0000000E 0x20_020000_0000000B             store.n %14,%11
0x20_030000_010100AD 0x20_030000_00000000 0x20_020000_00000001             %15 gep.field.p %0,1
0x20_030000_010100AA 0x20_020000_0000000F                                  %16 load.n %15
0x20_030000_010100CA 0x20_030000_00000010 0x20_020000_00000006             %17 lshr.i %16,3      (3 -> zigzag 6)
0x20_030000_01010079 0x21_000000_40002000 0x20_020000_00000011             %18 zext t0 %17
0x20_030000_010100C3 0x20_030000_00000012 0x20_020000_00000002             %19 add.i %18,1
0x20_030000_01010078 0x21_000000_40000800 0x20_020000_00000013             %20 trunc t1 %19
0x20_030000_010100C9 0x20_030000_00000014 0x20_020000_00000006             %21 shl.i %20,3
0x20_030000_010100C6 0x20_030000_00000010 0x20_020000_0000000E             %22 and.i %16,7
0x20_030000_00010003 0x21_000000_50000800 0x20_030000_00000016 0x20_020000_00000015    %23 $bor u8 %22,%21
0x20_030000_010100AB 0x20_030000_00000017 0x20_020000_0000000F             store.n %23,%15
0x20_030000_010100C3 0x20_030000_00000004 0x20_020000_00000002             %24 add.i %4,1
0x20_030000_00010049 0x20_030000_00000001 0x20_030000_00000001 0x20_020000_00000018    $jmp bb1(%24)
0x20_030000_010100AD 0x20_030000_00000000 0x20_020000_00000000             %25 gep.field.p %0,0
0x20_030000_010100AA 0x20_020000_00000019                                  %26 load.n %25
0x20_030000_0001004D 0x20_020000_0000001A                                  $ret %26
0x20_C00001_FFFFFFFF
```

## 12.7 C: recovery and source map of `add_sat`

Each record is an index word under `0x81` followed by a record head and its fields (chapter 9.9). The function occupies bytes 140 to 325. Instruction ordinals 0 to 8 map to spans `(191, 27)` for 0 to 2, `(223, 36)` for 3, `(242, 17)` for 4, `(264, 36)` for 5, `(283, 17)` for 6, `(305, 18)` for 7 and 8.

```text
; RFBL row 0
0x81_AFA07B_80000000
0x20_430158_01012000
    0x20_430158_00000001 0x20_430158_00000000 0x20_430158_00000001 0x20_430158_00000000 0x20_430158_00000352 0x20_420158_00000001
    ; C, brace form, file 0, bytes 0..850, line 1; the text hash is a byte segment; pin lines and flags follow

; RFMP row of add_sat
0x81_AF6080_80000000
0x20_430154_01012001  0x84_380408_00100001
    0x20_430154_00000000 0x20_430154_0000008C 0x20_430154_00000145 0x20_430154_00000009 0x20_430154_00000000 0x20_430154_000000BF
    0x20_430154_0000001B 0x20_430154_00000001 0x20_430154_000000BF 0x20_430154_0000001B 0x20_430154_00000002 0x20_430154_000000BF
    0x20_430154_0000001B 0x20_430154_00000003 0x20_430154_000000DF 0x20_430154_00000024 0x20_430154_00000004 0x20_430154_000000F2
    0x20_430154_00000011 0x20_430154_00000005 0x20_430154_00000108 0x20_430154_00000024 0x20_430154_00000006 0x20_430154_0000011B
    0x20_430154_00000011 0x20_430154_00000007 0x20_430154_00000131 0x20_430154_00000012 0x20_430154_00000008 0x20_430154_00000131
    0x20_420154_00000012
    ; block 0, bytes 140..325, 9 spans (instruction, start, length)

; RFNM row
0x81_AF60A9_80000000
0x20_430154_01012002  0x84_380408_00100001
    0x20_430154_00000001 0x20_430154_00000000 0x20_430154_00000000 0x20_430154_00000000 0x20_430154_00000000 0x20_430154_00000001
    0x20_420154_00000001
    ; C, function, spelling and mangled string 1

; RFRC rows
0x81_AFA09D_80000000
0x20_430158_01012003  0x84_380408_00100001
    0x20_430158_0000010D 0x20_430158_00000000 0x20_430158_00000001 0x20_430158_00000000 0x20_420158_00000000
    ; numeric semantics: wrap
0x81_AFA09D_80000001
0x20_430158_01012003  0x84_380408_00100001
    0x20_430158_00000125 0x20_430158_00000000 0x20_430158_00000001 0x20_430158_00000001 0x20_420158_00000000
    ; storage spelling "static"

; DBGL row (plain, not encrypted)
0x20_030100_01012004  0x84_380408_00100001
    0x20_030100_00000000 0x20_030100_00000000 0x20_030100_00000001 0x20_030100_00000006 0x20_020100_00000005
    ; block 0, instruction 0, file 1, line 6, column 5
```

## 12.8 C++: source

```cpp
#include <cstdint>
#include <cstdio>
#include <stdexcept>
struct shape { virtual ~shape() = default; virtual std::int64_t area() const = 0; };
struct rect final : shape {
    std::int64_t w, h;
    rect(std::int64_t w_, std::int64_t h_) : w(w_), h(h_) {}
    std::int64_t area() const override { return w * h; }
};
struct guard { int *n; explicit guard(int *p) : n(p) {} ~guard() { ++*n; } };
template <class T> T twice(T v) { return v + v; }
std::int64_t checked_area(const shape &s, int *drops) {
    guard g(drops);
    std::int64_t a = s.area();
    if (a < 0) throw std::range_error("negative");
    return twice(a);
}
int main() {
    int drops = 0;
    rect r(3, 4), bad(-1, 5);
    std::printf("%lld\n", (long long)checked_area(r, &drops));
    try { checked_area(bad, &drops); } catch (const std::range_error &e) { std::printf("caught %s\n", e.what()); }
    std::printf("drops=%d size=%zu\n", drops, sizeof(rect));
}
```

Both `g++` and `clang++` print (`-std=c++20 -O2`):

```text
24
caught negative
drops=2 size=24
```

Provider vtable of `rect`: `offset_to_top 0`, RTTI, then at the address point `~rect` complete, `~rect` deleting, `area` (slot 2). Symbols: `_ZNK4rect4areaEv`, `_ZN4rectD1Ev`, `_ZN4rectD0Ev`, `_ZTV4rect`, `_ZTI4rect`, `_ZTS4rect`.

## 12.9 C++: listing of `checked_area`

Imports (first uids): `@i0 frt_cpp_vcall_check`; **proposed** runtime functions of CCL-P01 `@i1` exception allocate, `@i2` raise, `@i3` free; `@i4` the `std::range_error` constructor as a foreign stub. Locals: `@e5 checked_area`, `@e6 twice<long>`, `@e7 guard::~guard`. The guard constructor is a single store and is shown inlined by the provider's trivial body; a writer that does not inline emits a call. The signature of `frt_cpp_vcall_check` is not defined by the engine document; the listing assumes it takes the target pointer.

```text
features vmem spec eh poly
fn @e5 {                                      ; (ptr<shape,2>, ptr<i32,2>) -> i64
bb0(%v0, %v1):
    (%t_guard, 2) -> %v2 : alloca
    (%v2, #0) -> %v3 : gep.field.p
    (%v1, %v3) -> - : store.n
    (%v0, #0) -> %v4 : gep.field.p            ; vptr
    (%v4) -> %v5 : load.n
    (#2) -> %v6 : iconst.64
    (%v5, %v6) -> %v7 : gep.elem.ps           ; slot 2 = area
    (%v7) -> %v8 : load.n
    (@i0, [%v8]) -> - : call
    (%v8, %t_area, [%v0], bb1(), bb8()) -> ctl : invoke.ind
bb1(%v9):                                     ; result of area
    (%v9, #0, bb2(), bb6()) -> ctl : brcmp.slt.i
bb2():
    (@i1, []) -> %v10 : call                  ; exception storage
    (#c0) -> %v11 : cref                      ; "negative"
    (@i4, [%v10, %v11], bb3(), bb5()) -> ctl : invoke
bb3():
    (@i2, [%v10], bb4(), bb8()) -> ctl : invoke
bb4():
    () -> ctl : unreachable
bb5(%v12):                                    ; construction failed
    (@i3, [%v10]) -> - : call
    (bb9(%v12)) -> ctl : br
bb6():
    (@e6, [%v9], bb7(), bb8()) -> ctl : invoke
bb7(%v13):
    (@e7, [%v2]) -> - : call
    (%v13) -> ctl : ret
bb8(%v14):
    (bb9(%v14)) -> ctl : br
bb9(%v15):                                    ; cleanup
    (@e7, [%v2]) -> - : call
    (%v15) -> ctl : resume
}
```

A pad is reached only by unwind edges, so the two pads `bb5` and `bb8` branch to the ordinary block `bb9`, which holds the shared cleanup. The throw invoke unwinds to `bb8`: once raised, the exception object is owned by the runtime and is not freed by the thrower.

## 12.10 C++: word form of `checked_area`

Type rows are illustrative: `t_guard` = 4, `t_area` = 7.

```text
0x84_3A0808_00100005  0x20_C00001_FFFFFFFE
bb0  0x20_030000_01020090 0x84_180810_80000004 0x20_020000_00000002                      alloca guard, tier 2
     0x20_030000_010200AD 0x20_030000_00000002 0x20_020000_00000000                      gep.field.p %2,0
     0x20_030000_010200AB 0x20_030000_00000001 0x20_020000_00000003                      store.n %1,%3
     0x20_030000_010200AD 0x20_030000_00000000 0x20_020000_00000000                      gep.field.p %0,0
     0x20_030000_010200AA 0x20_020000_00000004                                           load.n %4
     0x20_030000_0102001B 0x20_020000_00000004                                           iconst.64 2
     0x20_030000_010200AE 0x20_030000_00000005 0x20_020000_00000006                      gep.elem.ps %5,%6
     0x20_030000_010200AA 0x20_020000_00000007                                           load.n %7
     0x20_030000_0001009B 0x83_D20B18_00100000 0x20_030000_00000001 0x20_020000_00000008  $call frt_cpp_vcall_check(%8)
     0x20_030000_01020007 0x20_030000_00000008 0x84_380810_80000007 0x20_030000_00000001 0x20_030000_00000000
       0x20_030000_00000001 0x20_030000_00000000 0x20_030000_00000008 0x20_020000_00000000   invoke.ind %8 t7 [%0] bb1 bb8
bb1  0x20_030000_010200F8 0x20_030000_00000009 0x20_030000_00000000 0x20_030000_00000002 0x20_030000_00000000
       0x20_030000_00000006 0x20_020000_00000000                                         brcmp.slt.i %9,0 bb2 bb6
bb2  0x20_030000_0001009B 0x83_D20B18_00100001 0x20_020000_00000000                      $call allocate (proposed)
     0x20_030000_01020014 0x20_020000_00000000                                           cref 0
     0x20_030000_01020006 0x83_B20B08_00100004 0x20_030000_00000002 0x20_030000_0000000A 0x20_030000_0000000B
       0x20_030000_00000003 0x20_030000_00000000 0x20_030000_00000005 0x20_020000_00000000   invoke ctor bb3 bb5
bb3  0x20_030000_01020006 0x83_D20B18_00100002 0x20_030000_00000001 0x20_030000_0000000A 0x20_030000_00000004
       0x20_030000_00000000 0x20_030000_00000008 0x20_020000_00000000                    invoke raise bb4 bb8
bb4  0x20_020000_00000134                                                                $unreachable
bb5  0x20_030000_0001009B 0x83_D20B18_00100003 0x20_030000_00000001 0x20_020000_0000000A  $call free (proposed)
     0x20_030000_00010049 0x20_030000_00000009 0x20_030000_00000001 0x20_020000_0000000C  $jmp bb9(%12)
bb6  0x20_030000_01020006 0x84_38080C_00100006 0x20_030000_00000001 0x20_030000_00000009 0x20_030000_00000007
       0x20_030000_00000000 0x20_030000_00000008 0x20_020000_00000000                    invoke twice<long> bb7 bb8
bb7  0x20_030000_0001009B 0x84_380808_00100007 0x20_030000_00000001 0x20_020000_00000002  $call ~guard(%2)
     0x20_030000_0001004D 0x20_020000_0000000D                                           $ret %13
bb8  0x20_030000_00010049 0x20_030000_00000009 0x20_030000_00000001 0x20_020000_0000000E  $jmp bb9(%14)
bb9  0x20_030000_0001009B 0x84_380808_00100007 0x20_030000_00000001 0x20_020000_00000002  $call ~guard(%2)
     0x20_030000_01020008 0x20_020000_0000000F                                           resume %15
0x20_C00001_FFFFFFFF
```

The instantiation `twice<long>` additionally has the site word `0x84_E00898_8nnnnnnn` and an `RINS` row in a recoverable build; `RFRC` item `0x0223` keeps the text.

## 12.11 C++: the handler in `main`

The pad classifies and dispatches over the closed class ids; `std::range_error` and every translated class derived from it share the handler.

```text
bb_pad(%e):
    (%e) -> %c : exc.class
    (%c, default bb_rethrow(), [#id_range_error -> bb_catch()]) -> ctl : switch
bb_rethrow():
    (%e) -> ctl : resume

words (illustrative numbers: %e = 0, %c = 1, handler class id 1, handler block 1, rethrow block 2)
0x20_030040_010201F3 0x20_020040_00000000                                   exc.class %0
0x20_030000_00010026 0x20_030000_00000001 0x20_030000_00000002 0x20_030000_00000000 0x20_030000_00000001
    0x20_030000_00000002 0x20_030000_00000001 0x20_020000_00000000          $switch %1, default bb2, 1 case: value 1 (zigzag 2) -> bb1
0x20_030000_01020008 0x20_020000_00000000                                   resume %0
```

`std::range_error` comes from the foreign library: giving it a class id needs a `FTYP` `fclass` row declared by the binding, and `e.what()` is a boundary call. `printf` is an L0 call.
