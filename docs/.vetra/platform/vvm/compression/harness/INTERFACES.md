# harness tests: interfaces

Folder `vetra/tests/platform/vvm/compression/harness` (own `run.sh`, `build_unit.sh`). Ledger rows 050, 060, 081, 093, 167 (198, 199, 244 are claims).

- `fixtures/*.json`: exchange vectors made by the LLM side scripts (fields `blob_hex`, `input_hex`, `frame_hex`, `model_id_hex`, `block_len`, `filter`, `filter_arg`); copied unchanged. Add a vector by dropping a file there.
- `vector_exchange.sh [fixture ...]`: fills `vector_unit_template.vtra` from each fixture (sed), builds and runs it: blob registers, model id equals the blob digest, the frame decodes to the input, the input re-encodes to the same frame bytes, checksum, model identity and coder byte attacks. Prints `vectors: <n> fixtures, <f> failed`.
- `run.sh`: gate = `vector_exchange.sh` plus a negative control (a tampered fixture must fail).
- `cross_host_determinism.sh` (not in the gate): builds `determinism_encode`, runs it on host A and host B (`HOST_A_RUN`, `HOST_B_RUN` command prefixes such as `ssh user@host`; `STAGE_DIR` visible from both), requires equal output, then decodes host A's frames on host B (`determinism_decode_template.vtra` filled by the script) and compares digests. Defaults rehearse both hosts locally with different environments. Shared code: `determinism_common.vtra`.
- `perf_report.sh` (not in the gate): ratios and median wall time of the fixed inputs; no thresholds.

## Gap closure round additions

`cross_host_bundle.sh pack DIR` / `verify DIR` (and the standalone `DIR/verify.sh`), `perf_large.sh` with `perf_large_unit.vtra`; `run.sh` packs and verifies a bundle and checks a tampered one fails. Environment of `verify.sh`: `MAX_CORES`; of `perf_large.sh`: `KIB`, `SLOW_KIB`, `CONFIGS`, `KINDS`.
