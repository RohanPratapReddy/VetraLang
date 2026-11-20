# vdk_linktools: status against docs/platform/vdk/4

| Part of the document | Status |
| :--- | :--- |
| 1 and 5 tool overview, file format catalog | done as tables (34 formats); `.vbf` and `.vbfs` keep the document status DESIGN although `platform/vbf` exists |
| 2 and 3 assembler and disassembler | blocked: they are the interpreter unit tools; the library holds the command facts only |
| 4 image tools | subset: vmtool table with platform names, arities and exit statuses, the verify capability list; running a tool answers `VDK_ERR_NOT_IMPLEMENTED` |
| 6 objects and libraries | open: the `.vobj` byte layout is a pending item of the document; no reader or writer |
| 7 linker | subset: command line parsing, emit kinds, section order, page alignment, relocation numbers, the ten duties as a table; symbol resolution, layout, relocation and image writing are not built and `vdk_link_run` answers `VDK_ERR_NOT_IMPLEMENTED` |
| 8 native containers, 9 debug information writers | open |
| 10 sealing and attestation of build outputs | open: owned by `platform/seal` |
| 11 inspection tools, 12 multi-module packaging | open |

Rigorous tests needed later: link option matrix, relocation table against the ELF specification numbers, format catalog against the extension list of the document, image tool arity table against the interpreter unit tool.
