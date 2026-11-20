# dcvbf_strip: status against docs/platform/dcvbf/9

The document was consulted through the prototype oracle and the format contract (section 6.4); it was not read line by line. A conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| the operation (remove 48 to 63, clear bit 12 and HAS_DEBUG, rewrite table and hashes) | done; demo_sum and convert strip to their plain fixtures byte for byte |
| step 6: the projection `core_hash` equals `plain_core_hash` of `DCVM` | blocked: there is no `DCVM`; the projection is verified by reading it back as plain VBF |
| identity relations (document section 2), irreversibility (section 3) | done by construction, not tested |
| downgrade resistance (section 4: seal binding of tag 0017, refusing a stripped module under a policy) | blocked: needs seal |
| operations that are not strips (section 5), interaction with sealing (section 6) | blocked |
| rigorous tests (stripped module with debug sections kept, hash of every projection, repeated strip) | open |

Update: `dcv_strip_result` (part `strip_result`) is the `Result[uint64, int64]` form of `dcv_strip`.

Done in `dcvbf_logic::checks`: downgrade check, projection check against `plain_core_hash`; the seal manifest binding stays blocked.

Update: `dcv_strip_inode` (part `strip_inode`) verifies with check 18 on the inode format (`dcv_ip_verify`) and strips kinds 48 to 64 (RLNK included); `INOD` and every core section keep their bytes (demo_sum strips to the plain fixture byte for byte). The seal bindings stay blocked.
