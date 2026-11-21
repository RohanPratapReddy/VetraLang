# dcvbf_sections: status against docs/platform/dcvbf/3 and 6 (contract section 6.2)

The contract with its errata and the prototype were the sources; documents 3 and 6 were not cross-checked line by line, nor were 5 and 7 (section layouts only). A conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| `RNAM` (uid keyed rows, implied roles, source only rows) | done; roles 0 to 8 and the others up to 14 are accepted, role 6 (temporary with `temp_origin`) is refused with `ERR_DCV_UNSUPPORTED_FEATURE` |
| `RLIT`, `RIMP`, `RTRV`, `RAST`, `RMAP`, `RSRC` encode and decode | done for one source file; `RIMP` without alias or selections; `RTRV` positions 0 to 5 and kinds 0 to 5 are stored, only blank line groups and line comments at position 0 are printed |
| `RAST` attribute value types 0 to 10 | done (decoded; the writer emits operator, tag byte, literal, uid, inline flag, import reference) |
| `RTX1`, `RTX2` with VLZ and dictionary ids one and two | done (byte identical to the oracle for demo_sum and convert) |
| multiple source files (`file_count` above one), eol other than LF, BOM flag, `fmt` index beyond one tool line | blocked (`ERR_DCV_UNSUPPORTED_FEATURE`) |
| `RRES` residue, segment S7 (text references) | blocked |
| deriving the layout script (diff of canonical and original text) and the source map (instruction origins) | blocked: both are inputs of the model; the front end and the lowering driver produce them |
| name uid assignment rules of the front end (lowest live value, source only names, F7 nominal types) | blocked: front end |
| rigorous tests (every decode rule with a mutated section, count versus remaining byte limits, node counts at capacity, all attribute types) | open |

| RSYM, RRNG, RTOK, RPAR (revision 2.1, part recovery_rows) | done: tables, encode, decode, cross check; recovery feature bits 4 to 7 are assigned here (the document lists the bits without numbers) |

Update: limits of RSYM (128 symbols, 1024 uses), RRNG (1024 ranges), RTOK (64 units, 1024 tokens) and RLNK raised for the inode format; the byte layouts of revision 2.0 and 2.1 are unchanged.

Update (uid map, residue): `RMAP` entity rows (uid and node, up to 128, uid below the inode count in the inode format) are written by the inode emitter for every named function and global inode; instruction rows still need the lowering driver. `RRES` (kind 57) is done: `dcv_res_stage`, `dcv_res_apply` (role 7 name rows at uid core plus k), `dcv_enc_rres`, `dcv_dec_rres`, `dcv_res_check` (checks 9 and 11: node in range, not mapped by RMAP, role 7 row present); the inode writer emits it when entries are staged. RMAP file index rows are checked to stay in the single file. Still blocked: `RSRC` with more than one file (the text layout S2 and S3 and the layout script are per file), eol other than LF, `RRES` entries produced by the front end (no source of residue).
