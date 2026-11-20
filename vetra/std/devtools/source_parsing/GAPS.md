# source_parsing: status of the public names per part

The module merges the parts below; each part keeps its own checklist.

## Part `syntax_tree` (converted from ast)

Built: the unparse precedence table, the parenthesis rule and the UTF-8 column conversion. The parser, trees and visitors need strings as values, heap trees and generics.

| Name | Status | Reason |
| :--- | :--- | :--- |
| ast.parse / PyCF_ONLY_AST | stub | needs a tree builder |
| ast.dump | stub | needs trees and strings as values |
| ast.unparse | stub | needs trees; precedence rule is built |
| ast.literal_eval | stub | needs trees and heterogeneous values |
| ast.walk / iter_child_nodes / iter_fields | stub | needs trees |
| ast.get_docstring | stub | needs trees |
| ast._Precedence | built | `syntax_tree_precedence` |
| col_offset / end_col_offset (UTF-8 bytes) | built | `syntax_tree_byte_to_char_col` |
| NodeVisitor, NodeTransformer | out-of-scope | class dispatch by method name |
| fix_missing_locations, copy_location, increment_lineno | out-of-scope | mutate trees |
| node classes (Module, Expr, BinOp, ...) | out-of-scope | 100+ record kinds; belong to a tree module |
| ast.main (python -m ast) | out-of-scope | command line wrapper |

## Part `concrete_tree` (converted from libcst)

Built: the layout facts of a lossless tree (indent width, newline style, blank lines, line count). Tree building and rewriting need heap trees, closures and strings as values.

| Name | Status | Reason |
| :--- | :--- | :--- |
| parse_module | stub | needs a tree builder |
| parse_expression / parse_statement | stub | needs a tree builder |
| Module.code / code_for_node | stub | needs trees |
| Module.default_newline | built | `concrete_tree_detect_newline` |
| IndentedBlock / indent width | built | `concrete_tree_indent_width` |
| EmptyLine | subset | `concrete_tree_is_blank_line` (no comment capture) |
| CSTVisitor / CSTTransformer / visit | stub | closures over nodes |
| matchers (matches, findall, replace, m.*) | stub | needs trees and patterns |
| MetadataWrapper / providers (PositionProvider, ScopeProvider, ...) | stub | needs trees and maps |
| codemod (Codemod, ContextAwareTransformer, CodemodContext) | stub | needs trees and files |
| codemod CLI (python -m libcst.tool) | out-of-scope | command line wrapper |
| native Rust parser (libcst_native) | out-of-scope | foreign library; Vetra parser would replace it |
| node classes (~200) | out-of-scope | record kinds of the tree module |

## Part `incremental_parse` (converted from tree-sitter-python)

Built: the position arithmetic of incremental parsing. The generated parser (parser.c tables, external scanner for indentation and strings), trees and queries need the C runtime.

| Name | Status | Reason |
| :--- | :--- | :--- |
| tree_sitter_python.language() | stub | foreign Language pointer |
| Parser.parse (old_tree) | stub | needs generated tables |
| Tree.edit (InputEdit byte part) | subset | `incremental_parse_edit_offset` shifts offsets; tree update is a stub |
| Point(row, column) | built | `incremental_parse_point_of`, `incremental_parse_point_compare` |
| Node.has_changes | subset | `incremental_parse_range_touches_edit` |
| Tree.root_node, Node.child, Node.type | stub | needs trees |
| Query / QueryCursor.captures / matches | stub | needs trees and patterns |
| HIGHLIGHTS_QUERY, TAGS_QUERY | out-of-scope | query source text files of the package |
| scanner.c (indent stack, string delimiters) | out-of-scope | external scanner of the C grammar |
| node-types.json, grammar.js | out-of-scope | generator inputs |
