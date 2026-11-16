# text_markdown module: interfaces and conventions

Facade `../text_markdown.vtra`, parts `common`, `text`, `block`, `html`. Import `$import: $sf::text_markdown;` (compile with `--root sf=<vetra>/std/file/src`). The Markdown tree is a node table (`MdNode`) plus a byte arena (`MdDoc`) in caller storage; texts of paragraphs and headings stay raw and are parsed into inline HTML by the writer.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, TextMarkdownError]` | status `int64` (0 or the band number 8680 .. 8699) | payload enums and generics |
| AST as recursive enum | flat node table with first, last, next, parent links | recursive payload enums |
| `MarkdownOptions` | fields of `MdDoc` (`max_nesting`, `allow_html`) | records of options |

Functions: `md_doc_init`, `md_parse`, `md_html`, `txt_utf8_check`, `txt_next_line`, `txt_frontmatter`. Raw HTML is escaped unless `d.allow_html` is 1.

Part `slug` added (`$lang: 9`): slugs, line fold, wrapping.
