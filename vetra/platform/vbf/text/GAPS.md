# vbf_text: status against docs/platform/vbf/17-textual-form-vbfs.md and 18-worked-example.md

The documents were consulted through the prototype oracle (assembler and independent disassembler); a line by line conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| disassembler: header, imports, types, entities, exports, blocks, instructions, memory flags | done (demo_sum, convert and the VLZ convert fixtures print byte for byte) |
| assembler for the same grammar, to bytes identical with the fixtures | done |
| comments, free formatting, symbolic names, macro like conveniences of the grammar | blocked: the reader accepts the canonical printing only |
| sections other than the core sections (debug, recovery) in text | blocked |
| globals, data, switch, invoke, floating point operations | blocked with the pools and operations |
| the worked example of doc 18 beyond demo_sum (all numbers of the document) | subset: demo_sum reproduced (bytes, hashes, listing) |
| rigorous tests (print then parse round trips for every operation, error line numbers, buffer exhaustion) | open |
