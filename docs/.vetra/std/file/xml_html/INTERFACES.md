# xml_html module: interfaces and conventions

Facade `../xml_html.vtra`, parts `common`, `parse`, `write`. Import `$import: $sf::xml_html;` (compile with `--root sf=<vetra>/std/file`). The tree is a node table (`XNode`), an attribute table (`XAttr`) and a byte arena in caller storage (`XDoc`); one parser serves both modes (`XML_STRICT`, `XML_HTML`).

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, XmlHtmlError]` | status `int64` (0 or the band number 8640 .. 8659), detail in `XError` | payload enums and generics |
| `XmlDocument`, `XmlNodeRef` classes | records and node indexes | classes |
| `XmlSecurityPolicy` | `d.forbid_dtd`, `d.max_attrs`, `d.max_depth`, table and arena sizes; entity declarations are always blocked | policy records |

Functions: `xml_doc_init`, `xml_parse`, `xml_write`, `xml_attr`, `xml_attr_value`, `xml_child`, `xml_text_content`, `xml_entity`, `xml_name`, `xml_text_of`. Nothing reads files or the network: external entities and DTDs are never loaded.

Part `walk` added (`$lang: 9`): handler trait, `xml_sax_walk[H: XmlHandler]`, `xml_find_all`, `xml_count_with`.

Part `xml_html_container` (`$lang: 1`): `xml_to_container`, `xml_from_container`. Signatures are in the header of the part file.
