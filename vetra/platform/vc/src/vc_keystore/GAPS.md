# vc_keystore: open points against the library document

Status words: done, subset (works for the stated subset), open (not built, rigorous test needed), blocked (needs another library, service or hardware).

| Document section | Status |
| :--- | :--- |
| 17 software keys | subset: key pair from seed and a sign and verify self check (`VC_E_KEY_UNAVAILABLE`) |
| 17 wrapped storage, passphrase KDF, OS keystores, hardware tokens (PKCS#11, enclaves), secret zeroization policy | blocked: stubs only; needs the file system and enclave libraries |
