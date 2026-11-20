# vdk lowering: interfaces and conventions

Lowers a VBF **text listing** (the output of the front end, `docs/platform/vbf/17-textual-form-vbfs.md`) to machine code selected from the dictionary rows of a target and writes an ELF64 executable. Compile with `--root vdk=<vetra>/platform/vdk`, import `$import: $vdk::lowering;` (units here are `$lang: 1`, a root unit that does I/O needs `$lang: 8`). State is module level (not reentrant); the module does no I/O (the driver fills the input buffers and writes the output buffers).

## Parts (dependencies point downward)

| file | contents |
| :-- | :-- |
| `errors.vtra` | `ERR_LOWER_*` constants, band E9344 to E9349 |
| `state.vtra` | buffers (`lw_code`, `lw_data`, `lw_src`, `lw_tab`, `lw_cat`), counters `lw_st`, error latch `lw_fail`, byte emission |
| `module.vtra` | listing reader: types (size, alignment, struct offsets), entities, constants, data blocks, function bodies; `lw_read_module` |
| `table.vtra` | dictionary access at run time (`lw_cat_id`, `lw_row_find`, helper registry, slot patching, fixup lists) |
| `encode.vtra` | the few x86_64 forms emitted directly: slot load and store, constants, jumps, calls, frame code |
| `ops.vtra` | instruction parser, edges (block parameters), generic value operations, calls and system calls |
| `lower.vtra` | dispatch of every covered operation, functions, entry stub, trap routine, `lw_lower_module` |
| `elf.vtra` | container writer: `lw_elf_header`, `lw_elf_size`, `lw_data_padded` |

## Driver contract

1. Fill `lw_src[0..n)` with the listing, set `lw_st[2] <- n`; fill `lw_cat` with `catalog.table` and `lw_tab` with the `dictionary.table` of the target, set `lw_st[4]`, `lw_st[3]`.
2. Bind what the listing does not carry (see GAPS): `lw_st[8] <- ordinal of main among the local functions`; for every import ordinal `o`: `lw_imp_nr[o]` (system call number) and `lw_imp_raw[o]` (1 when the first argument is the number).
3. `lw_load_tables() -> int64` then `lw_lower_module() -> int64`: zero or a registered code (E9344 table missing, E9345 operation not lowered, E9346 no row, E9347 listing malformed, E9348 type not lowered, E9349 limit); the text is in `lw_emsg[0..lw_st[9])`. Dictionary codes E9326 and E9330 to E9331 are reused for row and relocation faults.
4. On success `lw_elf_header()` fills `lw_hdr` (176 bytes); the file is `lw_hdr`, then `lw_data[0..lw_data_padded())`, then `lw_code[0..lw_st[0])`.

Test driver: `tests/platform/vdk/lowering/lower_file.vtra` (stdin framing described there); `lower.sh SOURCE OUT` runs front end plus lowering.

## Lowering model

* Spill everything: every SSA value has an 8 byte (or aggregate sized) slot below `rbp`; integers are kept zero extended to their width, floats as bit patterns; block parameters are slots, an edge copies all arguments through the stack, then jumps.
* An operation is lowered by loading its operands into the registers its dictionary row names (`rdi rsi rdx rcx r8 r9`, `xmm0..`), calling the **helper** holding the row bytes (each distinct row, with its patch value, is copied once behind the code; the row is verbatim including its `ret`), then normalising and storing the result in `rax` or `xmm0`.
* Row choice: catalog id by name (`vbf_op`), variant by operand width (`v_w<bits>`, `v_w<from>_<to>`, `v_f<bits>`, `plain_w<bits>`, `v_o`), compact (`c_two`) rows first, plain (`c_zero`) rows first when a width below 32 bits is named (the compact rows rely on the C caller to extend narrow arguments). Slot patching: `imm@o:n` and `rel@o:R_X86_64_32|64` take a patch value (small integer constants, data and global addresses); other relocation kinds refuse (E9330).
* Local calls push the arguments right to left (parameter `i` at `rbp+16+8i`), result in `rax`; system calls load `rax` and `rdi rsi rdx r10 r8 r9` and use `syscall`.
* Other targets: the same code reads another `dictionary.table`; rows are the only target knowledge besides the encodings of `encode.vtra` and `elf.vtra` (x86_64 Linux).

## Coverage

Constants (`iconst*`, `zero`, `cref`, `fconst`, `gaddr`, `faddr`), integer and bit arithmetic with immediate forms, floor division, shifts, rotates, popcount, `icmp.*`, `select`, integer conversions, `ptrtoint`, `inttoptr`, `ptrcast`, float arithmetic, `fcmp`, `fcvt`, int and float conversions, `bitcast`, `load*`, `store*`, `gep.*`, `alloca`, `extract`, `insert`, `bounds`, `trap.if`, `trap`, `unreachable`, `call`, `ret*`, `br`, `brif`, `brcmp.*`, `switch`. Everything else is E9345 with the mnemonic (GAPS).
