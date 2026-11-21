# backends: interfaces

Every emitter appends to an `Emit` (`em_init(&Emit, &uint8, cap)`); a write past the end sets `e.err` to E9980 and writes nothing. Status values are `int64`: 0 success, else a code of `targets/ids.vtra`
(E9900 unknown target, E9901 OS combination not offered, E9902 capability missing, E9926 fallback taken (warning), E9928 ABI mismatch, E9980 buffer full, E9981 bad operand, E9982 operation outside the subset).
Program records for the CPU lowerings: five words `[op, dst, a, b, c]`, opcode bytes of VBF `6-operation-set` (`select/ops.vtra`). Entry points: `xe_lower`, `ae_lower`, `xe_exec_call`, `gpu_emit_elementwise|reduce|matmul`,
`elf_write`, `pe_write`, `macho_write`, `macho_universal`, `vfat_write`, `vdev_write`, `vdev_check`, `caps_baseline`, `caps_encode`, `sel_mnemonic`, `sel_tile`, `fb_select`.
Identifier spelling: no digits (`x_` rows are x86-64, `a_` rows AArch64, `xe_`/`ae_` encoders); text tables use digit free words.
