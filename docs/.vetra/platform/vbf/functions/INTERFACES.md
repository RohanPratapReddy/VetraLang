# vbf_functions: interfaces and conventions

Facade `../functions.vtra`, parts in this folder. Import: `$import: $vbf::vbf_<module>;` with `--root vbf=<vetra>/platform/vbf --root sc=<vetra>/std/core` (add `--root bt=<vetra>/platform/vdk/lib` and `--root tk=<vetra>/tests/stdlib/support/text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Conventions of the concrete subset

| Final spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Function { blocks: Vec<Block>, ... }` | `VbfBody`: one function decoded at a time into flat arrays (4096 values, 1024 blocks, 4096 instructions, 16384 operands, 2048 edges) | growable collections |
| typed operands (enum) | operand kind byte (`v t s u b m X L E`), payloads `a_x`, `a_y` | payload enums |
| value types | row ids of the module type pool; structural equality is id equality | none |

## Exports

`shape`: `VbfBody`, `VBF_BODY_*`, `VBF_NONE`. `typing`: `vbf_infer`, `vbf_tf`. `decode`: `vbf_body_decode`, `vbf_unzz`. `cfg`: `vbf_body_check_cfg`, `vbf_body_succ`.

## Behaviour contracts

Block parameters are not stored: the parameters of block `b` are the types of the arguments of the first incoming edge in decode order (the A flag and argument count are written only on that edge). Operand distances count back from the number of values defined so far. `vbf_body_decode` reports rows V3.05, V5.05, V9.02 to V9.05, V10.01 to V10.03, V10.08, V10.10, V11.01, V12.xx; `vbf_body_check_cfg` reports V10.04, V10.07, V10.09, V11.02 and V16.02. The layout is the reverse postorder with successors visited in reverse operand order.

`typing_extra`: `vbf_infer_atomic` (opcodes 98 to A9: V2.01 feature, V12.02, V12.05, V12.11), `vbf_infer_vec` (B0 to B9 and 100 to 1FF: V12.08, V12.11, V12.22 to V12.25), `vbf_vec_mask_of` (mask type of a vector type). The decoder reads the byte `FE` then a ULEB as an extension opcode (instruction opcodes are 16 bit, `i_op`), and the operand letters `o` (order byte, kind 111) and `U` (immediate list, kind 85, stored in `lpool` raw, count in `a_y`).
