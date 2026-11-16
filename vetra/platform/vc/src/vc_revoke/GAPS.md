# vc_revoke: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 16 section 2 VRL format | done: parse, canonical encoding, signing, verification, entry order and shape |
| 16 section 3 use | subset: lookup of serial and key entries, epoch rollback check (as `VC_E_TRUST_STORE`), strict staleness; installing a VRL into a store, `revocation-feed` anchors and `may_revoke` authorization of the issuer are blocked (store persistence) |
| 16 sections 4 to 6 short lived VCs, rotation, expiry, incident procedures | blocked: workflow and CLI |
| 20 section 8 | done: VRL file reproduced byte for byte (tests/platform/vc/chain_vectors) |
