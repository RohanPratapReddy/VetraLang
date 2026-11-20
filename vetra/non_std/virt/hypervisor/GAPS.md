# virt_hypervisor: status of the document sections

Rigorous tests still to write: slot overlap and wrap table, device bus corpus, interrupt word table, state machine transition table, instruction decoder corpus.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 structs | subset | slot table words, device ranges, interrupt word, EPT permission check; capability bitmasks, register files, VMCS controls blocked |
| 3 state machine | done | `hv_next` |
| 4 classes | blocked | stubs answering 10834 (enable, create vm and vcpu, run, snapshot); EPT walk, exit dispatcher and emulator not built |
| 6 exit pipeline | blocked | needs hardware |
| 7 errors | done | band constants, fatal predicate |
| typed part (level 8) | done | `HvBackend` trait with `NoBackend`, `hv_boot`, `hv_run_loop` with a closure exit handler, `hv_map_slot`; real VMX/SVM, EPT walk and emulator need hardware |
