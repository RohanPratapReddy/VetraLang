# 7. WORKED EXAMPLES

- **NOTE**: Status **DESIGN**. Listings and words are **derived by hand**; no tool produced or verified them. Outputs marked **real** come from `go1.26.8`. Words follow the word-format file; sub-domain `0x0106` and the extension-word rule are proposals.

# 7.1 Summing a slice

```go
func sum(xs []int64) int64 {
	var s int64
	for _, x := range xs {
		s += x
	}
	return s
}
```

Real: `sum([]int64{1, 2, 3})` prints `6`.

```text
type %t0 = i64
type %t1 = ptr<%t0, 2>
type %t2 = fn(%t1, %t0, %t0) -> %t0      # data, len, cap (scalarised slice)

fn @e0 {
bb0(%v0: %t1, %v1: %t0, %v2: %t0):
  (%t0)                       -> %v3 : zero
  (bb1(%v3, %v3))             -> ctl : br
bb1(%v4: %t0, %v5: %t0):                       # s, i
  (%v5, %v1, bb2(), bb3())    -> ctl : brcmp.slt
bb2:
  (%v0, %v5)                  -> %v6 : gep.elem.pu
  (%v6)                       -> %v7 : load.n
  (%v4, %v7)                  -> %v8 : add.wrap
  (%v5, #1)                   -> %v9 : add.i
  (bb1(%v8, %v9))             -> ctl : br
bb3:
  (%v4)                       -> ctl : ret
}
```

The index needs no check: it is proven below the length. The call-free loop gets a poll (`frt.poll`) in a preemptible build; it is omitted here.

```text
0x04_001800_00000000   # unit: go, forward to VBF
0x84_381800_00000000   # function @e0
0x20_C00001_FFFFFFFE   # $start container 1
0x20_03E040_00000128   # zero                      -> %v3
0x20_02E040_40004000   #   i64
0x20_03E040_00010049   # br bb1(%v3, %v3)
0x20_03E040_00000001
0x20_03E040_00000002
0x20_03E040_00000003
0x20_02E040_00000003
0x20_03E040_010600EE   # brcmp.slt (mirror)
0x20_03E040_00000005
0x20_03E040_00000001
0x20_03E040_00000002   #   bb2, 0 arguments
0x20_03E040_00000000
0x20_03E040_00000003   #   bb3, 0 arguments
0x20_02E040_00000000
0x20_030040_010600AF   # gep.elem.pu               -> %v6
0x20_030040_00000000
0x20_020040_00000005
0x20_030040_010600AA   # load.n                    -> %v7
0x20_020040_00000006
0x20_03E040_00000074   # add.wrap ($add_wrap)      -> %v8
0x20_03E040_00000004
0x20_02E040_00000007
0x20_03E040_010600C3   # add.i                     -> %v9
0x20_03E040_00000005
0x20_03E040_00000001   #   immediate 1, low
0x20_02E040_00000000   #   high
0x20_03E040_00010049   # br bb1(%v8, %v9)
0x20_03E040_00000001
0x20_03E040_00000002
0x20_03E040_00000008
0x20_02E040_00000009
0x20_03E040_0001004D   # ret %v4
0x20_02E040_00000004
0x20_C00001_FFFFFFFF   # $end container 1
```

# 7.2 `defer` with `recover`

```go
func safeDiv(a, b int) (q int, err error) {
	defer func() {
		if r := recover(); r != nil {
			err = errors.New(fmt.Sprint(r))
		}
	}()
	return a / b, nil
}
```

Real: `fmt.Println(safeDiv(1, 0))` prints `0 runtime error: integer divide by zero`.

Shape (open-coded defer, results in cells `q`, `err`; `@d` the deferred closure body):

```text
bb0(a, b):   cells zeroed; build closure over err
             brcmp.eq.i b, 0 -> bbZ, bbN
bbZ:         invoke frt_go_panic_runtime(DIVIDE) -> normal bbU, unwind bbP(%p)
bbU:         unreachable
bbN:         brcmp.eq.i b, -1 -> bbM, bbD
bbM:         q = neg.wrap a ; br bbX
bbD:         q = sdiv a, b ; br bbX
bbX:         call @d ; ret (load q, load err)
bbP(%p):     frt_go_recover scope opened on %p ; call @d
             recovered? -> ret (load q, load err)  :  resume %p
```

Here `frt_go_panic_runtime` returns the record and `resume`s inside the runtime; since it is reached by `invoke`, the unwind edge is the only one taken. Words of the first call and of the final `resume`:

```text
0x20_03E040_01060006   # invoke (mirror)
0x20_03E040_00000001   #   entity 1 = frt_go_panic_runtime (proposed rt_id 0x0107)
0x20_03E040_00000001   #   1 argument
0x20_03E040_00000002   #   %v2 = kind
0x20_03E040_00000003   #   normal edge bbU
0x20_03E040_00000000
0x20_03E040_00000004   #   unwind edge bbP
0x20_02E040_00000000
...
0x20_03E040_01060008   # resume (mirror)
0x20_02E040_00000009   #   the panic record value
```

(`%v` numbers in this fragment are illustrative.)

# 7.3 Channel pipeline

```go
ch := make(chan int)
done := make(chan struct{})
go func() {
	for v := range ch {
		fmt.Println("got", v)
	}
	close(done)
}()
ch <- 1
ch <- 2
close(ch)
<-done
```

Real: `got 1`, `got 2`.

Interim form: `call frt_go_chan_make` twice, closure record, `call frt_go_go`, `call frt_go_chan_send` twice (each may park), `call frt_go_chan_close`, `call frt_go_chan_recv`. The goroutine body is a loop on `frt_go_chan_recv` with a `brif` on the comma-ok result. The send, as words:

```text
0x20_13E040_0001009B   # call, async class
0x20_13E040_00000004   #   entity 4 = frt_go_chan_send (proposed rt_id 0x0104)
0x20_13E040_00000002   #   2 arguments
0x20_13E040_00000000   #   channel
0x20_12E040_00000003   #   pointer to the value
```

# 7.4 Closures per iteration, method values, nil in interface

```go
for i := range 3 { fs = append(fs, func() int { return i }) }
s := S{1}; f := s.Get; s.Inc(); fmt.Println(f(), s.Get(), nilIface())
```

Real: the closures return `0 1 2`; the second line prints `1 2 false`. Lowering: a fresh cell for `i` each iteration; `f` is a closure record holding a **copy** of `s`; `nilIface` returns an interface with a non-null descriptor and a null data word.

# 7.5 Refusal

A file with `import "C"` produces no module: `ERR_TRANSLATE_LOWERING_UNSUPPORTED` with `ERR_GOL_CGO`, words `0x00_000001_000003FA` and `0x00_000001_000006A6`.
