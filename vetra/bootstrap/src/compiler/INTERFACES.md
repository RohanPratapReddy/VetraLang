# Interfaces of the bootstrap compiler core

This file is the contract of the core library parts (`state`, `strings`, `syscalls`, `hashing`, `messages`, `diagnostics`, `regions`). Every other part (lexer, units, types, symbols, parsers, back end, driver) is written against exactly what is stated here. The core author owns this file, `README.md`, `order.txt`, `constants.tbl` and the core parts; a change to a signature is announced by editing this file first. Nothing in a function listed here changes meaning once it is listed; additions are append-only.

Source language: the primitive level (`../../spec/primitive_language.md`). The parts are compiled by the primitive compiler, so every rule of that language applies: 6 parameters at most, 8-byte struct fields, no globals except `$buf`, no initialized data except string literals, signedness decided by the left operand's declared type. Section 9 is a cheat sheet of the typing rules that matter for library code.

## 1. Conventions

| Topic | Rule |
| :--- | :--- |
| Values | Every value is a 64-bit integer. A pointer is an address held in an `int64` (or `ptr`); `0` is the null address. A string is either a NUL-terminated byte string ("cstr", one `ptr` argument) or a pointer and a byte length ("slice", two arguments in the order `ptr, len`). A cstr never contains NUL; a slice may. |
| Names | Functions, structs and buffers are `prefix_name` (the part's prefix, one underscore, lowercase). Parameters and locals are one lowercase word without an underscore. Constants are ALL-CAPS words from `constants.tbl`. Each part's PROVIDES header lists its prefix: `st_*`, `sr_*`, `sy_*`, `hs_*`, `mg_*`, `dg_*`, `ar_*`. |
| Status returns | A function that can fail without ending the compilation returns a non-negative result on success and a negative `-errno` (or a documented sentinel) on failure; the caller decides. A function that ends the compilation is called `*_fail*` and never returns. Nothing else propagates errors. |
| Fatal errors | The compiler is single-error. A fatal diagnostic prints one line on standard error and exits with status 1 (section 7). No cleanup runs. |
| Out parameters | The primitive level has no multiple results. A function that has a status and a value takes an address (`ptr out`) where the value is stored with `store_i64`, and returns the status. |
| Determinism | No function returns or prints an address, a time, a process id or an iteration-order artifact. |
| Memory | Dynamic memory comes only from `ar_alloc*` (section 6). Parts keep no other global state than `$buf` blocks of their own, and prefer the state block (section 2). |
| Calls across parts | A part calls only parts it lists in REQUIRES, which must come earlier in `order.txt`. The core order is `state strings syscalls hashing messages diagnostics regions`. |

## 2. Part `state` (`st_`)

REQUIRES none. PROVIDES `st_*`.

The state block is `$buf[uint8:ST_BYTES] st_blk`, `ST_SLOTS` (8192) slots of 8 bytes, zero at program start. Slots are addressed by constants, never by bare numbers. The slot map (all constants live in `constants.tbl`):

| Slots | Constant | Meaning |
| -: | :--- | :--- |
| 0 | `SL_FLAGS` | option flag bits (`FLAG_*`) |
| 1 | `SL_ARGC` | the compiler's own `argc` |
| 2 | `SL_ARGV` | address of its `argv` array |
| 3 | `SL_EXIT` | pending exit status |
| 4 | `SL_ARENA_MB` | validated `--arena-mb`, 0 until `ar_init` ran |
| 5 | `SL_SRCNAME` | address of the NUL-terminated name printed in diagnostics (the source path as written on the command line, `argv[1]` verbatim; the units part switches it per unit); 0 prints `<args>` |
| 6 | `SL_CUR_LINE` | line used by diagnostics raised from helpers that do not know a line (arena exhaustion). The lexer or parser stores the line of the token being processed here; host failures use 0 |
| 7 | `SL_LANG` | selected language level (driver) |
| 8 | `SL_OUTNAME` | output path address (driver) |
| 16..63 | `SL_USER` + k | tests and experiments only |
| 64..191 | `SL_REGTAB` | region table, section 2.2 |
| 256..511 | `SL_RANGE_LEXER` + k | lexer and units |
| 512..1023 | `SL_RANGE_FRONT` + k | nodes, types, symbols, pre-scan, constant evaluation, parsers, attribution |
| 1024..1535 | `SL_RANGE_BACK` + k | emitter, code generation, ELF writer |
| 1536..1791 | `SL_RANGE_DRIVER` + k | command line and pipeline |
| 2048..8191 | `SL_RANGE_SPARE` + k | unassigned |

A part adds its own slot constants inside its section of `constants.tbl` as `SL_<NAME> SL_RANGE_<RANGE> + <k>` (an `@group` per section keeps values distinct). A part never reads or writes a slot of another part's range except through that part's accessors.

### 2.1 Functions

| Function | Returns | Notes |
| :--- | :--- | :--- |
| `st_get(int64 slot)` | the slot's value | no bounds check |
| `st_set(int64 slot, int64 val)` | `val` | |
| `st_add(int64 slot, int64 delta)` | the new value | wraps modulo 2^64 |
| `st_addr(int64 slot)` | address of the slot (for `load_i64`/`store_i64` and for passing blocks) | the address is not printed or stored in output |
| `st_flag(int64 mask)` | 1 when every bit of `mask` is set in `SL_FLAGS`, else 0 | |
| `st_flag_set(int64 mask)` | the new flag word | |
| `st_flag_clear(int64 mask)` | the new flag word | |
| `st_init(int64 argc, int64 argv)` | 0 | clears `SL_FLAGS`, `SL_EXIT`, `SL_ARENA_MB`, `SL_SRCNAME`, `SL_CUR_LINE`; records `argc` and `argv`; defines the region table (section 2.2). It does not clear slots 16 and up, so call it once at program start. |
| `st_reg_get(int64 region, int64 field)` | the region table entry field (`RF_*`) | no bounds check; `region` is an `RG_*` id |
| `st_reg_set(int64 region, int64 field, int64 val)` | `val` | |
| `st_reg_size_for(int64 region, int64 mb)` | capacity in bytes of `region` at `--arena-mb mb`: `round_up_4096(RF_MAX * mb // ARENA_MB_MAX)` | pure; the same formula is used by `ar_init` and by the exhaustion hint |

### 2.2 Region table

Entry `region` occupies `REG_STRIDE` (8) slots starting at slot `SL_REGTAB + region * REG_STRIDE`; field `f` is slot `+ f`. Fields: `RF_MAX` (capacity at `--arena-mb 64`), `RF_NAME` (address of a NUL-terminated name string used in diagnostics), `RF_BASE` (0 until mapped), `RF_CAP` (capacity for the current arena size, 0 until `ar_init`), `RF_CUR` (bump cursor, an offset), `RF_HIGH` (highest cursor reached), `RF_FLAGS`, `RF_SPARE` (reserved). `st_init` fills `RF_MAX` and `RF_NAME`; `ar_init` fills `RF_CAP`; `ar_alloc*` maintain the rest. Parts read a region's usage through `ar_*`, not through the table.

Regions (`RG_*`, sizes at `--arena-mb 64`, scaled linearly below that):

| Id | Name in diagnostics | Size | Use |
| :--- | :--- | -: | :--- |
| `RG_SRC` | `source buffer` | 48 MiB | all source units back to back |
| `RG_TOK` | `token buffer` | 128 MiB | token array |
| `RG_PERM` | `permanent node region` | 96 MiB | generic templates |
| `RG_FN` | `function node region` | 32 MiB | per-declaration nodes, rewound after each declaration |
| `RG_SYM` | `symbol table` | 32 MiB | symbol table |
| `RG_TYPE` | `type table` | 16 MiB | type records |
| `RG_STR` | `string pool` | 32 MiB | names and decoded string literals |
| `RG_INTERN` | `intern table` | 16 MiB | intern and instance hash slots |
| `RG_CODE` | `code buffer` | 64 MiB | code bytes |
| `RG_DATA` | `data buffer` | 32 MiB | data pool |
| `RG_FIX` | `patch table` | 64 MiB | fix-up records |
| `RG_TMP` | `scratch region` | 16 MiB | scratch |
| `RG_SPARE_A`..`RG_SPARE_D` | `spare region a`..`d` | 16 MiB each | ask the core author |

The names `source buffer`, `symbol table`, `code buffer`, `patch table`, `data buffer` are the primitive compiler's region names, so the common capacity diagnostics read alike.

## 3. Part `strings` (`sr_`)

REQUIRES none. PROVIDES `sr_*`. Pure functions on memory; none allocates, none calls the operating system. `byte` arguments use the low 8 bits.

| Function | Returns | Notes |
| :--- | :--- | :--- |
| `sr_len(ptr s)` | length of the cstr | |
| `sr_copy(ptr dst, ptr src, int64 n)` | `dst` | regions must not overlap; `n <= 0` copies nothing |
| `sr_move(ptr dst, ptr src, int64 n)` | `dst` | overlap allowed |
| `sr_set(ptr dst, int64 byte, int64 n)` | `dst` | |
| `sr_eq(ptr a, ptr b, int64 n)` | 1 when the first `n` bytes are equal, else 0 | `n <= 0` gives 1 |
| `sr_cmp(ptr a, int64 alen, ptr b, int64 blen)` | -1, 0 or 1: lexicographic comparison of two slices as unsigned bytes, shorter prefix first | |
| `sr_cmp_str(ptr a, ptr b)` | -1, 0, 1 | cstr form of `sr_cmp` |
| `sr_eq_str(ptr a, ptr b)` | 1 when both cstrs are equal, else 0 | |
| `sr_eq_slice(ptr a, int64 alen, ptr b, int64 blen)` | 1 when the slices are equal (lengths and bytes) | |
| `sr_copy_str(ptr dst, ptr src)` | `dst + length`, with a NUL written at the end | |
| `sr_find_byte(ptr s, int64 len, int64 byte)` | index of the first match, or -1 | |
| `sr_find(ptr hay, int64 hlen, ptr needle, int64 nlen)` | index of the first occurrence, or -1; an empty needle is found at 0 | |
| `sr_starts(ptr s, int64 slen, ptr pre, int64 plen)` | 1 / 0 | |
| `sr_ends(ptr s, int64 slen, ptr suf, int64 flen)` | 1 / 0 | |
| `sr_fmt_u64(int64 val, ptr out)` | number of bytes written | unsigned decimal, no NUL, `out` has room for 20 bytes |
| `sr_fmt_i64(int64 val, ptr out)` | number of bytes written | signed decimal, `-` for negatives, `INT64_MIN` is correct, room for 21 bytes |
| `sr_fmt_hex(int64 val, ptr out, int64 mindigits)` | number of bytes written | lowercase hexadecimal of the 64-bit pattern, no prefix, zero padded to at least `mindigits` (1..16; a value below 1 means 1), room for 16 bytes |
| `sr_parse_u64(ptr s, int64 len, ptr out)` | status 0 ok, 1 invalid, 2 overflow | decimal digits only (no sign, no blanks, no underscores), leading zeros allowed, empty is invalid; on status 0 the value is stored at `out`, otherwise 0 is stored. An invalid byte anywhere wins over an earlier overflow (as the primitive compiler's routine). Range 0 .. 18446744073709551615 |
| `sr_parse_i64(ptr s, int64 len, ptr out)` | status 0 ok, 1 invalid, 2 overflow | optional single leading `-` (no `+`), then as `sr_parse_u64`; range -9223372036854775808 .. 9223372036854775807; `-0` is 0 |
| `sr_parse_hex(ptr s, int64 len, ptr out)` | status 0 ok, 1 invalid, 2 overflow | hexadecimal digits `0-9a-fA-F` only (no prefix, no underscore), at least one digit; more than 16 significant digits (after leading zeros) overflow |

## 4. Part `syscalls` (`sy_`)

REQUIRES `strings`. PROVIDES `sy_*`. The process uses only these system calls: `openat`, `read`, `write`, `close`, `mmap`, `exit_group`. A raw result `r` is an error exactly when `r < 0` (the kernel returns `-errno` in `-4095..-1`); `IO_TOOBIG` (-4096) is the one sentinel that is not an errno.

| Function | Returns | Notes |
| :--- | :--- | :--- |
| `sy_read(int64 fd, ptr buf, int64 n)` | bytes read or `-errno` | single `read`, no retry |
| `sy_write(int64 fd, ptr buf, int64 n)` | bytes written or `-errno` | single `write`, no retry |
| `sy_open(ptr path, int64 flags, int64 mode)` | fd or `-errno` | `openat(AT_FDCWD, ...)`, no retry |
| `sy_close(int64 fd)` | 0 or `-errno` | never retried |
| `sy_mmap(int64 len)` | address or `-errno` | anonymous private read-write, never executable |
| `sy_exit(int64 code)` | never returns | `exit_group`; the status is `code & 255` |
| `sy_read_retry(int64 fd, ptr buf, int64 n)` | as `sy_read` | retries while the result is `-EINTR` |
| `sy_open_retry(ptr path, int64 flags, int64 mode)` | as `sy_open` | retries while `-EINTR` |
| `sy_write_all(int64 fd, ptr buf, int64 n)` | 0 or `-errno` | retries `-EINTR`, continues after short writes, a zero-byte write for `n > 0` is `-5` (`ERRNO_IO`); `n <= 0` succeeds without a system call |
| `sy_read_all(int64 fd, ptr buf, int64 cap)` | bytes read until end of file, `-errno`, or `IO_TOOBIG` | loops over short reads, retries `-EINTR`, never stores more than `cap` bytes. When exactly `cap` bytes were stored one further byte is read into a private scratch to tell the end of file from an overflow: `IO_TOOBIG` means more input remains. Works on pipes, FIFOs and files. |
| `sy_read_file(ptr path, ptr buf, int64 cap)` | bytes, `-errno` (open or read failure; a directory gives 21), or `IO_TOOBIG` | `sy_open_retry(path, OPEN_READ, 0)`, `sy_read_all`, `sy_close` |
| `sy_write_file(ptr path, ptr buf, int64 n, int64 mode)` | 0 or `-errno` | creates or truncates `path` with `mode & ~umask`, `sy_write_all`, `sy_close` (a close error is reported). A failure after the open leaves the file as it is; callers open the output only after the whole compilation succeeded. |
| `sy_puts(int64 fd, ptr s)` | 0 or `-errno` | writes the cstr |
| `sy_put_u64(int64 fd, int64 val)` | 0 or `-errno` | unsigned decimal, no newline |
| `sy_put_i64(int64 fd, int64 val)` | 0 or `-errno` | signed decimal, no newline |
| `sy_put_hex(int64 fd, int64 val, int64 mindigits)` | 0 or `-errno` | as `sr_fmt_hex` |
| `sy_put_nl(int64 fd)` | 0 or `-errno` | one line feed |

Constants: `FD_STDIN/STDOUT/STDERR`, `ERRNO_INTR`, `ERRNO_IO`, `ERRNO_BADF`, `ERRNO_NOMEM`, `ERRNO_ISDIR`, `IO_TOOBIG`, `OPEN_READ`, `OPEN_WRITE_NEW`, `MODE_EXEC` (0755), `MODE_PRIVATE` (0600).

## 5. Part `hashing` (`hs_`)

REQUIRES `strings`. PROVIDES `hs_*`. All values are 64-bit patterns (an `int64` holds a `uint64`).

| Function | Returns | Notes |
| :--- | :--- | :--- |
| `hs_fnv(ptr s, int64 len)` | FNV-1a 64 of the slice | offset basis `FNV_OFFSET`, prime `FNV_PRIME`; empty input is the basis |
| `hs_fnv_str(ptr s)` | FNV-1a 64 of the cstr | |
| `hs_fnv_init()` | `FNV_OFFSET` | start of a streaming hash |
| `hs_fnv_update(int64 hash, ptr s, int64 len)` | the updated hash | `hs_fnv_update(hs_fnv_init(), s, n) == hs_fnv(s, n)`, and splitting the input at any point gives the same result |
| `hs_fnv_byte(int64 hash, int64 byte)` | the updated hash | one byte |
| `hs_mix(int64 hash, int64 scope)` | symbol key `hash ^ (scope * HASH_GOLDEN)` | scope 0 (globals) leaves the hash unchanged |
| `hs_index(int64 key, int64 cap)` | initial slot of a table of `cap` slots (a power of two) | `((key >> 32) ^ key) & (cap - 1)` with a logical shift; folds the high half because the low bits of FNV are weak |
| `hs_next(int64 idx, int64 cap)` | `(idx + 1) & (cap - 1)` | linear probing |

## 6. Part `regions` (`ar_`)

REQUIRES `state`, `strings`, `syscalls`, `diagnostics`. PROVIDES `ar_*`. Memory comes from per-region anonymous mappings made on the first allocation of a region (so a program that uses only some regions maps only those); mappings are zero-filled, never executable, never unmapped. Allocation is a bump pointer. Every allocation is 8-byte aligned unless `ar_alloc_aligned` is used. Sizes are rounded up to a multiple of 8. All checks are exact: an allocation that would pass the capacity is a fatal capacity diagnostic (section 7.3), never a wrong address.

| Function | Returns | Notes |
| :--- | :--- | :--- |
| `ar_init(int64 mb)` | 0 | `mb` outside `ARENA_MB_MIN..ARENA_MB_MAX` (17..64) is a usage error (`dg_usage`, exit 2). Stores `SL_ARENA_MB`, sets every `RF_CAP` to `st_reg_size_for(region, mb)`. Maps nothing. A second call changes only the regions that are not mapped yet. Allocation before `ar_init` initializes the arena with `ARENA_MB_DEFAULT`. |
| `ar_alloc(int64 region, int64 size)` | address of `size` bytes (rounded up to 8) | fresh bytes are zero from the kernel, bytes below the region's high-water mark after a rewind are stale; with `FLAG_POISON` set the block is filled with `POISON_BYTE` (0xA5), so a read of uninitialized memory changes the output. `size` 0 returns the current cursor address. Fatal on exhaustion or a mapping failure. |
| `ar_alloc_zero(int64 region, int64 size)` | address, zero-filled | zeroes only the part below the high-water mark |
| `ar_alloc_aligned(int64 region, int64 size, int64 align)` | address aligned to `align` (a power of two up to 4096, relative to the page-aligned base), zero as `ar_alloc` | |
| `ar_mark(int64 region)` | the cursor (an offset) | |
| `ar_rewind(int64 region, int64 mark)` | 0 | sets the cursor back to `mark`; a `mark` above the cursor is a fatal internal error. Nothing is cleared (the high-water mark keeps `ar_alloc_zero` correct). |
| `ar_reset(int64 region)` | 0 | `ar_rewind(region, 0)` |
| `ar_used(int64 region)` | the cursor in bytes | |
| `ar_left(int64 region)` | bytes still allocatable | |
| `ar_cap(int64 region)` | the capacity in bytes | |
| `ar_base(int64 region)` | the base address, 0 when the region was never mapped | addresses are never printed |
| `ar_at(int64 region, int64 off)` | `ar_base(region) + off` | the region must be mapped |
| `ar_contains(int64 region, int64 addr, int64 len)` | 1 when `[addr, addr+len)` lies inside the allocated part of the region, else 0 | a bounds check helper |
| `ar_report(int64 fd)` | 0 or `-errno` | one line `<name>: <used> of <cap> bytes` per mapped region, in region order (deterministic) |

## 7. Parts `messages` (`mg_`) and `diagnostics` (`dg_`)

### 7.1 Message table (`mg_`)

REQUIRES none. PROVIDES `mg_*`. The part `messages.vtra` is generated by `../../tools/gen_messages.sh` from `../../spec/primitive_messages.table` (rows of kind `fixed` and `instance`, and the text before `: errno <n>` of the host rows) plus `messages_extra.table` (messages that exist only in the bootstrap compiler). Do not edit it by hand; the generator also writes the constants `MSG_<KEY>` (the key of the table row without the `diag_` prefix, upper case: `MSG_UNKNOWN_NAME`, `MSG_FUNCTION_MAIN_IS_NOT_DEFINED`) and `MSG_COUNT` into the `messages` section of `constants.tbl`. Ids are 1..`MSG_COUNT`, in table order; they are internal and may change when the table is regenerated, so always use the constants.

| Function | Returns | Notes |
| :--- | :--- | :--- |
| `mg_text(int64 id)` | address of the NUL-terminated message text | an id outside 1..`MSG_COUNT` gives `unknown message` |
| `mg_tag(int64 id)` | the diagnostic tag number of the row (1, 2, 4 or 6) | the two `cannot map arena` rows differ: 2 for `MSG_MAP_ARENA_FAILED_MEMORY`, 6 for `MSG_MAP_ARENA_FAILED_HOST` |
| `mg_count()` | `MSG_COUNT` | |

Template messages are not table entries; `dg_` composes them (section 7.2): `expected <spelling>`, `function <name> is not defined`, `unsupported Language-1 type: <name>`, the `: errno <n>` suffix, and the region-full family.

### 7.2 Diagnostics (`dg_`)

REQUIRES `state`, `strings`, `syscalls`, `messages`. PROVIDES `dg_*`. One diagnostic is one line on standard error:

```text
[ERR_BOOT_0nn] <message> (<source name>:<line>)\n
[ERR_BOOT_0nn] <message>: errno <n> (<source name>:<line>)\n        when an errno is given
```

then the process exits with status 1. `<source name>` is the cstr in `SL_SRCNAME`, or `<args>` when it is 0. The line is an unsigned decimal. Exactly as the primitive compiler: every byte of the message and of the source name below 0x20 or equal to 0x7F is written as `?`; a message longer than `DG_MSG_MAX` (300) bytes is cut and ends in `...`; a source name longer than `DG_NAME_MAX` (400) is cut and ends in `...`; a message of exactly 300 bytes is not marked. The tag is written as `ERR_BOOT_0` followed by two decimal digits (`TAG_*` values 1, 2, 4, 6 give `001`, `002`, `004`, `006`). The line is built in a private 1024-byte buffer and written with one `sy_write_all` to descriptor 2.

| Function | Returns | Notes |
| :--- | :--- | :--- |
| `dg_set_source(ptr name)` | 0 | stores `SL_SRCNAME` (the cstr is not copied: it must stay valid) |
| `dg_format(ptr out, int64 tag, ptr msg, int64 err, int64 line)` | number of bytes written to `out` | builds the whole line including the final line feed into `out` (at least `DG_LINE_BYTES` bytes); `err` 0 adds no errno, a negative `err` is negated; used by the tests, nothing is written to a file |
| `dg_fail(int64 tag, ptr msg, int64 line)` | never returns | `msg` is a cstr |
| `dg_fail_id(int64 id, int64 line)` | never returns | tag and text from the message table (`mg_tag`, `mg_text`): the usual call for a fixed message, `dg_fail_id(MSG_UNKNOWN_NAME, line)` |
| `dg_fail_errno(int64 tag, ptr msg, int64 err, int64 line)` | never returns | `msg: errno <n>` |
| `dg_fail_join(int64 tag, ptr pre, ptr mid, ptr post, int64 line)` | never returns | the message is `pre` + `mid` + `post` (cstrs; any may be empty) |
| `dg_fail_expected(ptr spelling, int64 line)` | never returns | tag 1, `expected <spelling>`; the spelling is already in its printed form: `';'`, `'{'`, `identifier`, `integer literal`, `string literal`, `end of file` |
| `dg_fail_undefined(ptr name, int64 line)` | never returns | tag 4, `function <name> is not defined`; `name` is a cstr of at most 60 bytes |
| `dg_fail_unsupported_type(ptr name, int64 line)` | never returns | tag 1, `unsupported Language-1 type: <name>` |
| `dg_fail_region(int64 region, int64 need)` | never returns | tag 2, line `SL_CUR_LINE`; see section 7.3. `need` is the number of bytes required when known, else 0 |
| `dg_usage()` | never returns | writes the three usage lines of the primitive compiler to descriptor 2 and exits with status 2 |

Rules for the callers: tags are only 1, 2, 4, 6 (`TAG_GENERAL`, `TAG_CAPACITY`, `TAG_UNRESOLVED`, `TAG_HOST`); richer registry codes of later levels go inside the message text; the line is the line the language rules of `../../spec/primitive_language.md` section 10.2 prescribe; a message with a source name inside it (identifiers) is composed with `dg_fail_join` and the name cut at 60 bytes.

### 7.3 Capacity diagnostics

`dg_fail_region(region, need)` reproduces the truthful hint rule of the primitive compiler (`../../primitive/README.md`: a number is printed only when it is true). Let `N` be `SL_ARENA_MB` (17 when unset) and `size(M)` be `st_reg_size_for(region, M)`:

| Case | Message |
| :--- | :--- |
| `region` is `RG_SRC` and `need` is known (the whole input was measured): smallest `M` in `N+1..64` with `size(M) >= need` | `source buffer full; --arena-mb M would suffice` |
| same, no such `M` | `source is <need> bytes; --arena-mb 64 is the maximum and is not enough` |
| any other region or an unknown `need`: smallest `M` in `N+1..64` with `size(M) >= 2 * size(N)` | `<name> full; --arena-mb M enlarges it` |
| same, none, `N < 64` | `<name> full; --arena-mb 64 enlarges it` |
| `N = 64` | `<name> full; --arena-mb 64 is the maximum` |
| `region >= NREGIONS` | name `region`, need unknown |

`<name>` is the region's `RF_NAME`. A mapping failure is `cannot map arena: errno <n>` (`TAG_CAPACITY` for `ENOMEM` = 12, else `TAG_HOST`), line 0. A fatal internal inconsistency in the core is `internal error: ...` (tag 1, messages in `messages_extra.table`).

## 8. How parts and tests are assembled

### 8.1 Part files

A part is `<name>.vtra` in this folder, with a header (the leading `#` lines):

```text
# PART <name>            equals the file name without .vtra
# LEVEL L0               optional
# OWNER <id>             optional
# REQUIRES <a>,<b>|none  parts that must come earlier in order.txt; only those may be called
# PROVIDES <prefix>_*    every function, struct and buffer name must match
```

`order.txt` lists the part names in dependency order and is the only ordering authority. To add a part, a part owner sends the core author one line (or inserts the line at the position after the last part it requires and before the first part that requires it; nobody reorders existing lines). `sh ../../tools/amalgam.sh` checks headers, order, duplicate global names and the symbol budget and writes `../bootstrap_compiler.vtra`. Part files are not valid primitive source on their own (they use constant names).

### 8.2 Unit tests of a subset of parts

Dependencies guarantee that any part can be tested with only the parts it requires (transitively). The test layer `tests/bootstrap_compiler/core/` provides `mkunit.sh`, usable by every part owner:

```sh
sh tests/bootstrap_compiler/core/mkunit.sh -o OUT.vtra [-p part,part,...] MAIN.vtra
```

It takes the named parts (default: all parts of `order.txt`) in `order.txt` order, runs `tools/amalgam.sh --dir <scratch> --out ...` on them (so headers, order and budget are checked), appends the test main (constants in it are substituted with `constants.tbl`) and writes the complete primitive-level program `OUT.vtra`. The test then compiles it with `$PRIMITIVE OUT.vtra -o OUT --arena-mb 48`, runs it and compares its output with an independent oracle (coreutils, awk, printf, `sha256sum`). A test main defines `$fn:"main"(int64 argc, ptr argv) -> int64`; its own functions are named `t_<name>` and its locals follow the one-word rule.

### 8.3 Symbol budget

`amalgam.sh` prints the budget (every global, field, parameter and local counts once, because the primitive compiler never reclaims a symbol). The core parts together use 393 of the 32,768 live symbols (`README.md`); each part owner watches the total after adding a part. Keep locals few and functions short (at most 120 lines).

## 9. Typing cheat sheet for library code (primitive level)

| Fact | Consequence |
| :--- | :--- |
| `<`, `<=`, `>`, `>=`, `//`, `%` are signed only if the left operand's declared type is `int64` (a literal on the left takes the right operand's type); `>&s` is arithmetic only if the left operand is `int64` or a literal | declare hash and unsigned arithmetic locals `uint64`: `v // 10`, `h >&s 32`, `a < b` are then unsigned |
| `load_u8` yields `uint8`, so byte comparisons are unsigned | `load_u8(p) < 32` is a correct byte test |
| `uint8` and `bool` are narrowed only when stored into a `uint8`/`bool` variable, field, parameter or return | an expression like `load_u8(p) + 200` is 8-bit only after being stored |
| `-x` on a `uint8` or `bool` is `int64` | |
| `+`, `-`, `*` wrap modulo 2^64 | multiplication by `FNV_PRIME` needs no care |
| a non-void function must end with a `$ret` statement written directly in its body | restructure early returns with a result variable |
| a local or parameter named like any function, struct or buffer is an error | locals are one lowercase word, globals contain `_` |
| `name(args)` is always the global function | a local named `len` does not hide `sr_len` |
| a `$var` name stays visible to the end of its block; the same name cannot be declared twice in one function (even in nested blocks) | use fresh names per block or declare once at function level |
| at most 6 parameters and 6 call arguments; blocks and loops nest at most 64 deep | pass an argument block (`ptr`) when more is needed |
| a string literal is the address of its NUL-terminated bytes; `\xHH` and `\0` are allowed in it | tables of bytes are string literals |
