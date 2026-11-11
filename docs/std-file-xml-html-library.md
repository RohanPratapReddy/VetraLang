# XML, HTML5, SVG & MARKUP FILES LIBRARY ($std:$file:markup)

- **NOTE**: This specification defines the complete **XML 1.0/1.1, WHATWG HTML5, XHTML, SVG, RSS/Atom, and Apple `.plist` File Handling Standard Library** (`$std:$file:markup`, `$default` scope), providing StAX-style zero-copy `XmlPullReader`, mutable DOM trees, XPath 2.0 & CSS3 selectors, Canonical XML (`c14n`), HTML XSS sanitization, and default **XXE / DTD External Entity attack lockouts**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Key Guarantees |
| :--- | :--- | :--- |
| **`$std:$file:markup::xml`** | `.xml`, `.svg`, `.rss`, `.atom`, `.plist`, `.xhtml` | StAX `XmlPullReader`, Namespaces, CDATA, Canonical XML `c14n`, XXE disabled by default |
| **`$std:$file:markup::html`** | `.html`, `.htm` (WHATWG HTML5) | Tolerant malformed-tag recovery, `<script>`/`<style>` rawtext states, strict XSS sanitizer |
| **`$std:$file:markup::query`** | XPath 2.0 & CSS3 Selectors | Zero-alloc compiled queries (`query_selector_all`, `xpath_eval`) |

---

# 2. XXE-LOCKED XML PULL PARSER, DOM & HTML5 SELECTORS (`$std:$file:markup`)

```vetra
$enum: XmlEventKind : uint8 {
    StartDocument = 0,
    StartElement  = 1,
    EndElement    = 2,
    TextChunk     = 3,
    CDataSection  = 4,
    CommentNode   = 5,
    ProcInstr     = 6,
    EndDocument   = 7
}

$struct: XmlSecurityPolicy {
    $field: bool allow_external_dtd;         # STRICT DEFAULT: false (blocks XXE file read / SSRF)
    $field: bool allow_entity_expansion;     # STRICT DEFAULT: false (blocks Billion-Laughs XML bombs)
    $field: usize max_tree_depth;            # Default 256
    $field: usize max_attributes_per_tag;    # Default 512
}

$cls: ($name <- "XmlPullReader") {
    $static $method: "open"(str path, XmlSecurityPolicy sec) -> Result[XmlPullReader, FileFormatError];
    $method: "next_event"() -> Result[Option[XmlEvent], FileFormatError];
    $method: "current_namespace_uri"() -> Option[str];
}

$cls: ($name <- "XmlDocument") {
    $static $method: "parse_file"(str path, XmlSecurityPolicy sec) -> Result[XmlDocument, FileFormatError];
    $method: "xpath"(str xpath_expr) -> Result[Vec[XmlNodeRef], FileFormatError];
    $method: "write_canonical_c14n"(str out_path) -> Result[void, SystemError];
}

$cls: ($name <- "HtmlDocument") {
    $static $method: "parse_html5"(str path) -> Result[HtmlDocument, FileFormatError];
    $method: "query_selector_all"(str css_selector) -> Result[Vec[HtmlNodeRef], FileFormatError];
    $method: "sanitize_xss_allowlist"(const &[str] allowed_tags, const &[str] allowed_attrs) -> void;
    $method: "extract_visible_text"() -> String;
}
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
    $enum:   { XmlEventKind },
    $struct: { XmlSecurityPolicy, $state_xml_prolog, $state_xml_dtd_blocked, $state_xml_tag_scanning, $state_xml_cdata_stream, $state_xml_doc_end },
    $obj:    { XmlPullReader, XmlDocument, HtmlDocument },
    $stmac:  { xml_pull_parser_fsm }
}
```

---

# 5. APPLE `.plist` BINARY/XML CODEC, SVG SANITIZER PIPELINE & WORKED EXAMPLE

```vetra
$struct: $state_xml_xss_sanitized {
    $id: 5;
    $name: "XML_HTML_ALLOWLIST_SANITIZED";
    $stripped_nodes: usize;
}

$cls: ($name <- "PlistDocument") {
    $static $method: "load_xml_or_bplist"(str path) -> Result[PlistDocument, FileFormatError];
    $method: "save_binary_plist"(str out_path) -> Result[void, SystemError];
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
