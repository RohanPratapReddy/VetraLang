# dcvbf_emit: status against docs/platform/dcvbf/4, 8, 15 and 16

The documents were consulted through the prototype oracle (`dcv2.py`, `dcvsrc.py`, `dcvrun.py`) and the format contract with its errata; documents 4, 8, 15 and 16 were not read line by line. A conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| emission: recovery sections from a tree, attached to the plain module | subset: done from a prepared model (the tree, tables, layout script and source map are inputs); no source parsing, no front end, no lowering driver hook |
| the demo_sum worked example (document 16) | done: the file is reproduced byte for byte (568 bytes) |
| back conversion, fidelity level one (canonical text) | done for the printer subset (module, import, language level, constants, structs, functions, `$var`, assignments, calls, if with else, while, return, break, casts, index, field, unary, binary, parentheses, one line blocks); verified on demo_sum and on the whole convert module (9468 bytes, all 22 functions) |
| fidelity level two (byte identical through the layout script) | done |
| fidelity level zero and the recompile check (`ERR_DCV_CORE_MISMATCH`) | blocked: needs the compiler front end and the lowering of the printed text |
| fidelity levels for comments, `RRES` residue, tool directives, doc comments, several files | blocked or subset: only blank line groups and line comments at position 0 are printed |
| check 18 recovery consistency | subset: checks 1 (core_uid_count), 2 (uid, literal and import references), 3 (names), 4 (segment counts), 6 (RAST structure), 7 (RTX2 needs RTX1), and 5 only for the function uids and entity and node ranges of `RMAP` (block and instruction indices are not compared with the decoded `FLOW`) |
| constructs outside the printer subset (generics, floats, traits, closures, `$match`, methods, overloads, enums, switch) | blocked; an unknown construct code is `ERR_DCV_SOURCE_INVALID` |
| conformance tests (document 15) and negative tests | open: only four small checks in `tests/platform/dcvbf/check.vtra` |

Done in `dcvbf_logic::checks`: fidelity check and the recompile check (`ERR_DCV_CORE_MISMATCH`) over a closure; the front end that produces the recompiled core stays blocked.
