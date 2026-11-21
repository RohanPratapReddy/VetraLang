# content_classify: interfaces

Code `vetra/platform/vvm/compression/content_classify/` (sub-modules `detect`, `planes`); import `$vvm::compression::content_classify`. Design: `docs/platform/vvm/25` section 5. Test: `cmp_classify` (68 checks).

Classifier: `cmp_cc_classify(block, &CmpRes)` (r.n = class: unknown 0, text 1, ELF 2, Mach-O 3, PE 4, zstd 5, gzip 6, zip 7, png 8; r.aux = architecture: none 0, variable length 1, fixed word 2, other 3), `cmp_cc_bypass(class)` (compressed classes), `cmp_cc_filter_for(class, arch)` (plane kind 1 or 2 or 0). Header readers never read past the block; short or inconsistent headers are "not this format"; text = at least 85 percent printable ASCII, tab, line feed, carriage return over the first 65536 bytes.

Plane filters: `cmp_cc_plane_apply(kind, src, dst, &CmpRes)` and `cmp_cc_plane_invert(src, dst, &CmpRes)`; container = 20 byte header (kind, orig_len, plane lengths) + planes A, B, C + verbatim tail, always `orig_len + 20` bytes. Kind 1 (variable length instruction streams): A = prefixes and opcodes, B = ModRM and SIB, C = displacement and immediates, from a total simplified layout decoder (every byte string parses); kind 2 (fixed 32 bit words): A = opcode bits 31..22, B = register bits 9..0, C = immediate bits 21..10 in groups of four words, bit packed. Decode is canonical: only containers that apply would write are accepted (tested: every header mutation is rejected or is itself a canonical container; tail holding a whole instruction rejected).

Tests: hand derived planes for 12 instruction forms, known answers of the fixed planes from an independent bit string model, inverse over 280 generated inputs (random, opcode rich, constants, overlapping escapes and prefixes), hostile containers.

## Gap closure round additions (design: docs/platform/vvm/43)

| Function | Purpose |
| :-- | :-- |
| `cmp_cc_x86_length(b, at)` | instruction length at an offset (x86-64 decoder, `planes/x86_length.vtra`) |
| `cmp_cc_rv_length(w)`, `cmp_cc_rv_masks`, `cmp_cc_arm_masks`, `cmp_cc_pext`, `cmp_cc_pdep` | field masks of the bit splits (`planes/bit_masks.vtra`) |
| `cmp_cc_bit_measure/write/read`, `cmp_cc_plane_apply_bits/invert_bits` | kinds 3 (ARM64 classes) and 4 (RISC-V) |
| `cmp_cc_pdf_split/join`, `cmp_cc_markup_split/join`, `cmp_cc_plane_apply_doc/invert_doc` | kinds 5 (PDF) and 6 (markup) |
| `cmp_cc_plane_apply(kind 1..6)`, `cmp_cc_plane_invert` | container dispatch |
| `cmp_cc_filter_best(class, arch)`, `cmp_cc_filter_document(class)` | best plane kind for an executable, kind of a document class |
| `cmp_cc_magic_pdf/epub/markup`, classes 9, 10, 11 | document detection |
| codec 56 filter ids 4..9 (`base/neural/filter_ext.vtra`) | the planes as neural_ac filters |

Tests: `cmp_isa_length` (28 checks, data from `cmp_isa_data.vtra` made by `cmp_isa_gen.sh` with objdump and llvm-objdump), `cmp_doc_planes` (39), `cmp_classify`, `cmp_filter_open` (39).
