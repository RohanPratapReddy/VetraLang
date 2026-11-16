# seal_keystore: interfaces and conventions

Facade `../seal_keystore.vtra`, parts in this folder. Import `$import: $sl::seal_keystore;`. Level `$lang: 4;`. Everything lives in memory; no file or operating system store exists yet.

## Names

`trust`: `SealTrust` (eight entries: full 32 byte key, scope mask, not_after, revoked flag, release counter mark), `seal_trust_init/add/find/revoke/set_mark`, `SEAL_TRUST_SCOPE_SIGN`, `seal_trust_chain_stub` (always `ERR_SEAL_UNTRUSTED_SIGNER`).
`recipient`: `SealRecipient` (seed, public key, key id), `seal_recipient_init/wipe`.

## Rules

* A trust decision compares the full public key; the 16 byte key id is a lookup hint only.
* The release counter mark is per signer here, not per `(signer, product_id)`.
