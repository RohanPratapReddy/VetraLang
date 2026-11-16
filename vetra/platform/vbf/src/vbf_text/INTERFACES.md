# vbf_text: interfaces and conventions

Facade `../vbf_text.vtra`, parts in this folder. Import: `$import: $vbf::vbf_<module>;` with `--root vbf=<vetra>/platform/vbf/src --root sc=<vetra>/std/core/src` (add `--root bt=<vetra>/bootstrap/lib` and `--root tk=<vetra>/tests/stdlib/support_text` for the test units). Every part also imports on its own. Language level 1 (the units compile at `$lang: 1`).

## Exports

`out`: `VbfOut`, `vbf_o_*`. `lex`: `VbfTx`, `vbf_tx_*`. `print`: `vbf_text_print(m, out, &n, d) -> int64`, `vbf_text_feature`, `vbf_text_extflag`. `parse`: `vbf_text_parse(m, text, d) -> int64`.

## Behaviour contracts

The listing is the one of the prototype and the format contract (section 7): header lines, `compress KIND vlz` for compressed sections (decided in the prototype errata), imports, types, entities, exports and the functions with their blocks. `vbf_text_print` needs a module read by `vbf_read` and prints byte for byte; a block parameter type that is not in the table is spelled structurally (`ptr(i8, tier 0)`). `vbf_text_parse` encodes the bodies while it reads (operand distances, edge flags, memory flags) and trusts the listing to be canonical; a malformed line fails with check text, rule T1.01 and the line number in the insn field. Native identities are spelled byte reversed.
