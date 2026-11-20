# vbf_operations: interfaces and conventions

Facade `../operations.vtra`, parts in this folder. Import: `$import: $vbf::vbf_<module>;` with `--root vbf=<vetra>/platform/vbf --root sc=<vetra>/std/core` (add `--root bt=<vetra>/platform/vdk/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Exports

`table`: `vbf_ops_init`, `vbf_op_class/name/tpl/pure`, `vbf_op_by_name`, `vbf_op_assigned`, `vbf_op_imm_of`, `vbf_op_commutes`, `vbf_op_imm_fits`, `VBF_CLASS_*`, `VBF_OP_*` (the opcodes the checks name; the rest are table rows).

## Behaviour contracts

One row per implemented operation: opcode, mnemonic, operand template (letters `v t s u b m X L E f F C o U`: `f` float flags byte, `F` float bit pattern, `C` constant pool index, `o` memory order byte, `U` list of lane immediates; opcodes `0x100` to `0x1FF` are the extension space, encoded `FE` plus ULEB; the table holds 512 slots), class (value, effect, control) and purity (used by V2-01). The opcode numbers are the assignments of the operation appendix of the format contract; an assigned opcode that is not in the table is reported as V9.05 (assigned, not implemented) and any other as V9.02. Purity follows the prototype: unsigned divide and remainder are pure, signed forms, loads, bounds, trap.if and calls are not. The typing of each operation is in `functions/typing.vtra` because decoding needs it; this module is the table.
