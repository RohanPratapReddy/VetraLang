# block_router: gaps

Built in the gap closure round (tests `cmp_router_bpe`, `cmp_router`): the BPE tokens route (route 3, `coder/bpe_route.vtra`): a block is tokenized with a caller supplied merge priority vocabulary and the ids are stored in a complete rank_pack frame; it competes with raw, zstd and neural by the strictly smallest stored length; the class table has the document and instruction set classes (PDF, markup, EPUB, RISC-V, the ARM64 field class split).

* The BPE route is a block level API (`cmp_br_block_encode_bpe`, `cmp_br_block_decode_bpe`) that takes the vocabulary (pair table to encode, image and view to decode). The whole stream functions `cmp_br_encode` and `cmp_br_decode` carry no vocabulary and still refuse option bit 48 (`ERR_CMP_NOT_IMPLEMENTED`); a routed set that holds a BPE block decodes only through the block API.
* A neural block with BPE tokens is not possible (no predictor over a BPE vocabulary exists): such an entry is refused at validation (`ERR_CMP_BAD_FRAME`).
* The BPE route codes the raw block (no filter chain): the BPE tokens of a plane filtered block are not tried.
* Candidates: at most two filters per block beyond none (the ARM64 chain has four entries); delta only for unknown class blocks with the caller's stride. The gate decides raw before any coder.
* The zstd route stores a 29 byte frame overhead, so blocks below roughly 60 bytes are raw; the stock zstd codec limits the frame ratio to 1024 to 1.
* The container is not a catalog codec id. EPUB and ZIP content is offered through `container_unpack` by the caller (the class table sets `unpack` for ZIP and EPUB).
* Single threaded: lanes are the host's job through the per block functions (or the lockstep driver of `neural_blocks`).
