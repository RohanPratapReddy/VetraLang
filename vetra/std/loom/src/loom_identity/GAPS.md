# loom_identity: status
Modules: bastion credentials ebpf_sensor iam identity key_catalog kms measured_boot pki security tenancy 
| Item | Status |
| :--- | :--- |
| enums, FSM transition tables, symbol registry | done (generated from the document) |
| structs, classes, traits, $async methods, $pl, $dec, $stmac macros | names only; methods are stubs returning the module fault code (generics, classes, async handles, OS and network effects not built) |
Rigorous tests still to write: every FSM table against the document transitions (reachability, no dead state), enum values against the document, stub fault codes against the band.
