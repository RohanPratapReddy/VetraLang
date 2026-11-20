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

## Inode format (revision 2.2, `stream_emit`, `inode_print`, `inode_attach`, `inode_verify`)

| Item | Status |
| :--- | :--- |
| recovery sections from inode table, token list and source map, per unit streaming, unit hashes | done (RSRC, RNAM, RTRV, RLIT, RAST, RIMP, RTX1, RTX2, RSYM, RRNG, RTOK, RLNK); RMAP is written empty (instruction origins need the lowering driver); RRES, RPAR rows are not produced |
| printer by inode id, canonical text (level one), layout script derived by diff (level two) | done; exact on demo_sum (canonical fixture, source bytes); constructs are printed from tokens, so every construct class prints as far as the front end supplies tokens; the spacing rules are the subset of `inode_print.vtra` (no wrapping of long lines, no alignment, `exact` mode is the recorded spelling plus the layout script) |
| level zero recompile | hook `dcv_ip_recompile` returns `ERR_DCV_UNSUPPORTED_FEATURE`; `vdk/frontend` has no driver entry yet |
| `expanded` print mode, RRES excluded source, tool directives, several files, EOL other than LF | open (tokens of tool lines print as comments; one file, one EOL) |
| limits | 128 inodes, 1024 tokens, 512 trivia rows, 32 KiB source, 256 layout ops |
| old path on an inode file | `dcv_verify` of the tree path is not meant for inode files (its printer is not hardened against foreign trees and can trap); use `dcv_ip_verify` |
| VBF library | `vbf_ino_close` clears flags with the mask 0xFE and so drops flags above bit seven (BODYNODE, GENERATED); `vbf_read` now accepts kinds 60 to 64 inside the DCV window |

Update: `RMAP` of the inode writer now carries the entity rows (uid map); `RRES` is written from staged entries and read by `dcv_load` (kind 57 optional, check 11 in `dcv_vf_checks`). Level zero for the grown converter subset (floats, constants, buffers, array and struct literals, enums, memory intrinsics, range for) is tested in `tests/platform/dcvbf/check_ext.vtra` through `dcv_recompile_check`. Open: instruction origin rows, several files, `expanded` mode for residue.
