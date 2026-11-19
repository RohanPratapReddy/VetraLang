# loom_architecture: status
| Item | Status |
| :--- | :--- |
| 0.1 topology | not code (diagram) |
| 0.2 manifest, Deadline, CancelToken, SpanId | done as structs; Option[..] and AtomicBool become plain fields (generics, atomics) |
| 0.3 tiers and classes | done as tables |
Rigorous tests still to write: deadline arithmetic edges, cancel tree propagation.
