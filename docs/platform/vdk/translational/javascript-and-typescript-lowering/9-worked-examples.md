# 9. WORKED EXAMPLES: SOURCE TO BYTECODE LISTING

- **NOTE**: Status **DESIGN**. Every listing and word run here is **derived by hand** from the VBF and word rules; no tool produced or verified it. Program outputs marked **real** were produced by `node` v24.21.0. Word constants are those of [`11-word-format-64-bit.md`](11-word-format-64-bit.md); the operation mirror is a proposal.

# 9.1 TypeScript, typed profile: a numeric loop

```ts
export function sumTo(n: number): number {
  let s = 0;
  for (let i = 1; i <= n; i++) s += i;
  return s;
}
```

Real: `sumTo(10), sumTo(0), sumTo(2.5), sumTo(NaN)` print `55 0 3 0`.

```text
type %t0 = f64
type %t1 = fn(%t0) -> %t0

fn @e0 {
bb0(%v0: %t0):
  (%t0)               -> %v1 : zero
  (%t0, 0x3FF0000000000000) -> %v2 : fconst
  (bb1(%v1, %v2))     -> ctl : br
bb1(%v3: %t0, %v4: %t0):
  (ole, %v4, %v0)     -> %v5 : fcmp
  (%v5, bb2(), bb3()) -> ctl : brif
bb2:
  (%v3, %v4)          -> %v6 : fadd
  (%v4, %v2)          -> %v7 : fadd
  (bb1(%v6, %v7))     -> ctl : br
bb3:
  (%v3)               -> ctl : ret
}
```

Word run (VBF output, block 0, function uid 0; block labels are comments, not words):

```text
0x04_002000_00000000   # unit: ts, forward to VBF
0x84_3A2000_00000000   # exported function @e0
0x20_C00001_FFFFFFFE   # $start container 1
                       # bb0
0x20_03E040_00000128   # zero                         -> %v1
0x20_02E040_60004000   #   f64
0x20_03E040_0000006C   # fconst                       -> %v2
0x20_03E040_60004000   #   f64
0x20_03E040_00000000   #   bits, low
0x20_02E040_3FF00000   #   bits, high
0x20_03E040_00010049   # br
0x20_03E040_00000001   #   bb1
0x20_03E040_00000002   #   2 arguments
0x20_03E040_00000001
0x20_02E040_00000002
                       # bb1(%v3, %v4)
0x20_03EA40_00010014   # fcmp ole                     -> %v5
0x20_03EA40_60004000
0x20_03EA40_00000004
0x20_02EA40_00000000
0x20_03E040_01080002   # brif (mirror)
0x20_03E040_00000005
0x20_03E040_00000002   #   bb2, 0 arguments
0x20_03E040_00000000
0x20_03E040_00000003   #   bb3, 0 arguments
0x20_02E040_00000000
                       # bb2
0x20_03EA40_00000000   # fadd                         -> %v6
0x20_03EA40_60004000
0x20_03EA40_00000003
0x20_02EA40_00000004
0x20_03EA40_00000000   # fadd                         -> %v7
0x20_03EA40_60004000
0x20_03EA40_00000004
0x20_02EA40_00000002
0x20_03E040_00010049   # br bb1(%v6, %v7)
0x20_03E040_00000001
0x20_03E040_00000002
0x20_03E040_00000006
0x20_02E040_00000007
                       # bb3
0x20_03E040_0001004D   # ret
0x20_02E040_00000003
0x20_C00001_FFFFFFFF   # $end container 1
```

The same function in the managed profile gets this body as its specialised path behind an entry test that the argument is a number (file 6 Section 6.4); the generic path calls `frt_js_compare` and `frt_js_add`.

# 9.2 JavaScript, managed profile: a closure that increments a captured variable

```js
function makeCounter(start) { let n = start; return () => ++n; }
const c = makeCounter(40);
console.log(c(), c());
```

Real: `41 42`.

The arrow function, with `n` in an environment record:

```text
# %t0 = ptr realm  %t1 = ptr fnobj  %t2 = i64  %t3 = ptr<i64,2>  %t4 = i32
# struct fnobj { ptr code; ptr<env,2> env; ... }   struct env { i64 n }
fn @e1 {
bb0(%v0: %t0, %v1: %t1, %v2: %t2, %v3: %t3, %v4: %t4, %v5: %t2):
  (%v1, #1)          -> %v6 : gep.field.p
  (%v6)              -> %v7 : load.n          # environment
  (%v7, #0)          -> %v8 : gep.field.p
  (%v8)              -> %v9 : load.n          # n
  (@e2, [%v0, %v9])  -> %v10 : call           # frt_js_increment
  (%v10, %v8)        -> - : store.n
  (%v10)             -> ctl : ret
}
```

No shadow frame is needed: the only references live across the call are reachable from the function object, which the caller keeps rooted, and the collector does not move bodies.

```text
0x04_001C00_00000001   # unit: js, forward to VBF, function uid 1
0x84_381C00_00000001   # local function @e1
0x83_CA1F18_80000000   # runtime import, FRIT row 0: frt_js_increment (proposed rt_id 0x0100), entity 2
0x20_C00002_FFFFFFFE   # $start container 2
0x20_030040_010700AD   # gep.field.p                  -> %v6
0x20_030040_00000001
0x20_020040_00000001
0x20_030040_010700AA   # load.n                       -> %v7
0x20_020040_00000006
0x20_030040_010700AD   # gep.field.p                  -> %v8
0x20_030040_00000007
0x20_020040_00000000
0x20_030040_010700AA   # load.n                       -> %v9
0x20_020040_00000008
0x20_03E040_0001009B   # call                         -> %v10
0x20_03E040_00000002   #   entity 2
0x20_03E040_00000002   #   2 arguments
0x20_03E040_00000000
0x20_02E040_00000009
0x20_030040_010700AB   # store.n
0x20_030040_0000000A
0x20_020040_00000008
0x20_03E040_0001004D   # ret
0x20_02E040_0000000A
0x20_C00002_FFFFFFFF   # $end container 2
```

# 9.3 `try` and `catch`

```js
function g() { try { return f() } catch (e) { return e } }
```

Real with `f` throwing `7`: `g()` returns `7`. Shown with a specialised, argument-free `f` of type `fn() -> i64`.

```text
fn @e0 {
bb0:
  (@e1, [], bb1(), bb2()) -> ctl : invoke
bb1(%v0: %t2):                      # result of the call
  (%v0)          -> ctl : ret
bb2(%v1: %t0):                      # exception record pointer
  (@e2, [%v1])   -> %v2 : call      # frt_js_exc_value
  (%v2)          -> ctl : ret
}
```

```text
0x20_03E040_01070006   # invoke (mirror)
0x20_03E040_00000001   #   entity 1 = f
0x20_03E040_00000000   #   no arguments
0x20_03E040_00000001   #   normal edge bb1, no written arguments
0x20_03E040_00000000
0x20_03E040_00000002   #   unwind edge bb2
0x20_02E040_00000000
0x20_03E040_0001004D   # bb1: ret %v0
0x20_02E040_00000000
0x20_03E040_0001009B   # bb2: call                    -> %v2
0x20_03E040_00000002   #   entity 2 = frt_js_exc_value (proposed rt_id 0x0101)
0x20_03E040_00000001
0x20_02E040_00000001
0x20_03E040_0001004D   # ret %v2
0x20_02E040_00000002
```

# 9.4 Generator

```js
function* g() { const x = yield 1; yield x * 2; }
```

Real: `next().value, next(21).value, next().done` give `1 42 true`.

Resume function (file 4 Section 4.7), result `struct { i64 value; i32 done }`:

```text
bb0(%v0: ptr realm, %v1: ptr frame, %v2: i64, %v3: i32):    # sent, mode
  (%v1, #0) -> %v4 : gep.field.p
  (%v4)     -> %v5 : load.n                      # state
  (%v5, bb9(), #3, #0, bb1(), #1, bb2(), #2, bb3()) -> ctl : switch
bb1:  # start: store state 1, return (box 1, 0)
bb2:  # after first yield: x = sent; compute x * 2 via frt_js_arith; state 2; return (v, 0)
bb3:  # after second yield: state 3; return (undefined, 1)
bb9:  # finished: return (undefined, 1)
```

Words of the dispatch:

```text
0x20_03E040_00010026   # switch
0x20_03E040_00000005   #   selector
0x20_03E040_00000009   #   default bb9, no arguments
0x20_03E040_00000000
0x20_03E040_00000003   #   3 cases
0x20_03E040_00000000   #   case 0 -> bb1
0x20_03E040_00000001
0x20_03E040_00000000
0x20_03E040_00000001   #   case 1 -> bb2
0x20_03E040_00000002
0x20_03E040_00000000
0x20_03E040_00000002   #   case 2 -> bb3
0x20_03E040_00000003
0x20_02E040_00000000
```

The `mode` tests (`return`, `throw`) precede each continuation body and are omitted from the listing.

# 9.5 Refusal

```js
const f = new Function("return 1");
```

Result: no module; diagnostics `ERR_TRANSLATE_LOWERING_FORBIDDEN` with `ERR_JSL_DYNAMIC_CODE`, whose error words are `0x00_000001_000003FB` and `0x00_000001_00000640`.
