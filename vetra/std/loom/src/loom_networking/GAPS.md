# loom_networking: status
Modules: bgp_anycast broker cdn client_sdk decoy dns edge_ingress egress gatekeeper mesh_sidecar nat_relay net_registrar netsvc polyglot_ipc registry rpc topology transport 
| Item | Status |
| :--- | :--- |
| enums, FSM transition tables, symbol registry | done (generated from the document) |
| structs, classes, traits, $async methods, $pl, $dec, $stmac macros | names only; methods are stubs returning the module fault code (generics, classes, async handles, OS and network effects not built) |
Rigorous tests still to write: every FSM table against the document transitions (reachability, no dead state), enum values against the document, stub fault codes against the band.
