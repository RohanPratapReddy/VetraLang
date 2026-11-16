# vc_issue: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 15 section 2 CSR format | done |
| 15 section 3 proof of possession | subset: the Ed25519 signature; the challenge wrap for `enc_key` is blocked (needs the DCVBF wrap construction) |
| 15 section 5 procedure | subset: steps 1, 3, 6 to 8 and the self parse; the out of band identity check, second approval, random serial from the CSPRNG (the caller passes the serial) and ledger are blocked |
| 15 sections 6 to 8 enrollment, issuer records, policies | blocked: online services and persistence |
| 20 section 7 | done: CSR reproduced byte for byte and the holder certificate issued from it equals the document bytes |
