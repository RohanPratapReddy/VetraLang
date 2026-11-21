# content_classify: interfaces

Code `vetra/platform/vvm/compression/content_classify/` (sub-modules `detect`, `planes`); import `$vvm::compression::content_classify`. Design: `docs/platform/vvm/25` section 5. Test: `cmp_classify` (68 checks).

Classifier: `cmp_cc_classify(block, &CmpRes)` (r.n = class: unknown 0, text 1, ELF 2, Mach-O 3, PE 4, zstd 5, gzip 6, zip 7, png 8; r.aux = architecture: none 0, variable length 1, fixed word 2, other 3), `cmp_cc_bypass(class)` (compressed classes), `cmp_cc_filter_for(class, arch)` (plane kind 1 or 2 or 0). Header readers never read past the block; short or inconsistent headers are "not this format"; text = at least 85 percent printable ASCII, tab, line feed, carriage return over the first 65536 bytes.

Plane filters: `cmp_cc_plane_apply(kind, src, dst, &CmpRes)` and `cmp_cc_plane_invert(src, dst, &CmpRes)`; container = 20 byte header (kind, orig_len, plane lengths) + planes A, B, C + verbatim tail, always `orig_len + 20` bytes. Kind 1 (variable length instruction streams): A = prefixes and opcodes, B = ModRM and SIB, C = displacement and immediates, from a total simplified layout decoder (every byte string parses); kind 2 (fixed 32 bit words): A = opcode bits 31..22, B = register bits 9..0, C = immediate bits 21..10 in groups of four words, bit packed. Decode is canonical: only containers that apply would write are accepted (tested: every header mutation is rejected or is itself a canonical container; tail holding a whole instruction rejected).

Tests: hand derived planes for 12 instruction forms, known answers of the fixed planes from an independent bit string model, inverse over 280 generated inputs (random, opcode rich, constants, overlapping escapes and prefixes), hostile containers.
