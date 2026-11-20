# virt_enclave: status of the document sections

Rigorous tests still to write: policy check order table, constant time comparison, seal rollback table, state machine transition table, quote parsing corpus (SGX, TDX, SNP).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 structs | subset | `EnPolicy`, `EnEvidence` flat records; quote, sealed envelope, page metadata blocked |
| 3 state machine | done | `en_next` |
| 4 classes | blocked | stubs answering 10880; quote signature verification, AES-GCM sealing, key broker not built |
| 6 attestation pipeline | blocked | needs hardware and collateral services |
| 7 errors | done | band constants, retryable predicate |
| typed part (level 8) | done | `TeeDriver` trait with `NoTee`, `en_attest`, `en_build`, `en_measure_chunks`, float64 `en_tcb_margin`; quote signature, sealing and hardware calls still need hardware |
