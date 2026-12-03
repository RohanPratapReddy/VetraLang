# 7. WORKED EXAMPLES

- **NOTE**: Status **DESIGN**. Listings and words are **derived by hand**; no tool produced or verified them. Ruby results are **expected by reasoning** (no `ruby` on the host). The mirror sub-domain `0x010E` and the extension-word rule are proposals.

# 7.1 Base profile: floor division

```ruby
def mid(a, b)   # $in: int64, int64 -> int64
  (a + b) / 2
end
```

Expected: `mid(-7, 0)` is `-4`.

```text
type %t0 = i64
type %t1 = fn(%t0, %t0) -> %t0

fn @e0 {
bb0(%v0: %t0, %v1: %t0):
  (%v0, %v1)  -> %v2 : add.ovf.s
  (#2)        -> %v3 : iconst.64
  (%v2, %v3)  -> %v4 : sdiv.fl
  (%v4)       -> ctl : ret
}
```

```text
0x04_003800_00000000   # unit: ruby, forward to VBF
0x84_3A3800_00000000   # exported method @e0
0x20_C00001_FFFFFFFE   # $start container 1
0x20_03E040_010E0021   # add.ovf.s (mirror)        -> %v2
0x20_03E040_00000000
0x20_02E040_00000001
0x20_03E040_0000006C   # iconst.64 ($const)        -> %v3
0x20_03E040_40004000   #   i64
0x20_03E040_00000002   #   low
0x20_02E040_00000000   #   high
0x20_03E040_010E003C   # sdiv.fl                   -> %v4
0x20_03E040_00000002
0x20_02E040_00000003
0x20_03E040_0001004D   # ret
0x20_02E040_00000004
0x20_C00001_FFFFFFFF   # $end container 1
```

# 7.2 Managed profile: `x * 2` with open classes

```ruby
def double(x) = x * 2
```

Expected: `double(21)` is `42`; after `class Integer; def *(o) = 0; end` it is `0`; `double("ab")` is `"abab"`.

Body (entry unpacking of the uniform signature omitted; `%v0` is `x`; `@e1` is the "Integer `*` redefined" flag byte):

```text
bb0(%v0: %t0):
  (@e1)                       -> %v1 : gaddr
  (%v1)                       -> %v2 : load.n          # i1: redefined
  (%v2, bb4(), bb1())         -> ctl : brif
bb1:
  (%v0, #1)                   -> %v3 : and.i
  (%v3, #0, bb4(), bb2())     -> ctl : brcmp.eq.i      # not a small integer
bb2:
  (%v0, #1)                   -> %v4 : ashr.i          # n
  (%v4, #0x2000000000000000)  -> %v5 : add.i
  (%v5, #0x4000000000000000, bb3(), bb4()) -> ctl : brcmp.ult.i
bb3:                                                   # 2n fits: result word 4n+1 = 2v-1
  (%v0, %v0)                  -> %v6 : add.wrap
  (%v6, #1)                   -> %v7 : sub.i
  (%v7)                       -> ctl : ret
bb4:
  (@e2, [%v0, ...])           -> %v8 : call            # frt_rb_send(x, :*, 2)
  (%v8)                       -> ctl : ret
}
```

(`add.wrap` of `v` with itself cannot lose bits on this path because of the range test.)

Words of the range test and the fast result:

```text
0x20_03E040_010E00C3   # add.i                      -> %v5
0x20_03E040_00000004
0x20_03E040_00000000   #   0x2000000000000000 low
0x20_02E040_20000000   #   high
0x20_03E040_010E00F4   # brcmp.ult.i
0x20_03E040_00000005
0x20_03E040_00000000   #   0x4000000000000000 low
0x20_03E040_40000000   #   high
0x20_03E040_00000003   #   bb3
0x20_03E040_00000000
0x20_03E040_00000004   #   bb4
0x20_02E040_00000000
0x20_03E040_00000074   # add.wrap                   -> %v6
0x20_03E040_00000000
0x20_02E040_00000000
0x20_03E040_010E00C4   # sub.i                      -> %v7
0x20_03E040_00000006
0x20_03E040_00000001
0x20_02E040_00000000
```

# 7.3 `break` out of a block

```ruby
def first_big(xs)
  xs.each { |x| break x * 10 if x > 1 }
end
```

Expected: `first_big([1, 2, 3])` is `20`.

Shape: the block function builds a control record (`frt_rb_raise`, kind break, tag of this call) and `resume`s it. The method calls `each` with `invoke.ind`; its pad asks `frt_rb_match_exit(record, tag)`: on a match the record's value is the call's value, else `resume`. When `Array#each` is not redefined, the block is inlined into a counted loop and the `break` becomes a `br`.

```text
0x20_03E040_010E0008   # resume (mirror), in the block
0x20_02E040_00000007   #   record pointer (illustrative value number)
```

# 7.4 Refusal

`eval("1+1")` produces no module: `ERR_TRANSLATE_LOWERING_FORBIDDEN` with `ERR_RBL_EVAL`, words `0x00_000001_000003FB` and `0x00_000001_00000708`.
