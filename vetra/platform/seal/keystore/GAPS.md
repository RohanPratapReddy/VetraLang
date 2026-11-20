# seal_keystore: gaps against docs/platform/seal/4 and 8 (key stores)

| Section | State |
| :--- | :--- |
| 4 keys: identity key, installation key, group keys, enrollment | subset: one recipient key in memory (`SealRecipient`); generation, enrollment, import and export are blocked on the agent and on CLI key commands |
| 4 trust store, scopes, validity, revocation, rollback mark | subset: in memory, eight entries, scope bit `seal-sign` only, mark per signer |
| 4 distribution (key sync, revocation list sync) | not built |
| VC chain check of an attached certificate (V6 causes `ERR_VC_*`) | blocked: stub `seal_trust_chain_stub`; `platform/vc` (vc_chain) is being built; wire it when its INTERFACES.md names a chain validation call |
| persistent stores, files `.SPWD`, `.secrets`, platform stores | not built (see seal_hardening) |

Rigorous tests still to write: full store, revocation then verify, rollback mark per product, expiry windows, key id collision (hint only), wipe.
