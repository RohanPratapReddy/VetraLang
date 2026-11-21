# content_classify: gaps

* The plane filters are not registered as codec 56 filter ids: `cmp_nf_valid/apply/invert` of `base/neural/filters.vtra` is a closed table in another package and has no extension point; adding one would make `base` depend on this package. The planes are applied by the caller before the codec (with filter 0) and carry their own kind and length header (20 bytes), so they are not length preserving. The router of the next wave records the kind.
* The variable length layout is a simplified decoder, not a disassembler: VEX/EVEX prefixes, 16 bit and 32 bit mode differences, the 3DNow and x87 forms and the address size prefix are treated by generic rules (a wrong parse never breaks the inverse, it only weakens the split).
* The fixed word split uses the common field positions of the main ARM64 encoding classes; other classes keep their bits but the plane meaning is approximate.
* PDF and EPUB structural tokenization (ledger cs:242 first half) is not built; only the executable half (opcode, register, immediate planes).
* No per section split of an executable (text, data, relocation): the classifier looks at the block header only.
* The classifier needs the first bytes of a block: a block cut in the middle of a file is classified by text ratio only.
