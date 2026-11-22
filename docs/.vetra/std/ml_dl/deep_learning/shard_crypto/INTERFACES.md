# deep_learning shard_crypto: interfaces

Import `$import: $sm::deep_learning::shard_crypto;` (compile with `--root sm=<vetra>/std/ml_dl --root cr=<vetra>/std/crypto`, language level six). Built: `alm_decrypt_shard` (ChaCha20-Poly1305 open of one layer shard, tag verified first; ERR_AIRLLM_AEAD_DECRYPT_FAILED, ERR_AIRLLM_MANIFEST_NOT_FOUND for wrong lengths). Kept out of the base facade because the engines import the base without the crypto root.
