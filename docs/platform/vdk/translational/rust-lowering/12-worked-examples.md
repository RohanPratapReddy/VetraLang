# 12. WORKED EXAMPLES

- **NOTE**: Status **DESIGN**. **All listings and words are hand constructed and unverified.** No Rust was compiled and no MIR was taken from `rustc`; the control flow shown is the expected shape, not a dump. Target x86-64, `lang_id` 5, sub-domain `0x0105` and the operand rule of file 9.5 are proposals. Type tables are abbreviated and uids are local to each example.

# 12.1 Slice sum, release, `$panic <- trap` (unverified)

```rust
pub fn sum(xs: &[i64]) -> i64 {
    let mut s = 0i64;
    let mut i = 0usize;
    while i < xs.len() {
        s = s.wrapping_add(xs[i]);
        i += 1;
    }
    s
}
```

```text
type %t0 = i64
type %t1 = ptr<%t0, 2>
type %t2 = intptr
type %t3 = fn(%t1, %t2) -> %t0

fn @e0 {
bb0(%v0: %t1, %v1: %t2):            # slice scalarised: data, length
  (#0)                        -> %v2 : iconst.64
  (#0)                        -> %v3 : iconst.ptr
  (bb1(%v2, %v3))             -> ctl : br
bb1(%v4: %t0, %v5: %t2):            # s, i
  (%v5, %v1, bb2(), bb3())    -> ctl : brcmp.ult
bb2:
  (%v5, %v1)                  -> -   : bounds          # MIR bounds assert
  (%v0, %v5)                  -> %v6 : gep.elem.pu
  (%v6)                       -> %v7 : load.n
  (%v4, %v7)                  -> %v8 : add.wrap
  (%v5, #1)                   -> %v9 : add.i           # release: no overflow assert
  (bb1(%v8, %v9))             -> ctl : br
bb3:
  (%v4)                       -> ctl : ret
}
```

Word run (unverified):

```text
0x04_001410_00000000   # unit: rust, forward to VBF, x86-64
0x84_381400_00000000   # function @e0
0x20_C00001_FFFFFFFE   # $start container 1
0x20_03E040_0105001B   # iconst.64                 -> %v2
0x20_03E040_00000000
0x20_02E040_00000000
0x20_03E040_0105001C   # iconst.ptr                -> %v3
0x20_03E040_00000000
0x20_02E040_00000000
0x20_03E040_00010049   # $jmp (br) bb1(%v2, %v3)
0x20_03E040_00000001
0x20_03E040_00000002
0x20_03E040_00000002
0x20_02E040_00000003
0x20_03E040_010500EA   # brcmp.ult %v5, %v1, bb2(), bb3()
0x20_03E040_00000005
0x20_03E040_00000001
0x20_03E040_00000002
0x20_03E040_00000000
0x20_03E040_00000003
0x20_02E040_00000000
0x20_03E040_010500BD   # bounds %v5, %v1
0x20_03E040_00000005
0x20_02E040_00000001
0x20_030040_010500AF   # gep.elem.pu %v0, %v5      -> %v6
0x20_030040_00000000
0x20_020040_00000005
0x20_030040_010500AA   # load.n %v6                -> %v7
0x20_020040_00000006
0x20_03E040_00000074   # $add_wrap %v4, %v7        -> %v8
0x20_03E040_00000004
0x20_02E040_00000007
0x20_03E040_010500C3   # add.i %v5, #1             -> %v9
0x20_03E040_00000005
0x20_03E040_00000001
0x20_02E040_00000000
0x20_03E040_00010049   # $jmp bb1(%v8, %v9)
0x20_03E040_00000001
0x20_03E040_00000002
0x20_03E040_00000008
0x20_02E040_00000009
0x20_03E040_0001004D   # $ret %v4
0x20_02E040_00000004
0x20_C00001_FFFFFFFF   # $end
```

# 12.2 Niche enum (unverified)

```rust
pub fn value_or_zero(p: Option<&u64>) -> u64 {
    match p { Some(r) => *r, None => 0 }
}
```

```text
fn @e0 {
bb0(%v0: ptr<i64,2>):
  (%v0)                           -> %v1 : ptrtoint
  (%v1, #0, bb1(), bb2())         -> ctl : brcmp.eq.i       # null is None
bb1:
  (#0)                            -> ctl : ret.i
bb2:
  (%v0)                           -> %v2 : load.n
  (%v2)                           -> ctl : ret
}
```

```text
0x04_001410_00000000
0x84_381400_00000000
0x20_C00001_FFFFFFFE
0x20_03E040_01050082   # ptrtoint %v0              -> %v1
0x20_02E040_00000000
0x20_03E040_010500F2   # brcmp.eq.i %v1, #0, bb1(), bb2()
0x20_03E040_00000001
0x20_03E040_00000000   #   immediate, low word
0x20_03E040_00000000   #   immediate, high word
0x20_03E040_00000001
0x20_03E040_00000000
0x20_03E040_00000002
0x20_02E040_00000000
0x20_03E040_0105000C   # ret.i #0
0x20_03E040_00000000
0x20_02E040_00000000
0x20_030040_010500AA   # load.n %v0                -> %v2
0x20_020040_00000000
0x20_03E040_0001004D   # $ret %v2
0x20_02E040_00000002
0x20_C00001_FFFFFFFF
```

# 12.3 Drop on both paths (unverified)

```rust
pub struct Guard<'a>(&'a std::sync::atomic::AtomicU32);
impl Drop for Guard<'_> { fn drop(&mut self) { self.0.store(0, Release) } }
pub fn run(g: Guard<'_>, f: fn()) { f(); }
```

```text
type %t0 = i32            type %t1 = ptr<%t0, 2>        type %t2 = struct { %t1 }
type %t3 = fn() -> void   type %t4 = ptr<%t3, 2>

fn @e0 {                              # drop glue of Guard
bb0(%v0: ptr<%t2, 2>):
  (%v0, 0)                 -> %v1 : gep.field.p
  (%v1)                    -> %v2 : load.n
  (#0)                     -> %v3 : iconst.32
  (%v2, %v3, release)      -> -   : atomic.store
  ()                       -> ctl : ret.void
}
fn @e1 {                              # run, $panic <- result: feature EH
bb0(%v0: %t1, %v1: %t4):
  (%t2, 2)                 -> %v2 : alloca
  (%v2, 0)                 -> %v3 : gep.field.p
  (%v0, %v3)               -> -   : store.n
  (%v1, %t3, [], bb1(), bb2()) -> ctl : invoke.ind
bb1:
  (@e0, [%v2])             -> -   : call
  ()                       -> ctl : ret.void
bb2(%v4: ptr):                        # unwind pad
  (@e0, [%v2])             -> -   : call
  (%v4)                    -> ctl : resume
}
```

Words of `bb0` terminator, `bb1` and `bb2` of `@e1`, and of the atomic store of `@e0` (unverified; type row 3 stands for `%t3`):

```text
0x20_030440_01050099   # atomic.store %v2, %v3, release
0x20_030440_00000002
0x20_030440_00000003
0x20_020440_00000002
0x20_03E040_01050007   # invoke.ind %v1, %t3, 0 arguments, bb1(), bb2()
0x20_03E040_00000001
0x20_03E040_80000003
0x20_03E040_00000000
0x20_03E040_00000001
0x20_03E040_00000000
0x20_03E040_00000002
0x20_02E040_00000000
0x20_03E040_0001009B   # $call @e0 (%v2)
0x20_03E040_00000000
0x20_03E040_00000001
0x20_02E040_00000002
0x20_02E040_0105000B   # ret.void
0x20_03E040_0001009B   # $call @e0 (%v2)
0x20_03E040_00000000
0x20_03E040_00000001
0x20_02E040_00000002
0x20_03E040_01050008   # resume %v4
0x20_02E040_00000004
```

The atomic store is not a read-modify-write, so it takes the memory header with order 2 in bits 11:9 (file 6.3). Its template is `v v o`: pointer `%v2` of `@e0`, value `%v3`, order 2.

# 12.4 Dynamic dispatch (unverified)

```rust
pub trait Shape { fn area(&self) -> f64; }
pub fn area_of(s: &dyn Shape) -> f64 { s.area() }
```

```text
type %t5 = fn(ptr<i8,2>) -> f64
type %t6 = struct { ptr, intptr, intptr, ptr<%t5,2> }     # drop, size, align, area

fn @e0 {
bb0(%v0: ptr<i8,2>, %v1: ptr<%t6,2>):
  (%v1, 3)            -> %v2 : gep.field.p
  (%v2)               -> %v3 : load.n
  (%v3, %t5, [%v0])   -> %v4 : call.ind
  (%v4)               -> ctl : ret
}
```

```text
0x20_030040_010500AD   # gep.field.p %v1, 3        -> %v2
0x20_030040_00000001
0x20_020040_00000003
0x20_030040_010500AA   # load.n %v2                -> %v3
0x20_020040_00000002
0x20_03E040_010500C1   # call.ind %v3, %t5, (%v0)  -> %v4
0x20_03E040_00000003
0x20_03E040_80000005
0x20_03E040_00000001
0x20_02E040_00000000
0x20_03E040_0001004D   # $ret %v4
0x20_02E040_00000004
```

# 12.5 Compare and exchange lock (unverified)

```rust
pub fn lock(f: &AtomicBool) {
    while f.compare_exchange_weak(false, true, Acquire, Relaxed).is_err() { spin_loop() }
}
```

After inlining of the library call:

```text
fn @e0 {
bb0(%v0: ptr<i8,2>):
  ()                                  -> ctl : br bb1()
bb1:
  (#0)                                -> %v1 : iconst.8
  (#1)                                -> %v2 : iconst.8
  (%v0, %v1, %v2, acquire, relaxed)   -> %v3 : atomic.cmpxchg
  (%v3, #0, bb2(), bb1())             -> ctl : brcmp.eq.i
bb2:
  ()                                  -> ctl : ret.void
}
```

```text
0x20_230240_0105009B   # atomic.cmpxchg %v0, %v1, %v2, acquire, relaxed -> %v3
0x20_230240_00000000
0x20_230240_00000001
0x20_230240_00000002
0x20_230240_00000001
0x20_220240_00000000
0x20_03E040_010500F2   # brcmp.eq.i %v3, #0, bb2(), bb1()
0x20_03E040_00000003
0x20_03E040_00000000
0x20_03E040_00000002
0x20_03E040_00000000
0x20_03E040_00000001
0x20_02E040_00000000
```

# 12.6 Recovery words (unverified)

```text
0x04_121410_00000000          # unit: rust, forward to DCVBF
0x84_381408_00000000          # function with recovery
0x81_AFA07B_80000000          # RFBL row 0
0x20_43C058_01052000          #   record head, fields follow
0x81_AF6080_80000000          # RFMP row 0
0x81_AF60A9_80000000          # RFNM row 0
0x81_AFA09D_80000000          # RFRC row 0 (for example item 0x0528, drop scope order)
```
