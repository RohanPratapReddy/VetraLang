# lang_services: status per section

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 ast | subset | enums, operator names, flags, `literal_eval_int`; `parse`, nodes, `NodeVisitor`, `dump`, `unparse` are stubs (`lang_stub`): need the parser and trait/class rungs |
| 2.2 symtable | stub | needs the parser |
| 2.3 token | done | kind numbers follow the token table; operator constants other than the listed ones are `OP` |
| 2.4 keyword | subset | the word lists are a working subset of the language reserved words; the full list needs the compiler dictionary |
| 2.5 tokenize | subset | in-memory tokenizer with positions; `untokenize`, `detect_encoding` tag check, `open_source` need iterators/files |
| 2.6 tabnanny | subset | `tab_check_source`, `Whitespace` comparisons; directory walk needs fs |
| 2.7 pyclbr, 2.8 py_compile, 2.9 compileall | stub | need parser, VBC writer, fs |
| 2.10 dis, 2.11 opcode | blocked-by-owner | the VBC opcode table (`OP_MAP`, `HAS_*`) is not published in the doc; `stack_effect` returns `ERR_LANG_BAD_OPCODE`, `opcode_name` gives the placeholder |
| 2.12 pickletools | subset | `read_uint1/2/4/8`, `read_int4`; `genops`, `dis`, `optimize` stubs |
| 4 errors | done | |

Rigorous tests needed later: tokenizer matrix over every operator and string form, keyword lists against the compiler dictionary, BOM and tab matrices.

| constant tables (token_kinds:token (prefix TOKEN_) inspect_constants:inspect ast_node_kinds:ast node kinds (prefix AST_KIND_, numbered by sorted name)) | vars | built | data tables added by the constants pass |
