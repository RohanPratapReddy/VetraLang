# neural loader: predictor weight blob mount

Code: `vetra/platform/vvm/compression/base/neural/loader.vtra`; test `tests/platform/vvm/compression/cmp_neural_loader` (18 checks).

The trained blob is produced later by the owner at `vetra/platform/vvm/compression/base/neural/model_weights/predictor.bin` (restored by `model_weights/unpack_weights.sh`, which checks `predictor.bin.sha256`). It is not in the repository yet and no weights are invented. The engine reads no file and allocates nothing: the caller reads the file and mounts it.

- `cmp_tf_default_path() -> str`: the path above.
- `cmp_tf_inspect(blob, &CmpRes)`: stateless format check (magic, version, dim and window 1..32, snap 1..12, shifts 0..24, reserved zero, exact length; bounds are checked before any product so nothing overflows). r.n = dim, r.aux = window.
- `cmp_tf_mount(&CmpTf, blob, model_id)`: inspect, register, compare the SHA-256 over the whole blob with the expected 32 byte `model_id`; `ERR_CMP_MODEL_MISMATCH` leaves the predictor unmounted; wrong id length or format error is `ERR_CMP_BAD_PARAMS`.
- `cmp_tf_section(&CmpTf, which, &CmpRes)`: offset and length of E, P, Wq, Wk, Wv, Wo inside the blob.

Zero copy: the mounted predictor borrows the blob (no tensor is copied); the blob must outlive the mount. Hostile input: every truncation, extension, header field mutation and single bit flip of a small blob is rejected or fails the digest check; none crashes.
