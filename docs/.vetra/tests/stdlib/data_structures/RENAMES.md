# Renames in tests/stdlib/data_structures

File names may not contain digits (layout rule), the element type suffixes of the container functions (`_u8 _u32 _i64 _u64`, in code only) do. The generated test units use these labels instead:

| Suffix in code | Unit label |
| :--- | :--- |
| `u8` | `byte` |
| `u32` | `half` |
| `i64` | `signed` |
| `u64` | `wide` |
| `i64` min heap | `signedmin` |
| 130 bit bitset | `bits` |
