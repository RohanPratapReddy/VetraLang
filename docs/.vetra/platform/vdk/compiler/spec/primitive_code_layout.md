# The output of the primitive compiler: file layout, frames, calling convention and code templates

This document states, byte for byte, what the primitive compiler (`platform/vdk/seed`) writes for a program of the language described in `primitive_language.md`. A compiler that replaces it (`bootstrap_compiler_contract.md`) must produce identical files for every accepted program, so every rule here is a requirement on the replacement unless the contract says otherwise.

Every rule names the routine that implements it (`file.inc:label` under `vetra/platform/vdk/seed/src/`) and tests that pin it (`layer/name` means `vetra/tests/platform/vdk/seed/<layer>/<name>.*`). The machine-readable counterpart of section 5 and section 6 is `platform/vdk/compiler/spec/primitive_templates.table` (the bytes of one micro-program per construct, generated from the compiler itself), and the counterpart of the diagnostics is `platform/vdk/compiler/spec/primitive_messages.table`.

Rules marked **(probe)** were re-confirmed while writing this document by compiling a program with a release or debug build (`sh platform/vdk/seed/build.sh debug <outdir>` for `--dump-code`) and decoding the bytes with `objdump -D -b binary -mi386:x86-64 -M intel`.

The test suite (`sh tests/platform/vdk/seed/run.sh`, 14 layers) was green on the tree this document describes. The layers used as evidence here: `codegen` (byte goldens of the code after the prelude), `disasm` (the same bytes decoded by an independent disassembler, and the program run), `bytes` (every emitter routine against bytes computed with GNU `as`), `end_to_end` (programs run), `selfhost/elfhdr` (a program that writes the header), `determinism`, `limits`.

## 1. The output file

The output is a static Linux x86-64 ELF64 executable of type `ET_EXEC`. It has two program headers, no section headers, no symbols, no dynamic section, no build id, and nothing that depends on time, path or environment.

### 1.1 Header (176 bytes, offsets in the file)

| Offset | Size | Field | Value |
| -: | -: | :--- | :--- |
| 0 | 16 | `e_ident` | `7F 45 4C 46`, class 2 (64-bit), data 1 (little endian), version 1, OS/ABI 0, 8 zero bytes |
| 16 | 2 | `e_type` | 2 (`ET_EXEC`) |
| 18 | 2 | `e_machine` | 0x3E (x86-64) |
| 20 | 4 | `e_version` | 1 |
| 24 | 8 | `e_entry` | `0x4000B0` (image base + 176) |
| 32 | 8 | `e_phoff` | 64 |
| 40 | 8 | `e_shoff` | 0 |
| 48 | 4 | `e_flags` | 0 |
| 52 | 2 | `e_ehsize` | 64 |
| 54 | 2 | `e_phentsize` | 56 |
| 56 | 2 | `e_phnum` | 2 |
| 58 | 2 | `e_shentsize` | 64 |
| 60 | 2 | `e_shnum` | 0 |
| 62 | 2 | `e_shstrndx` | 0 |
| 64 | 4 | phdr 0 `p_type` | 1 (`PT_LOAD`) |
| 68 | 4 | phdr 0 `p_flags` | 5 (read, execute) |
| 72 | 8 | phdr 0 `p_offset` | 0 |
| 80 | 8 | phdr 0 `p_vaddr` | `0x400000` |
| 88 | 8 | phdr 0 `p_paddr` | `0x400000` |
| **96** | 8 | phdr 0 `p_filesz` | **F** (below) |
| **104** | 8 | phdr 0 `p_memsz` | **F** |
| 112 | 8 | phdr 0 `p_align` | `0x1000` |
| 120 | 4 | phdr 1 `p_type` | 1 |
| 124 | 4 | phdr 1 `p_flags` | 6 (read, write) |
| **128** | 8 | phdr 1 `p_offset` | **F** |
| **136** | 8 | phdr 1 `p_vaddr` | **B** (below) |
| **144** | 8 | phdr 1 `p_paddr` | **B** |
| 152 | 8 | phdr 1 `p_filesz` | 0 |
| **160** | 8 | phdr 1 `p_memsz` | **M** (below) |
| 168 | 8 | phdr 1 `p_align` | `0x1000` |

The bold fields are the only ones that depend on the program. Rule `lay.elf.header`: **(probe)** header of a compiled program decoded with `readelf -h -l`; routine `elf_writer.inc:prim_elf_write` (template `.Lelf_hdr_tmpl`); evidence `selfhost/elfhdr` (a Vetra-0 program that writes the same 176 bytes, compared with `elfhdr.exp`), `base/run` (`static.*` checks with `readelf`), `end_to_end/*` (every output is validated as an ELF64 executable and run).

### 1.2 File body and the three derived numbers

```text
file offset 0                 header (176 bytes)
file offset 176               code: the whole code buffer (section 2: prelude, then all functions)
                              zero padding up to R
file offset R                 read-only data: all string literals (section 8)
                              zero padding up to F
```

With `T` the code size in bytes, `D` the number of bytes of string data and `S` the total size of all `$buf` objects including alignment (the end of the last buffer, section 8):

| Quantity | Formula | Rule |
| :--- | :--- | :--- |
| R (offset and offset of the data from the image base) | `R = round_up(176 + T, 16)` | `lay.elf.rodata.offset` |
| F (size of the file and of segment 0) | `F = round_up(R + D, 16)` | `lay.elf.size` |
| B (virtual address of the writable segment; congruent to F modulo 0x1000, as the loader requires for `p_offset` = F) | `B = round_up(0x400000 + F, 0x1000) + (F mod 0x1000)` | `lay.elf.bss.vaddr` |
| M (size of the writable segment in memory) | `M = max(round_up(S, 16), 0x1000)` | `lay.elf.bss.memsz` |

* The second program header is always present, even for programs without `$buf` (`M` is at least 4096).
* Segment 0 holds header, code and data and is mapped at `0x400000` (read, execute); the data is therefore executable and its virtual address is `0x400000 + R + offset`. Segment 1 has `p_filesz` 0: it is zero-filled memory, so every `$buf` starts zeroed.
* The file is exactly `F` bytes long. Padding bytes are zero. A program with no strings has `D = 0`; then `F = R`.
* The virtual address of the first code byte is `0x4000B0`. A code offset `c` (as printed by `--dump-code`) has the address `0x4000B0 + c`.
* Output mode: opened `0600`, then `fchmod(0755)` if it is a regular file (`cli.output` in `primitive_language.md`).

Routine: `elf_writer.inc:prim_elf_layout` computes R, F and B; `prim_elf_write` patches the header and writes, in order: header, code, padding of `R - 176 - T` bytes, data, padding of `F - R - D` bytes. Padding writes use a 16-byte zero block (padding never exceeds 15 bytes). **(probe)** file size, `p_filesz`, `p_vaddr` and `p_memsz` of a program with strings and 5,000 bytes of buffers: `F = 0x130`, `B = 0x401130`, `M = 0x1390`. Evidence: `codegen/string_literal_address`, `codegen/buf_address`, `codegen/string_two_literals`, `end_to_end/mem_bss_zero`, `end_to_end/misc_big_buf`, `limits/buf`, `determinism/run`.

## 2. Code buffer: prelude and function order

The code is one contiguous byte string. Nothing is aligned or padded inside it.

```text
code offset 0    _start stub                24 bytes
code offset 24   rt_trap stub               69 bytes (36 bytes of code + 33 bytes of message)
code offset 93   first function (definition order), then the second function, ...
```

| Rule | Statement | Routine | Evidence |
| :--- | :--- | :--- | :--- |
| `lay.code.order` | After the 93-byte prelude every function is emitted in the order of its definition in the source, each starting at the next byte after the previous function's final `ret` (no alignment, no padding, no gap). Declarations that emit nothing (`$struct`, `$buf`) leave no trace in the code. Calls to functions are always rel32 (`E8`), so layout does not depend on distances. | `declarations.inc:.Ldecl_fn` | `codegen/call_forward`, `codegen/call_recursive`, `disasm/d_mutual_recursion`, `end_to_end/call_many_functions` |
| `lay.code.prelude` | The prelude is the fixed byte string below; only the 4 bytes of the `call main` displacement (offset 10) depend on the program. | `elf_writer.inc:prim_emit_runtime_prelude` | `codegen/run` (check `prelude` in `codegen/run`, constant `PRELUDE`) |

The prelude, as decoded (offsets are code offsets):

```text
  0: 48 8b 3c 24             mov rdi, [rsp]           ; argc
  4: 48 8d 74 24 08          lea rsi, [rsp+8]         ; argv
  9: e8 rel32                call main                ; patched when main is complete (fix-up LABEL_MAIN)
  e: 48 89 c7                mov rdi, rax             ; exit status = return value of main
 11: b8 e7 00 00 00          mov eax, 231             ; exit_group
 16: 0f 05                   syscall
 18: bf 02 00 00 00          mov edi, 2               ; rt_trap, offset 24: stderr
 1d: 48 8d 35 18 00 00 00    lea rsi, [rip+0x18]      ; the message at offset 60
 24: ba 21 00 00 00          mov edx, 33
 29: b8 01 00 00 00          mov eax, 1               ; write
 2e: 0f 05                   syscall
 30: bf 01 00 00 00          mov edi, 1
 35: b8 e7 00 00 00          mov eax, 231
 3a: 0f 05                   syscall
 3c: "vetra: runtime trap (arithmetic)\n"             ; 33 bytes, no NUL
```

The hexadecimal of the 93 bytes is `488b3c24488d742408e8NN000000` followed by `4889c7b8e70000000f05bf02000000488d3518000000ba21000000b8010000000f05bf01000000b8e70000000f0576657472613a2072756e74696d652074726170202861726974686d65746963290a`, with `NN000000` the rel32 of the call (`4f000000` when `main` is the first function). **(probe)** decoded with `objdump`.

The `rt_trap` entry is at code offset 24; every `//` and `%` template jumps to it (section 5.3.1). `_start` is entered with a 16-byte aligned stack; the `call` pushes the return address, so every function is entered with `rsp ≡ 8 (mod 16)`.

## 3. Frames, slots and function bodies

### 3.1 Frame layout

| Rule | Statement | Routine | Evidence |
| :--- | :--- | :--- | :--- |
| `lay.frame.slots` | Every parameter and local is one 8-byte slot. Parameter `i` is slot `i` (0..5); locals follow in declaration order, one slot per `$var` statement, numbered by a running counter that is reset at the start of each function. A slot is never reused: the locals of a closed block keep their slots. Slot `s` is at `[rbp - 8*(1+s)]`. | `statements.inc:.Lstmt_var`, `declarations.inc:.Ldecl_fn` | `codegen/block_scope_slots_not_reused`, `codegen/six_params_spill`, `codegen/frame_nine_slots_rounds_to_eighty` |
| `lay.frame.size` | The frame size is `round_up(8 * slot_count, 16)`, written into the `imm32` of the prologue's `sub rsp, imm32` when the function body is complete (a function with no slots has `sub rsp, 0`; the instruction is never omitted or shortened). | `emitter.inc:prim_frame_patch` | `codegen/frame_nine_slots_rounds_to_eighty`, `codegen/call_no_args` |
| `lay.frame.disp` | Slot accesses use `disp8` for slots 0..15 (displacements -8..-128) and `disp32` from slot 16. The field displacements of struct accesses use `disp8` for offsets 0..120 (field index 0..15) and `disp32` from index 16. These are the only value-dependent encoding choices in the compiler. | `emitter.inc:.Lem_rbp_op`, `emitter.inc:.Lem_field_op` | `codegen/slots_seventeen_disp_thirty_two`, `codegen/struct_field_disp_thirty_two`, `end_to_end/struct_fields_twenty`, `end_to_end/struct_fields_forty`, `limits/locals` |
| `lay.frame.nozero` | The frame is not cleared; every local is initialized by its `$var` statement. | — | `codegen/local_var_assign` |

### 3.2 Prologue, parameter spill, epilogue

```text
55                          push rbp
48 89 E5                    mov rbp, rsp
48 81 EC imm32              sub rsp, <frame size>                 ; imm32 patched at the end of the function
                            ; for each parameter i = 0 .. n-1, in order:
48 89 7D d8 | 48 89 75 d8 | 48 89 55 d8 | 48 89 4D d8 | 4C 89 45 d8 | 4C 89 4D d8     ; mov [rbp-8*(1+i)], rdi|rsi|rdx|rcx|r8|r9
                            ; disp8 d8 = -8*(1+i); from slot 16 on the ModRM byte is 0x85|reg<<3 and the displacement is a 32-bit value
                            ; for a uint8 or bool parameter, immediately after its spill:
48 8B 45 d8                 mov rax, [rbp-8*(1+i)]
0F B6 C0                    movzx eax, al              ; uint8   |   48 85 C0 0F 95 C0 0F B6 C0 (test rax,rax; setne al; movzx eax,al) for bool
48 89 45 d8                 mov [rbp-8*(1+i)], rax
                            ; body
                            ; epilogue (the target of every $ret):
31 C0                       xor eax, eax               ; void functions only
C9                          leave
C3                          ret
```

| Rule | Statement | Routine | Evidence |
| :--- | :--- | :--- | :--- |
| `lay.fn.prologue` | The prologue is the 11 bytes `55 48 89 E5 48 81 EC imm32`. | `emitter.inc:prim_e_prologue` | `codegen/call_no_args` |
| `lay.fn.spill` | Parameters are spilled in index order directly after the prologue. For each parameter, immediately after its own spill: a `uint8` parameter is reloaded, `movzx`-ed and stored back; a `bool` parameter is reloaded, normalized to 0/1 and stored back; other types are not touched. **(probe)** | `declarations.inc:.Ldecl_fn_spill` | `codegen/six_params_spill`, `codegen/narrow_params_uint_eight_bool` |
| `lay.fn.epilogue` | There is exactly one epilogue per function, after the last statement: `leave; ret` (`C9 C3`) for a non-void function, `xor eax, eax; leave; ret` (`31 C0 C9 C3`) for a void function (void functions and `main` return 0). | `declarations.inc:.Ldecl_fn_close` | `codegen/void_fn_returns_zero`, `codegen/void_fn_ret_jumps_to_xor`, `codegen/ret_void_fn` |
| `lay.fn.ret` | `$ret expr;` evaluates `expr`, narrows it if the function's return type is `uint8` or `bool`, then emits `E9 rel32` to the epilogue. The jump is emitted even when the `$ret` is the last statement (so a function ending in `$ret` has `E9 00 00 00 00` immediately before the epilogue), and `$ret;` in a void function is just the jump. All jumps are resolved to the epilogue when the function is complete. | `statements.inc:.Lstmt_ret`, `declarations.inc:.Ldecl_fn_close` | `codegen/call_alignment_pad_odd`, `codegen/void_fn_ret_jumps_to_xor`, `disasm/d_early_returns` |
| `lay.fn.registers` | Generated code uses `rax` (accumulator), `rbx` (right operand), `rcx`, `rdx`, `rsi`, `rdi`, `r8`-`r10` (templates below) and `rbp`/`rsp`. It never names `r11`-`r15` (the `syscall` instruction itself clobbers `rcx` and `r11`), never saves `rbx`, and keeps nothing in registers across a call: all temporaries are on the stack. `rbx` is clobbered by every binary operator. | all templates | `end_to_end/call_recursive_expr` |

## 4. Calling convention and stack alignment

| Rule | Statement | Routine | Evidence |
| :--- | :--- | :--- | :--- |
| `lay.call.args` | A call to a user function evaluates the arguments left to right; after each argument `push rax` (`50`). When all arguments are evaluated the values are popped last argument first into `rdi, rsi, rdx, rcx, r8, r9` (argument 0 into `rdi`): for three arguments `5A 5E 5F` (`pop rdx; pop rsi; pop rdi`); the pops of 4, 5, 6 arguments use `59` (`pop rcx`), `41 58` (`pop r8`), `41 59` (`pop r9`). Zero arguments emit no pushes or pops. The result is in `rax`. | `expressions.inc:prim_parse_call_args`, `prim_pop_args` | `codegen/call_three_args`, `codegen/call_six_args`, `codegen/call_no_args`, `end_to_end/call_six_args` |
| `lay.call.sequence` | The call itself is `E8 rel32` (`.Lexpr_emit_call_to`); with a pending-temporary count that is odd it is `48 83 EC 08` (sub rsp, 8) before and `48 83 C4 08` (add rsp, 8) after the `E8`. | `expressions.inc:.Lexpr_emit_call_to` | `codegen/call_alignment_pad_odd`, `codegen/call_alignment_no_pad_even`, `disasm/d_call_in_expression_pad` |
| `lay.call.depth` | The compile-time temporary count (`push depth`) is zero at the start of each function. It is increased by one while the left operand of a binary operator waits on the stack (from its `push rax` until the combine), by one for each already evaluated argument of an enclosing call until that call's pops, and by one for the pointer operand waiting in `store_u8`/`store_i64`. When a call is emitted, the depth is that of the enclosing context (the call's own arguments have been popped). Alignment is therefore `rsp ≡ 0 (mod 16)` at every call. **(probe)** the low four bits of `addr_of` of the first parameter of the callee are 8 for calls at depths 0, 1, 2, 3 and inside an outer call's arguments. | `expressions.inc:.Lexpr_climb`, `.Lexpr_emit_call_to`, `prim_parse_call_args` | `codegen/call_alignment_pad_odd`, `codegen/call_alignment_no_pad_even`, `codegen/call_nested_in_args`, `disasm/d_call_in_expression_pad` |
| `lay.call.syscalls` | `$sys_*` forms use the same argument evaluation and pops (3 or 1 arguments) but never emit an alignment pad. | `intrinsics.inc:prim_parse_sys_call` | `codegen/sys_open` ... `codegen/sys_exit` |
| `lay.call.forward` | A call to a function that is already defined has its rel32 patched at once (`target - (site + 4)`); a call to a later function is recorded in the fix-up table and patched when that function's prologue is emitted (section 7). | `expressions.inc:.Lexpr_emit_call_to`, `declarations.inc:.Ldecl_fn_have` | `codegen/call_forward`, `end_to_end/call_many_forward` |
| `lay.call.return` | The result of a call is in `rax`; a void function leaves 0 in `rax`. A call used as an expression statement leaves the value in `rax` and nothing is popped. | `declarations.inc:.Ldecl_fn_close` | `codegen/expr_stmt_call` |

## 5. Expression templates

The result of every expression is left in `rax`. "Left", "right" are the code of the operands. Displacements `d8` denote the slot rule of `lay.frame.disp`.

### 5.1 Operands

| Construct | Bytes | Rule and routine | Evidence |
| :--- | :--- | :--- | :--- |
| integer literal `v` < 2^32 | `B8 imm32` (`mov eax, imm32`) | `lay.expr.int`, `expressions.inc:prim_emit_int` | `codegen/lit_forty_two`, `codegen/lit_zero`, `codegen/lit_u_thirty_two_max`, `codegen/lit_two_pow_thirty_one` |
| integer literal `v` ≥ 2^32 whose 64-bit pattern is not the sign extension of an `int32` | `48 B8 imm64` (`movabs rax, imm64`) | same | `codegen/lit_two_pow_thirty_two`, `codegen/lit_int_sixty_four_max`, `codegen/lit_just_below_simm_thirty_two` |
| integer literal whose 64-bit pattern is a sign-extended `int32` below zero (`0xFFFFFFFF80000000` .. `0xFFFFFFFFFFFFFFFF`, written positively in the source) | `48 C7 C0 imm32` (`mov rax, simm32`) | same | `codegen/lit_all_ones_wraps_to_simm_thirty_two`, `codegen/lit_int_sixty_four_min_simm_thirty_two_edge` |
| `true`, `false` | `B8 01 00 00 00`, `B8 00 00 00 00` | `expressions.inc:.Lexpr_pr_bool` | `codegen/lit_true_false` |
| local or parameter read | `48 8B 45 d8` (`mov rax, [rbp+d]`), `48 8B 85 d32` from slot 16 | `lay.expr.local`, `expressions.inc:.Lexpr_id_var` | `codegen/local_var_assign`, `codegen/slots_seventeen_disp_thirty_two` |
| string literal | `48 B8 imm64` with the fix-up kind "data" (section 7): the final immediate is `0x400000 + R + offset of the string in the data` | `lay.expr.string`, `expressions.inc:.Lexpr_pr_str` | `codegen/string_literal_address`, `codegen/string_two_literals` |
| `$buf` name | `48 B8 imm64` with the fix-up kind "bss": the final immediate is `B + offset of the buffer` | `lay.expr.buf`, `expressions.inc:.Lexpr_id_buf` | `codegen/buf_address`, `codegen/buf_large_offset_align_sixteen` |
| struct field read `s.f` | local read of `s`, then `48 8B 40 d8` (`mov rax, [rax+8k]`), `48 8B 80 d32` from field 16 | `lay.expr.field`, `expressions.inc:.Lexpr_idf_var` | `end_to_end/struct_fields_two`, `codegen/struct_field_rw`, `codegen/struct_field_disp_thirty_two` |
| parenthesized `( e )` | the code of `e` | `.Lexpr_pr_paren` | `parse/a_parens_precedence` |

A negative number in source is the unary minus of a literal (section 5.2); literals are never folded into immediates larger or smaller than the table says. **(probe)** `0`, `4294967295`, `4294967296`, `-1`, `-2147483648`, `-2147483649`, `0x7FFFFFFFFFFFFFFF`, `0xFFFFFFFFFFFFFFFF` produce `B8 00000000`, `B8 FFFFFFFF`, `48 B8 0000000001000000`, `B8 01000000; 48 F7 D8`, `B8 00000080; 48 F7 D8`, `B8 01000080; 48 F7 D8`, `48 B8 FFFFFFFFFFFFFF7F`, `48 C7 C0 FFFFFFFF`.

### 5.2 Unary operators

| Construct | Bytes after the operand | Evidence |
| :--- | :--- | :--- |
| `-e` | `48 F7 D8` (`neg rax`) | `codegen/unary_neg`, `codegen/unary_neg_literal` |
| `~e` | `48 F7 D0` (`not rax`) | `end_to_end/ops_unary` |
| `!e` | `48 85 C0 0F 94 C0 0F B6 C0` (`test rax,rax; sete al; movzx eax,al`) | `codegen/unary_not`, `codegen/unary_bang` |

Routine `expressions.inc:.Lexpr_unary`; rule `lay.expr.unary`. The result type rules are in `primitive_language.md` section 5.

### 5.3 Binary operators

All binary operators except `&&` and `||` use one scheme, with no immediate forms and no constant folding (rule `lay.expr.binary`):

```text
<left>                      ; value in rax
50                          ; push rax
<right>                     ; value in rax
48 89 C3                    ; mov rbx, rax
58                          ; pop rax
<operation on rax, rbx>
```

| Operator | Operation bytes | Evidence |
| :--- | :--- | :--- |
| `+` | `48 01 D8` | `codegen/op_add` |
| `-` | `48 29 D8` | `codegen/op_sub`, `codegen/op_left_assoc_sub` |
| `*` | `48 0F AF C3` (`imul rax, rbx`) | `codegen/op_mul` |
| `&` | `48 21 D8` | `codegen/op_and` |
| `\|` | `48 09 D8` | `codegen/op_or` |
| `^` | `48 31 D8` | `codegen/op_xor` |
| `<&s` | `48 89 D9` (`mov rcx, rbx`), `48 D3 E0` (`shl rax, cl`) | `codegen/op_shl` |
| `>&s`, left operand `int64` or literal | `48 89 D9`, `48 D3 F8` (`sar rax, cl`) | `codegen/op_sar_int_sixty_four` |
| `>&s`, any other left type | `48 89 D9`, `48 D3 E8` (`shr rax, cl`) | `codegen/op_shr_uint_sixty_four`, `codegen/op_shr_uint_eight` |
| `==`, `!=` | `48 39 D8` (`cmp rax, rbx`), `0F 94 C0` / `0F 95 C0` (`sete` / `setne al`), `0F B6 C0` | `codegen/op_eq`, `codegen/op_ne`, `codegen/op_eq_bool` |
| `<`, `<=`, `>`, `>=` signed (effective type `int64`) | `48 39 D8`, `0F 9C C0` / `0F 9E C0` / `0F 9F C0` / `0F 9D C0` (`setl setle setg setge`), `0F B6 C0` | `codegen/op_lt_signed`, `codegen/op_le_signed`, `codegen/op_gt_signed`, `codegen/op_ge_signed` |
| `<`, `<=`, `>`, `>=` unsigned (any other effective type) | `48 39 D8`, `0F 92 C0` / `0F 96 C0` / `0F 97 C0` / `0F 93 C0` (`setb setbe seta setae`), `0F B6 C0` | `codegen/op_lt_unsigned`, `codegen/op_le_unsigned`, `codegen/op_gt_unsigned`, `codegen/op_ge_unsigned`, `codegen/op_lt_ptr_unsigned` |
| `//` signed | division block D1 (below) | `codegen/op_floordiv_signed` |
| `%` signed | block D1 followed by `48 89 D0` (`mov rax, rdx`) | `codegen/op_mod_signed` |
| `//` unsigned | division block D2 | `codegen/op_floordiv_unsigned` |
| `%` unsigned | block D2 followed by `48 89 D0` | `codegen/op_mod_unsigned` |

Routines: `expressions.inc:.Lexpr_climb` (scheme), `.Lexpr_apply` (operation selection), tables `.Lexpr_cc_signed`, `.Lexpr_cc_unsigned`. The depth counter is raised from the `push` to the `pop` (`lay.call.depth`).

#### 5.3.1 Division blocks (rbx = divisor, rax = dividend)

Block D1 (58 bytes, effective type `int64`); the two displacements marked `T` are rel32 to `rt_trap` (code offset 24), at block offsets 5 and 30:

```text
48 85 DB                 test rbx, rbx
0F 84 T                  je   rt_trap                        ; zero divisor
48 83 FB FF              cmp  rbx, -1
75 13                    jne  go
48 B9 00 00 00 00 00 00 00 80    mov rcx, 0x8000000000000000
48 39 C8                 cmp  rax, rcx
0F 84 T                  je   rt_trap                        ; INT64_MIN // -1
go: 48 99                cqo
48 F7 FB                 idiv rbx
48 85 D2                 test rdx, rdx
74 0E                    jz   done
48 89 D1                 mov  rcx, rdx
48 31 D9                 xor  rcx, rbx
79 06                    jns  done                           ; remainder and divisor have the same sign
48 FF C8                 dec  rax                            ; floor adjustment
48 01 DA                 add  rdx, rbx
done:
```

Block D2 (14 bytes, every other effective type): `48 85 DB` (`test rbx,rbx`), `0F 84 T` (`je rt_trap`, rel32 at block offset 5), `31 D2` (`xor edx,edx`), `48 F7 F3` (`div rbx`). The quotient is in `rax`, the remainder in `rdx`. Evidence for both: `end_to_end/trap_div_zero`, `end_to_end/trap_min_div_m_one`, `end_to_end/trap_min_mod_m_one`, `end_to_end/ops_floordiv`, `arith/s_floordiv`, `arith/s_floormod`. **(probe)** block bytes decoded. Routine: `expressions.inc:.Lexpr_div_tmpl`, `.Lexpr_udiv_tmpl`, `.Lexpr_patch_trap`.

### 5.4 Short-circuit operators

```text
&&:   <left>   48 85 C0 (test rax,rax)   0F 84 rel32 (je end)   <right>   48 85 C0   0F 95 C0 (setne al)   0F B6 C0 (movzx eax,al)   end:
||:   <left>   48 85 C0   0F 84 rel32 (je rhs)   B8 01 00 00 00 (mov eax,1)   E9 rel32 (jmp end)   rhs: <right>   48 85 C0   0F 95 C0   0F B6 C0   end:
```

When the left operand of `&&` is zero the result is that zero (already in `rax`); in every other path the result is exactly 0 or 1. The right operand is parsed at precedence 3 for `&&` and 2 for `||`. Rule `lay.expr.shortcircuit`, routine `expressions.inc:.Lexpr_cl_and`, `.Lexpr_cl_or`, evidence `codegen/op_andand`, `codegen/op_oror`, `end_to_end/sc_and_or`, `disasm/d_short_circuit`. **(probe)** decoded.

### 5.5 Memory intrinsics and system calls

| Construct | Bytes | Evidence |
| :--- | :--- | :--- |
| `load_u8(p)` | `<p>`, `0F B6 00` (`movzx eax, byte [rax]`) | `codegen/intr_load_u_eight` |
| `load_i64(p)` | `<p>`, `48 8B 00` | `codegen/intr_load_i_sixty_four` |
| `store_u8(p, v)` | `<p>`, `50`, `<v>`, `48 89 C2` (`mov rdx, rax`), `58`, `88 10` (`mov [rax], dl`); value left in `rax` is `p` | `codegen/intr_store_u_eight` |
| `store_i64(p, v)` | as above ending `48 89 10` (`mov [rax], rdx`) | `codegen/intr_store_i_sixty_four` |
| `addr_of(x)` | `48 8D 45 d8` (`lea rax, [rbp+d]`), `48 8D 85 d32` from slot 16 | `codegen/intr_addr_of` |
| `$sys_read(a,b,c)` | `<a> 50 <b> 50 <c> 50`, `5A 5E 5F`, `B8 00 00 00 00`, `0F 05` | `codegen/sys_read` |
| `$sys_write(a,b,c)` | same with `B8 01 00 00 00` | `codegen/sys_write` |
| `$sys_close(a)` | `<a> 50`, `5F`, `B8 03 00 00 00`, `0F 05` | `codegen/sys_close` |
| `$sys_open(a,b,c)` | pushes and `5A 5E 5F`, then `49 89 D2` (`mov r10, rdx`), `48 89 F2` (`mov rdx, rsi`), `48 89 FE` (`mov rsi, rdi`), `48 C7 C7 9C FF FF FF` (`mov rdi, -100`), `B8 01 01 00 00` (`mov eax, 257`), `0F 05` | `codegen/sys_open` |
| `$sys_mmap(a)` | `<a> 50`, `5F`, `48 89 FE` (`mov rsi, rdi`), `B8 09 00 00 00`, `31 FF` (`xor edi,edi`), `BA 03 00 00 00`, `41 BA 22 00 00 00`, `49 C7 C0 FF FF FF FF` (`mov r8, -1`), `45 31 C9` (`xor r9d,r9d`), `0F 05` | `codegen/sys_mmap` |
| `$sys_exit(a)` | `<a> 50`, `5F`, `B8 E7 00 00 00`, `0F 05` | `codegen/sys_exit` |

Routines: `intrinsics.inc:prim_parse_intrinsic`, `prim_parse_sys_call`, `emitter.inc:prim_e_sys_*`. Rule `lay.expr.intrinsics`. The intrinsics push and pop with the depth rules of `lay.call.depth` (`store_*` raises the depth by one for the pointer operand). **(probe)** `store_*`, `load_*`, `addr_of` and the six system calls decoded; the `$sys_*` sequences match the table.

## 6. Statement templates

| Construct | Bytes | Rule and routine | Evidence |
| :--- | :--- | :--- | :--- |
| `$var: T x <- e;` | `<e>`, narrowing for `uint8` (`0F B6 C0`) or `bool` (`48 85 C0 0F 95 C0 0F B6 C0`), `48 89 45 d8` (`mov [rbp+d], rax`; `48 89 85 d32` from slot 16) | `lay.stmt.var`, `statements.inc:.Lstmt_var` | `codegen/narrow_uint_eight_var`, `codegen/narrow_bool_var` |
| `x <- e;` | the same, with the existing slot of `x` | `lay.stmt.assign`, `statements.inc:.Lstmt_ident_stmt` | `codegen/local_var_assign` |
| `s.f <- e;` | `<e>`, narrowing by the field type, `48 89 C1` (`mov rcx, rax`), `<local read of s>` (`48 8B 45 d8`), `48 89 48 d8` (`mov [rax+8k], rcx`; `48 89 88 d32` from field 16) | `lay.stmt.field`, `statements.inc:.Lstmt_ident_stmt` | `codegen/struct_field_rw`, `codegen/narrow_field_uint_eight`, `codegen/struct_field_disp_thirty_two` |
| expression statement `e;` | `<e>` (value stays in `rax`, nothing is emitted afterwards) | `lay.stmt.expr`, `statements.inc:.Lstmt_expr_stmt` | `codegen/expr_stmt_call` |
| `$if (c) { A }` | `<c>`, `48 85 C0`, `0F 84 rel32` (to the end), `<A>` | `lay.stmt.if`, `statements.inc:.Lstmt_if` | `codegen/if_no_else` |
| `$if (c) { A } $else { B }` | `<c>`, `48 85 C0`, `0F 84 rel32` (to `B`), `<A>`, `E9 rel32` (to the end), `<B>` | same | `codegen/if_else` |
| `$else $if` chain | each `$else $if (c2) { A2 }` repeats the pattern; every branch that is followed by an `$else` ends with `E9 rel32` to the end of the whole chain; the last `{ B }` has no jump | same | `codegen/else_if_chain`, `end_to_end/ctl_else_if` |
| `$while (c) { A }` | head: `<c>`, `48 85 C0`, `0F 84 rel32` (to the exit), `<A>`, `E9 rel32` (back to the head), exit | `lay.stmt.while`, `statements.inc:.Lstmt_while` | `codegen/while_loop` |
| `$break;` | `E9 rel32` to the exit of the innermost loop | `lay.stmt.break` | `codegen/while_break_continue`, `codegen/nested_while_break_inner`, `codegen/break_chain_two` |
| `$continue;` | `E9 rel32` to the head of the innermost loop (its target is known, so it is patched at once) | `lay.stmt.continue` | `codegen/while_break_continue` |
| `$ret [e];` | see `lay.fn.ret` | | `codegen/narrow_ret_uint_eight`, `codegen/narrow_ret_bool` |

The jump displacements of `$if`, `$while`, `$break` and `$ret` are final values, relative to the end of the 4-byte displacement field; the placeholder is zero until the target is known. Every jump is a near form (`E9`, `0F 8x`): there are no short jumps. **(probe)** the byte sequences of an `$if`/`$else $if`/`$else` chain inside a `$while` with `$break` and `$continue` were decoded and every displacement verified.

The condition of `$if` and `$while` is any expression (zero is false) and is not normalized to 0/1 beyond what the expression itself produces.

## 7. Fix-ups and patching

| Kind | Site | Created by | Resolved when | Final value |
| :--- | :--- | :--- | :--- | :--- |
| function call to a later function | rel32 of the `E8` | `expressions.inc:.Lexpr_emit_call_to` (record with the callee's symbol id) | when the callee's prologue is emitted (`prim_fix_resolve_label`); a callee that is never defined is `function <name> is not defined` | `callee_start - (site + 4)` |
| call from `_start` to `main` | rel32 at code offset 10 | `prim_emit_runtime_prelude` (record `LABEL_MAIN`) | when the function named `main` has been completely compiled (`elf_writer.inc:prim_note_fn_defined`) | `main_start - 14` |
| string literal | `imm64` of `48 B8` | `.Lexpr_pr_str`; the site initially holds the offset of the string in the data | after all code is emitted, by `emitter.inc:prim_fix_resolve_all` | the stored offset plus `0x400000 + R` |
| `$buf` name | `imm64` of `48 B8` | `.Lexpr_id_buf`; initially the buffer's offset in the writable segment | same | the stored offset plus `B` |
| jumps to `rt_trap` | rel32 inside the division blocks | patched at once (the trap's offset is known) | immediately | `24 - (site + 4)` |
| jumps and calls to known targets | rel32 | `prim_patch_rel32` at the point where the target becomes known (backward `$while` jump, `$continue`, call of a defined function) | immediately | `target - (site + 4)` |
| forward jumps inside a function (`$if`, `$else`, `$break`, `$ret`, `&&`, `\|\|`) | rel32 | threaded through the displacement fields themselves (each pending field stores the code offset of the next pending site) or held on the compiler's stack | at the join point | `target - (site + 4)` |

Rules: `lay.fix.resolve` (the table above), `lay.fix.range` (a displacement that does not fit in 32 bits is `ERR_BOOT_004 rel32 displacement out of range`, unreachable below 8 MiB of code). Routines: `emitter.inc:prim_fix_add`, `prim_fix_resolve_label`, `prim_fix_resolve_all`, `prim_patch_rel32`, `prim_patch_rel32_try`. Pipeline order: `entry.inc:prim_main` calls the layout (`prim_elf_layout`) before `prim_fix_resolve_all`, so that the data and bss addresses are known. The fix-up table is an implementation detail; only the final bytes are observable. Evidence: `codegen/call_forward`, `codegen/string_literal_address`, `codegen/buf_declared_after_use_same_offsets`, `bytes/run`, `symtab/run`, `limits/fixups`.

## 8. Data placement

| Rule | Statement | Routine | Evidence |
| :--- | :--- | :--- | :--- |
| `lay.data.strings` | The read-only data is the concatenation of the decoded string literals of the program, each followed by one NUL byte, in the order in which the compiler's main pass lexes them (source order, including strings inside every function body and expression). Identical literals are not merged. The first literal is at offset 0; there is no alignment between literals. Function-name literals (`$fn:"name"`) are not part of the data (their bytes are given back to the pool), and strings that the declaration pre-scan lexes are discarded and re-lexed by the main pass, so each literal appears once, in source order. **(probe)** two equal literals take two copies; two functions' strings appear in definition order; a literal with an embedded `\0` keeps its bytes. | `lexer.inc:.Llex_string`, `declarations.inc:prim_prescan`, `.Ldecl_fn_named` | `codegen/string_two_literals`, `codegen/fn_name_not_in_rodata`, `end_to_end/str_same_literal`, `end_to_end/misc_many_strings`, `end_to_end/hello_escapes` |
| `lay.data.start` | The data begins at file offset and image offset `R = round_up(176 + T, 16)` (virtual address `0x400000 + R`). | `elf_writer.inc:prim_elf_layout` | `codegen/string_literal_address` |
| `lay.bss.order` | `$buf` objects are laid out in the writable segment in the order of their declarations in the source (independent of where they are used): the first at offset 0, each next at `round_up(end of the previous, 16)`; a buffer of size N occupies N bytes. **(probe)** buffers of 10 and 3 bytes are at offsets 0 and 16; a buffer declared after its use gets the same offset as if declared before. | `declarations.inc:.Ldecl_ps_buf` (pre-scan), `.Ldecl_buf` | `codegen/buf_declared_after_use_same_offsets`, `codegen/buf_large_offset_align_sixteen`, `disasm/d_buf_declared_after_use`, `end_to_end/mem_bufs_distinct` |
| `lay.bss.zero` | The writable segment is not stored in the file and starts zeroed. | `elf_writer.inc:prim_elf_write` (`p_filesz` 0) | `end_to_end/mem_bss_zero` |

## 9. Observable debug dumps

The debug build (`primitive_x86_64-debug`) has dump options that the verification layers use; the format of the first two is part of the contract with any replacement.

| Option | Output | Rule |
| :--- | :--- | :--- |
| `--dump-code` | after compilation and after the fix-ups are resolved, the whole code buffer (prelude included) as lowercase hexadecimal, 32 bytes (64 characters) per line, last line shorter, each line ending in LF, written to standard output; the output file is still written | `lay.dump.code`, `elf_writer.inc:prim_dump_code`, `codegen/run`, `disasm/run` |
| `--dump-tokens` | the token lines of `primitive_language.md` section 2.8; no output file | `lay.dump.tokens`, `lex/FORMAT` |
| `--dump-symbols` | one line per live symbol in symbol-table slot order (an implementation order): `<fn\|struct\|buf\|local\|param\|field> <name> key=0x<16 hex> addr=<n> size=<n> np=<n> type=<n>`; not part of the contract | `symbols.inc:prim_dump_symbols`, `symtab/run` |

In `--dump-symbols` output `addr` of a function is its code offset, of a buffer its writable-segment offset, of a parameter or local its slot, of a field its byte offset. **(probe)** `fn main addr=93` for a program whose first function is `main`.

## 10. Summary of the encoding choices (for implementers)

* Value-dependent encoding choices exist only in: integer literals (three forms by value), slot displacements (`disp8` below slot 16, else `disp32`), field displacements (`disp8` below field 16, else `disp32`). Everything else has one fixed form: `sub rsp, imm32` always 7 bytes, `jmp`/`jcc`/`call` always rel32, `imul` always `48 0F AF C3`, `cmp` always `cmp rax, rbx`, every binary operator always through `push rax` / `mov rbx, rax` / `pop rax`.
* There is no peephole, no constant folding, no dead code removal, no register allocation, no reordering of arguments or functions.
* All compile-time decisions that change bytes: the frame size (slot count), the alignment pads (temporary count parity), the effective types of operands (signed/unsigned and arithmetic/logical choices), the narrowing sites, the layout numbers `R`, `F`, `B`, `M`.
