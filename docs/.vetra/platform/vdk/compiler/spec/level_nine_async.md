# Language level 9: async functions and await (features `F9.01` asyncfn, `F9.02` await)

Source: `docs/conventions/conditional,control-and-loops.md` (`$async`, `$await`), `state-machines.md`, `docs/std/core/std-concurrency-library.md`, `std-routines-library.md`, `docs/engines/execution-engine.md` (task and routine model). This file states only what the bootstrap compiler implements; everything else is in the follow-up list at the end.

Level and features: `--lang 9` or `$lang: 9;`; `--feat F9.01,F9.02` (names `asyncfn await`, bits 53 and 54). `$async` and `$await` are keywords only at level 9 with their feature on (else unknown `$`-keywords); the generated `poll` and `take` are overloads by their first parameter, so the overload feature of level 2 must be on (`--lang 9` turns on every feature).

## 1. Async functions (`F9.01`, lowered by the part `async_expander` before the trait and generic expanders)

| Rule | Statement |
| :--- | :--- |
| `async.decl` | `$async $fn:"f"(Type p, ...) -> R { body }` at the top level; `-> R` may be absent or `void` (no result). Not generic, not nested in a function (`async.syntax`, `async.place`). |
| `async.lower` | The declaration is replaced, in place and in this order, by: the struct `async__f`, the constructor `f(params) -> async__f`, the resume function `poll(&async__f) -> int64` and, for a result, `take(&async__f) -> R`. Calling `f(args)` builds the future (state 0, parameters stored) and runs nothing. |
| `async.struct` | `async__f { int64 async_state; R async_value; <parameters>; <locals>; <child futures> }`: state tag `-1` is finished; the result field exists for a non void result; the parameters in order, then every `$var: Type name` of the body in source order (all of them, at any depth), then one `async__g async_child__N` per await of a call of `g`. Saved names are reached as `async_self.name` everywhere in the body; two saved names with one name, and `$var: name <- e` without a type, are `async.local`. |
| `async.poll` | The Future protocol: `poll(&F) -> int64` returns `0` pending or `1` ready; `take(&F) -> R` reads the result of a ready future. Polling a finished future returns `1` again. `poll` is a dispatch loop `$while (1)` over blocks `$if (async_self.async_state == N) {...}`; a block ends with `async_self.async_state <- M; $continue;` or returns. Blocks are numbered in creation order, 0 is the entry. |
| `async.control` | A statement without an await is copied (`$ret e;` stores the result, sets state `-1` and returns 1; `$break` and `$continue` that belong to a lowered loop set its state). `$while`, `$loop` and `$if`/`$else` (chains included) that contain an await become blocks (header, body, exit; branches and a join); `$for`, `$switch` and `$match` with an await inside are `async.place`. |

## 2. Await (`F9.02`)

| Rule | Statement |
| :--- | :--- |
| `await.forms` | Only at statement level inside an async body: `$await x;`, `$var: T v <- $await x;`, `v <- $await x;`, `$ret $await x;`. Anywhere else `async.place`. |
| `await.operand` | `x` is a call `g(args)` of an async function of the program (a child future `async_child__N` is built in the current block, the next block polls it) or a saved local of a future type (polled in place). Else `async.target`. |
| `await.step` | The state of the await is the next block: `$if (poll(&child) == 0) { $ret 0; }` then, for a value, `v <- take(&child);`. A pending child keeps the state, so the next poll of the parent polls the child again. |
| `await.library` | A future type is any struct with `poll(&F) -> int64` (and `take` for a value). `spawn` and `join` are ordinary generic library functions over that protocol (the layer `ladder_async` carries `block_on` and `join_two`); the compiler has no scheduler, reactor or waker. |

## 3. Diagnostics

Tag `ERR_BOOT_001`; rows in `ladder_messages_k.table`: `async.syntax async.place async.target async.local async.limit`. Limits: 256 async functions, 128 saved names, 128 child futures per function, 32 nested lowered loops. Errors of the lowered program are the messages of the earlier levels.

## 4. Code

No byte template: the lowering is generated as text and scanned by the lexer, so the result is the program that a person would write by hand; the layer proves it with a twin program (identical bytes). A program without `$async` and `$await` is not touched at `--lang 9`.

## 5. Not built (follow-up)

Async traits and trait objects, async closures, cancellation (`CancelToken`, drop of a pending future), generic async functions, `$await` inside expressions and inside `$for`, `$switch`, `$match`, async blocks, `$select`, `$handle[T]` and `$spawn` as keywords, a scheduler, reactor or wakers, locals without a type, one name for two locals in different scopes, a check for borrows across an await, recursion through boxed futures.
