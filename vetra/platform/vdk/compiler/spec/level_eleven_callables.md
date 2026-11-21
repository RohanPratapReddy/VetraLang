# Language level 11: callable values and object and class references (features `F11.01` callables, `F11.02` objrefs)

Source: `docs/conventions/struct,classes-and-functions.md` sections 30.3 to 30.6 (`$callable`, `$obj`, `$ins`, containers of them). This file states only what the bootstrap compiler implements; everything else is in the follow-up list at the end.

Level and features: `--lang 11` or `$lang: 11;`; `--feat F11.01,F11.02` (names `callables objrefs`, bits 56 and 57). The words `$callable` (feature `callables`) and `$obj`, `$ins` (feature `objrefs`) are lexed only at level 11 with their feature on (token kind `CB_WORD`); with the feature off they stay unknown `$`-keywords. The pass `cb_run` (part `callable_expander`) runs before the machine, async, trait and generic expanders and does nothing for a program that holds none of the words.

## 1. Callable values (`F11.01`)

A callable is a value that stands for a function and is called with the ordinary call syntax. The L1 backend already has the function address (`&name`, `mov rax, imm64` with a code fix-up) and the indirect call (`mov r11, rax` ... `call r11`, level 1 feature `functionpointers`); this level adds the spelling and the signature rules and lowers to them.

| Rule | Statement |
| :--- | :--- |
| `callable.type` | `$callable[(T, ...) -> R] f` in a parameter, local, field or array element type is the function pointer type `$fn(T, ...) -> R`; the result is mandatory. A bare `$callable f` takes its signature from the calls `f(...)` in the enclosing function: every argument and the result are `float64`, the argument count is the count of the calls; without a call, or without a name after the word (an array element), the default `$fn(float64) -> float64`. |
| `callable.signature` | Calls of one callable name with different argument counts in one function are an error at the second call (`E2112`, message `callable.signature`). |
| `callable.bind` | The name of a function of the unit that is used as a value inside a function body (no call, no field access, no `&`, no assignment target) becomes its address: `$var: $callable[(int64) -> int64] g <- inc;` is `g <- &inc`. A value of another signature is the type error of level 1 (`E2107` is that error). |
| `callable.call` | `f(x)`, `tbl[i](x)` and `s.f(x)` are the indirect calls of level 1; the evaluation order is the one of `OC-10` (arguments, then the callee). |
| `callable.compare` | A callable name next to `==`, `!=`, `<`, `<=`, `>`, `>=` is an error (`E2108`, message `callable.compare`). |

## 2. Object and class references (`F11.02`)

| Rule | Statement |
| :--- | :--- |
| `obj.type` | `$obj Account acct` and `$obj::"Account" acct` (a type followed by a name, `:` of an array length or `]`) is the pointer `&Account acct`; the name must be a `$struct` of the unit (`objref.struct`). |
| `obj.value` | `$obj name` and `$obj::"name"` in an expression is `&name`, the address of the object. |
| `ins.type` | `$ins Account kind`, `$ins::"Account" kind` and, in a parameter list, struct body or after `$var:`, `$ins kind` is `ptr kind`; the class of the two long forms must be a `$struct` of the unit (the closed table, `insref.table`). |
| `ins.value` | `$ins Account` and `$ins::"Account"` in an expression is `ins__Account`, the address of one 8 byte data block per class that the pass appends to the unit as `$buf[uint8:8] ins__Account;`; equal classes give equal addresses, so `==` on two class references is the identity of the descriptor. A name that is not a struct of the unit is `insref.table` (`E2111`). |
| `names` | The quoted forms accept names made of identifier bytes only (`objref.syntax` otherwise); resolution is at compile time and never from a runtime string. |

## 3. Diagnostics

Tag `ERR_BOOT_001`; rows in `ladder_messages_m.table`: `callable.syntax callable.signature callable.compare objref.syntax objref.struct insref.table`. Limits: 2,048 function names, 1,024 struct names, 256 class references, 128 callable names per function, 16 arguments of an inferred signature. A program that makes the lowered text wrong gets the messages of the earlier levels.

## 4. Code

No byte template: the lowering is token text (`ay_text`), scanned by the lexer, so the result is the program a person would write by hand (function pointers, `&name`, `ptr`, `&Struct`, a `$buf`). A program without the words is not touched at `--lang 11`.

## 5. Not built (follow-up)

Lambdas and closures bound to a callable, bound methods, FSM, pipeline and process outputs as callables (thunk adapters), signature inference from the receiving parameter of a callee, a check that a bound function has the declared signature before the type check, `$ins` as a constant descriptor with content (the block is writable zero data), `is` and subclass tests, ownership and borrow checks of `$obj` (`E2109`, `E2110` are not enforced), non-identifier object names, `Container[$callable]` generic spelling (the generic argument is rewritten but generics of level 7 are not taught the pointer type), `$callable` as a container key (`E2108` is only the compare check), object references through `$stmac` and `$pl`.
