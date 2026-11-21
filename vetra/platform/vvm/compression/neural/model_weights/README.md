# model_weights

Place for the trained predictor weights of the neural codec (binary format written by the model build step).

- Put the binary here as `predictor.bin` (git-ignored: it is larger than 1 GB).
- `sh pack_weights.sh` compresses it with `zstd -9` and splits it into parts below 90 MB: `predictor.bin.zst.part_aa`, `part_ab`, ... plus `predictor.bin.sha256` (digest of the original bytes). Commit and push the parts.
- `sh unpack_weights.sh` joins the parts, decompresses, and verifies the digest, restoring `predictor.bin`.
