# 6. Exceptions, unwinding, `setjmp`/`longjmp`, coroutines

## 6.1 Exception model

Inside one translated block exceptions use VBF unwinding (feature `EH`): `invoke`, `invoke.ind`, pad blocks with one pointer parameter, `exc.class`, `resume`. Unwinding tables are not stored; the back end derives them. **No unwind crosses a block boundary** (translational-engine 23.1 and 26.2). The engine matrix of Section 23.5 lists C++ exceptions at L1 and Section 26.2.1 at L2; this set uses **L2**, because allocation, matching and capture need runtime support.

| Construct | Lowering |
| :--- | :--- |
| `throw expr` | allocate the exception object (support function), construct into it under an unwind edge that frees it, then raise it. The raise entry point **does not exist** in the `frt_cpp` table (proposal CCL-P01) |
| `throw;` | raise the current exception of the innermost active handler (support function, CCL-P01) |
| call inside a `try` or with live cleanups | `invoke` |
| call that cannot throw (`noexcept` callee, C function, runtime COMPUTE import) | `call` |
| `try` / `catch` | one pad per distinct cleanup state: `c = exc.class(e)`; `switch c` over the closed class ids of every translated class that the handler type matches (the handler class and all its derived classes), in source order of handlers; `catch (...)` is the default edge; no match runs outer cleanups and `resume e` |
| catch by value, by reference | copy-construct from, or bind to, the object adjusted to the handler type; begin and end of the handler are support calls (CCL-P01) |
| exception object lifetime | released when the last handler and the last `std::exception_ptr` are gone |
| destructors during unwinding | cleanup blocks; a destructor that throws during unwinding: `terminate` |
| `noexcept` function | every potentially throwing call is an `invoke` whose pad traps (`terminate`) |
| function-try-blocks, constructor cleanup | pads that destroy constructed subobjects and rethrow |
| dynamic exception specifications (`throw(T)`, removed in C++17) | `throw()` is `noexcept`; other forms refused |
| `std::exception_ptr`, `current_exception`, `rethrow_exception`, nested exceptions | extended: opaque handles with support functions (CCL-P01) |

`terminate` handlers set by the program run, then the program traps (reason `unreachable` until an abort reason exists).

Words: `invoke` `0x20_030000_01020006`, `invoke.ind` `..._01020007`, `resume` `..._01020008` (proposed mirrors), `exc.class` `0x20_030040_010201F3`, `$switch` `0x20_030000_00010026`. The support functions are `0x83` import words.

## 6.2 Matching rules

`exc.class` answers a closed class id: `FTYP` `fclass` index plus one, 0 unknown. Matching is therefore a table known at translation. Throwing non-class types (`throw 42`) needs ids for scalar types, which `fclass` rows do not describe: the lowering declares a synthetic `fclass` per thrown scalar or pointer type (a default; OQ-CCL-10). Pointer-conversion matching (`catch (Base*)`) lists the pointer types of derived classes the same way. An exception of unknown id matches only `catch (...)`.

## 6.3 The boundary

At the edge of a block an escaping exception is caught by a generated pad, captured with `frt_cpp_exception_capture` and returned as `Err(ForeignError::Cpp{type_name, what})`. Into a block, a Vetra error becomes a C++ exception only if the request declares the mapping. Through a hand-written `$extern "C++" unwind` import the convention's `ForeignException` applies ([`error-handling-and-diagnostics.md`](../../../../conventions/error-handling-and-diagnostics.md)). An exception thrown through foreign frames that were not translated (a callback invoked by a C library) is refused at translation when visible; at run time it ends in `terminate`.

Traps are not exceptions: `catch (...)` does not catch a VBF trap.

## 6.4 `setjmp` and `longjmp`

VBF has no operation that re-enters a returned-through point, and the engine documents refuse both (26.1.1; the standard library marks `setjmp` NOT BRIDGED; the error convention says they are not provided).

| Level | Treatment |
| :--- | :--- |
| L0 to L2 | refused: `ERR_TRANSLATE_LOWERING_FORBIDDEN`, with the call site |
| L3 | possible only inside a sealed payload that both sets and jumps within itself |
| future rewrite (proposal CCL-P16, not accepted) | when the `jmp_buf` never escapes the unit, every function between `setjmp` and `longjmp` is translated, and the `setjmp` result is used in a conforming way: `longjmp` becomes a raise of a private exception, `setjmp` becomes an `invoke` region that re-enters the continuation with the value. Cleanups would run, which differs from C; so the rewrite also requires that no frame between has cleanups |

Programs that need it today must be restructured. `sigsetjmp`, resuming signal handlers and `ucontext` are refused likewise.

## 6.5 Coroutines (C++20)

The lowering performs the coroutine transformation on the provider's coroutine body.

| Element | Form |
| :--- | :--- |
| frame | struct: resume function address, destroy function address, promise, parameter copies, suspension index, every local live across a suspension |
| allocation | the promise's `operator new`, else `frt_cpp_coro_frame` (ASYNC, `$vmem` arena slab); elision is not performed |
| ramp | allocates, copies parameters, builds the promise, calls `get_return_object`, runs to the first suspension |
| resume function | `switch` on the suspension index, with the live values reloaded from the frame |
| `co_await` | `await_ready`; if false, store index, call `await_suspend`; a `bool` result may continue; a handle result is resumed by `tailcall.ind` (symmetric transfer without stack growth) |
| `co_yield`, `co_return` | the promise calls, then suspension or final suspension |
| destroy | a second `switch` that runs the cleanups of the suspended point and frees the frame |
| exceptions | the body is wrapped; `unhandled_exception` is called in the pad |
| `std::coroutine_handle` | pointer to the frame |
| resume after final suspension, double destroy | undefined in the source: trap through the index check |

Mapping to Vetra async: a coroutine is **not** converted into `async.spawn` or a routine. It keeps C++ semantics (resume runs on the caller's thread). Exposing a C++ awaitable to Vetra is a boundary adapter that completes a `$handle`; translational-engine 23 and the queued owner direction require that async meaning be preserved on both sides. `std::generator` (C++23) is the same transformation.
