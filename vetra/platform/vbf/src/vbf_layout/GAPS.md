# vbf_layout: status against docs/platform/vbf/7-target-independence-and-layout.md

The document was consulted through the prototype oracle; the layout rules were taken from section 4 of the document. A line by line conformance pass is open.

| Part of the document | Status |
| :--- | :--- |
| scalar, pointer, array and struct size, alignment and offset (auto, c, packed, transparent) | done, subset: the C kind follows declaration order without ABI specific rules |
| unions (tag 0D), enums and niches | blocked: tags are refused by the pool decoder |
| repr(C) rules per ABI (SysV, Win64, AAPCS64) | blocked |
| the erased and parameterized property tables, the escape hatch | document only, nothing to implement in this module |
| layout.size, layout.align, layout.offset and target.query operations | blocked: operations not implemented |
| rigorous tests (layouts against a C compiler as oracle, packed and aligned cases) | open |

Done in `vbf_logic::layout_union`: union, tagged enum, niche option layout and the offset query over size and alignment arrays; per-ABI repr(C) stays blocked.
