# XML, HTML5, SVG & MARKUP FILES LIBRARY ($std:$file:markup)

- **NOTE**: This specification defines the complete **XML 1.0/1.1, WHATWG HTML5, XHTML, SVG, RSS/Atom, and Apple `.plist` File Handling Standard Library** (`$std:$file:markup`, `$default` scope), providing StAX-style zero-copy `XmlPullReader`, mutable DOM trees, XPath 2.0 & CSS3 selectors, Canonical XML (`c14n`), HTML XSS sanitization, default **XXE / DTD External Entity attack lockouts**, and O(1) cache-aligned DOM storage via [`network-engine.md`](../../engines/network-engine.md) (`FlatDomNodeArena`, `CompactDomNode`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

- **NOTE (round 2)**: receiver notation of the `$cls` bodies is the implicit-receiver form of this file (gap `R2-A5-02`); file/network-backed methods are in awaited form (gap `R2-F4-02`, see 6.1); errors are the typed enum `XmlHtmlError` (6.2). Compiled-in XML parsing is default-deny for external resources.

> **PENDING CONVENTION (R2-F4-02)**: awaited-form signatures for file/network-backed methods written without `$async`/`$handle` (execution-class section of this file). Needs owner confirmation that a sync-looking `$method` that performs I/O is an implicit ASYNC call awaited at the call site.

## Table of contents

1. Architecture; 2. ElementTree/lxml/BeautifulSoup/HTMLParser and XXE lockout; 3. XXE-guarded pull-parser FSM; 4. exports; 4B. BeautifulSoup/lxml/Selectolax/Trafilatura; 5. plist, SVG sanitizer pipeline, worked example; 5B. conformance, SAX/StAX writer/DOM-3, catalogs, C14N, DTD/XSD/XPath, feeds, HTML5 parser/serializer/selectors, sanitizer contract; 6. extended reference (6.1 execution classes, 6.2 `XmlHtmlError`, 6.3 ownership, 6.4 security, 6.5 platform, 6.6 migration, 6.7 tests, 6.8 links)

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
    $field: bool allow_xinclude;             # default false
    $field: usize max_expanded_bytes;        # default 1 MiB (entity expansion budget)
    $field: usize max_expansion_ratio;       # default 10_000
    $field: usize max_bytes;                 # 0 = unlimited (set for untrusted input)
}
$static $fn:"XmlSecurityPolicy_default_strict"() -> XmlSecurityPolicy;   # spelled XmlSecurityPolicy::default_strict()
$static $fn:"XmlSecurityPolicy_default_expanding"() -> XmlSecurityPolicy; # internal entities allowed within the budget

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
    $method: "remove"(const &XmlElement subelement) -> Result[void, XmlHtmlError];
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
    $method: "write"(str file_path, str encoding, bool xml_declaration) -> Result[void, AnyError];
}

$cls: ($name <- "XmlPullReader") {           # StAX / ElementTree.XMLPullParser + iterparse parity
    $static $method: "open"(str path, XmlSecurityPolicy sec) -> Result[XmlPullReader, XmlHtmlError];
    $static $method: "with_events"(const &[str] events) -> XmlPullReader;
    $method: "feed"(const &[uint8] data) -> Result[void, XmlParseError];
    $method: "close"() -> Result[&XmlElement, XmlParseError];
    $method: "read_events"() -> Vec[(XmlEventKind, &XmlElement)];
    $method: "next_event"() -> Result[Option[XmlEvent], XmlHtmlError];
    $method: "current_namespace_uri"() -> Option[str];
}

$cls: ($name <- "XmlDocument") {             # lxml.etree XPath/XSD/RelaxNG/XSLT + C14N
    $static $method: "parse_file"(str path, XmlSecurityPolicy sec) -> Result[XmlDocument, XmlHtmlError];
    $method: "xpath"(str xpath_expr) -> Result[Vec[XmlNodeRef], XmlHtmlError];
    $method: "validate_xsd"(str xsd_schema_path) -> Result[void, Vec[DiagnosticReport]];
    $method: "validate_relaxng"(str rng_path) -> Result[void, Vec[DiagnosticReport]];
    $method: "apply_xslt"(str xslt_path) -> Result[String, XmlHtmlError];
    $method: "write_canonical_c14n"(str out_path) -> Result[void, AnyError];
}

$trait: HtmlEventCallbacks {                 # Python html.parser.HTMLParser parity
    $fn:"handle_starttag"(str tag, const &[(String, Option[String])] attrs) -> void;
    $fn:"handle_endtag"(str tag) -> void;
    $fn:"handle_data"(str data) -> void;
    $fn:"handle_comment"(str data) -> void;
    $fn:"handle_decl"(str decl) -> void;
}

$cls: ($name <- "HtmlDocument") {            # BeautifulSoup + WHATWG HTML5 + XSS sanitizer
    $static $method: "parse_html5"(str path) -> Result[HtmlDocument, XmlHtmlError];
    $static $method: "from_string"(str html_src, Option[str] soup_strainer_tag) -> HtmlDocument;
    $method: "find_tag"(str name, Map[String, String] attrs) -> Option[&HtmlNodeRef];
    $method: "find_all"(const &[str] names, Map[String, String] attrs, Option[usize] limit) -> Vec[HtmlNodeRef];
    $method: "query_selector_all"(str css_selector) -> Result[Vec[HtmlNodeRef], XmlHtmlError];
    $method: "select_one"(str css_selector) -> Result[Option[HtmlNodeRef], XmlHtmlError];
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
    $trait:  { HtmlEventCallbacks, XmlSaxHandler },
    $enum:   { XmlHtmlError, XmlNodeKind, C14nMode, XPathVersion, FeedFormat, HtmlQuirksMode, PlistValueKind },
    $struct: { C14nOptions, FeedEntry, FeedDocument, SitemapUrl, SitemapLimits, HtmlParseOptions, HtmlParseErrorRecord, HtmlSanitizePolicy, SvgSanitizePolicy, $state_xml_xss_sanitized, XmlSecurityPolicy, XmlParseError, QName, PlistUid, TrafilaturaDocument, $state_xml_prolog, $state_xml_dtd_blocked, $state_xml_tag_scanning, $state_xml_cdata_stream, $state_xml_doc_end },
    $obj:    { XmlSaxParser, XmlStreamWriter, XmlDomDocument, XmlNodeRef, XmlCatalog, XmlDtd, XmlSchemaSet, XPathExpr, FeedParser, SitemapParser, HtmlParser, HtmlSerializer, HtmlNodeRef, XmlElement, ElementTree, XmlPullReader, XmlDocument, HtmlDocument, PlistDocument, NavigableString, BsComment, ResultSet, BsTag, SoupStrainer, BeautifulSoup, LxmlXPath, LxmlXSLT, LxmlXMLSchema, LxmlRelaxNG, LxmlEtree, LxmlHtml, SelectolaxNode, SelectolaxSelector, SelectolaxParser, LexborHTMLParser, ModestHTMLParser, Trafilatura },
    $fn:     { sanitize_html, sanitize_svg, html_to_text, html_escape, html_unescape, trafilatura_extract, bare_extraction, fetch_url, extract_metadata, sitemap_search, find_feed_urls },
    $stmac:  { xml_pull_parser_fsm }
}
```

---

# 4B. PYTHON `BeautifulSoup4`, `lxml`, `Selectolax` & `Trafilatura` PARITY

```vetra
# BeautifulSoup4
$cls: "NavigableString" { $field: str value; $mtd:"strip"() -> str; }
$cls: "BsComment"       { $field: str value; }
$cls: "ResultSet"       { $field: $list[BsTag] items; $mtd:"len"() -> usize; }
$cls: "SoupStrainer"    { $static $method: "new"(Option[str] name <- None, Option[$dict[str, str]] attrs <- None) -> SoupStrainer; }

$cls: "BsTag" {
    $field: str name;
    $field: $dict[str, Any] attrs;
    $field: Option[str] string;
    $mtd:"get_text"(str separator <- "", bool strip <- false) -> str;
    $mtd:"find"(Option[str] name <- None, Option[$dict[str, str]] attrs <- None) -> Option[BsTag];
    $mtd:"find_all"(Option[str] name <- None, Option[$dict[str, str]] attrs <- None, Option[usize] limit <- None) -> ResultSet;
    $mtd:"select"(str selector) -> $list[BsTag];
    $mtd:"select_one"(str selector) -> Option[BsTag];
    $mtd:"decompose"() -> void;
    $mtd:"extract"() -> BsTag;
}

$cls: "BeautifulSoup" {
    $static $method: "new"(str markup, str features <- "lxml", Option[SoupStrainer] parse_only <- None) -> Result[BeautifulSoup, XmlParseError];
    $mtd:"find"(Option[str] name <- None, Option[$dict[str, str]] attrs <- None) -> Option[BsTag];
    $mtd:"find_all"(Option[str] name <- None, Option[$dict[str, str]] attrs <- None, bool recursive <- true) -> ResultSet;
    $mtd:"select"(str selector) -> $list[BsTag];
    $mtd:"select_one"(str selector) -> Option[BsTag];
    $mtd:"prettify"() -> str;
    $mtd:"get_text"(str separator <- "", bool strip <- false) -> str;
    $mtd:"new_tag"(str name, Option[$dict[str, str]] attrs <- None) -> BsTag;
}

# lxml (etree & html)
$cls: "LxmlXPath"     { $static $method: "new"(str path, Option[$dict[str, str]] namespaces <- None) -> Result[LxmlXPath, XmlParseError]; $mtd:"evaluate"(&XmlElement node) -> Any; }
$cls: "LxmlXSLT"      { $static $method: "new"(&XmlElement xslt_doc) -> Result[LxmlXSLT, XmlParseError]; $mtd:"apply"(&ElementTree doc) -> ElementTree; }
$cls: "LxmlXMLSchema" { $static $method: "new"(&XmlElement schema_doc) -> Result[LxmlXMLSchema, XmlParseError]; $mtd:"validate"(&ElementTree doc) -> bool; }
$cls: "LxmlRelaxNG"   { $static $method: "new"(&XmlElement relaxng_doc) -> Result[LxmlRelaxNG, XmlParseError]; $mtd:"validate"(&ElementTree doc) -> bool; }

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
$cls: "SelectolaxSelector" { $static $method: "new"(str query) -> SelectolaxSelector; $mtd:"matches"(&SelectolaxNode node) -> bool; }

$cls: "SelectolaxNode" {
    $field: str tag;
    $field: $dict[str, Option[str]] attributes;
    $field: Option[str] html;
    $mtd:"text"(bool deep <- true, str separator <- "", bool strip <- false) -> str;
    $mtd:"css"(str query) -> $list[SelectolaxNode];
    $mtd:"css_first"(str query) -> Option[SelectolaxNode];
    $mtd:"parent"() -> Option[SelectolaxNode];
    $mtd:"child"() -> Option[SelectolaxNode];
    $mtd:"next"() -> Option[SelectolaxNode];
    $mtd:"prev"() -> Option[SelectolaxNode];
    $mtd:"decompose"(bool recursive <- true) -> void;
}

$cls: "SelectolaxParser" {
    $static $method: "new"(str html, bool detect_encoding <- true) -> SelectolaxParser;
    $mtd:"css"(str query) -> $list[SelectolaxNode];
    $mtd:"css_first"(str query) -> Option[SelectolaxNode];
    $mtd:"text"(bool deep <- true, str separator <- "", bool strip <- false) -> str;
    $mtd:"body"() -> Option[SelectolaxNode];
    $mtd:"head"() -> Option[SelectolaxNode];
    $mtd:"strip_tags"(&$list[str] tags, bool recursive <- false) -> void;
    $mtd:"unwrap_tags"(&$list[str] tags) -> void;
    $mtd:"merge_text_nodes"() -> void;
}

$cls: "LexborHTMLParser" { $static $method: "new"(str html) -> LexborHTMLParser; $mtd:"css"(str q) -> $list[SelectolaxNode]; $mtd:"css_first"(str q) -> Option[SelectolaxNode]; }
$cls: "ModestHTMLParser" { $static $method: "new"(str html) -> ModestHTMLParser; $mtd:"css"(str q) -> $list[SelectolaxNode]; $mtd:"css_first"(str q) -> Option[SelectolaxNode]; }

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
$enum: PlistValueKind : uint8 { Dict = 0, Array = 1, String = 2, Integer = 3, Real = 4, Bool = 5, Date = 6, Data = 7, Uid = 8 }   # Integer is i64 (u64 bit pattern preserved for values 2^63..2^64-1); Date is UTC seconds+fraction since 2001-01-01 on the wire

$cls: ($name <- "PlistDocument") {          # Python plistlib parity
    $static $method: "load_xml_or_bplist"(str path) -> Result[PlistDocument, XmlHtmlError];
    $static $method: "loads"(const &[uint8] value) -> Result[PlistDocument, XmlHtmlError];
    $method: "save_binary_plist"(str out_path) -> Result[void, AnyError];
    $method: "dump"(str out_path, PlistFormat fmt, bool sort_keys, bool skipkeys) -> Result[void, AnyError];
    $method: "dumps"(PlistFormat fmt, bool sort_keys) -> Result[Vec[uint8], XmlHtmlError];
}

# vmem tier placement: $tier2_dram (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "sanitize_html5_and_svg_pipeline"(str html_path) -> Result[String, XmlHtmlError] {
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
        max_tree_depth: 128u, max_attributes_per_tag: 64u, allow_xinclude: false, max_expanded_bytes: 1048576u, max_expansion_ratio: 10000u, max_bytes: 0u
    };
    $var: XmlDocument doc <- XmlDocument::parse_file("manifest.xml", sec).unwrap();
    $ret 0;
}
```

---

# 5B. CONFORMANCE, SAX/StAX WRITER/DOM-3, NAMESPACES, XINCLUDE, CATALOGS, C14N, DTD/XSD, XPATH LEVEL, FEEDS & SITEMAPS

## 5B.1 Standards and conformance

| Standard | Status in `$std:$file:markup` |
| :--- | :--- |
| XML 1.0 (5th ed.) well-formedness, XML 1.1 (`<?xml version="1.1"?>`) | full for 1.0; 1.1 character classes and NEL/LS line-end normalisation behind `XmlVersion::V1_1` |
| Namespaces in XML 1.0/1.1, `xml:`/`xmlns:` reserved prefixes | full; unbound prefix -> `ERR_XML_HTML_NAMESPACE` (recoverable mode binds none and keeps the qname) |
| `xml:id`, `xml:base`, `xml:lang`, `xml:space` | recognised by `ElementTree.find_by_id`, `XmlDocument.base_uri`, `lang()` XPath function |
| XInclude 1.0 | opt-in (`XmlSecurityPolicy.allow_xinclude`, default false); `parse="text"` and `href` obey the same file-root confinement as DTDs |
| XML Catalogs (OASIS) | `XmlCatalog` resolver; the only way a DTD/entity may be resolved; default empty catalog (nothing external resolves) |
| DTD validation (internal subset), XML Schema 1.0 (XSD), RELAX NG (XML syntax + compact), Schematron | DTD, XSD 1.0 and RELAX NG provided; Schematron and XSD 1.1 assertions are not provided |
| XPath 1.0 | complete (axes, node tests, predicates, 27 core functions + EXSLT `regexp`, `str`, `math`, `set` subset) |
| XPath 2.0 | core subset: `for`, `some`/`every`, `if`, sequences, `fn:` string/number/date functions of F&O 2.0; selectable with `XPathVersion::V2_0Core`; XPath 3.1/XQuery are not provided |
| XSLT 1.0 | provided (`apply_xslt`, `LxmlXSLT`); XSLT 2.0/3.0 not provided |
| Canonical XML 1.0/1.1, Exclusive C14N 1.0 | `canonicalize`, `XmlDocument.write_canonical_c14n` (modes below) |
| XML Signature / Encryption | N-A here (see [`std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md)); C14N is provided so signing libraries can build on it |
| WHATWG HTML Living Standard (tokenizer, tree construction, fragment parsing, serialization, encoding sniffing, `html5lib` test corpus) | full; the `html5lib-tests` tokenizer and tree-construction fixtures are the CI gate |
| CSS Selectors Level 4 (static-DOM subset) | see 5B.4 |
| RSS 0.9x/1.0/2.0, Atom 1.0 (RFC 4287), JSON Feed 1.1, sitemaps.org protocol | `FeedParser`, `SitemapParser` below |
| Apple plist (XML 1.0 DTD, `bplist00`) | `PlistDocument` section 5 |

## 5B.2 SAX, StAX writer, DOM level 3, namespaces, catalogs, XInclude, C14N, DTD/XSD

```vetra
# ---------- SAX push parser (Java SAX2 / expat / Python xml.sax) ----------
$trait: XmlSaxHandler {
    $fn:"start_document"() -> void;
    $fn:"end_document"() -> void;
    $fn:"start_element"(str ns_uri, str local_name, str qname, const &[(QName, String)] attrs) -> void;
    $fn:"end_element"(str ns_uri, str local_name, str qname) -> void;
    $fn:"characters"(str text) -> void;
    $fn:"ignorable_whitespace"(str text) -> void;
    $fn:"processing_instruction"(str target, str data) -> void;
    $fn:"start_prefix_mapping"(str prefix, str uri) -> void;
    $fn:"end_prefix_mapping"(str prefix) -> void;
    $fn:"skipped_entity"(str name) -> void;
    $fn:"warning"(XmlParseError e) -> void;
    $fn:"error"(XmlParseError e) -> void;        # recoverable (e.g. validity error)
    $fn:"fatal_error"(XmlParseError e) -> void;  # well-formedness: parse stops, Err returned
}
$cls: ($name <- "XmlSaxParser") {
    $static $method: "new"(XmlSecurityPolicy sec) -> XmlSaxParser;
    $method: "parse_bytes"[H: XmlSaxHandler](const &[uint8] data, &mut H handler) -> Result[void, XmlParseError];              # COMPUTE
    $async $method: "parse_reader"[R: Reader, H: XmlSaxHandler](R source, &mut H handler) -> Result[void, AnyError];          # ASYNC refills
    $method: "set_feature"(str uri, bool on) -> Result[void, XmlHtmlError];   # SAX feature URIs; "external-general-entities"/"external-parameter-entities" can never be set true while policy forbids
}

# ---------- StAX / XmlWriter ----------
$cls: ($name <- "XmlStreamWriter") {
    $static $method: "new"[W: Writer](W sink, str encoding, bool xml_declaration, Option[str] indent) -> XmlStreamWriter;
    $method: "start_element"(str qname, Option[str] ns_uri) -> Result[void, XmlHtmlError];
    $method: "attribute"(str qname, str value) -> Result[void, XmlHtmlError];            # escapes &, <, ", control chars as &#N;
    $method: "namespace"(str prefix, str uri) -> Result[void, XmlHtmlError];
    $method: "text"(str s) -> Result[void, XmlHtmlError];                                # escapes & < >; rejects chars illegal in XML 1.0 (ERR_XML_HTML_MALFORMED)
    $method: "cdata"(str s) -> Result[void, XmlHtmlError];                               # splits "]]>" into two sections
    $method: "comment"(str s) -> Result[void, XmlHtmlError];                             # rejects "--"
    $method: "processing_instruction"(str target, str data) -> Result[void, XmlHtmlError];
    $method: "end_element"() -> Result[void, XmlHtmlError];
    $async $method: "flush"() -> Result[void, AnyError];
    $async $method: "close"() -> Result[void, AnyError];                                 # ERR_XML_HTML_MALFORMED if elements remain open
}

# ---------- DOM level 3 mutable document (org.w3c.dom / xml.dom.minidom) ----------
$enum: XmlNodeKind : uint8 { Element = 1, Attribute = 2, Text = 3, CData = 4, EntityRef = 5, ProcessingInstruction = 7, Comment = 8, Document = 9, DocumentType = 10, DocumentFragment = 11 }
$cls: ($name <- "XmlDomDocument") {
    $static $method: "new"(Option[str] root_ns, Option[str] root_qname) -> XmlDomDocument;
    $method: "create_element"(str qname, Option[str] ns_uri) -> XmlNodeRef;
    $method: "create_text_node"(str data) -> XmlNodeRef;
    $method: "create_cdata_section"(str data) -> Result[XmlNodeRef, XmlHtmlError];
    $method: "create_comment"(str data) -> Result[XmlNodeRef, XmlHtmlError];
    $method: "import_node"(const &XmlNodeRef n, bool deep) -> XmlNodeRef;
    $method: "adopt_node"(XmlNodeRef n) -> Result[XmlNodeRef, XmlHtmlError];
    $method: "get_element_by_id"(str id) -> Option[XmlNodeRef];
    $method: "get_elements_by_tag_name_ns"(str ns_uri, str local) -> $list[XmlNodeRef];
    $method: "normalize_document"() -> void;                                   # merge adjacent text, drop empty text
    $method: "document_element"() -> Option[XmlNodeRef];
    $method: "xml_version"() -> str;
    $method: "xml_encoding"() -> Option[str];
    $method: "xml_standalone"() -> bool;
    $method: "base_uri"() -> Option[str];
}
$cls: ($name <- "XmlNodeRef") {
    $method: "kind"() -> XmlNodeKind;
    $method: "node_name"() -> str;   $method: "local_name"() -> Option[str];   $method: "namespace_uri"() -> Option[str];   $method: "prefix"() -> Option[str];
    $method: "parent"() -> Option[XmlNodeRef];   $method: "first_child"() -> Option[XmlNodeRef];   $method: "last_child"() -> Option[XmlNodeRef];
    $method: "next_sibling"() -> Option[XmlNodeRef];   $method: "previous_sibling"() -> Option[XmlNodeRef];
    $method: "append_child"(XmlNodeRef c) -> Result[void, XmlHtmlError];       # HierarchyRequestError -> ERR_XML_HTML_MALFORMED
    $method: "insert_before"(XmlNodeRef c, Option[XmlNodeRef] ref_node) -> Result[void, XmlHtmlError];
    $method: "remove_child"(XmlNodeRef c) -> Result[XmlNodeRef, XmlHtmlError];
    $method: "replace_child"(XmlNodeRef new_child, XmlNodeRef old_child) -> Result[XmlNodeRef, XmlHtmlError];
    $method: "clone_node"(bool deep) -> XmlNodeRef;
    $method: "text_content"() -> String;   $method: "set_text_content"(str s) -> void;
    $method: "get_attribute_ns"(str ns_uri, str local) -> Option[String];
    $method: "set_attribute_ns"(Option[str] ns_uri, str qname, str value) -> Result[void, XmlHtmlError];
    $method: "remove_attribute_ns"(str ns_uri, str local) -> void;
    $method: "lookup_namespace_uri"(Option[str] prefix) -> Option[String];
    $method: "lookup_prefix"(str ns_uri) -> Option[String];
    $method: "is_equal_node"(const &XmlNodeRef other) -> bool;
    $method: "compare_document_position"(const &XmlNodeRef other) -> u8;       # bitmask per DOM 3
}

# ---------- catalogs, XInclude, DTD, XSD ----------
$cls: ($name <- "XmlCatalog") {
    $static $method: "from_file"(str path) -> Result[XmlCatalog, XmlHtmlError];
    $static $method: "empty"() -> XmlCatalog;
    $method: "resolve_public"(str public_id) -> Option[str];
    $method: "resolve_system"(str system_id) -> Option[str];
    $method: "resolve_uri"(str uri) -> Option[str];
}
$enum: C14nMode : uint8 { C14n10 = 0, C14n10WithComments = 1, C14n11 = 2, ExclusiveC14n10 = 3, ExclusiveC14n10WithComments = 4 }
$struct: C14nOptions { C14nMode mode; Option[$list[str]] inclusive_ns_prefixes; Option[str] xpath_subset; }
$cls: ($name <- "XmlDtd") {
    $static $method: "parse"(str dtd_text, XmlSecurityPolicy sec) -> Result[XmlDtd, XmlHtmlError];
    $method: "validate"(const &XmlDocument doc) -> Result[void, $list[DiagnosticReport]];
}
$cls: ($name <- "XmlSchemaSet") {                                                      # XSD 1.0, multiple imports/includes through an XmlCatalog only
    $static $method: "compile"(&$list[str] schema_paths, XmlCatalog catalog) -> Result[XmlSchemaSet, XmlHtmlError];
    $method: "validate"(const &XmlDocument doc) -> Result[void, $list[DiagnosticReport]];  # ERR_XML_HTML_SCHEMA_VALIDATION
    $method: "default_attributes_applied"() -> bool;                                      # PSVI defaults
}
$enum: XPathVersion : uint8 { V1_0 = 0, V2_0Core = 1 }
$cls: ($name <- "XPathExpr") {
    $static $method: "compile"(str expr, XPathVersion v, Option[Map[String, String]] namespaces) -> Result[XPathExpr, XmlHtmlError];   # ERR_XML_HTML_XPATH_SYNTAX
    $method: "eval_nodes"(const &XmlNodeRef ctx) -> Result[$list[XmlNodeRef], XmlHtmlError];                                              # ERR_XML_HTML_XPATH_EVAL (type errors, unknown function)
    $method: "eval_string"(const &XmlNodeRef ctx) -> Result[String, XmlHtmlError];
    $method: "eval_number"(const &XmlNodeRef ctx) -> Result[f64, XmlHtmlError];
    $method: "eval_bool"(const &XmlNodeRef ctx) -> Result[bool, XmlHtmlError];
}
```

## 5B.3 Feeds and sitemaps

```vetra
$enum: FeedFormat : uint8 { Rss09 = 0, Rss091 = 1, Rss10 = 2, Rss20 = 3, Atom10 = 4, JsonFeed11 = 5 }
$struct: FeedEntry { Option[String] id; Option[String] title; Option[String] link; Option[String] summary; Option[String] content_html; Option[String] author; Option[i64] published_unix; Option[i64] updated_unix; $list[String] categories; $list[(String, String)] enclosures; }
$struct: FeedDocument { FeedFormat format; Option[String] title; Option[String] link; Option[String] description; Option[String] language; Option[i64] updated_unix; $list[FeedEntry] entries; $list[String] warnings; }
$cls: ($name <- "FeedParser") {
    $static $method: "parse"(str body, Option[str] base_url, XmlSecurityPolicy sec) -> Result[FeedDocument, XmlHtmlError];       # tolerant: bozo-style recoverable errors go to `warnings`
    $static $method: "detect"(const &[uint8] head) -> Option[FeedFormat];
}
$struct: SitemapUrl { String loc; Option[i64] lastmod_unix; Option[String] changefreq; Option[f32] priority; }
$cls: ($name <- "SitemapParser") {
    $static $method: "parse_urlset"(str body, SitemapLimits limits) -> Result[$list[SitemapUrl], XmlHtmlError];              # <urlset>
    $static $method: "parse_index"(str body, SitemapLimits limits) -> Result[$list[String], XmlHtmlError];                    # <sitemapindex>
}
$struct: SitemapLimits { u32 max_urls; u64 max_bytes; }       # protocol limits: 50_000 URLs / 50 MiB uncompressed per file (defaults)
```

## 5B.4 HTML5 parsing, serialization, CSS selectors and encoding sniffing

```vetra
$enum: HtmlQuirksMode : uint8 { NoQuirks = 0, LimitedQuirks = 1, Quirks = 2 }
$struct: HtmlParseOptions {
    Option[str] encoding_override;       # transport-layer charset; otherwise sniffing (below)
    bool scripting_enabled;              # affects <noscript> parsing; default false
    Option[str] fragment_context;        # parse as innerHTML of this element name ("div", "td", "template", "svg ...")
    usize max_depth;                     # default 512: deeper nesting is flattened per spec "stack of open elements" cap (no error)
    usize max_nodes;                     # default 10_000_000 -> ERR_XML_HTML_SIZE_LIMIT
    bool track_source_positions;
    bool exact_errors;                   # collect WHATWG parse-error codes (e.g. "unexpected-null-character")
}
$struct: HtmlParseErrorRecord { String code; usize line; usize column; }          # WHATWG error code names
$cls: ($name <- "HtmlParser") {
    $static $method: "parse_document"(const &[uint8] bytes, HtmlParseOptions opts) -> Result[(HtmlDocument, HtmlQuirksMode, $list[HtmlParseErrorRecord]), XmlHtmlError];
    $static $method: "parse_fragment"(str html, HtmlParseOptions opts) -> Result[$list[HtmlNodeRef], XmlHtmlError];
    $static $method: "sniff_encoding"(const &[uint8] bytes, Option[str] transport_charset) -> str;
}
# Encoding sniffing order (WHATWG): BOM (UTF-8/UTF-16LE/BE) -> transport charset -> <meta charset>/<meta http-equiv> prescan of the first 1024 bytes -> (optional) statistical detector -> windows-1252.
$cls: ($name <- "HtmlSerializer") {
    $static $method: "serialize"(const &HtmlNodeRef n, bool include_self, bool serializable_shadow_roots <- false) -> String;   # WHATWG fragment serialization algorithm: void elements without end tag, rawtext not escaped, attribute quoting with "
    $static $method: "serialize_xhtml"(const &HtmlNodeRef n) -> Result[String, XmlHtmlError];                                   # well-formed XML output (empty-element tags, namespaces)
}
$cls: ($name <- "HtmlNodeRef") {
    $method: "tag_name"() -> String;   $method: "id"() -> Option[String];   $method: "class_list"() -> $list[String];
    $method: "get_attribute"(str name) -> Option[String];   $method: "set_attribute"(str name, str value) -> void;   $method: "remove_attribute"(str name) -> void;
    $method: "inner_html"() -> String;   $method: "outer_html"() -> String;   $method: "set_inner_html"(str html) -> Result[void, XmlHtmlError];
    $method: "text_content"() -> String;   $method: "inner_text"() -> String;                                              # inner_text applies CSS-free whitespace collapsing, <br> -> newline, block boundaries
    $method: "matches"(str selector) -> Result[bool, XmlHtmlError];
    $method: "closest"(str selector) -> Result[Option[HtmlNodeRef], XmlHtmlError];
    $method: "query_selector"(str selector) -> Result[Option[HtmlNodeRef], XmlHtmlError];
    $method: "query_selector_all"(str selector) -> Result[$list[HtmlNodeRef], XmlHtmlError];
    $method: "get_element_by_id"(str id) -> Option[HtmlNodeRef];
    $method: "get_elements_by_class_name"(str names) -> $list[HtmlNodeRef];
    $method: "append_child"(HtmlNodeRef c) -> void;   $method: "insert_adjacent_html"(str position, str html) -> Result[void, XmlHtmlError];   # beforebegin|afterbegin|beforeend|afterend
    $method: "remove"() -> void;   $method: "clone_node"(bool deep) -> HtmlNodeRef;
    $method: "parent_element"() -> Option[HtmlNodeRef];   $method: "children"() -> $list[HtmlNodeRef];
    $method: "source_position"() -> Option[(usize, usize)];
}
```

CSS selectors accepted by `query_selector*`, `select`, `css`: type, universal, `#id`, `.class`, attribute selectors (`[a]`, `=`, `~=`, `|=`, `^=`, `$=`, `*=`, with `i`/`s` flags), combinators (descendant, `>`, `+`, `~`), pseudo-classes `:is() :where() :not() :has()` (relative selectors, bounded by `has_depth_limit` 64), `:first-child :last-child :only-child :first-of-type :last-of-type :only-of-type :nth-child(an+b [of S]) :nth-last-child :nth-of-type :nth-last-of-type :empty :root :scope :checked :disabled :enabled :required :optional :read-only :read-write :link :any-link :lang() :dir()`, pseudo-elements are rejected. State-dependent pseudo-classes (`:hover :active :focus :visited :target`) never match in a static DOM and are rejected with `ERR_XML_HTML_INVALID_CSS_SELECTOR` rather than silently matching nothing. Selector lists are matched right-to-left with an ancestor Bloom filter; a compiled selector is cached per document (LRU 256).

## 5B.5 Sanitizer contract (HTML and SVG)

```vetra
$struct: HtmlSanitizePolicy {
    $list[str] allowed_tags;  $dict[str, $list[str]] allowed_attrs_per_tag;  $list[str] allowed_attrs_global;
    $list[str] allowed_url_schemes;      # default ["http", "https", "mailto", "tel"]; relative URLs allowed; `javascript:`, `vbscript:`, `data:` (except data:image/png|jpeg|gif|webp when allow_data_images) removed
    bool allow_data_images;
    bool strip_style_attr;               # default true: `style` and `<style>` removed (CSS expression/url() vectors)
    bool add_rel_noopener;               # default true for target=_blank: rel="noopener noreferrer nofollow"
    bool allow_comments;                 # default false
    bool allow_svg;  bool allow_mathml;  # default false; when true, SvgSanitizePolicy / allow-list of MathML presentation elements apply
    bool idempotence_check;              # default true: sanitize(serialize(parse(sanitize(x)))) must equal sanitize(x) else ERR_XML_HTML_SANITIZER_POLICY (mXSS guard)
    usize max_output_bytes;
}
$struct: SvgSanitizePolicy { $list[str] allowed_elements; $list[str] allowed_attrs; bool allow_external_use; bool allow_foreign_object; bool allow_animation; bool allow_href_data_uri; }
$fn:"sanitize_html"(str html, HtmlSanitizePolicy policy) -> Result[String, XmlHtmlError];       # COMPUTE
$fn:"sanitize_svg"(str svg, SvgSanitizePolicy policy) -> Result[String, XmlHtmlError];          # removes <script>, on* handlers, <foreignObject>, external <use href>, <set>/<animate> targeting href/on*, xlink:href javascript:
$fn:"html_to_text"(str html, usize wrap_cols <- 0usize) -> String;                               # visible text, links as footnotes optional
```

---

# 6. EXTENDED API REFERENCE: EXECUTION CLASSES, ERRORS, SECURITY, OWNERSHIP, EDGE CASES, PARITY & TESTS (`$std:$file:markup`)

## 6.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | parsing/serialising/querying in-memory data: `ElementTree.fromstring/tostring/canonicalize`, `XmlSaxParser.parse_bytes`, `XmlDocument.xpath/validate_*/apply_xslt`, `HtmlParser.*`, `HtmlDocument.*`, `BeautifulSoup`/`Selectolax*`/`Lxml*` classes, `sanitize_html`, `sanitize_svg`, `html_escape`, `FeedParser.parse`, `SitemapParser.*`, `PlistDocument.loads/dumps` | pure CPU on the caller; `$yield` every 2^20 input bytes |
| **ASYNC** | anything reading/writing a file, socket or `Reader`/`Writer`: `ElementTree.parse(R)`, `ElementTree.write`, `XmlPullReader.open/feed-from-reader`, `XmlDocument.parse_file`, `HtmlDocument.parse_html5(path)`, `XmlSaxParser.parse_reader`, `XmlStreamWriter.flush/close`, `PlistDocument.load_xml_or_bplist/save_binary_plist/dump`, `Trafilatura.fetch_url/sitemap_search/find_feed_urls`, `LxmlHtml.parse(url)` | return `$handle[Result[T, AnyError]]`; the file-backed signatures in sections 2-5 are shown in awaited form (gap `R2-F4-02`); network fetches go through `$std::http` and its redirect/size/SSRF policy |
| **SYNC-GATE** | none (`XmlStreamWriter.close` with `durable` sinks uses the I/O library's durability fence, not an API of this library) | - |

## 6.2 Error enum `XmlHtmlError` (`E8640..E8659`)

> **Convention (`ERR-RANGE`)**: `XmlHtmlError` -> `@error_band("E8640..E8659")` (slot of [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.12, prefix `ERR_XML_HTML_`). All 20 slots are used. `XmlParseError { code, position, message }` is the Python-`ParseError`-compatible detail record (its `code` is the expat-class sub-code, not a registry code).

```vetra
@error_band("E8640..E8659")
$enum: XmlHtmlError : u16 {
    ERR_XML_HTML_MALFORMED               = 8640,   # unclosed tag, mismatched end tag, illegal XML char, bad DOM hierarchy operation
    ERR_XML_HTML_XXE_BLOCKED             = 8641,   # external DTD/ENTITY/XInclude rejected by XmlSecurityPolicy
    ERR_XML_HTML_ENTITY_EXPANSION_LIMIT  = 8642,   # Billion Laughs / quadratic blow-up budget exceeded
    ERR_XML_HTML_TREE_DEPTH_EXCEEDED     = 8643,   # nesting depth > max_tree_depth (default 256)
    ERR_XML_HTML_INVALID_CSS_SELECTOR    = 8644,   # malformed or unsupported selector (pseudo-element, :hover)
    ERR_XML_HTML_XPATH_EVAL              = 8645,   # runtime XPath error (type error, unknown function, unbound variable)
    ERR_XML_HTML_INVALID_ENCODING        = 8646,   # undecodable bytes for the declared encoding, or encoding mismatch with the XML declaration
    ERR_XML_HTML_NAMESPACE               = 8647,   # unbound prefix, reserved prefix misuse, duplicate expanded attribute name
    ERR_XML_HTML_SCHEMA_VALIDATION       = 8648,   # DTD / XSD / RELAX NG validity error
    ERR_XML_HTML_XSLT                    = 8649,   # stylesheet compile/transform error, xsl:message terminate
    ERR_XML_HTML_ATTRIBUTE_LIMIT         = 8650,   # attributes per tag > max_attributes_per_tag
    ERR_XML_HTML_SIZE_LIMIT              = 8651,   # input bytes / node count / text-node length over limit
    ERR_XML_HTML_DTD_FORBIDDEN           = 8652,   # <!DOCTYPE ...> present while forbid_dtd
    ERR_XML_HTML_PLIST_INVALID           = 8653,   # plist structure/bplist trailer/offset table invalid
    ERR_XML_HTML_SANITIZER_POLICY        = 8654,   # sanitizer idempotence check failed or output limit hit
    ERR_XML_HTML_XPATH_SYNTAX            = 8655,   # XPath expression does not parse
    ERR_XML_HTML_PARSE_LIMIT             = 8656,   # HTML parser node/depth budget exhausted (HTML itself is never "malformed")
    ERR_XML_HTML_C14N                    = 8657,   # canonicalisation failure (invalid node-set, relative namespace URI under C14N 1.1)
    ERR_XML_HTML_EXTRACT_FAILED          = 8658,   # Trafilatura found no main content / language filter rejected
    ERR_XML_HTML_FETCH_BLOCKED           = 8659    # fetch_url refused by the HTTP policy (private address, redirect limit, size, content-type)
}
```

| Legacy variant (round 1) | Now |
| :--- | :--- |
| `MalformedXml`=8640, `XxeBlocked`=8641, `EntityExpansionLimit`=8642, `TreeDepthExceeded`=8643, `InvalidCssSelector`=8644, `XPathEvalError`=8645 | `ERR_XML_HTML_*` of the same numbers (default depth 256; round 1 text said 128 in the table and 256 in the struct) |

Detail: a `fatal_error` of the SAX/pull parsers carries `XmlParseError.position == (line, column)`; HTML parse errors are *recorded* (`HtmlParseErrorRecord`), never returned as `Err`, except resource-limit failures (`ERR_XML_HTML_PARSE_LIMIT`, `ERR_XML_HTML_SIZE_LIMIT`).

## 6.3 Ownership, tiers, thread-safety & complexity

| Type / Class | Ownership & memory | Thread-safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `XmlDocument` / `HtmlDocument` / `SelectolaxParser` | owns an arena (`FlatDomNodeArena`, 32-byte `CompactDomNode`s, string table) in `$tier2_dram`; frees in O(1) on `$drop` | read-only operations queries are `Sync`; mutating operations mutations exclusive | parse O(bytes) (~300-600 MB/s HTML, ~0.8-1.5 GB/s XML with SIMD scanning); CSS query O(nodes x selector complexity), id lookup O(1) via hash | node handles (`XmlNodeRef`, `HtmlNodeRef`) are generation-tagged indices: use after the owning document is dropped or the node removed -> `ERR_XML_HTML_MALFORMED`, never UB |
| `XmlPullReader` / `XmlSaxParser` | 64 KiB window + element stack (depth <= `max_tree_depth`) | mutating operations | O(1) RAM, O(bytes) | suited to multi-GB feeds |
| `XmlStreamWriter` | O(depth) open-element stack | mutating operations | O(bytes) | output always well-formed or an error |
| `Trafilatura`, `sanitize_*`, `FeedParser` | stateless | `Sync` | O(nodes) | no global caches except compiled-selector LRU |
| `PlistDocument` | owns typed tree | read-only operations read, mutating operations write | O(bytes) | binary writer deduplicates equal strings/data (object table) |
| `XPathExpr`, `XmlSchemaSet`, `XmlCatalog` | immutable compiled | `Sync` | evaluation O(nodes x steps) | share across routines |

## 6.4 Security and edge-case rules

| Case | Required behaviour |
| :--- | :--- |
| XXE `<!ENTITY xxe SYSTEM "file URI to /etc/passwd">` | `Err(ERR_XML_HTML_XXE_BLOCKED)` under the default policy; resolution is possible only through an explicit `XmlCatalog` mapping and `allow_external_dtd: true` |
| Billion Laughs (`&lol9;`) and quadratic blow-up | amplification budget: total expanded size <= `max_expansion_ratio` (default 10 000x) and `max_expanded_bytes` (default 1 MiB); exceeded -> `ERR_XML_HTML_ENTITY_EXPANSION_LIMIT` before allocation |
| Predefined entities (`&lt; &gt; &amp; &quot; &apos;`) and numeric references | always allowed; numeric references to illegal XML chars -> `ERR_XML_HTML_MALFORMED` |
| `XmlSecurityPolicy` defaults | `allow_external_dtd=false`, `allow_entity_expansion=false` (internal entities limited, not zero), `forbid_dtd=false`, `max_tree_depth=256`, `max_attributes_per_tag=512`, `allow_xinclude=false`, `max_bytes=0 (unlimited, set it for untrusted input)` |
| SSRF through `fetch_url`/`LxmlHtml.parse(url)` | blocked for loopback, link-local, RFC 1918/ULA and metadata addresses unless the HTTP policy opts in; redirects <= 5, body <= 32 MiB, content-type allow-list (`text/html`, `application/xhtml+xml`, `application/xml`, `text/xml`, feeds) |
| HTML5 malformed nesting (`<p><b>text</p></b>`) | repaired deterministically per the adoption-agency algorithm; same DOM as browsers |
| HTML `<script>`/`<style>` contents | rawtext, never parsed as markup; excluded from `extract_visible_text` and `inner_text` |
| `sanitize_html` / `sanitize_svg` | allow-list only; strips disallowed tags (children kept unless the tag is in the *drop-with-content* set: `script`, `style`, `iframe`, `object`, `embed`, `template`, `noscript`, `svg`/`math` when not allowed), `on*` attributes, dangerous URL schemes (case/whitespace/entity-obfuscated forms normalised before the check), CSS; idempotence check guards mutation XSS |
| SVG `<use href="http://...">`, `<foreignObject>`, `<script>`, `<set attributeName="href">` | removed by `sanitize_svg` defaults |
| Encoding | XML declaration encoding must agree with BOM; conflict -> `ERR_XML_HTML_INVALID_ENCODING`; HTML never errors on encoding (replacement characters) |
| XML whitespace / `xml:space="preserve"` | honoured by `indent` (does not reindent inside preserved elements) and by `canonicalize` |
| Attribute order | stable: document order; `tostring` sorts only in canonical mode (C14N sorts by namespace URI then local name) |
| CDATA containing `]]>` | `XmlStreamWriter.cdata` splits into adjacent sections; `ElementTree.tostring` writes text, not CDATA |
| plist with duplicate dict keys | last wins with a warning; `UID` values only in binary plists (XML writer converts via `PlistUid` to `<dict><key>CF$UID</key>...` like Apple) |
| plist binary object count/offset overflow | `ERR_XML_HTML_PLIST_INVALID` before allocation (bounds from the 32-byte trailer are checked against file size) |
| Feed with invalid XML | `FeedParser` falls back to a tolerant HTML-ish tokenizer; fatal problems still `ERR_XML_HTML_MALFORMED`; recoverable ones listed in `warnings` |

## 6.5 Platform & numerics notes

| Topic | Note |
| :--- | :--- |
| x86-64 / ARM64 | text scanners use SSE4.2/AVX2/AVX-512 and NEON/SVE2 `match` instructions for `<`, `&`, quote and whitespace classification; results identical on all targets |
| Regular expressions | XSD `pattern`, RELAX NG `pattern`, XPath `matches()` use the linear-time engine; XSD regex dialect (with `\i \c` and Unicode block escapes) is translated, unsupported constructs -> `ERR_XML_HTML_SCHEMA_VALIDATION` at compile time |
| Floating point | XPath `number()` follows IEEE-754 double (`NaN` for unparsable), `round()` rounds half toward positive infinity per XPath; `xs:float`/`xs:double` lexical forms (`INF`, `-INF`, `NaN`) per XSD |
| GPU/TPU | not applicable |
| Line endings | XML normalises CRLF/CR to LF on input (XML 1.0 section 2.11); HTML tokenizer normalises as the WHATWG preprocessing step |

## 6.6 Migration table (upstream -> Vetra)

| Concept | Vetra | C (`libxml2`/`expat`/`lexbor`/`gumbo`) | C++ (`pugixml`/`RapidXML`/`Xerces-C++`) | Java (`DOM`/`SAX`/`StAX`/`JAXP`/`Jsoup`/`OWASP Sanitizer`) | Python (`ElementTree`/`lxml`/`bs4`/`html5lib`/`selectolax`/`defusedxml`/`bleach`) | Rust (`quick-xml`/`roxmltree`/`html5ever`/`scraper`/`ammonia`/`plist`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Tree | `XmlElement`, `ElementTree`, `XmlDomDocument` | `xmlDoc` | `pugi::xml_document` | `org.w3c.dom` | `ET.Element`, `minidom` | `roxmltree::Document` |
| Push/pull/write | `XmlSaxParser`, `XmlPullReader`, `XmlStreamWriter` | `xmlSAX2`, `xmlTextReader`, `xmlTextWriter` | `SAX2XMLReader` | `SAXParser`, `XMLStreamReader/Writer` | `xml.sax`, `iterparse`, `XMLPullParser` | `quick_xml::Reader/Writer` |
| XPath/XSLT/XSD | `XPathExpr`, `apply_xslt`, `XmlSchemaSet` | `xmlXPath*`, `xsltApplyStylesheet`, `xmlSchemaValidate` | Xerces/Xalan | JAXP `XPath`, `Transformer`, `SchemaFactory` | `lxml.etree` | none maintained (bindings to libxml2) |
| HTML5 | `HtmlParser`, `HtmlDocument` | `lxb_html_document`, `gumbo_parse` | `gumbo-query` | `Jsoup.parse` | `html5lib`, `bs4(html5lib)`, `selectolax` | `html5ever`, `scraper::Html` |
| CSS select | `query_selector*`, `css` | `lxb_selectors` | `gumbo-query` | `Elements.select` | `soup.select`, `css`, `cssselect` | `scraper::Selector` |
| Sanitizer | `sanitize_html`, `sanitize_svg` | none | none | OWASP Java HTML Sanitizer | `bleach`, `nh3` | `ammonia` |
| Safe XML | `XmlSecurityPolicy` (default-deny) | `XML_PARSE_NONET`, no `NOENT` | `XMLUni` features | `FEATURE_SECURE_PROCESSING`, disallow-doctype | `defusedxml` | parsers are DTD-less by default |
| Article extraction | `Trafilatura` | none | none | `Boilerpipe`, `readability4j` | `trafilatura`, `readability-lxml` | `readability`, `dom_smoothie` |
| plist | `PlistDocument` | `libplist` | `plist-cpp` | `dd-plist` | `plistlib` | `plist` crate |
| Not provided | `xml.dom.pulldom`; lxml objectify/`ElementPath` extensions beyond `find*`; XQuery, XSLT 2/3, XML Signature, Schematron, XSD 1.1 assertions; browser-only DOM APIs (`document.write`, layout `innerText` metrics, `getComputedStyle`) | | | | | |

## 6.7 Test & benchmark guidance

```vetra
$test: "xml_security_policy_blocks_xxe" {
    $var: XmlSecurityPolicy sec <- XmlSecurityPolicy::default_strict();
    $var: Result[XmlElement, XmlParseError] r <- ElementTree::fromstring("<!DOCTYPE a [<!ENTITY x SYSTEM 'file:///etc/passwd'>]><a>&x;</a>", sec);
    assert_true(r.is_err());
    assert_eq(r.unwrap_err().kind(), XmlHtmlError::ERR_XML_HTML_XXE_BLOCKED);
}

$test: "billion_laughs_is_rejected_before_allocation" {
    $var: String bomb <- build_lol_bomb(9u32, 10u32);       # lol9 expands to 10^9 copies
    $var: usize before <- $std::mem::heap_in_use();
    assert_eq(ElementTree::fromstring(&bomb, XmlSecurityPolicy::default_expanding()).unwrap_err().kind(), XmlHtmlError::ERR_XML_HTML_ENTITY_EXPANSION_LIMIT);
    assert_true($std::mem::heap_in_use() - before < 4usize * 1024usize * 1024usize);
}

$test: "html5_adoption_agency_matches_browsers" {
    $var: HtmlDocument d <- HtmlDocument::from_string("<p><b>text</p></b>", None);
    assert_eq(d.query_selector("body").unwrap().unwrap().inner_html(), "<p><b>text</b></p><b></b>");
}

$test: "sanitizer_is_idempotent_and_strips_vectors" {
    $var: HtmlSanitizePolicy p <- HtmlSanitizePolicy::strict_default();
    $var: String once <- sanitize_html("<a href=\"jav&#x09;ascript:alert(1)\" onclick=\"x()\">hi</a><svg><script>x</script></svg>", p.clone()).unwrap();
    assert_eq(once, "<a>hi</a>");
    assert_eq(sanitize_html(&once, p).unwrap(), once);
}

$test: "c14n_exclusive_matches_w3c_vector" {
    $var: String out <- ElementTree::canonicalize_with("<a xmlns:x='u'><b x:c='1' a='2'/></a>", C14nOptions { mode: C14nMode::ExclusiveC14n10, inclusive_ns_prefixes: None, xpath_subset: None }).unwrap();
    assert_eq(out, "<a><b xmlns:x=\"u\" a=\"2\" x:c=\"1\"></b></a>");
}

$bench: "lexbor_css_query_10k_nodes"(iterations: 500, warmup: 20) {
    $var: LexborHTMLParser p <- LexborHTMLParser::new("<div>" + "<p class='x'>hi</p>".repeat(2000usize) + "</div>");
    black_box(p.css("p.x"));
}

$bench: "xml_pull_parse_1gib_feed"(iterations: 3, warmup: 1) {
    $var: XmlPullReader r <- XmlPullReader::open("testdata/feed_1gib.xml", XmlSecurityPolicy::default_strict()).await.unwrap();
    $var: u64 n <- 0u64;
    loop {
        $match (r.next_event().await.unwrap()) { Some(_) => { n <- n + 1u64; } None => { break; } }
    }
    black_box(n);
}
```

Conformance gates: W3C XML Conformance Test Suite (valid/invalid/not-wf/error classes, expect exact verdicts), `html5lib-tests` tokenizer + tree-construction + serializer fixtures (100 % pass), OWASP XSS cheat sheet corpus for the sanitizer, XML C14N test vectors (W3C), XSD test suite (NIST/Microsoft subsets). Fuzz targets: SAX/pull parser, HTML tokenizer, selector compiler, bplist reader, feed parser (zero panics, bounded memory).

## 6.8 Cross-links

[`std-net-library.md`](../net/std-net-library.md) (fetch policy), [`std-net-library.md`](../net/std-net-library.md) (crawling on top of this parser), [`std-encoding-library.md`](../core/std-encoding-library.md) (charset codecs), [`regex-parser-engine.md`](../../engines/regex-parser-engine.md), [`network-engine.md`](../../engines/network-engine.md) (arena DOM), [`std-file-json-jsonl-library.md`](std-file-json-jsonl-library.md).

---

# 7. ADDENDUM: Python `xml.sax`, `xml.parsers.expat`, `xml.dom.pulldom` PUBLIC NAMES (add-only)

All APIs follow the security policy and error band of section 6.2 (`XmlHtmlError`); the entity and DTD lockouts of section 6.4 apply to every parser below. File-backed forms are `ASYNC` per section 6.1.

## 7.1 `xml.sax` and `xml.sax.handler`, `saxutils`, `xmlreader`, `expatreader`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `make_parser(parser_list)` | `sax_make_parser() -> XmlSaxReader` | single built-in parser; list ignored |
| `parse(source, handler, errorHandler)` | `sax_parse[H: XmlSaxHandler](InputSource src, &mut H h, Option[&mut dyn SaxErrorHandler] eh) -> Result[void, XmlParseError]` | |
| `parseString(string, handler, errorHandler)` | `sax_parse_str[H: XmlSaxHandler](str s, &mut H h, ...) -> Result[void, XmlParseError]` | also bytes overload |
| `default_parser_list` | `$const SAX_PARSER_LIST: &[str]` | |
| `SAXException`, `SAXParseException`, `SAXNotRecognizedException`, `SAXNotSupportedException`, `SAXReaderNotAvailable` | `XmlParseError` kinds: `Sax`, `SaxParse`, `SaxNotRecognized`, `SaxNotSupported`, `SaxReaderUnavailable` | with `line`, `column`, `public_id`, `system_id`, `message` |
| `handler.ContentHandler` | existing `XmlSaxHandler` trait (section 5B.2); defaults provided by `XmlSaxHandlerBase` struct with no-op methods | adds `set_document_locator(&Locator)` |
| `handler.ErrorHandler` | `$trait SaxErrorHandler { error(XmlParseError), fatal_error(XmlParseError), warning(XmlParseError) }` | |
| `handler.DTDHandler` | `$trait SaxDtdHandler { notation_decl(str name, Option[str] public_id, Option[str] system_id), unparsed_entity_decl(str name, Option[str] public_id, Option[str] system_id, str ndata) }` | |
| `handler.EntityResolver` | `$trait SaxEntityResolver { resolve_entity(Option[str] public_id, str system_id) -> str }` | resolver result still passes the lockout policy |
| `handler.LexicalHandler` | `$trait SaxLexicalHandler { comment(str), start_cdata(), end_cdata(), start_dtd(str, Option[str], Option[str]), end_dtd(), start_entity(str), end_entity(str) }` | |
| feature constants `feature_namespaces`, `feature_namespace_prefixes`, `feature_string_interning`, `feature_validation`, `feature_external_ges`, `feature_external_pes` | `$const SAX_FEATURE_*: str` | `external_ges`/`external_pes` fixed false |
| property constants `property_lexical_handler`, `property_declaration_handler`, `property_dom_node`, `property_xml_string`, `property_encoding`, `property_interning_dict` | `$const SAX_PROPERTY_*: str` | |
| `all_features`, `all_properties`, `version` | `$const SAX_ALL_FEATURES`, `SAX_ALL_PROPERTIES`, `SAX_VERSION: str` | |
| `saxutils.escape`, `unescape`, `quoteattr` | `sax_escape(str s, &[(str, str)] entities) -> str`, `sax_unescape(...)`, `sax_quote_attr(str s, &[(str, str)] entities) -> str` | |
| `saxutils.prepare_input_source(source, base)` | `sax_prepare_input_source(InputSource src, Option[str] base) -> Result[InputSource, XmlParseError]` | network URLs refused by policy |
| `saxutils.XMLGenerator` | `$cls XmlSaxWriter` implementing `XmlSaxHandler` onto `XmlStreamWriter`: `new[W: Writer](W out, Option[str] encoding, bool short_empty_elements)` | |
| `saxutils.XMLFilterBase` | `$cls XmlSaxFilter` forwarding all handler and reader methods to a parent: `new(XmlSaxReader parent)`, `get_parent()`, `set_parent(XmlSaxReader)` | |
| `xmlreader.XMLReader` | `$trait XmlSaxReaderApi { parse(InputSource), set_content_handler, get_content_handler, set_dtd_handler, get_dtd_handler, set_entity_resolver, get_entity_resolver, set_error_handler, get_error_handler, set_locale(str), get_feature(str), set_feature(str, bool), get_property(str), set_property(str, PropertyValue) }` | `XmlSaxParser` (existing) is the implementation |
| `xmlreader.IncrementalParser` | `$cls XmlSaxIncremental`: `feed(&[uint8])`, `close()`, `reset()`, `prepareParser` mapped to `prepare_parser(InputSource)` | |
| `xmlreader.Locator` | `$trait Locator { column_number() -> int64, line_number() -> int64, public_id() -> Option[str], system_id() -> Option[str] }` | |
| `xmlreader.InputSource` | `$cls InputSource { new(Option[str] system_id), set_public_id, get_public_id, set_system_id, get_system_id, set_encoding, get_encoding, set_byte_stream, get_byte_stream, set_character_stream, get_character_stream }` | |
| `xmlreader.AttributesImpl`, `AttributesNSImpl` | `$cls SaxAttributes { get_length, get_names, get_type(name), get_value(name), get_value_by_qname(name), get_name_by_qname(name), get_qnames, contains(name), get(name, default), copy, items, keys, values }`, `SaxAttributesNs` adds `(uri, local)` names | |
| `expatreader.create_parser` | `sax_make_parser()` | |

## 7.2 `xml.parsers.expat` (low-level callback parser)

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `ParserCreate(encoding, namespace_separator, intern)` | `expat_parser_create(Option[str] encoding, Option[str] namespace_separator) -> ExpatParser` | `intern` dict not exposed |
| `ErrorString(code)` | `expat_error_string(uint32 code) -> str` | |
| `error`, `ExpatError`, `errors`, `model` | `XmlParseError` (carries `code`, `lineno`, `offset`); `ExpatErrorCode` enum for the `errors.XML_ERROR_*` names; `ExpatContentModel` enum and `ExpatContentType` for `model.XML_CTYPE_*`, `XML_CQUANT_*` | |
| `errors.codes`, `errors.messages` | `expat_error_codes() -> &[(str, uint32)]`, `expat_error_messages() -> &[(uint32, str)]` | |
| `XMLParserType`, `version_info`, `native_encoding`, `features`, `EXPAT_VERSION` | `$const EXPAT_VERSION_INFO: (uint32, uint32, uint32)`, `EXPAT_NATIVE_ENCODING: str`, `expat_features() -> &[(str, int64)]`, `$const EXPAT_VERSION: str` | |
| `XML_PARAM_ENTITY_PARSING_NEVER`, `_UNLESS_STANDALONE`, `_ALWAYS` | `$enum ExpatParamEntityParsing { Never, UnlessStandalone, Always }` | `Always` rejected by policy |

```vetra
$cls: ($name <- "ExpatParser") {
    $method: "parse"(&[uint8] data, bool is_final) -> Result[void, XmlParseError];
    $method: "parse_file"[R: Reader](R r) -> Result[void, XmlParseError];                       # ASYNC
    $method: "set_base"(str base);  $method: "get_base"() -> Option[str];
    $method: "get_input_context"() -> Option[&[uint8]];
    $method: "external_entity_parser_create"(Option[str] context, Option[str] encoding) -> Result[ExpatParser, XmlHtmlError];   # lockout: always Err unless policy allows
    $method: "set_param_entity_parsing"(ExpatParamEntityParsing flag) -> Result[void, XmlHtmlError];
    $method: "use_foreign_dtd"(bool flag);
    $method: "get_reparse_deferral_enabled"() -> bool;  $method: "set_reparse_deferral"(bool enabled);
    $method: "set_hash_salt"(uint64 salt);                                                       # hash flooding guard
    $method: "set_billion_laughs_protection"(uint64 max_amplification, uint64 activation_threshold);
    $field: "buffer_size"() -> uint64;  $field: "buffer_text"() -> bool;  $field: "buffer_used"() -> uint64;
    $field: "namespace_prefixes"() -> bool;  $field: "ordered_attributes"() -> bool;  $field: "specified_attributes"() -> bool;
    $field: "ErrorCode"() -> uint32;  $field: "ErrorLineNumber"() -> uint64;  $field: "ErrorColumnNumber"() -> uint64;  $field: "ErrorByteIndex"() -> uint64;
    $field: "CurrentLineNumber"() -> uint64;  $field: "CurrentColumnNumber"() -> uint64;  $field: "CurrentByteIndex"() -> uint64;
    $method: "set_handler"(ExpatHandlerKind kind, Option[Fn handler]);                           # one slot per kind below
}
$enum: "ExpatHandlerKind" { XmlDecl, StartElement, EndElement, ProcessingInstruction, CharacterData, UnparsedEntityDecl, NotationDecl, StartNamespaceDecl, EndNamespaceDecl, Comment, StartCdataSection, EndCdataSection, Default, DefaultExpand, NotStandalone, ExternalEntityRef, StartDoctypeDecl, EndDoctypeDecl, ElementDecl, AttlistDecl, SkippedEntity, EntityDecl }
```

## 7.3 `xml.dom.pulldom`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `START_ELEMENT`, `END_ELEMENT`, `COMMENT`, `START_DOCUMENT`, `END_DOCUMENT`, `PROCESSING_INSTRUCTION`, `IGNORABLE_WHITESPACE`, `CHARACTERS` | `$enum PullEvent { StartElement, EndElement, Comment, StartDocument, EndDocument, ProcessingInstruction, IgnorableWhitespace, Characters }` | event names are the Python strings via `to_str()` |
| `parse(stream_or_string, parser, bufsize)` | `pulldom_parse(InputSource src) -> Result[DomEventStream, XmlHtmlError]` | |
| `parseString(string, parser)` | `pulldom_parse_str(str s) -> Result[DomEventStream, XmlHtmlError]` | |
| `PullDOM` | `$cls PullDomBuilder` implementing `XmlSaxHandler` (`get_events()`, `clear()`, `set_document_locator`) | |
| `DOMEventStream` | `$cls DomEventStream { next() -> Option[(PullEvent, XmlNodeRef)], expand_node(&XmlNodeRef) -> Result[void, XmlHtmlError], reset(), clear() }` | `expand_node` builds the subtree under the same policy; iterable |
| `SAX2DOM` | `$cls Sax2Dom` implementing `XmlSaxHandler` that builds `XmlDomDocument` | |
| `ErrorHandler` | `$cls PullErrorHandler { warning, error, fatal_error }` raising `XmlParseError` | |
| `default_bufsize` | `$const PULLDOM_DEFAULT_BUFSIZE: uint64 = 16384` | |

Tests added: SAX handler order and namespace events; `XmlSaxWriter` round trip; `XmlSaxFilter` forwarding; expat error codes and positions; external-entity refusal under every `ExpatParamEntityParsing`; billion-laughs refusal; pulldom `expand_node` on a nested subtree.


## Additional source libraries: html xml parsing (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `xmltodict` | xml to dictionary conversion | xml html module tree to map conversion |
| `tinyxml2` | small xml parser for C++ | xml html module dom parser |


## Python `xml.dom.minidom` name checklist (add-only)

Reference: CPython `Lib/xml/dom/minidom.py` (a small, fully in-memory implementation of the W3C DOM Level 2 core: every node is an object with `childNodes`, `parentNode`, siblings and `ownerDocument`; the parser is `xml.dom.expatbuilder`/`pulldom`; `toxml` and `writexml` serialize with escaping). Every public name maps to the DOM node family of this module (`XmlDocument` and the node kinds of the tree API); decisions in the last column.

| Python name | Vetra | Decision |
| :--- | :--- | :--- |
| `parse(file)`, `parseString(text)` | tree parse functions of the xml parser (`parse_file`, `parse_string`) with the security policy | built by the parser; entity expansion off by default |
| `getDOMImplementation`, `DOMImplementation`, `DOMImplementationLS`, `domreg`, `createDocument`, `createDocumentType`, `hasFeature` | `XmlDocument::new`, `DocumentType` constructor | subset (feature registry out of scope) |
| `Node` (constants `ELEMENT_NODE .. NOTATION_NODE`, `appendChild`, `insertBefore`, `removeChild`, `replaceChild`, `cloneNode`, `normalize`, `hasChildNodes`, `isSameNode`, `firstChild`, `lastChild`, `nextSibling`, `previousSibling`) | node kind enum and tree edit methods | built (tree API) |
| `Document`, `DocumentFragment`, `DocumentType`, `Element`, `Attr`, `Text`, `CDATASection`, `Comment`, `ProcessingInstruction`, `CharacterData`, `Entity`, `Notation` | node kinds of the tree API | built for element, text, comment, processing instruction, cdata, attribute; entity and notation stubs |
| `Element.getAttribute`, `setAttribute`, `removeAttribute`, `hasAttribute`, `getElementsByTagName`, `getElementsByTagNameNS`, `getAttributeNS` | attribute and query methods of `XmlElement` | built (namespace forms subset) |
| `Document.createElement`, `createTextNode`, `createComment`, `createCDATASection`, `createProcessingInstruction`, `createAttribute`, `documentElement`, `getElementById`, `importNode`, `renameNode` | factory methods of `XmlDocument` | built except `renameNode` and `getElementById` DTD ids (stubs) |
| `toxml`, `toprettyxml`, `writexml`, `unlink` | serializer functions (`to_string`, `to_pretty_string`); `unlink` is a no-op (no reference cycles to break) | built |
| `NodeList`, `EmptyNodeList`, `NamedNodeMap`, `AttributeList`, `ReadOnlySequentialNamedNodeMap`, `ElementInfo`, `TypeInfo`, `Childless`, `Identified`, `defproperty`, `EMPTY_NAMESPACE`, `EMPTY_PREFIX`, `XMLNS_NAMESPACE`, `StringTypes` | collection views and constants of the tree API | `EMPTY_NAMESPACE`, `XMLNS_NAMESPACE` constants built; others interpreter plumbing, out of scope |

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `xml_to_container` / `xml_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "xml_document_image", version one, kind "markup_document_image" | text, uint |

Remaining: node tree as struct (tier two).
