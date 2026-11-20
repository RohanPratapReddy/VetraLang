# vc_chain: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 14 section 2 anchors | subset: binary anchor records (`may_certify`, flags, `path_len`, interval); `trust.yml` parsing, layering, signed store digest and `signers` pinning are blocked |
| 14 section 4 chain building | subset: by keys, first matching candidate per issuer (no backtracking), cycle and length checks, 16 attempts cap |
| 14 section 5 time | done: skew, interval, nesting, anchor interval; the monotonic clock high-water mark and notary time are blocked |
| 14 section 6 steps 1 to 10 | done in `vc_validate` |
| 14 section 6 steps 11 to 13 | done as separate calls on the validated chain (`vc_check_subject`, `vc_chain_match_*`, `vc_chain_authority`); the zero authority case (`may_certify` with `source-recovery`) is left to the caller through `vc_anchor_may_certify` |
| 14 section 6 step 14 dual control | blocked: needs the approval counting of vc_recovery_audit |
| 14 sections 7, 9 purpose checks, cache | blocked: seal integration; caching intentionally not built |
| 21 conformance | open: the conformance matrix and pending conventions are not checked by tests |
| 20 section 10 negative vectors | done: V1 to V11 and V13 (tests/platform/vc/chain_vectors); V12, V15 only partly (V15 as `vc_vrl_epoch_check`) |
| rigorous tests | open: multi level chains (three CA levels), cycle, eight certificate limit, scope and constraint widening cases, name permit, every strict revocation case |
