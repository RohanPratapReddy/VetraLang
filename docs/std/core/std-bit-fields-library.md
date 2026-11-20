# BIT FIELDS LIBRARY ($std::bit_fields)

- **NOTE**: One function module for integer bit manipulation found in several source libraries: the standard Fortran bit intrinsics (the origin of the field operations here), the C++ `<bit>` header, Rust integer methods, Java `Integer`/`Long`, Go `math/bits` and Python `int` methods. Pure `COMPUTE`, no allocation.
- **NOTE**: Snake_case, prefix `bf_` for the Fortran-shaped field operations. The width-specific counting, rotation and byte swap functions already exist in `memory_ops_casting` (`std-memory-ops-and-casting-library.md`) and the byte dtype; this module does not repeat them (section 2.5 is the map).

## 1. Purpose and internals
Values are held zero extended in a `uint64`; `bits` (8, 16, 32 or 64) plays the role of `bit_size`. Reference algorithms: field extraction is shift and mask (`ibits`); `mvbits` clears the target field then ORs the shifted source field; `ishftc` rotates only the rightmost `size` bits (left shift by `shift mod size`, the remaining bits unchanged); `shifta` fills with the sign bit; `dshiftl`/`dshiftr` shift the double word `i:j` and keep one word; `merge_bits` is a bitwise select; `maskl`/`maskr` build left or right aligned runs. Shifts by `bits` or more give zero (Fortran) while the hardware instruction would wrap; the module checks the count.

## 2. Mapping
### 2.1 Single bits and fields
| Fortran | C++ | Rust | Java | Go | Python | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `btest(i,pos)` | `(x>>p)&1` | `x>>p&1` | `(x>>>p)&1` | same | `(x>>p)&1` | `bf_btest(i, pos)` |
| `ibset`, `ibclr` | `x\|=1<<p`, `x&=~(1<<p)` | same | `\|`, `&~` | same | same | `bf_ibset`, `bf_ibclr` |
| `ibits(i,pos,len)` | `std::bitset`/shift-mask | shift-mask | `Integer.bitCount`-free mask | shift-mask | shift-mask | `bf_ibits` |
| `mvbits(from,fp,len,to,tp)` | — | — | — | — | — | `bf_mvbits` (returns new `to`) |
| `bit_size(i)` | `numeric_limits::digits` | `T::BITS` | `Integer.SIZE` | `bits.UintSize` | `int.bit_length` (value only) | the argument `bits` |
### 2.2 Shifts
| Fortran | C++ | Rust | Java | Go | JavaScript | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `shiftl`, `shiftr` | `<<`, `>>` (unsigned) | `<<`, `>>` | `<<`, `>>>` | `<<`, `>>` | `<<`, `>>>` | `bf_shiftl`, `bf_shiftr` |
| `shifta` | `>>` (signed) | `>>` (signed) | `>>` | `>>` (signed) | `>>` | `bf_shifta` |
| `ishft(i,s)` | sign directed shift | — | — | — | — | `bf_ishft` |
| `ishftc(i,s,size)` | `std::rotl` on full width only | `rotate_left` (full width) | `rotateLeft` | `bits.RotateLeft` | — | `bf_ishftc` (any `size`) |
| `dshiftl`, `dshiftr` | funnel shift (`__builtin_*`) | `funnel_shl` (unstable) | `Long.compress`-free | — | — | `bf_dshiftl`, `bf_dshiftr` |
### 2.3 Masks, select, parity
`merge_bits` -> `bf_merge_bits`; `maskl`, `maskr` -> `bf_maskl`, `bf_maskr`; `poppar` -> `bf_poppar`; `popcnt` -> `bf_popcnt` (also C++ `std::popcount`, Rust `count_ones`, Java `bitCount`, Go `bits.OnesCount`, Python `int.bit_count`); `leadz`, `trailz` -> `bf_leadz`, `bf_trailz` (zero gives `bits`).
### 2.4 Reductions
`iall`, `iany`, `iparity` -> `bf_iall`, `bf_iany`, `bf_iparity` over `&[uint64]`; the bitwise functions `iand ior ieor not` are the operators `& | ^` and `^ mask`.
### 2.5 Names that live elsewhere
`countl_zero countl_one countr_zero countr_one bit_width bit_ceil bit_floor has_single_bit rotl rotr byteswap reverse_bits parallel_deposit parallel_extract` of C++ and Rust (`leading_zeros`, `trailing_zeros`, `swap_bytes`, `reverse_bits`, `pdep`), Java (`numberOfLeadingZeros`, `reverse`, `reverseBytes`, `highestOneBit`, `lowestOneBit`, `rotateLeft`), Go (`Len`, `LeadingZeros`, `Reverse`, `ReverseBytes`, `RotateLeft`) and `memory_ops_casting` names (`*_u8` to `*_u64`). Go `Add64`, `Sub64`, `Mul64`, `Div64` (carry arithmetic): `hash_mul128` and the wide integer rung. Floating point model intrinsics (`epsilon`, `nearest`, `spacing`, `set_exponent`, `rrspacing`): `numerics_float`.
## 3. Error band
`ERR_BITF_RANGE` 1 (circular field wider than the word).
## 4. Reverse engineered design in Vetra code format
```vetra
$fn:"bf_ishftc"(uint64 i, int64 shift, uint64 size, uint64 bits, &int64 status) -> uint64;   # built
$fn:"ishftc"[T: UnsignedInt](T i, int32 shift, uint32 size) -> T;                         # generic form for the generics rung
```
## 5. Edge cases and notes
`ishft` with a count of `bits` or more returns zero; `ishftc` with `size` 0 means the whole word in this port (Fortran requires `size` > 0); `shifta` of a count above the width yields all sign bits; `leadz(0)` is `bits`. No platform dependence, no timing dependence on secrets is promised (loops depend on the value).
## 6. Test plan
`tests/stdlib/misc_modules/bit_fields_basic`: the standard's example results for every function. Later: exhaustive 8 bit comparison against a table model, random 64 bit identities (`mvbits` then `ibits` returns the field).
