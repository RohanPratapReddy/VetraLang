# block_router: gaps

Built: the BPE tokens route (route 3) at block level and, in the second round, over a stream with a vocabulary (`cmp_br_encode_bpe`, `cmp_br_decode_bpe`, `cmp_br_decode_block_bpe`; tests `cmp_router_bpe`, 26 checks); the context mixing route 4 with run continuation (docs/platform/vvm/44, tests `cmp_router_cm` 18 checks, `cmp_cm` 12 checks). Document and instruction set classes in the class table.

* `cmp_br_encode` and `cmp_br_decode` (without a vocabulary) still refuse bit 48 / a BPE block: use the `_bpe` stream functions. A set may not carry both BPE blocks and a model set in one call (the `_bpe` functions do not take bit 34: untested combination).
* A neural block with BPE tokens is not possible (no predictor over a BPE vocabulary exists): refused at validation.
* The BPE route codes the raw block (no filter chain). A context mixing block has filter none; the other routes of a model set may use filters (the model learns the original bytes).
* Candidates: at most two filters per block beyond none (the ARM64 chain has four entries); delta only for unknown class blocks with the caller's stride. The gate decides raw before any coder (the model still learns the block).
* The zstd route stores a 29 byte frame overhead, so blocks below roughly 60 bytes are raw; the stock zstd codec limits the frame ratio to 1024 to 1.
* Single threaded: lanes are the host's job through the per block functions. A model set decodes a block only after its run start (run of at most 16 blocks); `cmp_br_decode_block` needs `out.len >= block_len` for a model set.
* The container is not a catalog codec id (EPUB and ZIP are offered through `container_unpack` by the caller).
