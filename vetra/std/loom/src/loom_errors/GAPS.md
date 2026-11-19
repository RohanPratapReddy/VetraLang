# loom_errors: status

| Section | Status | Notes |
| :--- | :--- | :--- |
| 13 enum `LoomError` | done | 200 constants |
| 13.1 matrix | subset | name, category, policy; the diagnostic condition text is not embedded |
| `@error_band` attribute and `Result` payload enum | blocked | attribute checking in the compiler; constants stand in |

Rigorous tests still to write: every code against the matrix row, band edges 10699 and 10900, duplicate and gap scan of the constants.
