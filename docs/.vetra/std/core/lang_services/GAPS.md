# lang_services: status per section

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 ast | subset | enums, operator names, flags, `literal_eval_int`; `parse`, `dump`, `unparse`, `get_docstring`, `get_source_segment`, node walkers and `fix_missing_locations` are not built: they need the language parser and node classes (no stub answers remain) |
| 2.2 symtable | blocked | needs the parser |
| 2.3 token | done | kind numbers follow the token table; operator constants other than the listed ones are `OP` |
| 2.4 keyword | subset | the word lists are a working subset of the language reserved words; the full list needs the compiler dictionary |
| 2.5 tokenize | subset | in-memory tokenizer with positions; `token_streams`: `lang_generate_tokens` (table of tokens), `lang_untokenize` (full mode, round trip tested), `lang_detect_encoding` (BOM, cookie in the first two lines, normalised names, checked against the reference), `lang_open_source`; no INDENT, DEDENT, NL tokens and no f-string token split from this tokenizer |
| 2.6 tabnanny | subset | `tab_check_source`, `Whitespace` comparisons; `tab_check_file` reads one file; the directory walk (`check` of a folder) is not built |
| 2.7 pyclbr, 2.8 py_compile, 2.9 compileall | blocked | need the parser, the VBC writer and the compiler |
| 2.10 dis, 2.11 opcode | blocked-by-owner | the VBC opcode table (`OP_MAP`, `HAS_*`) is not published in the doc: `stack_effect`, `disassemble`, `code_info`, `show_code`, `get_instructions`, `find_line_starts`, `find_labels` are blocked (no stub answers remain) |
| 2.10 dis flags | done | `pretty_flags` over the code flag names (token_streams) |
| 2.12 pickletools | subset | `read_uint1/2/4/8`, `read_int4`; `pickle_stream`: `lang_pickle_next` (genops over protocols 0 to 5), `lang_pickle_dis` (listing and checks of the reference, compared on pickles of protocols 0 to 5); the two float opcodes need the shortest float text (stops with ERR_LANG_BAD_OPCODE after the name), integers longer than eight bytes print their low 64 bits, `optimize` is not built (it re-encodes the memo and the frames) |
| 4 errors | done | |

Rigorous tests needed later: tokenizer matrix over every operator and string form, keyword lists against the compiler dictionary, BOM and tab matrices.

| constant tables (token_kinds:token (prefix TOKEN_) inspect_constants:inspect ast_node_kinds:ast node kinds (prefix AST_KIND_, numbered by sorted name)) | vars | built | data tables added by the constants pass |
