# xml_html: status of the document sections

Rigorous tests still to write: XML conformance corpus (well-formed and not), entity and character reference edge table, attribute normalisation, depth and table limits, HTML implicit end tag table, raw text elements, serializer round trip, comparison with `xml.etree` and an HTML5 parser on generated documents, hostile inputs (entity bombs, deep nesting).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 5B.1 standards, well-formedness | subset | XML 1.0 well-formedness of elements, attributes, references, characters, one root; names ASCII plus any byte >= 128; no namespace processing (8647 not produced), no DTD validity |
| 5B.2 SAX, StAX, DOM level 3, catalogs, XInclude | subset | `walk`: `XmlHandler` trait with generic `xml_sax_walk`, closure search and fold; StAX, catalogs, XInclude blocked |
| 5B.3 feeds, sitemaps, plist | blocked | not built |
| 5B.4 HTML5 parsing | subset | tolerant tokenizer and tree builder, void and raw text elements, a small implicit end tag table; not the full HTML5 tree construction algorithm; no encoding sniffing; entity table of 25 names |
| CSS selectors, XPath, XSLT, XSD, C14N | blocked | not built |
| 5B.5 sanitizer | blocked | not built |
| 6.2 error enum | subset | 8640, 8641, 8643, 8650, 8651, 8652, 8656 produced |
| 6.4 security | subset | entity declarations blocked, no external loads, depth, attribute and node limits; no entity expansion exists, so no expansion budget |

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `xml_to_container` / `xml_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "xml_document_image", version one, kind "markup_document_image" | text, uint |

Remaining: node tree as struct (tier two).
