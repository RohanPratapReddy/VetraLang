# XML, HTML5, SVG & MARKUP FILES LIBRARY ($std:$file:markup)

- **NOTE**: This specification defines the complete **XML 1.0/1.1, WHATWG HTML5, XHTML, SVG, RSS/Atom, and Apple `.plist` File Handling Standard Library** (`$std:$file:markup`, `$default` scope), providing StAX-style zero-copy `XmlPullReader`, mutable DOM trees, XPath 2.0 & CSS3 selectors, Canonical XML (`c14n`), HTML XSS sanitization, default **XXE / DTD External Entity attack lockouts**, and O(1) cache-aligned DOM storage via [`network-engine.md`](../../engines/network-engine.md) (`FlatDomNodeArena`, `CompactDomNode`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Python Stdlib & Ecosystem Parity |
| :--- | :--- | :--- |
| **`$std:$file:markup::xml`** | `.xml`, `.svg`, `.rss`, `.atom`, `.plist`, `.xhtml` | Python `xml.etree.ElementTree` (`Element`, `ElementTree`, `SubElement`, `QName`, `XMLPullParser`, `iterparse`, `indent`, `canonicalize`/`C14N`), `defusedxml` XXE lockout, `lxml.etree` (`XSLT`, `XMLSchema`, `RelaxNG`) |
| **`$std:$file:markup::html`** | `.html`, `.htm` (WHATWG HTML5) | Python `html.parser.HTMLParser`, `html.escape`/`unescape`, `BeautifulSoup4` (`BeautifulSoup`, `BsTag`, `NavigableString`, `BsComment`, `SoupStrainer`), `lxml.html`, `Selectolax` (`lexbor`/`modest`), strict XSS sanitizer |
| **`$std:$file:markup::extract`** | Web Articles, Feeds & Sitemaps | `Trafilatura` (`extract`, `bare_extraction`, `fetch_url`, `extract_metadata`, `sitemap_search`, `find_feed_urls`) |
| **`$std:$file:markup::query`** | XPath 2.0 & CSS3 Selectors | Zero-alloc compiled queries (`LxmlXPath`, `SelectolaxSelector`, `select`, `select_one`, `xpath`, `findall`, `iterfind`) |

---

# 2. PYTHON `ElementTree` / `lxml` / `BeautifulSoup` / `HTMLParser` & XXE LOCKOUT (`$std:$file:markup`)

Full parity with Python's `xml.etree.ElementTree` (`Element`, `ElementTree`, `SubElement`, `Comment`, `ProcessingInstruction`, `QName`, `XMLParser`, `XMLPullParser`, `parse`, `fromstring`, `tostring`, `indent`, `canonicalize`, `register_namespace`, `iterparse`, `ParseError`), `defusedxml` safe defaults, `lxml.etree` validation/XSLT, `html.parser.HTMLParser`, `beautifulsoup4`, and Apple `plistlib` (`FMT_XML`, `FMT_BINARY`, `UID`):

```vetra
$enum: XmlEventKind : uint8 {
    StartDocument = 0,
    StartElement  = 1,
    EndElement    = 2,
    TextChunk     = 3,
    CDataSection  = 4,
    CommentNode   = 5,
    ProcInstr     = 6,
    StartNs       = 7,
    EndNs         = 8,
    EndDocument   = 9
}

$struct: XmlSecurityPolicy {
    $field: bool allow_external_dtd;         # STRICT DEFAULT: false (defusedxml XXE/SSRF lockout)
    $field: bool allow_entity_expansion;     # STRICT DEFAULT: false (blocks Billion-Laughs XML bombs)
    $field: bool forbid_dtd;                 # Blocks <!DOCTYPE ...> declarations when true
    $field: usize max_tree_depth;            # Default 256
    $field: usize max_attributes_per_tag;    # Default 512
}

$struct: XmlParseError {
    $field: i32 code;
    $field: (usize, usize) position;         # (lineno, offset) matching ET.ParseError.position
    $field: String message;
}

$struct: QName {
    $field: String text;                     # "{uri}localname" Clark notation
    $static $method: "new"(str text_or_uri, Option[str] tag) -> QName;
}

$cls: ($name <- "XmlElement") {              # Python xml.etree.ElementTree.Element parity
    $attr: tag: String;
    $attr: attrib: Map[String, String];
    $attr: text: Option[String];
    $attr: tail: Option[String];

    $static $method: "new"(str tag, Map[String, String] attrib) -> XmlElement;
    $static $method: "sub_element"(mut &XmlElement parent, str tag, Map[String, String] attrib) -> mut &XmlElement;
    $static $method: "comment"(Option[str] text) -> XmlElement;
    $static $method: "processing_instruction"(str target, Option[str] text) -> XmlElement;
    $method: "append"(XmlElement subelement) -> void;
    $method: "insert"(usize index, XmlElement subelement) -> void;
    $method: "remove"(const &XmlElement subelement) -> Result[void, FileFormatError];
    $method: "clear"() -> void;
    $method: "get"(str attr_key, Option[str] default_val) -> Option[String];
    $method: "set"(str attr_key, str value) -> void;
    $method: "keys"() -> Vec[String];
    $method: "items"() -> Vec[(String, String)];
    $method: "find"(str path, Option[Map[String, String]] namespaces) -> Option[&XmlElement];
    $method: "findall"(str path, Option[Map[String, String]] namespaces) -> Vec[&XmlElement];
    $method: "findtext"(str path, Option[str] default_val, Option[Map[String, String]] namespaces) -> Option[String];
    $method: "iter"(Option[str] tag) -> XmlElementIter;
    $method: "itertext"() -> XmlTextIter;
}

$cls: ($name <- "ElementTree") {             # Python xml.etree.ElementTree.ElementTree parity
    $static $method: "parse"[R: Reader](R source, XmlSecurityPolicy sec) -> Result[ElementTree, XmlParseError];
    $static $method: "fromstring"(str text, XmlSecurityPolicy sec) -> Result[XmlElement, XmlParseError];
    $static $method: "tostring"(const &XmlElement elem, str encoding, str method_xml_html_text, bool xml_declaration) -> String;
    $static $method: "indent"(mut &XmlElement tree, str space, usize level) -> void;
    $static $method: "canonicalize"(str xml_data, bool with_comments, Option[const &[str]] strip_text_elements) -> Result[String, XmlParseError];
    $static $method: "register_namespace"(str prefix, str uri) -> void;
    $method: "getroot"() -> &XmlElement;
    $method: "write"(str file_path, str encoding, bool xml_declaration) -> Result[void, SystemError];
}

$cls: ($name <- "XmlPullReader") {           # StAX / ElementTree.XMLPullParser + iterparse parity
    $static $method: "open"(str path, XmlSecurityPolicy sec) -> Result[XmlPullReader, FileFormatError];
    $static $method: "with_events"(const &[str] events) -> XmlPullReader;
    $method: "feed"(const &[uint8] data) -> Result[void, XmlParseError];
    $method: "close"() -> Result[&XmlElement, XmlParseError];
    $method: "read_events"() -> Vec[(XmlEventKind, &XmlElement)];
    $method: "next_event"() -> Result[Option[XmlEvent], FileFormatError];
    $method: "current_namespace_uri"() -> Option[str];
}

$cls: ($name <- "XmlDocument") {             # lxml.etree XPath/XSD/RelaxNG/XSLT + C14N
    $static $method: "parse_file"(str path, XmlSecurityPolicy sec) -> Result[XmlDocument, FileFormatError];
    $method: "xpath"(str xpath_expr) -> Result[Vec[XmlNodeRef], FileFormatError];
    $method: "validate_xsd"(str xsd_schema_path) -> Result[void, Vec[DiagnosticReport]];
    $method: "validate_relaxng"(str rng_path) -> Result[void, Vec[DiagnosticReport]];
    $method: "apply_xslt"(str xslt_path) -> Result[String, FileFormatError];
    $method: "write_canonical_c14n"(str out_path) -> Result[void, SystemError];
}

$trait: HtmlEventCallbacks {                 # Python html.parser.HTMLParser parity
    $fn:"handle_starttag"(&mut self, str tag, const &[(String, Option[String])] attrs) -> void;
    $fn:"handle_endtag"(&mut self, str tag) -> void;
    $fn:"handle_data"(&mut self, str data) -> void;
    $fn:"handle_comment"(&mut self, str data) -> void;
    $fn:"handle_decl"(&mut self, str decl) -> void;
}

$cls: ($name <- "HtmlDocument") {            # BeautifulSoup + WHATWG HTML5 + XSS sanitizer
    $static $method: "parse_html5"(str path) -> Result[HtmlDocument, FileFormatError];
    $static $method: "from_string"(str html_src, Option[str] soup_strainer_tag) -> HtmlDocument;
    $method: "find_tag"(str name, Map[String, String] attrs) -> Option[&HtmlNodeRef];
    $method: "find_all"(const &[str] names, Map[String, String] attrs, Option[usize] limit) -> Vec[HtmlNodeRef];
    $method: "query_selector_all"(str css_selector) -> Result[Vec[HtmlNodeRef], FileFormatError];
    $method: "select_one"(str css_selector) -> Result[Option[HtmlNodeRef], FileFormatError];
    $method: "prettify"() -> String;
    $method: "sanitize_xss_allowlist"(const &[str] allowed_tags, const &[str] allowed_attrs) -> void;
    $method: "extract_visible_text"() -> String;
}

$fn:"html_escape"(str s, bool quote) -> String;
$fn:"html_unescape"(str s) -> String;
```

---

# 3. FORMAL STATE MACHINE: XXE-GUARDED XML PULL PARSER (`xml_pull_parser_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_xml_prolog       { $id: 0; $name: "XML_PROLOG_DECL"; }
$struct: $state_xml_dtd_blocked  { $id: 1; $name: "XML_EXTERNAL_ENTITY_REJECTED"; }
$struct: $state_xml_tag_scanning { $id: 2; $name: "XML_PULL_EVENT_SCANNING"; $depth: usize; }
$struct: $state_xml_cdata_stream { $id: 3; $name: "XML_CDATA_RAW_STREAM"; }
$struct: $state_xml_doc_end      { $id: 4; $name: "XML_BALANCED_EOF"; }

$stmac: ($name <- "xml_pull_parser_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_xml_prolog;

    $transition: ($from <- &$state_xml_prolog, $to <- &$state_xml_dtd_blocked, $guard <- (external_entity_seen == true)) {
        $current_state <- &$state_xml_dtd_blocked;
    }
    $transition: ($from <- &$state_xml_prolog, $to <- &$state_xml_tag_scanning, $guard <- (root_elem_opened == true)) {
        $current_state <- &$state_xml_tag_scanning;
    }
    $transition: ($from <- &$state_xml_tag_scanning, $to <- &$state_xml_cdata_stream, $guard <- (cdata_started == true)) {
        $current_state <- &$state_xml_cdata_stream;
    }
    $transition: ($from <- &$state_xml_cdata_stream, $to <- &$state_xml_tag_scanning, $guard <- (cdata_closed == true)) {
        $current_state <- &$state_xml_tag_scanning;
    }
    $transition: ($from <- &$state_xml_tag_scanning, $to <- &$state_xml_doc_end, $guard <- (depth == 0)) {
        $current_state <- &$state_xml_doc_end;
    }
}
```

---

# 4. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { XmlEventKind, PlistFormat },
    $trait:  { HtmlEventCallbacks },
    $struct: { XmlSecurityPolicy, XmlParseError, QName, PlistUid, TrafilaturaDocument, $state_xml_prolog, $state_xml_dtd_blocked, $state_xml_tag_scanning, $state_xml_cdata_stream, $state_xml_doc_end },
    $obj:    { XmlElement, ElementTree, XmlPullReader, XmlDocument, HtmlDocument, PlistDocument, NavigableString, BsComment, ResultSet, BsTag, SoupStrainer, BeautifulSoup, LxmlXPath, LxmlXSLT, LxmlXMLSchema, LxmlRelaxNG, LxmlEtree, LxmlHtml, SelectolaxNode, SelectolaxSelector, SelectolaxParser, LexborHTMLParser, ModestHTMLParser, Trafilatura },
    $fn:     { html_escape, html_unescape, trafilatura_extract, bare_extraction, fetch_url, extract_metadata, sitemap_search, find_feed_urls },
    $stmac:  { xml_pull_parser_fsm }
}
```

---

# 4B. PYTHON `BeautifulSoup4`, `lxml`, `Selectolax` & `Trafilatura` PARITY

```vetra
# BeautifulSoup4
$cls: "NavigableString" { $field: str value; $mtd:"strip"($self_ref) -> str; }
$cls: "BsComment"       { $field: str value; }
$cls: "ResultSet"       { $field: $list[BsTag] items; $mtd:"len"($self_ref) -> usize; }
$cls: "SoupStrainer"    { $static $method: "new"(Option[str] name <- None, Option[$dict[str, str]] attrs <- None) -> SoupStrainer; }

$cls: "BsTag" {
    $field: str name;
    $field: $dict[str, Any] attrs;
    $field: Option[str] string;
    $mtd:"get_text"($self_ref, str separator <- "", bool strip <- false) -> str;
    $mtd:"find"($self_ref, Option[str] name <- None, Option[$dict[str, str]] attrs <- None) -> Option[BsTag];
    $mtd:"find_all"($self_ref, Option[str] name <- None, Option[$dict[str, str]] attrs <- None, Option[usize] limit <- None) -> ResultSet;
    $mtd:"select"($self_ref, str selector) -> $list[BsTag];
    $mtd:"select_one"($self_ref, str selector) -> Option[BsTag];
    $mtd:"decompose"(&mut self) -> void;
    $mtd:"extract"(&mut self) -> BsTag;
}

$cls: "BeautifulSoup" {
    $static $method: "new"(str markup, str features <- "lxml", Option[SoupStrainer] parse_only <- None) -> Result[BeautifulSoup, XmlParseError];
    $mtd:"find"($self_ref, Option[str] name <- None, Option[$dict[str, str]] attrs <- None) -> Option[BsTag];
    $mtd:"find_all"($self_ref, Option[str] name <- None, Option[$dict[str, str]] attrs <- None, bool recursive <- true) -> ResultSet;
    $mtd:"select"($self_ref, str selector) -> $list[BsTag];
    $mtd:"select_one"($self_ref, str selector) -> Option[BsTag];
    $mtd:"prettify"($self_ref) -> str;
    $mtd:"get_text"($self_ref, str separator <- "", bool strip <- false) -> str;
    $mtd:"new_tag"(&mut self, str name, Option[$dict[str, str]] attrs <- None) -> BsTag;
}

# lxml (etree & html)
$cls: "LxmlXPath"     { $static $method: "new"(str path, Option[$dict[str, str]] namespaces <- None) -> Result[LxmlXPath, XmlParseError]; $mtd:"evaluate"($self_ref, &XmlElement node) -> Any; }
$cls: "LxmlXSLT"      { $static $method: "new"(&XmlElement xslt_doc) -> Result[LxmlXSLT, XmlParseError]; $mtd:"apply"($self_ref, &ElementTree doc) -> ElementTree; }
$cls: "LxmlXMLSchema" { $static $method: "new"(&XmlElement schema_doc) -> Result[LxmlXMLSchema, XmlParseError]; $mtd:"validate"($self_ref, &ElementTree doc) -> bool; }
$cls: "LxmlRelaxNG"   { $static $method: "new"(&XmlElement relaxng_doc) -> Result[LxmlRelaxNG, XmlParseError]; $mtd:"validate"($self_ref, &ElementTree doc) -> bool; }

$cls: "LxmlEtree" {
    $static $method: "fromstring"(str text, Option[XmlSecurityPolicy] sec <- None) -> Result[XmlElement, XmlParseError];
    $static $method: "tostring"(&XmlElement elem, bool pretty_print <- false, str method <- "xml") -> str;
    $static $method: "xpath"(&XmlElement elem, str expr) -> Any;
}

$cls: "LxmlHtml" {
    $static $method: "fromstring"(str html) -> Result[XmlElement, XmlParseError];
    $static $method: "parse"(str filename_or_url) -> Result[ElementTree, XmlParseError];
    $static $method: "cssselect"(&XmlElement elem, str expr) -> $list[XmlElement];
    $static $method: "make_links_absolute"(&mut XmlElement elem, str base_url) -> void;
}

# Selectolax (lexbor & modest C engines)
$cls: "SelectolaxSelector" { $static $method: "new"(str query) -> SelectolaxSelector; $mtd:"matches"($self_ref, &SelectolaxNode node) -> bool; }

$cls: "SelectolaxNode" {
    $field: str tag;
    $field: $dict[str, Option[str]] attributes;
    $field: Option[str] html;
    $mtd:"text"($self_ref, bool deep <- true, str separator <- "", bool strip <- false) -> str;
    $mtd:"css"($self_ref, str query) -> $list[SelectolaxNode];
    $mtd:"css_first"($self_ref, str query) -> Option[SelectolaxNode];
    $mtd:"parent"($self_ref) -> Option[SelectolaxNode];
    $mtd:"child"($self_ref) -> Option[SelectolaxNode];
    $mtd:"next"($self_ref) -> Option[SelectolaxNode];
    $mtd:"prev"($self_ref) -> Option[SelectolaxNode];
    $mtd:"decompose"(&mut self, bool recursive <- true) -> void;
}

$cls: "SelectolaxParser" {
    $static $method: "new"(str html, bool detect_encoding <- true) -> SelectolaxParser;
    $mtd:"css"($self_ref, str query) -> $list[SelectolaxNode];
    $mtd:"css_first"($self_ref, str query) -> Option[SelectolaxNode];
    $mtd:"text"($self_ref, bool deep <- true, str separator <- "", bool strip <- false) -> str;
    $mtd:"body"($self_ref) -> Option[SelectolaxNode];
    $mtd:"head"($self_ref) -> Option[SelectolaxNode];
    $mtd:"strip_tags"(&mut self, &$list[str] tags, bool recursive <- false) -> void;
    $mtd:"unwrap_tags"(&mut self, &$list[str] tags) -> void;
    $mtd:"merge_text_nodes"(&mut self) -> void;
}

$cls: "LexborHTMLParser" { $static $method: "new"(str html) -> LexborHTMLParser; $mtd:"css"($self_ref, str q) -> $list[SelectolaxNode]; $mtd:"css_first"($self_ref, str q) -> Option[SelectolaxNode]; }
$cls: "ModestHTMLParser" { $static $method: "new"(str html) -> ModestHTMLParser; $mtd:"css"($self_ref, str q) -> $list[SelectolaxNode]; $mtd:"css_first"($self_ref, str q) -> Option[SelectolaxNode]; }

# Trafilatura Automatic Web Article & Metadata Extraction
$struct: TrafilaturaDocument {
    Option[str] title;
    Option[str] author;
    Option[str] url;
    Option[str] hostname;
    Option[str] date;
    Option[str] sitename;
    Option[str] language;
    $list[str] tags;
    $list[str] categories;
    str text;
    Option[str] raw_text;
    Option[str] comments;
}

$cls: "Trafilatura" {
    $static $method: "extract"(str filecontent, Option[str] url <- None, str output_format <- "txt", bool include_comments <- true, bool include_tables <- true, bool include_links <- false, bool favor_precision <- false, bool favor_recall <- false, bool deduplicate <- false, Option[str] target_language <- None) -> Option[str];
    $static $method: "bare_extraction"(str filecontent, Option[str] url <- None, bool with_metadata <- true) -> Option[TrafilaturaDocument];
    $static $method: "fetch_url"(str url) -> Option[str];
    $static $method: "extract_metadata"(str filecontent, Option[str] default_url <- None) -> TrafilaturaDocument;
    $static $method: "sitemap_search"(str url, Option[str] target_lang <- None) -> $list[str];
    $static $method: "find_feed_urls"(str url, Option[str] target_lang <- None) -> $list[str];
}

$fn:"trafilatura_extract"(str html, Option[str] url <- None, str output_format <- "markdown") -> Option[str];
$fn:"bare_extraction"(str html, Option[str] url <- None) -> Option[TrafilaturaDocument];
$fn:"fetch_url"(str url) -> Option[str];
$fn:"extract_metadata"(str html) -> TrafilaturaDocument;
$fn:"sitemap_search"(str url) -> $list[str];
$fn:"find_feed_urls"(str url) -> $list[str];
```

---

# 5. APPLE `.plist` (`plistlib`) BINARY/XML CODEC, SVG SANITIZER PIPELINE & WORKED EXAMPLE

```vetra
$struct: $state_xml_xss_sanitized {
    $id: 5;
    $name: "XML_HTML_ALLOWLIST_SANITIZED";
    $stripped_nodes: usize;
}

$enum: PlistFormat : uint8 { FmtXml = 0, FmtBinary = 1 }
$struct: PlistUid { $field: uint64 data; }

$cls: ($name <- "PlistDocument") {          # Python plistlib parity
    $static $method: "load_xml_or_bplist"(str path) -> Result[PlistDocument, FileFormatError];
    $static $method: "loads"(const &[uint8] value) -> Result[PlistDocument, FileFormatError];
    $method: "save_binary_plist"(str out_path) -> Result[void, SystemError];
    $method: "dump"(str out_path, PlistFormat fmt, bool sort_keys, bool skipkeys) -> Result[void, SystemError];
    $method: "dumps"(PlistFormat fmt, bool sort_keys) -> Result[Vec[uint8], FileFormatError];
}

$@Hod: "vmem_tier"($tier2_dram)
$fn: "sanitize_html5_and_svg_pipeline"(str html_path) -> Result[String, FileFormatError] {
    $pl: (serial, SISE) {
        $stage: "whatwg_html5_tree_construction" {
            # Tolerant HTML5 tokenization with rawtext/script isolation
        }
        $stage: "strip_script_and_event_attributes" {
            # Enforce strict tag/attribute allowlist and neutralise javascript: URIs
        }
    }
    $var: HtmlDocument doc <- HtmlDocument::parse_html5(html_path)?;
    doc.sanitize_xss_allowlist(["div", "p", "span", "a", "ul", "li", "code", "pre"], ["href", "class", "id"]);
    $ret Ok(doc.extract_visible_text());
}

$fn: "entry_xml_html_worked_example"() -> i32 {
    $var: XmlSecurityPolicy sec <- XmlSecurityPolicy {
        allow_external_dtd: false, allow_entity_expansion: false,
        max_tree_depth: 128u, max_attributes_per_tag: 64u
    };
    $var: XmlDocument doc <- XmlDocument::parse_file("manifest.xml", sec).unwrap();
    $ret 0;
}
```

---

# 6. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, SECURITY EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::xml`, `html`)

## 1. Error Taxonomy (`XmlHtmlError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `XmlHtmlError` -> `@error_band("E8640..E8659")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8640..E8659")
$enum: XmlHtmlError : u16 {
    MalformedXml         = 8640,   # Unclosed tag, mismatched end tag, or invalid XML 1.0 character
    XxeBlocked           = 8641,   # External DTD/ENTITY rejected by XmlSecurityPolicy
    EntityExpansionLimit = 8642,   # Billion Laughs expansion count exceeded budget
    TreeDepthExceeded    = 8643,   # Nesting depth > max_tree_depth (default 128)
    InvalidCssSelector   = 8644,   # Malformed CSS3/4 selector in SelectolaxParser::css()
    XPathEvalError       = 8645    # Invalid XPath 1.0 expression
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `XmlDocument` / `SelectolaxParser` | Owns arena-allocated DOM tree (`Modest`/`Lexbor` C-speed engine) | `&self` read/query is thread-safe; `&mut self` for `strip_tags`/`decompose` | Parse O(bytes); CSS query O(nodes) | Arena frees entire DOM in O(1) on `$drop` |
| `Trafilatura` | Stateless extractor over HTML string | `Send + Sync` | O(nodes) | Extracts main article text, metadata, feeds, sitemaps |
| `PlistDocument` | Owns typed plist tree (`dict`/`array`/`data`/`uid`) | `&self` read; `&mut self` write | O(bytes) | Supports both XML and Apple binary `bplist00` |

## 3. Security & Edge-Case Rules

| Case | Required Behavior |
| :--- | :--- |
| XXE (`<!ENTITY xxe SYSTEM "file:///etc/passwd">`) | Blocked by default (`allow_external_dtd = false`, `allow_entity_expansion = false`); returns `Err(XxeBlocked)` |
| Billion Laughs (`&lol9;` exponential entity) | Blocked with `Err(EntityExpansionLimit)` |
| HTML5 malformed tags (`<p><b>text</p></b>`) | Repaired deterministically per WHATWG HTML5 adoption-agency algorithm |
| `sanitize_xss_allowlist` | Strips disallowed tags, `on*` attributes, `<svg><script>`, and `javascript:`/`vbscript:` URIs |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::xml`, `html`) | C (`libxml2` / `lexbor`) | C++ (`pugixml` / `gumbo`) | Python (`lxml` / `selectolax` / `trafilatura` / `plistlib`) | Rust (`roxmltree` / `scraper` / `plist`) | Java (`DOM` / `Jsoup`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Fast HTML5 + CSS | `SelectolaxParser`, `LexborHTMLParser` | `lxb_html_document` | `gumbo_parse` | `selectolax.lexbor` | `scraper::Html` | `Jsoup.parse` |
| Secure XML | `XmlDocument`, `XmlSecurityPolicy` | `xmlReadMemory` | `pugi::xml_document` | `defusedxml` / `lxml` | `roxmltree` | `DocumentBuilderFactory` |
| Article extract | `Trafilatura` | N/A | N/A | `trafilatura` | `readability` | `boilerpipe` |
| Apple Plist | `PlistDocument` | `libplist` | `plistcpp` | `plistlib` | `plist` | `dd-plist` |

## 5. Test & Benchmark Guidance

```vetra
$test: "xml_security_policy_blocks_xxe" {
    $var: XmlSecurityPolicy sec <- XmlSecurityPolicy {
        allow_external_dtd: false, allow_entity_expansion: false,
        max_tree_depth: 64u, max_attributes_per_tag: 32u
    };
    assert_true(XmlDocument::parse_str("<!DOCTYPE a [<!ENTITY x SYSTEM 'file:///etc/passwd'>]><a>&x;</a>", sec).is_err());
}

$bench: "lexbor_css_query_10k_nodes" {
    $var: LexborHTMLParser p <- LexborHTMLParser::new("<div>" + "<p class='x'>hi</p>".repeat(2000usize) + "</div>");
    $var: $list[SelectolaxNode] _ <- p.css("p.x");
}
```
