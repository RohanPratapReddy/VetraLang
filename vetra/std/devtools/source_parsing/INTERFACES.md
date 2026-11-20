# source_parsing: interfaces and conventions per part

The module merges the parts below; each part keeps its own checklist.

## Part `syntax_tree` (converted from ast)

Import `$import: $sd::syntax_tree;` (`--root sd=<vetra>/std/devtools`). Nothing allocates or calls the operating system. Python tokens are not re-implemented: the tokenizer of `std/core/lang_services` is the one to use for source text.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[Node, SyntaxError]`, `Node` class tree | status `int64` (0 or `ERR_SYNTAX_TREE_*`) and out parameters | trees, generics, strings as values |
| `ast._Precedence` enum | `syntax_tree_precedence(op, &prec)` over `PY_AST_OP_*` | enum values |

Functions: `syntax_tree_precedence`, `syntax_tree_needs_parens`, `syntax_tree_byte_to_char_col`; stubs `syntax_tree_parse`, `syntax_tree_dump`, `syntax_tree_unparse`, `syntax_tree_literal_eval`, `syntax_tree_walk`, `syntax_tree_get_docstring`.

## Part `concrete_tree` (converted from libcst)

Import `$import: $sd::concrete_syntax_tree;` (`--root sd=<vetra>/std/devtools`). Nothing allocates or calls the operating system. Python tokenizing is the job of `std/core/lang_services` (tokenize), not repeated here.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `CSTNode` tree, `Module.code`, `CSTTransformer` | status `int64` (0 or `ERR_CONCRETE_TREE_*`) and out parameters; tree entry points are stubs | trees, closures, strings as values |
| `Module.default_newline` string | `LIBCST_NL_*` integer | strings as values |

Functions: `concrete_tree_indent_width`, `concrete_tree_detect_newline`, `concrete_tree_is_blank_line`, `concrete_tree_count_lines`; stubs `concrete_tree_parse_module`, `concrete_tree_parse_expression`, `concrete_tree_parse_statement`, `concrete_tree_module_code`, `concrete_tree_visit`, `concrete_tree_matches`, `concrete_tree_resolve_metadata`, `concrete_tree_run_codemod`.

## Part `incremental_parse` (converted from tree-sitter-python)

Import `$import: $sd::incremental_parser;` (`--root sd=<vetra>/std/devtools`). Nothing allocates or calls the operating system. The Python tokens of `std/core/lang_services` are the lexical layer reused elsewhere; the generated GLR tables are not rebuilt.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Language`, `Parser`, `Tree`, `Node`, `Query` classes | handles `uint64` in out parameters; status `int64` (0 or `ERR_INCREMENTAL_PARSE_*`) | classes, foreign C runtime |
| `Point(row, column)` tuple | two `uint64` values | tuples |

Functions: `incremental_parse_point_of`, `incremental_parse_point_compare`, `incremental_parse_edit_offset`, `incremental_parse_range_touches_edit`; stubs `incremental_parse_language`, `incremental_parse_parse`, `incremental_parse_tree_edit`, `incremental_parse_root_node`, `incremental_parse_node_child`, `incremental_parse_node_kind`, `incremental_parse_query_new`, `incremental_parse_query_captures`.
