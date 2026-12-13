# pbc: routines and micro routines (what happens to an instruction the back end cannot lower)

`pbc` compiles every instruction itself. When it has no direct lowering for one, it does not stop at once and does not guess: it goes through this order. The order is kept in two
places, because the two places can do different things:

- the layer that makes the intermediate form from the VBF operations (`pbc/compile/machine/from_vbf/routines.vtra`) writes the splits that need a **temporary**. A back end cannot make a
  temporary after the fact (it lays its frame out from the number of temporaries before it writes anything), so a piece that needs a new value is written here, where new temporaries are made;
- the back ends (`pbc/compile/machine/common/routines.vtra` and a small `routines.vtra` in each back end's folder) split what reaches them without a temporary, take an instruction from the
  reference table of the target, or stop.

| Step | When | What happens | Message |
| :--- | :--- | :--- | :--- |
| direct | the back end has the instruction | lowered as always | none |
| 1 | the instruction has a routine | it is split into smaller instructions; each piece goes through the order again | warning: `... split into smaller instructions, run in order` or `... that do not depend on each other, issued together` |
| 2 | the instruction is atomic (no routine) and the table of the target has a row | the row of `shared/reference` is written with the registers of the back end | warning: `... taken from the reference table` |
| 3, 4 | a routine whose pieces are not all direct | the pieces are the same recursion: each piece is direct, split again, or taken from the table, as its own case says (mixed) | one warning for each piece that needed it |
| 5 | none of these | the build stops and writes nothing | `error: unknown vbf/dcvbf command: ...` |

Warnings are given once for each kind of instruction on a run. The depth of the recursion is limited (6): a deeper chain is the error of step 5.

Every refusal that the layer of the VBF operations had of its own (a value wider than 8 bytes, an atomic operation on 8 bytes on a 32 bit core, a system call on firmware, a GPU operation on a
processor, gather and scatter, and the like) now says `unknown vbf/dcvbf command: <what>`, the error of step 5. Floating point on a core without a float unit (powerpc firmware, a riscv32
chip without the f or d extension) and the time counter on riscv32 and powerpc are no longer refused early: the instruction goes on to the back end, which takes it through the order, so
it is the table (the time counter has rows) or the same error.

## Routines written

| Instruction | Pieces | Where | Order of the pieces |
| :--- | :--- | :--- | :--- |
| float compare, greater / greater or equal | the same compare, less / less or equal, operands exchanged (a number that is not one keeps both false) | VBF layer and back ends | one piece |
| float compare, not equal | compare equal, then the result turned over (xor 1); not a number is unequal to everything | VBF layer (back ends: compare equal, logical not) | in order (the second reads the first) |
| float compare, less or equal | compare less, compare equal, then the two joined by or | VBF layer (needs two temporaries) | the two compares are independent and issued together; the join after them |
| float negate | the sign bit turned over: the bits of the float xor the sign mask (a constant needs a temporary) | VBF layer | one piece after the constant |
| vector instruction over blocks | one instruction for each lane, on a target with no vector instruction (every target but x86_64 and arm64) or when the class is refused | VBF layer | the lanes touch different places: independent, issued together |

"Sequentially or in parallel": the pieces of a routine are written in the order they depend on each other. `rt_independent` decides it from the pieces themselves: a piece is independent
of the earlier ones when it reads none of their results and writes none of their places. Independent pieces are written one after the other with nothing between, so that the processor can issue
them together, and the warning says so. The text of a back end is one instruction stream: pbc does not start threads, and no piece runs in parallel by itself.

## Table step by back end

| Back end | Table step |
| :--- | :--- |
| x86_64 | floating point add, subtract, multiply, divide, square root and the six compares, single and double; the time counter (`rdtsc`) |
| arm64 | floating point add, subtract, multiply, divide, square root, negate and the six compares, single and double (operands in `d0`/`d1` or `s0`/`s1`, scratch `d2`, integer result `x9`) |
| riscv64 | the same set (operands `ft0`/`ft1`, result `ft3` or `t0`, scratch `ft4` or `t2`) |
| riscv32 | all floating point on a chip with the f or d extension (`float.vtra`), the conversions included; the time counter (`rdcycleh`, `rdcycle`) |
| powerpc | the time counter (`mftbu`, `mftb`). No floating point: powerpc firmware has no float unit, so a float instruction ends in the error of step 5 |

A conversion between float and integer is taken from the table only on riscv32 (where it is the only way). On arm64 and riscv64 the rows saturate where the direct lowering traps (the check
for overflow), so a conversion that cannot be lowered directly there ends in the error rather than change what the program does. The riscv32 conversion rows have the same difference and are
listed in [audit/not-done.md](../audit/not-done.md).

## Testing the chain

`pbc build` and `pbc emit-asm` take `--refuse-direct=<names>`, a test option: the back end then treats these classes as having no direct lowering (names: `float_binary`, `sqrt`,
`compare_eq`, `compare_ne`, `compare_lt`, `compare_le`, `compare_gt`, `compare_ge`, `float_negate`, `float_convert`, `timestamp`, `vector`; any other name stops the program).
`tests/vdk/tools/pbc/reference/routines.sh` builds programs with each chain on x86_64, runs them, and requires the exit status of the direct build and the warning of the step; a program
with a conversion that is refused must stop with `unknown vbf/dcvbf command` and write no program. The compare program includes values that are not numbers.

## Floating point to integer with the check, atomics and blocks (what was open, now written)

**Float to integer with the overflow check.** The language's cast stops the program (the conversion trap) on a not-a-number and on a value that is outside the integer after cutting toward zero. The processors' own conversions *saturate* instead, so the rows of the reference table (the processor's instructions) cannot carry the check. `from_vbf/routines.vtra` (`na_checked_convert`) therefore makes the check first and then asks for the plain conversion:

1. the value is turned into a double if it is a single (exact);
2. it is compared with itself (a not-a-number is unequal to itself): trap;
3. it is compared with the two limits of the integer (exclusive: `-2^(b-1)-1` and `2^(b-1)` for signed, `-1` and `2^b` for unsigned; for a signed 64 bit integer the lower limit is `-2^63` and the compare is "less than"): trap when outside;
4. the conversion without the check follows, with a value in range, where saturating and cutting are the same.

This is done on `riscv32` always (its conversion row is the processor's saturating instruction), and on every back end when `--refuse-direct=convert_checked` (or `float_convert`) is given. With it, `arm64` and `riscv64` take the conversion from the table (`arm_table_convert`, `rv_table_convert`; keys `op/cvt/<from>_<to>`, built by `rt_convert_key`; rows for the unsigned 32 and 64 bit integers were added), and only when the check flag is not set. Tested: 252 value and type combinations through `compl` on x86_64 give the same status as the direct lowering (the split raises the same trap); the assembly of `arm64`, `riscv64` and `riscv32` assembles.

**Atomic operations without an instruction.** `na_atomic` (`from_vbf/instructions.vtra`) uses a lock when the core cannot do it: the cell `vx_atomic_lock` is one word in the data section, written only when an operation used it (`na_lock_cell`). It is taken with the 4 byte compare and exchange (`IR_ATOMIC_EXCHANGE_IF`, spinning until it reads 0) and released with a 4 byte atomic store of 0 (the method of libatomic). Inside it the value is read and written with ordinary 8 byte accesses; the 16 byte operations use two. The 16 byte forms trap when the address is not 16 byte aligned (as the x86_64 instruction does). On the cores without an operating system (`riscv32`, `powerpc`) the lock first masks the interrupts (the operation `IR_INTERRUPTS`, rows `op/interrupts_mask` and `op/interrupts_restore`: `csrrci`/`csrs` on `mstatus`, `mfmsr`/`mtmsr` with the external interrupt bit cleared) and gives them back as they were after the release, so a handler that interrupts the holder on the same core cannot wait for the lock for ever. **Limit:** the operations are atomic against each other, not against a plain store or load of the same memory by other code; non-maskable interrupts and traps are not stopped; on the targets with an operating system there is nothing to mask, so a signal handler that takes the lock while its own thread holds it would wait for ever. Force it on x86_64 to test: `--refuse-direct=atomic_wide`. Tested with `atomic_128.vtra` and `atomics.vtra` (same status as the direct code); `arm64`, `riscv64`, `riscv32` and `powerpc` output assembles.

**Gather, scatter and masked block operations.** These are already split: the reader of the container (`reader/decode.vtra`, the part that turns the tree form into the intermediate form) writes one access for each lane, a lane whose mask is zero jumping over its access, for every target except `riscv64-linux`, which gets vector instructions. The refusal `na_simd` used to give for them could not be reached: a probe built with a stop in the lane code was never hit by `compl` containers, and the lane loops are visible in the output (labels counted down from 65000 are the reader's). Run: `simd_memory.vtra` (gather, scatter, masked load and store) gives status 0 on x86_64 both direct and with `--refuse-direct=vector`, and its output assembles for arm64, riscv64, riscv32 and powerpc. Not run: the vector-instruction form on `riscv64-linux` (no such machine here).

## Floating point on a core with no float unit

There is no instruction and no table row on `riscv32` without `f`/`d` or on `powerpc` firmware, so the order ends in the error. Two ways out:

- **Directly**, give the chip a float unit: a chip file whose `isa` names it (`rv32imafc` single, `rv32imafdc` double) makes the rows of the reference table usable (`--chip float_chip.chip`).
- **Indirectly**, call the integer-only functions of `library/core/soft_float.vtra` (module `soft_float` of the core library, built on every target above 16 bits). A number is the bit pattern in a `uint64` (the low 32 bits for a single). The functions are `soft_float_add_double`, `_subtract_`, `_multiply_`, `_divide_`, `_square_root_`, `_compare_` (returns -2 unordered, -1, 0, 1), `_negate_`, the same with `_single`, `soft_float_single_to_double`, `soft_float_double_to_single`, `soft_float_double_from_signed`/`_unsigned`, `soft_float_single_from_signed`/`_unsigned`, and `soft_float_to_integer_checked(bits, single, integer_bits, signed, &valid)` (the language's check: `valid` false on not-a-number or out of range) and `soft_float_to_integer_saturated`. Results are those of round to nearest even; a not-a-number result is the quiet one with a zero payload; the flags are not kept. A program that wants a float operation writes `$import: core;` and calls these, or a front end can be told to emit the calls.

Tested (`tests/vdk/tools/pbc/reference/soft_float.sh`): random patterns of both formats (normal, subnormal, huge, infinite, not a number, few bits set), 60000 rounds of sum, difference, product, quotient, compares, conversions between the formats and from and to integers, against the float unit of x86_64: every result equal (a not-a-number result matches any not-a-number). The square root is checked by perfect squares and a relative bound (mvc has no hardware square root to compare with). The library assembles for `riscv32` and `powerpc`; it was not run there (no emulator). **Not done:** the translation does not put the calls in by itself; code size is large on `powerpc` (about 4 million lines of assembly for the whole library, because its memory is accessed byte by byte) and on `riscv32` (about 220 thousand).
