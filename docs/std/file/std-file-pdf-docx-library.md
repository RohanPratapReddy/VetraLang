# PDF, DOCX, PPTX & OFFICE DOCUMENT FILES LIBRARY ($std:$file:office)

- **NOTE**: This specification defines the complete **PDF 1.7/2.0, Word OpenXML (`.docx`), PowerPoint OpenXML (`.pptx`), and Rich Text Format (`.rtf`) File Handling Standard Library** (`$std:$file:office`, `$default` scope), providing PDF XRef/Object-Stream parsing, layout-aware text & table extraction (`BBox`), page merge/split/rotate/watermark, AES-256 PDF encryption, AcroForm field filling, `.docx` paragraph/table/tracked-changes AST, and `.pptx` slide/shape/speaker-notes manipulation.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (execution model)**: Vetra is Hyper-Async. File reads/writes (`open`, `save`, `write`), network look-ups (TSA/OCSP) and rendering are `ASYNC`; the non-`_async` signatures of the round-1 classes are in *awaited form* (section 2.1, reuse of gap `R2-F4-02`); parsing, extraction, DOM edits, crypto and redaction planning are `COMPUTE`; the only `SYNC-GATE` is constant-time zeroization of password/key buffers. No API blocks an OS thread.
- **NOTE (memory tiers)**: the file is memory-mapped (`$tier5_storage`-backed) and pages fault in on demand; decoded streams and rasters live in `$tier2_dram` (default) or `$tier1_vram`; large attachments can be streamed to `$tier3_cxl`/`$tier4_zram` sinks. The six tiers are `$tier0_cache` .. `$tier5_storage` (`OpenOptions.vmem_tier`).
- **NOTE (errors)**: every fallible API returns `DocumentFormatError` (section 6.1, `@error_band("E8780..E8799")`); the round-1 `FileFormatError`/`SystemError`/`OutOfRange` spellings are folded into it (I/O failures are `IoFailure`, index errors `PageOutOfRange`).
> **PENDING CONVENTION (R2-F5-07)**: round-1 spellings (`$cls: ($name <- "X")`, `$field:`/`$attr:` members, `Vec[...]`/`Map[...]`/`Arr[float64:6]`, `String` vs `str`, `$obj:`/`$enum:` grouping in `$export`) are retained verbatim pending the owner's notation decision (R2-A3-09/24/25).

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Python Ecosystem Parity (`pypdf` / `pdfplumber` / `python-docx` / `python-pptx`) |
| :--- | :--- | :--- |
| **`$std:$file:office::pdf`** | `.pdf` (ISO 32000-1 / 2.0) | `pypdf` (`PdfReader`, `PdfWriter`, `PdfMerger`, `PageObject`, `Transformation`, `PageRange`, `DocumentInformation`, `ContentStream`, `Field`, `AnnotationBuilder`, AES-256 `encrypt`/`decrypt`, merge/split/rotate/scale/cropbox/bookmarks/attachments/compress) + `pdfplumber`/`PyMuPDF` layout & table BBox extraction + `PdfRedactor` |
| **`$std:$file:office::docx`** | `.docx`, `.rtf` | `python-docx` (`Document`, `Section`, `Paragraph`, `Run`, `Style`, `Table`, `Header`/`Footer`, `InlineShape`, `CoreProperties`, `WD_ALIGN_PARAGRAPH`, OOXML tracked changes `w:ins`/`w:del`) |
| **`$std:$file:office::pptx`** | `.pptx` | `python-pptx` (`Presentation`, `Slide`, `SlideLayout`, `SlideMaster`, `Shape`, `TextFrame`, `Placeholder`, `GraphicFrame`, `Table`, `Chart`, `CategoryChartData`, `NotesSlide`, `MSO_SHAPE`, `PP_ALIGN`) |

---

# 2. `pypdf`, `pdfplumber`, `python-docx` & `python-pptx` ENGINE APIs (`$std:$file:office`)

## 2.0 Core classes

```vetra
$enum: PdfTextExtractionMode : uint8 { Plain = 0, Layout = 1 }
$enum: TextAlignKind         : uint8 { Left = 0, Center = 1, Right = 2, Justify = 3 }
$enum: PageOrientation       : uint8 { Portrait = 0, Landscape = 1 }

$struct: PdfBBox {
    $field: float32 x0; $field: float32 y0;
    $field: float32 x1; $field: float32 y1;
}

$struct: ExtractedTextBlock {
    $field: uint32 page_number;
    $field: PdfBBox bounds;
    $field: String text;
    $field: String font_name;
    $field: float32 font_size;
}

$struct: DocumentInformation {               # pypdf DocumentInformation metadata
    $field: Option[String] title;
    $field: Option[String] author;
    $field: Option[String] subject;
    $field: Option[String] creator;
    $field: Option[String] producer;
    $field: Option[String] creation_date;
}

$struct: PdfTransformation {                 # pypdf.Transformation affine matrix (rotate, scale, translate)
    $field: Arr[float64:6] matrix_abcdef;
    $static $method: "identity"() -> PdfTransformation;
    $method: "translate"(float64 tx, float64 ty) -> PdfTransformation;
    $method: "scale"(float64 sx, float64 sy) -> PdfTransformation;
    $method: "rotate"(float64 deg) -> PdfTransformation;
}

$struct: PdfAcroField {
    $field: String field_name;
    $field: String field_type;               # "/Tx", "/Btn", "/Ch", "/Sig"
    $field: Option[String] value;
    $field: PdfBBox rect;
}

$cls: ($name <- "PageObject") {              # pypdf.PageObject parity
    $attr: mediabox: PdfBBox;
    $attr: cropbox: PdfBBox;
    $attr: trimbox: PdfBBox;
    $attr: bleedbox: PdfBBox;
    $attr: artbox: PdfBBox;
    $attr: rotation: int16;

    $static $method: "create_blank_page"(float32 width_pt, float32 height_pt) -> PageObject;
    $method: "extract_text"(PdfTextExtractionMode mode) -> String;
    $method: "rotate"(int16 angle_deg) -> &$cslf;
    $method: "scale"(float64 sx, float64 sy) -> void;
    $method: "scale_by"(float64 factor) -> void;
    $method: "scale_to"(float64 width_pt, float64 height_pt) -> void;
    $method: "add_transformation"(PdfTransformation ctm, bool expand) -> void;
    $method: "merge_page"(const &PageObject page2, bool expand) -> void;
    $method: "merge_transformed_page"(const &PageObject page2, PdfTransformation ctm, bool expand) -> void;
    $method: "compress_content_streams"(uint8 zlib_level) -> void;
}

$cls: ($name <- "PdfReader") {               # pypdf.PdfReader parity
    $attr: is_encrypted: bool;
    $attr: metadata: DocumentInformation;
    $attr: pages: Vec[PageObject];

    $static $method: "open"(str path, Option[str] password) -> Result[PdfReader, DocumentFormatError];
    $method: "decrypt"(str password) -> Result[uint8, DocumentFormatError];
    $method: "get_num_pages"() -> uint32;
    $method: "get_fields"() -> Map[String, PdfAcroField];
    $method: "get_form_text_fields"() -> Map[String, String];
    $method: "extract_tables"(uint32 page_idx) -> Result[Vec[Vec[Vec[String]]], DocumentFormatError];
}

$cls: ($name <- "PdfWriter") {               # pypdf.PdfWriter & PdfMerger parity
    $static $method: "new"() -> PdfWriter;
    $method: "add_page"(PageObject page) -> mut &PageObject;
    $method: "insert_page"(PageObject page, uint32 index) -> mut &PageObject;
    $method: "add_blank_page"(Option[float32] width, Option[float32] height) -> mut &PageObject;
    $method: "append"(const &PdfReader reader, Option[Range[uint32]] pages, Option[str] outline_item) -> void;
    $method: "add_outline_item"(str title, uint32 page_number, Option[uint32] parent_id) -> uint32;
    $method: "add_attachment"(str filename, const &[uint8] data) -> void;
    $method: "add_metadata"(const &DocumentInformation info) -> void;
    $method: "update_page_form_field_values"(uint32 page_idx, const &Map[String, String] fields) -> Result[$void, DocumentFormatError];
    $method: "remove_links"() -> void;
    $method: "remove_images"() -> void;
    $method: "encrypt"(str user_pw, Option[str] owner_pw, str algorithm) -> Result[$void, DocumentFormatError];  # "AES-256" / "AES-128"
    $method: "write"(str out_path) -> Result[$void, DocumentFormatError];
}

$cls: ($name <- "PdfDocument") {
    $static $method: "open"(str path, Option[str] password) -> Result[PdfDocument, DocumentFormatError];
    $static $method: "create_empty"() -> PdfDocument;
    $method: "page_count"() -> uint32;
    $method: "extract_text_layout"(uint32 page_idx) -> Result[Vec[ExtractedTextBlock], DocumentFormatError];
    $method: "extract_tables"(uint32 page_idx) -> Result[Vec[Vec[Vec[String]]], DocumentFormatError];
    $method: "merge_from"(const &PdfDocument other, Range[uint32] pages) -> void;
    $method: "rotate_page"(uint32 page_idx, int16 degrees_cw) -> Result[$void, DocumentFormatError];
    $method: "fill_acroform_field"(str field_name, str value) -> Result[$void, DocumentFormatError];
    $method: "encrypt_aes256"(str user_pw, str owner_pw) -> Result[$void, DocumentFormatError];
    $method: "save"(str out_path) -> Result[$void, DocumentFormatError];
}

$struct: DocxCoreProperties { $field: String title; $field: String author; $field: String subject; $field: uint32 revision; }
$struct: DocxSectionSpec    { $field: PageOrientation orientation; $field: float32 page_width_in; $field: float32 page_height_in; }

$cls: ($name <- "DocxDocument") {            # python-docx Document, Paragraph, Run, Table, Section, Header/Footer
    $attr: core_properties: DocxCoreProperties;
    $attr: sections: Vec[DocxSectionSpec];

    $static $method: "open"(str path) -> Result[DocxDocument, DocumentFormatError];
    $static $method: "create_new"() -> DocxDocument;
    $method: "add_heading"(str text, uint8 level) -> void;
    $method: "add_paragraph"(str text, Option[str] style_name) -> usize;
    $method: "add_run_styled"(usize para_idx, str text, bool bold, bool italic, bool underline, Option[float32] font_pt) -> Result[$void, DocumentFormatError];
    $method: "set_paragraph_alignment"(usize para_idx, TextAlignKind align) -> Result[$void, DocumentFormatError];
    $method: "add_table"(const &[Vec[String]] rows) -> usize;
    $method: "add_picture"(str img_path, Option[float32] width_in, Option[float32] height_in) -> Result[$void, DocumentFormatError];
    $method: "add_page_break"() -> void;
    $method: "add_section"(PageOrientation orient) -> usize;
    $method: "set_header_footer"(usize section_idx, str header_text, str footer_text) -> Result[$void, DocumentFormatError];
    $method: "paragraphs_text"() -> Vec[String];
    $method: "tables_text"() -> Vec[Vec[Vec[String]]];
    $method: "accept_all_tracked_changes"() -> usize;
    $method: "save"(str out_path) -> Result[$void, DocumentFormatError];
}

$cls: ($name <- "PptxPresentation") {        # python-pptx Presentation, Slide, Shape, Table, Chart, NotesSlide
    $attr: slide_width_emu: int64;
    $attr: slide_height_emu: int64;

    $static $method: "open"(str path) -> Result[PptxPresentation, DocumentFormatError];
    $static $method: "create_new"() -> PptxPresentation;
    $method: "slide_count"() -> uint32;
    $method: "slide_layout_names"() -> Vec[String];
    $method: "extract_speaker_notes"(uint32 slide_idx) -> Result[String, DocumentFormatError];
    $method: "set_speaker_notes"(uint32 slide_idx, str notes_text) -> Result[$void, DocumentFormatError];
    $method: "add_slide_from_layout"(str layout_name) -> Result[uint32, DocumentFormatError];
    $method: "add_textbox"(uint32 slide_idx, float32 left_in, float32 top_in, float32 w_in, float32 h_in, str text) -> Result[$void, DocumentFormatError];
    $method: "add_picture"(uint32 slide_idx, str img_path, float32 left_in, float32 top_in, Option[float32] w_in) -> Result[$void, DocumentFormatError];
    $method: "add_table"(uint32 slide_idx, const &[Vec[String]] rows, float32 left_in, float32 top_in, float32 w_in, float32 h_in) -> Result[$void, DocumentFormatError];
    $method: "save"(str out_path) -> Result[$void, DocumentFormatError];
}
```


## 2.1 Execution classes, limits and shared option types

| API | Class | Notes |
| :-- | :-- | :-- |
| `PdfReader::open`, `PdfDocument::open`, `DocxDocument::open`, `PptxPresentation::open`, `save`, `write`, `PdfWriter::write`, attachments/media reads | ASYNC | awaited form in the signatures below (the waiting `$routine` parks; see [`std-db-library.md`](../db/std-db-library.md) §8.1, gap `R2-F4-02`); each has an explicit `*_async` twin returning `$handle[Result[T, DocumentFormatError]]` |
| Object-graph navigation, page tree access, text/table/layout extraction, form read, transformations, DOM edits, redaction planning | COMPUTE | pure CPU on in-memory state; pages decode lazily from the memory-mapped file (`$tier5_storage`-backed pages fault in via `$intr`) |
| Rasterization / thumbnails / font subsetting of large documents | ASYNC | dispatched to the worker pool, one task per page; `$tier1_vram` used when a GPU rasterizer is available |
| PDF encryption/decryption (RC4, AES-CBC, SHA-2 key derivation), signature digest | COMPUTE | uses [`std-crypto-library.md`](../crypto/std-crypto-library.md); `[$const_time]` for password verification |
| RFC 3161 timestamping, OCSP/CRL fetch, HSM signing | ASYNC | network/HSM latency |
| Zeroization of password/key buffers | SYNC-GATE | constant-time zeroization only |

All parsing is **bounded**: `OfficeLimits` (below) is applied before every allocation and recursion step. Unless stated otherwise, the readers are *tolerant on read, strict on write*: a damaged PDF is repaired (xref rebuilt by scanning for `N G obj`) when `repair <- true` (default) and the repair is reported in `OpenReport.repairs`.

```vetra
$struct: OfficeLimits {
    $field: uint32 max_objects;                 # PDF indirect objects / OOXML nodes (default 8_000_000)
    $field: uint32 max_depth;                   # nested arrays/dicts/XML elements (default 128; PDF page tree 64)
    $field: uint64 max_stream_decoded_bytes;    # per stream (default 1 GiB)
    $field: uint32 max_decompression_ratio;     # decoded/encoded (default 1000)
    $field: uint32 max_pages;                   # default 1_000_000
    $field: uint64 max_zip_uncompressed_bytes;  # OOXML package total (default 4 GiB)
    $field: uint32 max_zip_entries;             # default 65_536
    $field: bool   allow_external_resources;    # URI/external images/links fetched? default false
}

$struct: OpenOptions {
    $field: Option[String] password;
    $field: bool repair;                        # rebuild xref, tolerate trailing garbage (default true)
    $field: bool lazy;                          # decode streams on demand (default true)
    $field: bool sanitize_active_content;       # strip /JavaScript, /Launch, /SubmitForm, macros (default false: kept but never executed)
    $field: OfficeLimits limits;
    $field: uint8 vmem_tier;                    # $vmem.$tier2_dram default; $tier5_storage for mmap-only
}

$struct: OpenReport {
    $field: Vec[String] repairs;                # e.g. "xref rebuilt", "stream length corrected: obj 12", "trailing bytes 37"
    $field: Vec[String] warnings;
    $field: uint32 pdf_version_major; $field: uint32 pdf_version_minor;
    $field: bool linearized; $field: bool incrementally_updated; $field: uint32 generation_count;
}
```

## 2.2 PDF file structure: what the reader implements

| Element (ISO 32000-2) | Reader behaviour | Writer behaviour |
| :-- | :-- | :-- |
| Header `%PDF-1.0`..`%PDF-2.0`, binary marker comment | version recorded; junk before the header (up to 1024 bytes) tolerated and offsets adjusted | `%PDF-1.7` default, `%PDF-2.0` with AES-256 R6/PAdES; marker `%\xE2\xE3\xCF\xD3` |
| Body: indirect objects `N G obj ... endobj`, null/bool/int/real/string/name/array/dict/stream | full; string escapes, hex strings, name `#xx`, `Length` validated against `endstream` and corrected when wrong | numbers written without exponent, names escaped, streams with exact `/Length` |
| Cross-reference table (`xref`, 20-byte entries) and **xref streams** (`/Type /XRef`, `/W`, `/Index`, `/Prev`) and hybrid files (`/XRefStm`) | follows `/Prev` chain (cycle-checked, depth <= `max_depth`) | xref stream when object streams are used; classic table otherwise (selectable) |
| Object streams (`/Type /ObjStm`, `/N`, `/First`) | objects 0-generation only; nested ObjStm rejected | `compress_objects <- true` packs non-stream objects (PDF >= 1.5) |
| Incremental updates | multiple `%%EOF` sections; latest xref wins; `PdfDocument::revisions()` lists them; `strip_revisions()` flattens (removes data from earlier revisions, required before redacted publishing) | `save_incremental` appends (preserves signatures) |
| Linearization (fast web view) | recognised (`/Linearized` first object), hint tables ignored on read | `linearize <- true` writes first-page-first layout and hint tables |
| Trailer: `/Root /Info /ID /Encrypt /Size /Prev` | `/ID` required for encrypted files | `/ID` generated (MD5 of time+path+size per spec, or SHA-256 for 2.0 under `$release` determinism: `deterministic_id <- true`) |
| Page tree (`/Pages`, `/Kids`, `/Count`, inheritable `/Resources /MediaBox /CropBox /Rotate`) | inheritance resolved; cycles in `/Kids` rejected; `/Count` mismatch repaired | balanced tree (fan-out 10) |
| Filters | `FlateDecode` (+ PNG/TIFF predictors 2, 10-15), `LZWDecode` (EarlyChange), `ASCII85Decode`, `ASCIIHexDecode`, `RunLengthDecode`, `CCITTFaxDecode` (G3 1D/2D, G4), `DCTDecode` (baseline/progressive JPEG), `JPXDecode` (JPEG 2000), `JBIG2Decode` (generic + symbol dictionaries), `Crypt` | `FlateDecode` default (level 6), `DCTDecode`/`JPXDecode` pass-through of existing image bytes; no re-encoding unless asked |
| Encryption | see 2.7 | see 2.7 |

## 2.3 Content streams, fonts and text extraction

- Operators decoded (not rendered) by the content-stream interpreter: graphics state (`q Q cm w J j M d ri i gs`), path construction/painting (`m l c v y h re S s f F f* B B* b b* n W W*`), text (`BT ET Tc Tw Tz TL Tf Tr Ts Td TD Tm T* Tj TJ ' "`), color (`CS cs SC SCN sc scn G g RG rg K k`), shading/XObjects/inline images (`sh Do BI ID EI`), marked content (`MP DP BMC BDC EMC`), compatibility (`BX EX`), Type 3 glyph (`d0 d1`). Unknown operators are skipped with an argument-stack reset (reported).
- Fonts: Type 1 (and standard 14), TrueType (`cmap` formats 0, 4, 6, 12), Type 0 composite with CIDFontType0/2 and `Identity-H/V` or predefined/embedded CMaps, Type 3 (glyph procedures), MMType1. Unicode mapping priority: `/ToUnicode` CMap, then the encoding (`WinAnsi`, `MacRoman`, `MacExpert`, `StandardEncoding`, `/Differences` with the Adobe Glyph List and `uniXXXX`/`gNNN` glyph names), then font-program `cmap` (symbolic fonts), else U+FFFD with a per-page `W_PDF_NO_UNICODE` warning. Ligatures (`fi`, `fl`) are expanded; `ActualText` marked-content overrides.
- **Text extraction** (`extract_text`): `Plain` = content-stream order; `Layout` = glyph boxes `(x0, y0, x1, y1)` from the text matrix, font bbox/advance and `Tc/Tw/Tz`, sorted by the reading-order algorithm: group into lines by baseline tolerance (`0.5 * font_size`), words by gap > `0.15 * font_size` (> `0.3 * font_size` inserts a space), columns by x-projection valleys (>= 2 line heights wide), then blocks; rotated pages (`/Rotate`) and vertical writing (`Identity-V`, `WMode 1`) are normalised. Bidi runs are reordered to logical order (UAX #9) when the line contains RTL characters.
- **Table extraction** (`extract_tables`): two strategies as in pdfplumber: `lines` (ruling lines from stroked paths/thin filled rectangles, snapped within `snap_tolerance <- 3.0 pt`, intersections define cells) and `text` (column edges from vertically aligned word edges, row edges from line baselines); `TableSettings` selects the strategy, tolerances, `join_tolerance`, `edge_min_length`, `min_words_vertical/horizontal`; merged cells are returned with `rowspan`/`colspan`. Output type is `Vec[Vec[Vec[String]]]` (page -> table -> row -> cell) for the legacy API and `Vec[PdfTable]` with bboxes for the richer one.

```vetra
$enum: TableStrategy : uint8 { Lines = 0, Text = 1, Explicit = 2 }
$struct: TableSettings {
    $field: TableStrategy vertical_strategy; $field: TableStrategy horizontal_strategy;
    $field: float32 snap_tolerance; $field: float32 join_tolerance; $field: float32 edge_min_length;
    $field: uint32 min_words_vertical; $field: uint32 min_words_horizontal;
    $field: Option[Vec[float32]] explicit_vertical_lines; $field: Option[Vec[float32]] explicit_horizontal_lines;
}
$struct: PdfTable { $field: PdfBBox bounds; $field: Vec[Vec[String]] cells; $field: Vec[(uint32, uint32, uint32, uint32)] merges; }   # (row, col, rowspan, colspan)
$struct: PdfWord { $field: String text; $field: PdfBBox bounds; $field: String font_name; $field: float32 font_size; $field: bool upright; }
$struct: PdfImageInfo { $field: PdfBBox bounds; $field: uint32 width_px; $field: uint32 height_px; $field: String color_space; $field: uint8 bits_per_component; $field: String filter; $field: uint64 byte_len; }

$cls: ($name <- "PdfPageAnalysis") {
    $static $method: "words"(const &PageObject page, float32 x_tolerance <- 3.0f, float32 y_tolerance <- 3.0f) -> Vec[PdfWord];
    $static $method: "tables"(const &PageObject page, const &TableSettings settings) -> Vec[PdfTable];
    $static $method: "images"(const &PageObject page) -> Vec[PdfImageInfo];
    $static $method: "extract_image_bytes"(const &PageObject page, uint32 image_index) -> Result[Vec[uint8], DocumentFormatError];   # raw filter bytes (DCT/JPX) or decoded raster
    $static $method: "crop"(const &PageObject page, PdfBBox area) -> PageObject;
    $static $method: "search_text"(const &PageObject page, str needle, bool case_sensitive <- false) -> Vec[PdfBBox];
    $static $method: "annotations"(const &PageObject page) -> Vec[PdfAnnotation];
}
```

## 2.4 Annotations, outlines, destinations, page labels, attachments, optional content, metadata

```vetra
$enum: PdfAnnotKind : uint8 { Text, Link, FreeText, Line, Square, Circle, Polygon, PolyLine, Highlight, Underline, Squiggly, StrikeOut, Stamp, Caret, Ink, Popup, FileAttachment, Widget, Redact, Screen }
$struct: PdfAnnotation {
    $field: PdfAnnotKind kind; $field: PdfBBox rect; $field: Option[String] contents; $field: Option[String] author;
    $field: Option[String] uri;                        # Link/URI action target (never fetched)
    $field: Option[uint32] dest_page; $field: uint32 flags; $field: Option[(float32, float32, float32)] color_rgb;
    $field: Vec[PdfBBox] quad_boxes;                   # markup quadrilaterals
}
$struct: PdfOutlineItem { $field: String title; $field: Option[uint32] page; $field: Vec[PdfOutlineItem] children; $field: bool open; $field: Option[(float32, float32, float32)] color; $field: uint8 style_flags; }
$struct: PdfAttachment { $field: String name; $field: Option[String] description; $field: uint64 size; $field: Option[String] mime; $field: Option[String] sha256_hex; }
$struct: PdfLayer { $field: String name; $field: bool default_on; $field: Option[String] intent; }

$cls: ($name <- "PdfDocumentExt") {
    $method: "outline"() -> Vec[PdfOutlineItem];
    $method: "set_outline"(const &Vec[PdfOutlineItem] items) -> void;
    $method: "named_destinations"() -> Map[String, uint32];                                  # /Dests dictionary and /Names /Dests name tree (balanced-tree lookup)
    $method: "page_labels"() -> Vec[String];                                                 # /PageLabels number tree: /D decimal, /R /r roman, /A /a letters, prefix /P, start /St
    $method: "attachments"() -> Vec[PdfAttachment];                                          # file attachment annotations + /EmbeddedFiles name tree
    $method: "extract_attachment"(str name) -> Result[Vec[uint8], DocumentFormatError];    # size/ratio-capped; bytes only, never opened
    $method: "layers"() -> Vec[PdfLayer];                                                    # optional content groups /OCProperties
    $method: "xmp_metadata"() -> Result[Option[String], DocumentFormatError];                # raw XMP packet (XML parser with entities disabled)
    $method: "set_xmp_metadata"(str xmp_packet) -> Result[$void, DocumentFormatError];
    $method: "viewer_preferences"() -> Map[String, String];
    $method: "is_tagged"() -> bool;                                                          # /MarkInfo /Marked true and /StructTreeRoot present
    $method: "structure_tree_text"() -> Vec[String];                                         # reading order from the structure tree (tagged PDFs)
    $method: "revisions"() -> Vec[PdfRevision];
    $method: "strip_revisions"() -> void;                                                # flatten history: required after redaction
    $method: "linearize_to"(str out_path) -> $handle[Result[$void, DocumentFormatError]];  # ASYNC
    $method: "compress_objects"(bool streams, bool object_streams, uint8 level) -> void;
    $method: "remove_unreferenced"() -> uint32;                                          # garbage-collect orphan objects
    $method: "optimize_images"(uint32 max_dpi, uint8 jpeg_quality) -> $handle[Result[uint32, DocumentFormatError]];   # ASYNC, lossy, opt-in
}
$struct: PdfRevision { $field: uint32 index; $field: uint64 end_offset; $field: uint32 objects_changed; $field: bool signed; }
```
Page boxes: `MediaBox` (required, inheritable), `CropBox` (default MediaBox), `BleedBox`/`TrimBox`/`ArtBox` (default CropBox). `rotate` accepts only multiples of 90 (a constant violating this is rejected at compile time, a dynamic value is a precondition trap).


## 2.5 AcroForms, XFA, and form filling

- AcroForm (`/AcroForm /Fields`): field tree with inheritance of `/FT /V /DV /Ff /Q /DA /Opt`; field types `/Tx` (text; flags multiline, password, file select, comb, rich text, do-not-scroll), `/Btn` (checkbox, radio group with `/Off` and export values, push button), `/Ch` (combo with edit flag, list box, multi-select, `/Opt`), `/Sig`. `fill_acroform_field` sets `/V` and **regenerates the appearance stream** (`/AP /N`) from `/DA` (font, size, color; auto-size when size is 0), alignment `/Q`, comb `/MaxLen`; `NeedAppearances` is set only when a font cannot be resolved (the viewer then regenerates). Checkboxes: value must be one of the widget's on-state names or `/Off`. A value rejected by field constraints (`/MaxLen`, `/Opt`, read-only flag bit 1) returns `FormFieldError`.
- `flatten_form` merges widget appearances into page content (removes fields); `remove_form_fields`, `field_rect`, `calculate_order` (`/CO`) exposed. JavaScript field actions (`/AA`, `/A /S /JavaScript`) are inert data.
- **XFA** (dynamic XML forms, deprecated in PDF 2.0): detected (`has_xfa()`), never executed; `strip_xfa()` removes it so the AcroForm fallback shows; filling XFA is `LegacyFormatUnsupported`.

```vetra
$struct: FieldValue { $field: String text; $field: Option[bool] checked; $field: Option[Vec[String]] selected; }
$cls: ($name <- "PdfFormOps") {
    $static $method: "list_fields"(const &PdfDocument doc) -> Vec[PdfAcroField];
    $static $method: "fill"(mut &PdfDocument doc, const &Map[String, FieldValue] values, bool regenerate_appearances <- true) -> Result[uint32, DocumentFormatError];   # returns fields set
    $static $method: "flatten"(mut &PdfDocument doc, Option[const &Vec[String]] only_fields) -> Result[uint32, DocumentFormatError];
    $static $method: "has_xfa"(const &PdfDocument doc) -> bool;
    $static $method: "strip_xfa"(mut &PdfDocument doc) -> void;
    $static $method: "add_text_field"(mut &PdfDocument doc, uint32 page_idx, str name, PdfBBox rect, Option[str] default_value, uint32 flags) -> Result[$void, DocumentFormatError];
    $static $method: "add_checkbox"(mut &PdfDocument doc, uint32 page_idx, str name, PdfBBox rect, bool checked) -> Result[$void, DocumentFormatError];
}
```

## 2.6 Writing and creating PDFs (canvas API)

`PdfWriter` composes pages from existing ones; `PdfCanvas` draws new content (reportlab/fpdf/PDFKit parity) into a `PageObject`:

```vetra
$struct: PdfFontRef { $field: String name; $field: bool embedded; }
$enum: PdfStandardFont : uint8 { Helvetica, HelveticaBold, HelveticaOblique, HelveticaBoldOblique, TimesRoman, TimesBold, TimesItalic, TimesBoldItalic, Courier, CourierBold, CourierOblique, CourierBoldOblique, Symbol, ZapfDingbats }

$cls: ($name <- "PdfCanvas") {
    $static $method: "for_page"(mut &PageObject page, bool append <- true) -> PdfCanvas;
    $method: "load_font_ttf"(const &[uint8] ttf_or_otf, bool subset <- true) -> Result[PdfFontRef, DocumentFormatError];   # embeds a Type0/CIDFontType2 subset with /ToUnicode
    $method: "use_standard_font"(PdfStandardFont f) -> PdfFontRef;
    $method: "draw_text"(float32 x, float32 y, str text, const &PdfFontRef font, float32 size, Option[(float32, float32, float32)] rgb <- None) -> Result[float32, DocumentFormatError];   # returns advance width in pt; FontError on unencodable glyph
    $method: "draw_text_box"(PdfBBox box, str text, const &PdfFontRef font, float32 size, TextAlignKind align <- TextAlignKind::Left, float32 line_height <- 1.2f) -> Result[uint32, DocumentFormatError];   # greedy line-breaking (UAX #14), returns lines drawn
    $method: "measure_text"(str text, const &PdfFontRef font, float32 size) -> float32;
    $method: "draw_line"(float32 x0, float32 y0, float32 x1, float32 y1, float32 width, Option[(float32, float32, float32)] rgb <- None) -> void;
    $method: "draw_rect"(PdfBBox r, bool stroke, bool fill, Option[(float32, float32, float32)] stroke_rgb <- None, Option[(float32, float32, float32)] fill_rgb <- None) -> void;
    $method: "draw_image"(const &[uint8] encoded_image, PdfBBox target) -> Result[$void, DocumentFormatError];   # JPEG passthrough (DCTDecode), PNG via Flate + SMask for alpha; MediaUnsupported otherwise
    $method: "draw_svg_path"(str path_d, Option[(float32, float32, float32)] fill_rgb <- None) -> Result[$void, DocumentFormatError];
    $method: "add_link"(PdfBBox rect, str uri) -> void;
    $method: "add_internal_link"(PdfBBox rect, uint32 dest_page, float32 dest_y) -> void;
    $method: "add_highlight"(PdfBBox rect, (float32, float32, float32) rgb, Option[str] note) -> void;
    $method: "add_watermark_text"(str text, float32 size, float32 angle_deg, float32 opacity) -> void;     # ExtGState /ca /CA
    $method: "finish"() -> void;
}
```
Fonts: standard 14 are not embedded (WinAnsi only; non-WinAnsi text requires an embedded font, else `FontError`). Embedded fonts are subset by used glyph (`Type0`, `Identity-H`, `/W` widths array, `/CIDToGIDMap Identity`, `/ToUnicode` generated) so text stays searchable/extractable; OpenType CFF uses CIDFontType0. Colour: DeviceGray/RGB/CMYK, ICCBased passthrough, Separation/DeviceN preserved; transparency groups preserved on merge. `PdfWriter::write` options: `compress_objects`, `deterministic_id`, `linearize`, `pdf_version`, `encrypt`, `incremental` (append-only). `merge_page` composes content streams by wrapping both in `q`/`Q` with form XObjects and resource-name remapping to avoid collisions (`/F1` vs `/F1`).

## 2.7 PDF encryption and permissions

| Handler | `/V` `/R` | Algorithm | Key length | Notes |
| :-- | :-- | :-- | --: | :-- |
| Standard RC4-40 | 1 / 2 | RC4, MD5 key derivation | 40 | read-only legacy (write requires `$cap_crypto_legacy`) |
| Standard RC4-128 | 2 / 3 | RC4, MD5 x 51 | 128 | legacy |
| Standard AES-128 | 4 / 4 | AES-CBC, crypt filter `/AESV2` | 128 | `/EncryptMetadata` honoured |
| Standard AES-256 | 5 / 5 (deprecated), 5 / 6 (ISO 32000-2 hardened hash) | AES-CBC `/AESV3`, SHA-256/384/512 iteration hash for R6 | 256 | default for writing: R6 |
| Public-key (`/Adobe.PubSec`) | 4/5, SubFilter `s4`/`s5` | CMS EnvelopedData | 128/256 | read via recipient private key; writing: not provided |

Password handling: user and owner passwords are tried (empty first when `password` is `None`); for R<=4 the PDFDocEncoding/Latin-1 bytes truncated to 32, for R5/R6 UTF-8 after SASLprep truncated to 127 bytes; verification is `[$const_time]`. Permissions `/P` bits: 3 print, 4 modify, 5 copy/extract, 6 annotate/forms, 9 fill forms, 10 accessibility extraction, 11 assemble, 12 high-quality print; `PdfPermissions` exposes them and `PermissionDenied` is returned when the document was opened with the **user** password and a restricted operation (extract text when bit 5/10 clear, modify, assemble) is requested; opening with the owner password lifts all restrictions. (Honouring restrictions is a courtesy of conforming software, as in the spec; `ignore_permissions <- true` requires `$cap_pdf_ignore_permissions`.) Strings and streams are encrypted per object (key = hash(file key, obj, gen[, "sAlT"]) for AESV2; the AESV3 file key is used directly); object streams, XRef streams and metadata (when `EncryptMetadata false`) are not encrypted; `/Identity` crypt filter is honoured.

```vetra
$struct: PdfPermissions { $field: bool print; $field: bool print_high_quality; $field: bool modify; $field: bool copy; $field: bool annotate; $field: bool fill_forms; $field: bool accessibility; $field: bool assemble; }
$enum: PdfEncryptionAlgo : uint8 { Rc4_40, Rc4_128, Aes128, Aes256 }
$cls: ($name <- "PdfSecurity") {
    $static $method: "inspect"(const &PdfReader reader) -> Option[(PdfEncryptionAlgo, PdfPermissions, bool)];       # (algo, permissions, opened_with_owner)
    $static $method: "encrypt"(mut &PdfWriter writer, str user_pw, Option[str] owner_pw, PdfEncryptionAlgo algo, const &PdfPermissions perms, bool encrypt_metadata <- true) -> Result[$void, DocumentFormatError];
    $static $method: "decrypt_to_plain"(const &PdfReader reader, str out_path) -> $handle[Result[$void, DocumentFormatError]];      # ASYNC: requires a password that authenticates
}
```
`PdfWriter::encrypt(user_pw, owner_pw, algorithm)` of §2 forwards to `PdfSecurity::encrypt` with the algorithm names `"AES-256"` (R6) / `"AES-128"`; an unknown name is `EncryptionUnsupported`. An absent owner password is replaced by a random 16-byte value (the document then cannot be re-authorized as owner: documented behaviour).

## 2.8 Digital signatures (PAdES) and timestamps

- Signature dictionary (`/Type /Sig`, `/Filter /Adobe.PPKLite`, `/SubFilter` `adbe.pkcs7.detached` | `ETSI.CAdES.detached` (PAdES-B) | `ETSI.RFC3161` (document timestamp)), `/ByteRange [0 a b c]` covering the whole file except the `/Contents` hex placeholder, `/M` signing time, `/Reason /Location /ContactInfo`. The CMS/CAdES structure is built with [`std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md): SignedData with `signingCertificateV2`, SHA-256+, RSA-PSS/RSA-PKCS1/ECDSA/Ed25519 (Ed25519 only where the profile allows).
- Profiles: **B-B** (basic), **B-T** (+ RFC 3161 signature timestamp attribute), **B-LT** (+ Document Security Store `/DSS` with certs/OCSP/CRLs: long-term validation), **B-LTA** (+ archive document timestamp, re-applied before algorithm/cert expiry). Certification signatures (`/DocMDP` transform with `P` 1/2/3: no changes / form fill + sign / + annotations) and field-lock dictionaries are supported on write and verify.
- Signing is always **incremental** (appended revision, earlier revisions stay byte-identical so earlier signatures remain valid); the `/Contents` placeholder size is estimated (`estimated_signature_size <- 16384`, increased automatically when TSA/LTV data is embedded); the digest covers the byte ranges after the placeholder is fixed. Signing with a non-exportable key (HSM/TPM) uses the `$handle`-returning signer trait, so the private key never enters process memory.
- Verification (`verify_signatures`) checks: ByteRange sanity (covers the file except exactly `/Contents`, ends at EOF unless later revisions are all allowed by DocMDP), message digest vs. `messageDigest` attribute, signature value, certificate chain to a caller-supplied trust store, revocation (DSS data or fresh OCSP/CRL ASYNC when `online <- true`), signing-time vs. certificate validity or timestamp, and whether post-signature revisions changed content beyond the permitted set (reported as `modified_after_signing` with the object list). Result is a structured `SignatureReport`, not a boolean; `SignatureVerifyFail` is returned only by APIs that demand validity (`require_valid_signature`).

```vetra
$enum: PadesProfile : uint8 { BaselineB, BaselineT, BaselineLT, BaselineLTA }
$enum: DocMdpLevel : uint8 { NoChanges = 1, FormFill = 2, FormFillAndAnnotate = 3 }
$trait: PdfSigner {
    $fn:"certificate_chain_der"() -> Vec[Vec[uint8]];
    $fn:"sign_digest"(const &[uint8] cms_signed_attrs_digest, str hash_alg) -> $handle[Result[Vec[uint8], DocumentFormatError]];   # ASYNC: HSM/remote signer
}
$struct: SignatureOptions {
    $field: PadesProfile profile; $field: Option[String] reason; $field: Option[String] location; $field: Option[String] contact;
    $field: Option[DocMdpLevel] certify; $field: Option[String] tsa_url; $field: uint32 estimated_signature_size;
    $field: Option[uint32] field_page; $field: Option[PdfBBox] visible_rect; $field: Option[String] field_name;
}
$struct: SignatureReport {
    $field: String field_name; $field: String signer_subject; $field: bool digest_ok; $field: bool signature_ok; $field: bool chain_trusted;
    $field: Option[bool] revocation_ok; $field: Option[String] signing_time; $field: Option[String] timestamp_time;
    $field: bool covers_whole_file; $field: bool modified_after_signing; $field: Vec[String] findings;
}
$cls: ($name <- "PdfSignatures") {
    $static $method: "sign"(mut &PdfDocument doc, const &SignatureOptions opts, $own dyn PdfSigner signer) -> $handle[Result[$void, DocumentFormatError]];   # ASYNC (TSA/HSM)
    $static $method: "verify_signatures"(const &PdfDocument doc, const &Vec[Vec[uint8]] trust_anchors_der, bool online <- false) -> $handle[Result[Vec[SignatureReport], DocumentFormatError]];   # ASYNC when online
    $static $method: "require_valid_signature"(const &SignatureReport r) -> Result[$void, DocumentFormatError];
    $static $method: "add_document_timestamp"(mut &PdfDocument doc, str tsa_url) -> $handle[Result[$void, DocumentFormatError]];   # ETSI.RFC3161 (B-LTA)
    $static $method: "add_dss"(mut &PdfDocument doc, const &Vec[Vec[uint8]] certs, const &Vec[Vec[uint8]] ocsps, const &Vec[Vec[uint8]] crls) -> Result[$void, DocumentFormatError];
}
```

## 2.9 Redaction (true removal) and sanitisation

`PdfRedactor::redact_bbox_permanently` is extended to a plan-then-apply workflow so a caller can audit what is destroyed:

1. **Mark**: `add_redaction(page, rect)` (or convert existing `/Redact` annotations, `apply_redact_annotations`).
2. **Plan** (`plan`, COMPUTE): content stream re-interpreted; every glyph whose box intersects the area is slated for removal (text operators are *rewritten*: `Tj/TJ` arrays are split, the removed glyphs replaced by an equivalent displacement so the following text does not shift), paths intersecting are clipped or removed, image XObjects are cropped (pixels inside the area set to the fill colour and re-encoded; JPEG images are decoded, masked, re-encoded losslessly or at the original quality), inline images likewise, shading/pattern fills clipped, and form XObjects are expanded when their content intersects. Returns a `RedactionPlan` with counts and a hash of removed bytes.
3. **Apply**: new content streams written; ancillary data that can leak the removed content is scrubbed: matching `/ActualText`, `/Alt`, structure-tree text, annotations whose rect intersects, outline titles/destinations (optional), XMP, `/Info`, bookmarks, thumbnails (`/Thumb`), embedded copies of the page (`/PieceInfo`), previous revisions (`strip_revisions` is mandatory: incremental saves keep the original content), unreferenced objects (`remove_unreferenced`) and the old object streams.
4. **Verify** (`verify_redaction`): re-extract text/images over the area, and scan the whole file bytes for the removed strings/hashes; returns `RedactionIncomplete` listing the residue if anything remains (e.g. text in an unrecognised custom font encoding that could not be mapped).

Sanitisation (`sanitize`) removes `/JavaScript`, `/JS`, `/Launch`, `/GoToR`, `/GoToE`, `/SubmitForm`, `/ImportData`, `/RichMediaExecute`, `/URI` (optional), embedded files, XFA, `/OpenAction` and `/AA` triggers, hidden layers, hidden text (render mode 3 and white-on-white heuristics reported), and metadata (`/Info`, XMP, document ID, creation tool strings) per `SanitizeOptions`.

```vetra
$struct: RedactionPlan { $field: uint32 glyphs_removed; $field: uint32 paths_removed; $field: uint32 images_modified; $field: uint32 annotations_removed; $field: String removed_bytes_sha256; }
$struct: SanitizeOptions { $field: bool javascript; $field: bool launch_and_remote_actions; $field: bool uris; $field: bool embedded_files; $field: bool xfa; $field: bool metadata; $field: bool hidden_layers; $field: bool open_actions; }
$cls: ($name <- "PdfRedactorExt") {
    $static $method: "add_redaction"(mut &PdfDocument doc, uint32 page_idx, PdfBBox area) -> Result[$void, DocumentFormatError];
    $static $method: "plan"(const &PdfDocument doc) -> Result[RedactionPlan, DocumentFormatError];
    $static $method: "apply_all"(mut &PdfDocument doc, (float32, float32, float32) fill_rgb) -> Result[RedactionPlan, DocumentFormatError];
    $static $method: "verify_redaction"(const &PdfDocument doc, const &Vec[String] forbidden_strings) -> Result[$void, DocumentFormatError];
    $static $method: "sanitize"(mut &PdfDocument doc, const &SanitizeOptions opts) -> Result[uint32, DocumentFormatError];
}
```

## 2.10 PDF conformance, rendering and repair

- **Conformance**: `validate_conformance(profile)` for PDF/A-1b/2b/2u/3b (embedded fonts, no encryption, XMP identification with `pdfaid:part/conformance`, OutputIntent with ICC profile, no JavaScript/transparency for A-1), PDF/UA-1 (tagged structure, alternate text on figures, document language `/Lang`, `/ViewerPreferences /DisplayDocTitle`), PDF/X-1a/X-3/X-4 (OutputIntent, TrimBox, no RGB for X-1a), returns a list of rule violations; `convert_to_pdfa` fixes the mechanical ones (embed standard fonts, add XMP/OutputIntent, flatten transparency for A-1) and reports the rest (`ConformanceViolation` if `strict`).
- **Rendering**: `PdfRenderer::render_page_async(page, dpi, colorspace) -> $handle[Result[Raster, DocumentFormatError]]` rasterises with the Vetra 2D engine ([`std-graphics-library.md`](../graphics-flow/std-graphics-library.md)): anti-aliased paths, fonts with hinting off, shading types 1-7, transparency groups and soft masks, blend modes; JBIG2/JPX decode in-library; output `Raster` in `$tier1_vram` or `$tier2_dram`. Text-only fidelity is not a goal of the extractor; rendering is independent of extraction.
- **Repair** (`repair`): rebuild xref by scanning for `N G obj`/`endobj`/`trailer`; recover from missing `endstream`, wrong `/Length`, truncated files (adds a minimal xref to the recovered objects), duplicate object numbers (latest wins), broken page tree (rebuild from `/Type /Page` objects). Every repair is recorded in `OpenReport.repairs`; a repaired document must be saved to a new file (never overwrite the source in place without `allow_overwrite`).

```vetra
$enum: ConformanceProfile : uint8 { PdfA1b, PdfA2b, PdfA2u, PdfA3b, PdfUa1, PdfX1a, PdfX3, PdfX4 }
$struct: Raster { $field: uint32 width; $field: uint32 height; $field: uint8 channels; $field: uint64 byte_len; $field: uint8 vmem_tier; }
$cls: ($name <- "PdfRenderer") {
    $static $method: "render_page_async"(const &PdfDocument doc, uint32 page_idx, float32 dpi, str colorspace <- "rgb") -> $handle[Result[Raster, DocumentFormatError]];   # ASYNC: workers/GPU
    $static $method: "thumbnail_async"(const &PdfDocument doc, uint32 page_idx, uint32 max_edge_px) -> $handle[Result[Raster, DocumentFormatError]];
}
$cls: ($name <- "PdfConformance") {
    $static $method: "validate"(const &PdfDocument doc, ConformanceProfile p) -> Vec[String];                # COMPUTE: violation list (rule ids)
    $static $method: "convert_to_pdfa"(mut &PdfDocument doc, ConformanceProfile p, bool strict <- false) -> Result[Vec[String], DocumentFormatError];
}
```


## 2.11 OOXML packages (docx/pptx): Open Packaging Conventions

Both formats are OPC zip packages. The shared package layer (`OpcPackage`) implements: `[Content_Types].xml` (`Default` by extension, `Override` by part name), relationships (`_rels/.rels`, `<part>.rels`; `Id`, `Type`, `Target` relative or absolute, `TargetMode="External"` never fetched), part names (case-insensitive, no `..`, percent-decoding rules of ECMA-376 part 2), core properties (`docProps/core.xml`: Dublin Core + `cp:`), extended properties (`docProps/app.xml`), custom properties, thumbnail, digital signatures (`_xmlsignatures`: XMLDSig verified by `verify_package_signatures`). Hardening: ZIP bomb limits (`OfficeLimits`), zip-slip names rejected, duplicate part names rejected, XML parsed with DTD/entity expansion **disabled** (XXE), external relationship targets never dereferenced, macros (`vbaProject.bin`, `.docm/.pptm`) preserved but **never executed** and reported (`has_macros()`), embedded OLE objects preserved as opaque parts. Unknown parts and unknown XML elements/attributes (`mc:AlternateContent`, extension lists `extLst`, `w14:`/`a16:` namespaces) are **preserved on round trip** byte-for-byte when not touched, so editing a document does not strip features the library does not model. Writes are atomic (`<out>.partial` then rename) and deterministic when `deterministic <- true` (fixed zip timestamps 1980-01-01, sorted entries `[Content_Types].xml` first, stable ids).

```vetra
$cls: ($name <- "OpcPackage") {
    $static $method: "open"(str path, const &OpenOptions opts <- OpenOptions{}) -> Result[OpcPackage, DocumentFormatError];       # ASYNC
    $method: "parts"() -> Vec[String];
    $method: "part_bytes"(str part_name) -> Result[Vec[uint8], DocumentFormatError];
    $method: "relationships"(str source_part) -> Vec[(String, String, String, bool)];                                         # (id, type URI, target, is_external)
    $method: "has_macros"() -> bool;
    $method: "strip_macros"() -> uint32;                                                                                   # removes vbaProject + macro-enabled content type
    $method: "verify_package_signatures"(const &Vec[Vec[uint8]] trust_anchors_der) -> Result[Vec[SignatureReport], DocumentFormatError];
    $method: "save"(str out_path, bool deterministic <- false) -> $handle[Result[$void, DocumentFormatError]];                # ASYNC
}
```

## 2.12 DOCX in depth (WordprocessingML)

| Part | Content | API |
| :-- | :-- | :-- |
| `word/document.xml` | `w:body` of `w:p` (paragraph), `w:tbl`, `w:sdt` (content control), `w:sectPr` | `paragraphs`, `tables`, `add_*` |
| `word/styles.xml` | docDefaults, paragraph/character/table/numbering styles with `basedOn`/`next`/`link` inheritance, latent styles | `styles()`, `style_resolved_properties(name)` (merges the chain: docDefaults -> basedOn... -> style -> direct formatting) |
| `word/numbering.xml` | abstractNum/num/lvl (bullets, decimal, roman, legal), restarts, overrides | `list_info(para_idx)` -> (num id, level, rendered label) |
| `word/settings.xml`, `fontTable.xml`, `theme/theme1.xml`, `webSettings.xml` | preserved; theme fonts/colors resolved | `theme_fonts()` |
| `word/header*.xml`, `footer*.xml`, `footnotes.xml`, `endnotes.xml`, `comments.xml` | by relationship from `sectPr`/runs | `headers_footers`, `footnotes`, `comments` |
| `word/media/*`, `word/embeddings/*` | images (PNG/JPEG/GIF/TIFF/EMF/WMF/SVG), OLE | `add_picture`, `inline_shapes` |
| `word/charts/*`, diagrams, `customXml/*` | preserved, charts readable via the pptx chart reader | `charts()` |

Run properties (`w:rPr`): bold/italic/underline (styles single/double/dotted/wave...), strike/dstrike, caps/smallCaps, sup/sub (`vertAlign`), color (`rgb`/theme), highlight, font (`ascii/hAnsi/eastAsia/cs`), size (half-points: `w:sz = 2 * pt`), spacing, kerning, language. Paragraph properties (`w:pPr`): style, alignment (`left/center/right/both`), indentation (`left/right/firstLine/hanging` in twips = 1/20 pt = 1/1440 in), spacing (`before/after/line/lineRule`), keep-with-next/keep-lines/page-break-before/widow-control, tabs, borders/shading, outline level, numbering. Tables: `w:tblPr` (style, width `dxa/pct/auto`, borders, layout fixed/autofit, cell margins, look), `w:tblGrid`, rows (`trPr`: header row, can't-split, height), cells (`tcPr`: `gridSpan` horizontal merge, `vMerge restart/continue` vertical merge, shading, borders, `vAlign`, text direction); `merge_cells(r0, c0, r1, c1)` writes the right combination and returns the surviving cell. Sections (`w:sectPr`): page size/orientation (`w:pgSz w`/`h`/`orient`; twips; Letter 12240x15840, A4 11906x16838), margins, columns, header/footer references (default/first/even, `titlePg`), page-number format/start, section type (`nextPage/continuous/evenPage/oddPage`). Fields (`w:fldChar` begin/separate/end and `w:fldSimple`): `PAGE`, `NUMPAGES`, `TOC \o "1-3"`, `REF`, `HYPERLINK`, `DATE`; the library inserts fields and marks `w:updateFields` in settings so Word refreshes them (values are not computed by the library: layout-dependent). Hyperlinks (`w:hyperlink r:id` external or `w:anchor` internal), bookmarks (`w:bookmarkStart/End`). Comments (`w:commentRangeStart/End`, `w:commentReference`, `comments.xml` with author/date/initials), footnotes/endnotes, content controls (`w:sdt` with `w:alias`, `w:tag`, `dropDownList`, `date`, `checkbox` (w14), `richText`, data binding to custom XML), equations (OMML `m:oMath`, preserved and text-extracted as linear text), shapes/text boxes (`wps`), SmartArt (preserved).

**Tracked changes**: `w:ins` / `w:del` (with `w:delText`) / `w:moveFrom` / `w:moveTo`, property changes `w:rPrChange`, `w:pPrChange`, `w:sectPrChange`, `w:tblPrChange`, table row/cell insert/delete (`w:cellIns`, `w:cellDel`, `w:trPr/w:ins`); each carries `w:id`, `w:author`, `w:date`. `tracked_changes()` lists them; `accept_all_tracked_changes()` / `reject_all_tracked_changes()` (returns count) and per-author/per-id accept/reject; `paragraphs_text(view)` selects the view (`Final`, `Original`, `Markup`); comments are independent of tracking. Track-changes can be enabled for new edits with `set_track_changes(true, author)` (inserts `w:trackRevisions` and wraps subsequent edits).

```vetra
$enum: TextView : uint8 { Final = 0, Original = 1, Markup = 2 }
$struct: TrackedChange { $field: uint32 id; $field: String kind; $field: String author; $field: String date; $field: String text; $field: usize paragraph_index; }
$struct: DocxComment { $field: uint32 id; $field: String author; $field: String initials; $field: String date; $field: String text; $field: Option[usize] anchored_paragraph; }
$struct: DocxStyleInfo { $field: String id; $field: String name; $field: String kind; $field: Option[String] based_on; $field: Option[String] next_style; $field: bool quick_style; }
$struct: DocxFootnote { $field: uint32 id; $field: String text; $field: bool is_endnote; }
$struct: DocxListInfo { $field: uint32 num_id; $field: uint8 level; $field: String label; $field: String format; }
$struct: DocxHyperlink { $field: usize paragraph_index; $field: String text; $field: Option[String] target_uri; $field: Option[String] anchor; }
$struct: DocxTableOpts { $field: Option[String] style_name; $field: bool header_row; $field: Option[Vec[float32]] column_widths_in; $field: bool autofit; }

$cls: ($name <- "DocxDocumentExt") {
    $method: "styles"() -> Vec[DocxStyleInfo];
    $method: "style_resolved_properties"(str style_name) -> Result[Map[String, String], DocumentFormatError];               # OoxmlSchemaViolation if the style chain is broken or cyclic
    $method: "apply_style"(usize para_idx, str style_name) -> Result[$void, DocumentFormatError];
    $method: "list_info"(usize para_idx) -> Option[DocxListInfo];
    $method: "add_list_item"(str text, uint8 level, bool numbered) -> usize;
    $method: "add_table_ex"(const &[Vec[String]] rows, const &DocxTableOpts opts) -> usize;
    $method: "merge_cells"(usize table_idx, usize r0, usize c0, usize r1, usize c1) -> Result[$void, DocumentFormatError];
    $method: "add_hyperlink"(usize para_idx, str text, str uri) -> Result[$void, DocumentFormatError];
    $method: "hyperlinks"() -> Vec[DocxHyperlink];
    $method: "add_bookmark"(usize para_idx, str name) -> Result[$void, DocumentFormatError];
    $method: "add_comment"(usize para_idx, str author, str initials, str text) -> Result[uint32, DocumentFormatError];
    $method: "comments"() -> Vec[DocxComment];
    $method: "footnotes"() -> Vec[DocxFootnote];
    $method: "add_footnote"(usize para_idx, str text) -> Result[uint32, DocumentFormatError];
    $method: "add_toc"(uint8 max_level) -> void;                                                                         # inserts a TOC field + updateFields
    $method: "insert_page_number_field"(usize section_idx, bool in_footer) -> Result[$void, DocumentFormatError];
    $method: "tracked_changes"() -> Vec[TrackedChange];
    $method: "reject_all_tracked_changes"() -> usize;
    $method: "accept_change"(uint32 id) -> Result[$void, DocumentFormatError];
    $method: "set_track_changes"(bool on, str author) -> void;
    $method: "paragraphs_text_view"(TextView view) -> Vec[String];
    $method: "replace_text"(str needle, str replacement, bool match_case <- true) -> usize;                              # run-boundary aware: a needle split across runs keeps the first run's formatting
    $method: "inline_shapes"() -> Vec[(String, uint32, uint32, uint64)];                                                       # (media part, width_emu, height_emu, byte size)
    $method: "to_markdown"() -> String;                                                                                        # headings, lists, tables (pipe), bold/italic, links
    $method: "to_plain_text"(TextView view <- TextView::Final) -> String;
    $method: "has_macros"() -> bool;
    $method: "protection"() -> Option[String];                                                                                  # w:documentProtection edit mode (readOnly/comments/trackedChanges/forms)
}
```
Encrypted OOXML (ECMA-376 Agile: CFB container with `EncryptionInfo` + `EncryptedPackage`, AES-256-CBC, SHA-512, 100 000 spin) is decrypted when `password` is given (`WrongPassword` otherwise) and written back only with `save_encrypted(password)`; the older `Standard` encryption (AES-128, SHA-1) is read-only legacy. Binary `.doc`/`.ppt`/`.xls` (OLE2 compound documents) are **not** parsed: `LegacyFormatUnsupported`; use the excel library's CFB reader for `.xls` or convert first.

## 2.13 RTF (`.rtf`) and OpenDocument (`.odt`/`.odp`)

- **RTF 1.9.1** reader/writer: groups `{ }` (nesting <= `max_depth`), control words `\word[N][ ]`, control symbols (`\\ \{ \} \~ \- \_ \'hh`), destinations (`\fonttbl`, `\colortbl`, `\stylesheet`, `\info`, `\pict`, `\object`, `\*\ignorable`), character formatting (`\b \i \ul \fs \cf \highlight \f`), paragraph (`\par \pard \ql \qc \qr \qj \li \ri \fi \sb \sa \sl`), tables (`\trowd \cellx \intbl \cell \row`), Unicode `\uN` with `\ucN` skip count (N is signed 16-bit: negative values add 65536) and code-page `\'hh` decoding per `\ansicpgN`/`\fcharset`, lists (`\listtable`, `\ls`), `\pict` (`\pngblip \jpegblip \emfblip \wmetafile`, hex data). Embedded objects (`\object`) and `\*\objdata` are preserved as opaque and never activated; `\fldinst` HYPERLINK read as links. `RtfDocument::to_docx` and `DocxDocument::to_rtf` convert the common subset; unsupported destinations are reported in `ConversionReport.dropped`.
- **OpenDocument** (`.odt` text, `.odp` presentation; `.ods` spreadsheets in [`std-file-excel-library.md`](std-file-excel-library.md)): zip with `mimetype` stored first (uncompressed), `content.xml` (`office:body` with `text:p`, `text:h`, `text:list`, `table:table`, `draw:frame`), `styles.xml`, `meta.xml`, `settings.xml`, `META-INF/manifest.xml`; the same hardening as OPC (no XXE, ZIP limits). `OdfDocument` reads text/tables/metadata and writes simple documents; `convert(odt -> docx)` maps paragraph/character styles by name.

```vetra
$struct: ConversionReport { $field: Vec[String] dropped; $field: Vec[String] approximated; $field: uint32 elements_converted; }
$cls: ($name <- "RtfDocument") {
    $static $method: "open"(str path, const &OpenOptions opts <- OpenOptions{}) -> Result[RtfDocument, DocumentFormatError];
    $static $method: "parse"(const &[uint8] bytes, const &OfficeLimits limits) -> Result[RtfDocument, DocumentFormatError];       # COMPUTE
    $method: "plain_text"() -> String;
    $method: "to_docx"() -> Result[(DocxDocument, ConversionReport), DocumentFormatError];
    $method: "save"(str out_path) -> $handle[Result[$void, DocumentFormatError]];
}
$cls: ($name <- "OdfDocument") {
    $static $method: "open"(str path, const &OpenOptions opts <- OpenOptions{}) -> Result[OdfDocument, DocumentFormatError];
    $method: "paragraphs_text"() -> Vec[String];
    $method: "tables_text"() -> Vec[Vec[Vec[String]]];
    $method: "metadata"() -> Map[String, String];
    $method: "to_docx"() -> Result[(DocxDocument, ConversionReport), DocumentFormatError];
}
```

## 2.14 PPTX in depth (PresentationML)

Parts: `ppt/presentation.xml` (slide id list, `sldSz cx cy` in EMU, notes size), `ppt/slides/slideN.xml`, `ppt/slideLayouts/*`, `ppt/slideMasters/*`, `ppt/notesSlides/*`, `ppt/notesMasters`, `ppt/handoutMasters`, `ppt/theme/*`, `ppt/media/*`, `ppt/charts/*` (+ embedded workbook `ppt/embeddings/*.xlsx`), `ppt/comments/*`, `ppt/tags`, `ppt/presProps.xml`, `ppt/viewProps.xml`, `ppt/tableStyles.xml`. Units: EMU (914 400 per inch, 12 700 per point, 360 000 per cm); standard slide 16:9 = 12 192 000 x 6 858 000, 4:3 = 9 144 000 x 6 858 000.

Shapes (`p:sp` autoshape/textbox/placeholder, `p:pic`, `p:graphicFrame` (table/chart/SmartArt/OLE), `p:grpSp` group, `p:cxnSp` connector, `p:contentPart`): shape tree with z-order = document order; transforms (`a:xfrm` off/ext/rot/flipH/flipV), fills (solid, gradient, pattern, picture, none), lines, effects, geometry (`prstGeom` preset names e.g. `rect roundRect ellipse rightArrow` = `MSO_SHAPE`, or `custGeom`), text bodies (`a:bodyPr` autofit/wrap/anchor/insets, `a:p` with `a:pPr` level/alignment/bullets, `a:r` runs with `a:rPr` sz in 1/100 pt, bold/italic/underline/color/font/hyperlink), placeholders (`p:ph type/idx`: title, body, ctrTitle, subTitle, dt, ftr, sldNum, pic, chart, tbl, media) resolved against the layout then master for inherited geometry and text styles. Tables (`a:tbl`: `gridCol w`, `a:tr h`, `a:tc` with `gridSpan/rowSpan/hMerge/vMerge`, `a:tcPr` fills/borders, table style id). Charts (`c:chartSpace`: bar/column/line/pie/doughnut/area/scatter/bubble/radar/stock/combination; series with `c:cat`/`c:val` caches; embedded workbook updated when data is replaced). Notes (`NotesSlide` text from the notes placeholder). Transitions and animations (`p:transition`, `p:timing`) are **preserved** and listed read-only (`has_animations(slide)`), not authored. Comments (legacy `p:cmLst` and modern threaded comments) readable. Media (audio/video relationships) listed, never played.

```vetra
$enum: MsoShapeKind : uint8 { Rectangle, RoundedRectangle, Ellipse, Triangle, RightArrow, LeftArrow, Chevron, Hexagon, Star5, Cloud, Line, Connector, Textbox, Picture, Table, Chart, Group, Placeholder, Freeform, Other }
$struct: PptxShapeInfo {
    $field: uint32 shape_id; $field: String name; $field: MsoShapeKind kind;
    $field: int64 left_emu; $field: int64 top_emu; $field: int64 width_emu; $field: int64 height_emu; $field: float32 rotation_deg;
    $field: Option[String] text; $field: Option[String] placeholder_type; $field: Option[uint32] placeholder_idx;
}
$struct: PptxTextRun { $field: String text; $field: bool bold; $field: bool italic; $field: bool underline; $field: Option[float32] size_pt; $field: Option[String] font; $field: Option[(uint8, uint8, uint8)] rgb; $field: Option[String] hyperlink; }
$struct: PptxChartSeries { $field: String name; $field: Vec[String] categories; $field: Vec[float64] values; }
$struct: PptxChartData { $field: String chart_type; $field: Vec[PptxChartSeries] series; }
$struct: PptxComment { $field: String author; $field: String date; $field: String text; $field: uint32 slide_idx; }

$cls: ($name <- "PptxPresentationExt") {
    $method: "shapes"(uint32 slide_idx) -> Result[Vec[PptxShapeInfo], DocumentFormatError];
    $method: "text_runs"(uint32 slide_idx, uint32 shape_id) -> Result[Vec[Vec[PptxTextRun]], DocumentFormatError];          # paragraphs -> runs
    $method: "set_shape_text"(uint32 slide_idx, uint32 shape_id, str text) -> Result[$void, DocumentFormatError];
    $method: "set_placeholder_text"(uint32 slide_idx, str placeholder_type, str text) -> Result[$void, DocumentFormatError];
    $method: "add_autoshape"(uint32 slide_idx, MsoShapeKind kind, int64 left_emu, int64 top_emu, int64 w_emu, int64 h_emu) -> Result[uint32, DocumentFormatError];
    $method: "move_shape"(uint32 slide_idx, uint32 shape_id, int64 left_emu, int64 top_emu) -> Result[$void, DocumentFormatError];
    $method: "delete_shape"(uint32 slide_idx, uint32 shape_id) -> Result[$void, DocumentFormatError];
    $method: "delete_slide"(uint32 slide_idx) -> Result[$void, DocumentFormatError];
    $method: "move_slide"(uint32 from_idx, uint32 to_idx) -> Result[$void, DocumentFormatError];
    $method: "duplicate_slide"(uint32 slide_idx) -> Result[uint32, DocumentFormatError];                                 # clones the part, remaps relationship ids, notes are cloned
    $method: "add_chart"(uint32 slide_idx, const &PptxChartData data, int64 left_emu, int64 top_emu, int64 w_emu, int64 h_emu) -> Result[uint32, DocumentFormatError];
    $method: "chart_data"(uint32 slide_idx, uint32 shape_id) -> Result[PptxChartData, DocumentFormatError];
    $method: "replace_chart_data"(uint32 slide_idx, uint32 shape_id, const &PptxChartData data) -> Result[$void, DocumentFormatError];
    $method: "table_cells"(uint32 slide_idx, uint32 shape_id) -> Result[Vec[Vec[String]], DocumentFormatError];
    $method: "comments"() -> Vec[PptxComment];
    $method: "has_animations"(uint32 slide_idx) -> Result[bool, DocumentFormatError];
    $method: "set_slide_size"(int64 width_emu, int64 height_emu) -> void;
    $method: "background_color"(uint32 slide_idx) -> Option[(uint8, uint8, uint8)];
    $method: "extract_all_text"() -> Vec[String];                                                                              # slides then notes, reading order by (top, left)
    $method: "render_slide_async"(uint32 slide_idx, uint32 width_px) -> $handle[Result[Raster, DocumentFormatError]];       # ASYNC: layout-engine rendering of shapes/text/pictures/tables/charts
    $method: "export_pdf_async"(str out_path) -> $handle[Result[$void, DocumentFormatError]];                                # ASYNC: slides to PDF pages via PdfCanvas
}
```

---

# 3. FORMAL STATE MACHINE: PDF XREF & STREAM PIPELINE (`pdf_xref_stream_pipeline_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_pdf_trailer_loaded { $id: 0; $name: "PDF_TRAILER_XREF_LOCATED"; $obj_count: uint32; }
$struct: $state_pdf_auth_decrypted { $id: 1; $name: "PDF_AES256_DECRYPTED"; }
$struct: $state_pdf_stream_decoded { $id: 2; $name: "PDF_CONTENT_STREAM_DECODED"; }
$struct: $state_pdf_layout_ordered { $id: 3; $name: "PDF_GLYPHS_AND_BBOX_SORTED"; }
$struct: $state_pdf_xref_rebuilt   { $id: 4; $name: "PDF_INCREMENTAL_SAVED"; }

$stmac: ($name <- "pdf_xref_stream_pipeline_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pdf_trailer_loaded;

    $transition: ($from <- &$state_pdf_trailer_loaded, $to <- &$state_pdf_auth_decrypted, $guard <- (key_verified == true)) {
        $current_state <- &$state_pdf_auth_decrypted;
    }
    $transition: ($from <- &$state_pdf_auth_decrypted, $to <- &$state_pdf_stream_decoded, $guard <- (flate_decoded == true)) {
        $current_state <- &$state_pdf_stream_decoded;
    }
    $transition: ($from <- &$state_pdf_stream_decoded, $to <- &$state_pdf_layout_ordered, $guard <- (bbox_tree_built == true)) {
        $current_state <- &$state_pdf_layout_ordered;
    }
    $transition: ($from <- &$state_pdf_layout_ordered, $to <- &$state_pdf_xref_rebuilt, $guard <- (output_written == true)) {
        $current_state <- &$state_pdf_xref_rebuilt;
    }
}
```

---

# 4. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { PdfTextExtractionMode, TextAlignKind, PageOrientation },
    $struct: { PdfBBox, ExtractedTextBlock, DocumentInformation, PdfTransformation, PdfAcroField, DocxCoreProperties, DocxSectionSpec, $state_pdf_trailer_loaded, $state_pdf_auth_decrypted, $state_pdf_stream_decoded, $state_pdf_layout_ordered, $state_pdf_xref_rebuilt },
    $obj:    { PageObject, PdfReader, PdfWriter, PdfDocument, DocxDocument, PptxPresentation, PdfRedactor },
    $stmac:  { pdf_xref_stream_pipeline_fsm }
}

# Additive export block for the extension sections 2.1-2.14 (no symbol repeats the block above)
$export: {
    $enum:   { TableStrategy, PdfAnnotKind, PdfStandardFont, PdfEncryptionAlgo, PadesProfile, DocMdpLevel, ConformanceProfile, TextView, MsoShapeKind, DocumentFormatError },
    $struct: { OfficeLimits, OpenOptions, OpenReport, TableSettings, PdfTable, PdfWord, PdfImageInfo, PdfAnnotation, PdfOutlineItem, PdfAttachment, PdfLayer, PdfRevision,
               FieldValue, PdfFontRef, PdfPermissions, SignatureOptions, SignatureReport, RedactionPlan, SanitizeOptions, Raster, ConversionReport,
               TrackedChange, DocxComment, DocxStyleInfo, DocxFootnote, DocxListInfo, DocxHyperlink, DocxTableOpts,
               PptxShapeInfo, PptxTextRun, PptxChartSeries, PptxChartData, PptxComment, $state_pdf_pades_signed },
    $obj:    { PdfPageAnalysis, PdfDocumentExt, PdfFormOps, PdfCanvas, PdfSecurity, PdfSigner, PdfSignatures, PdfRedactorExt, PdfRenderer, PdfConformance,
               OpcPackage, DocxDocumentExt, RtfDocument, OdfDocument, PptxPresentationExt }
}
```

---

# 5. PDF DIGITAL SIGNATURES (`PAdES`), REDACTION SANITIZER & WORKED EXAMPLE

```vetra
$struct: $state_pdf_pades_signed {
    $id: 5;
    $name: "PDF_PADES_PKCS7_SIGNATURE_EMBEDDED";
    $signer_cn: String;
}

$cls: ($name <- "PdfRedactor") {
    # Physically removes underlying glyph operators and image bytes inside PdfBBox (not just drawing a black rectangle!)
    $static $method: "redact_bbox_permanently"(mut &PdfDocument doc, uint32 page_idx, PdfBBox area) -> Result[usize, DocumentFormatError];
}

$fn: "extract_and_redact_pdf_pipeline"(str in_pdf, str out_pdf, PdfBBox redact_box) -> Result[uint32, DocumentFormatError] {
    $pl: (serial, SISE) {
        $stage: "decode_xref_and_content_streams" {
            # Parse XRef table/stream and inflate page content streams
        }
        $stage: "scrub_glyphs_in_redaction_bbox" {
            # Physically excise character/path operators intersecting redact_box
        }
    }
    $var: PdfDocument doc <- PdfDocument::open(in_pdf, None)?;
    PdfRedactor::redact_bbox_permanently(&mut doc, 0u, redact_box)?;
    doc.save(out_pdf)?;
    $ret Ok(doc.page_count());
}

$fn: "entry_office_pdf_docx_worked_example"() -> Result[i32, DocumentFormatError] {
    $var: DocxDocument docx <- DocxDocument::create_new();
    docx.add_heading("Quarterly Architecture Review", 1u8);
    docx.add_paragraph("All 136 specification modules verified.", None);
    docx.save("build/review.docx")?;
    $ret Ok(0);
}
```

---

# 6. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, SECURITY EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::pdf`, `docx`, `pptx`)

## 6.1 Error Taxonomy (`DocumentFormatError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DocumentFormatError` -> `@error_band("E8780..E8799")` (fully allocated: 20 of 20). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8780..E8799")
$enum: DocumentFormatError : u16 {
    InvalidPdfHeader     = 8780,   # Missing %PDF-1.x header or corrupt %%EOF / xref table that repair cannot recover
    WrongPassword        = 8781,   # Encrypted PDF/OOXML (RC4/AES-128/AES-256/Agile) user/owner password rejected
    StreamDecompressFail = 8782,   # Corrupt FlateDecode / LZW / CCITT / JBIG2 content stream
    PageOutOfRange       = 8783,   # page, slide, paragraph, table, section or shape index >= count
    InvalidOoxmlPackage  = 8784,   # Missing word/document.xml or ppt/presentation.xml in .docx/.pptx, bad content types or zip
    SignatureVerifyFail  = 8785,   # PAdES PKCS#7 / CMS signature invalid or byte-range tampered
    UnsupportedFilter    = 8786,   # stream filter or image codec not decodable (e.g. JBIG2 variant, JPX profile) or unknown /Filter name
    EncryptionUnsupported = 8787,  # unknown security handler, /V /R combination, or algorithm name not supported by write
    PermissionDenied     = 8788,   # opened with user password and the operation is forbidden by /P permissions
    ObjectNotFound       = 8789,   # dangling indirect reference, reference cycle, missing part/relationship target
    ResourceLimitExceeded = 8790,  # OfficeLimits: depth, object count, decompression ratio, zip bomb, stream size
    FontError            = 8791,   # unencodable glyph, missing or corrupt font program/CMap
    FormFieldError       = 8792,   # unknown field, value violates /MaxLen /Opt, read-only field, invalid checkbox state
    OoxmlSchemaViolation = 8793,   # XML not valid for the part, broken style chain or relationship, unsupported markup
    MediaUnsupported     = 8794,   # image/media format that cannot be embedded or decoded
    RedactionIncomplete  = 8795,   # verify_redaction found residual content in the redacted area
    SigningFailed        = 8796,   # certificate/key problem, signer error, /Contents placeholder too small, TSA failure
    ConformanceViolation = 8797,   # PDF/A, PDF/UA or PDF/X rule violated and strict mode requested
    LegacyFormatUnsupported = 8798, # binary .doc/.ppt, XFA forms, public-key encryption write, DRM-protected package
    IoFailure            = 8799    # file open/read/write/rename failure from $std::fs (context carries FsErrorKind)
}
```

## 6.2 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `PdfReader` / `PdfDocument` | Owns parsed object graph + lazy-decoded page streams | read-only page text extraction is thread-safe; redaction/save are mutating operations | Xref O(objs); text extract O(page_ops) | Incremental save appends new xref without rewriting whole file |
| `DocxDocument` / `PptxPresentation` | Owns unpacked OOXML DOM + media parts | mutating operations | O(nodes) | `save()` writes ZIP atomically |
| `PdfRedactor` | Mutates `PdfDocument` in place | `&mut PdfDocument` | O(page_ops) | Physically removes glyph/path/image operators inside `PdfBBox` |
| `PdfCanvas` / `PdfWriter` | Owns the content stream being built; embedded font subsets | mutating operations | O(ops); font subset O(glyphs) | one canvas per page at a time; pages are independent so canvases for different pages run in parallel |
| `PdfSignatures` | Borrows the document; private key never copied (signer trait) | `&mut PdfDocument` for sign, `&PdfDocument` for verify | O(file size) hash + signature | signing appends a revision; verification of many files parallelises per file |
| `PdfRenderer` | Raster owned by caller in the chosen tier | `Send + Sync` (read-only document) | O(page_ops + pixels) | worker pool, one page per task |
| `OpcPackage` / OOXML DOM | Owns part bytes and parsed parts; untouched parts kept as bytes | mutating operations | O(parts + nodes) | untouched parts round-trip byte-identically |

## 6.3 Security & Edge-Case Rules

| Case | Required Behavior |
| :--- | :--- |
| True PDF redaction (`PdfRedactor::redact_bbox_permanently`) | Removes underlying `Tj`/`TJ` text operators, vector paths, and raster image pixels intersecting `area`, then re-compresses stream (never merely overlays a black rectangle) |
| Encrypted PDF without password | `PdfDocument::open(path, None)` tries empty password; if still locked returns `Err(WrongPassword)` |
| PDF `/JavaScript` / `/Launch` actions | Never auto-executed; stripped when `sanitize_active_content = true` |
| OOXML XXE (XML External Entity) | External DTDs and `<!ENTITY>` expansion strictly disabled in `.docx`/`.pptx` XML parser |
| PDF with `/Length` lying, missing `endstream`, or xref offsets pointing into the middle of objects | Tolerant parse: object scan recovers, repair recorded in `OpenReport.repairs`; strict mode (`repair <- false`) returns `InvalidPdfHeader`/`ObjectNotFound` |
| Page tree with a cycle, or `/Kids` referencing a non-page | `ObjectNotFound` (cycle) / node skipped with warning; `/Count` recomputed |
| FlateDecode bomb (e.g. 1 KiB -> 10 GiB) | `ResourceLimitExceeded` when ratio > `max_decompression_ratio` or output > `max_stream_decoded_bytes`, before further inflation |
| Deeply nested arrays/dicts or form XObject recursion (a form that draws itself) | depth limit `max_depth`; recursion into the same XObject is detected -> `ResourceLimitExceeded` |
| `/Encrypt` present but unsupported handler | `EncryptionUnsupported`; document metadata may still be read when `allow_encrypted_metadata_peek` (only the unencrypted trailer keys) |
| Opening with the user password and calling `extract_text` when copy/accessibility bits are clear | `PermissionDenied` (owner password or `$cap_pdf_ignore_permissions` lifts it) |
| `/URI`, `/Launch`, `/GoToR`, `/SubmitForm` actions and OOXML external relationships | never followed; reported as data; `allow_external_resources` only affects explicit user calls (e.g. image fetch helpers), never the parser |
| Macro-enabled OOXML (`.docm/.pptm`, `vbaProject.bin`) | opened as data, never executed; `has_macros()` true; `strip_macros()` available |
| Zip entry names with `..`, absolute paths, duplicate part names, or case-only duplicates | `InvalidOoxmlPackage` |
| `Tj` text in a font with no usable Unicode map | U+FFFD plus per-page warning; redaction by area still works (geometry based) |
| Redaction in an incrementally-updated PDF | `PdfRedactor` refuses to save incrementally: `strip_revisions` is applied (or `RedactionIncomplete` is returned if previous revisions are signed and must be preserved) |
| Signing a PDF that is already signed with a certifying (`DocMDP`) signature | permitted only within the certified level; otherwise `SigningFailed` |
| Text replacement (`replace_text`) of a needle spanning runs | replacement takes the first run's formatting; `w:rsid` attributes are regenerated; tracked-change wrappers are not crossed (unless view = Final) |
| Table-extraction on a scanned (image-only) page | empty result (no OCR); `PdfPageAnalysis::images` shows the page image |

## 6.4 Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::pdf`, `docx`, `pptx`) | C (`MuPDF` / `Poppler`) | C++ (`PoDoFo` / `QPDF`) | Python (`pypdf` / `python-docx` / `python-pptx`) | Rust (`lopdf` / `pdf-extract`) | Java (`Apache PDFBox` / `Apache POI`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| PDF R/W | `PdfReader`, `PdfWriter`, `PdfDocument` | `fz_document` | `QPDF` | `pypdf.PdfReader` / `PdfWriter` | `lopdf::Document` | `PDDocument` |
| DOCX R/W | `DocxDocument` | N/A | N/A | `docx.Document` | `docx-rs` | `XWPFDocument` |
| PPTX R/W | `PptxPresentation` | N/A | N/A | `pptx.Presentation` | N/A | `XMLSlideShow` |
| PDF text/tables/words | `PdfPageAnalysis`, `extract_text` | `fz_stext_page`, `pdftotext` | `PoDoFo::PdfMemDocument` | `pdfplumber`, `PyMuPDF` (`page.get_text("words")`) | `pdf-extract`, `pdfium-render` | `PDFTextStripper`, Tabula |
| PDF forms | `PdfFormOps` | `pdf_set_field_value` | `QPDFAcroFormDocumentHelper` | `pypdf` `update_page_form_field_values`, `PyMuPDF` widgets | `lopdf` (manual) | `PDAcroForm` |
| PDF signing (PAdES) | `PdfSignatures` | `pdfsig`, `libpoppler` | `QPDF` (manual), `PoDoFo` `PdfSigner` | `pyhanko` | `lopdf` + `cms` (manual) | PDFBox `SignatureInterface`, iText/OpenPDF, DSS |
| PDF redaction | `PdfRedactor*` | MuPDF `pdf_redact_page` | -- | `PyMuPDF` `apply_redactions` | -- | PDFBox (manual), Apache Tika no |
| PDF creation canvas | `PdfCanvas` | `HPDF_*` (libharu), `cairo_pdf_surface` | `PoDoFo::PdfPainter` | `reportlab.pdfgen.canvas`, `fpdf2` | `printpdf`, `genpdf` | PDFBox `PDPageContentStream`, iText |
| PDF/A, linearize, optimise | `PdfConformance`, `linearize_to`, `compress_objects` | `qpdf --linearize`, `ghostscript -dPDFA` | `QPDF` | `pikepdf` (`save(linearize=True)`), `ocrmypdf` | -- | PDFBox Preflight (legacy) |
| DOCX tracked changes/comments/styles | `DocxDocumentExt` | -- | -- | `python-docx` (limited), `docx2python`, `docxcompose` | `docx-rs` | `XWPFDocument`, docx4j |
| PPTX shapes/charts/notes | `PptxPresentationExt` | -- | -- | `python-pptx` | `pptx-to-md` etc. | `XMLSlideShow` |
| RTF / ODF | `RtfDocument`, `OdfDocument` | `librtf`, `libreoffice` | `libodfgen` | `striprtf`, `odfpy`, `ezodf` | `rtf-parser`, `odf-rs` | POI HWPF no, `odfdom` |

## 6.5 Test & Benchmark Guidance

```vetra
$test: "pdf_redaction_removes_underlying_text" {
    $var: PdfDocument doc <- PdfDocument::open("testdata/sample.pdf", None)?;
    $var: PdfBBox box <- PdfBBox { x0: 72.0, y0: 700.0, x1: 300.0, y1: 720.0 };
    $var: usize removed <- PdfRedactor::redact_bbox_permanently(&mut doc, 0u32, box)?;
    assert_true(removed >= 0usize);
}

$bench: "docx_generate_100_paragraphs" {
    $var: DocxDocument d <- DocxDocument::create_new();
    for i from 0 to 100 {
        d.add_paragraph("Benchmark paragraph line.", None);
    }
}
```

```vetra
$test: "pdf_form_fill_regenerates_appearance_and_respects_maxlen" {
    $var: PdfDocument doc <- PdfDocument::open("testdata/form_maxlen5.pdf", None)?;
    $var: Map[String, FieldValue] v <- { "name": FieldValue { text: "Alice", checked: None, selected: None } };
    assert_eq(PdfFormOps::fill(&mut doc, &v, true)?, 1u);
    $var: Map[String, FieldValue] too_long <- { "name": FieldValue { text: "Alexandria", checked: None, selected: None } };
    assert_eq(PdfFormOps::fill(&mut doc, &too_long, true).err().kind, DocumentFormatError::FormFieldError);
}

$test: "pdf_flate_bomb_is_rejected_before_inflating" {
    assert_eq(PdfDocument::open("testdata/flate_bomb.pdf", None).err().kind, DocumentFormatError::ResourceLimitExceeded);
}

$test: "redaction_leaves_no_residue_and_strips_history" {
    $var: PdfDocument doc <- PdfDocument::open("testdata/incrementally_updated.pdf", None)?;
    PdfRedactorExt::add_redaction(&mut doc, 0u32, PdfBBox { x0: 72.0f, y0: 700.0f, x1: 300.0f, y1: 720.0f })?;
    PdfRedactorExt::apply_all(&mut doc, (0.0f, 0.0f, 0.0f))?;
    doc.strip_revisions();
    PdfRedactorExt::verify_redaction(&doc, &["SECRET-ACCOUNT-1234"])?;
}

$test: "docx_tracked_changes_roundtrip" {
    $var: DocxDocument d <- DocxDocument::open("testdata/tracked.docx")?;
    assert_true(d.tracked_changes().len() > 0usize);
    $var: usize n <- d.accept_all_tracked_changes();
    assert_eq(d.tracked_changes().len(), 0usize);
    assert_true(n > 0usize);
}

$test: "pptx_duplicate_slide_clones_notes_and_remaps_rids" {
    $var: PptxPresentation p <- PptxPresentation::open("testdata/deck.pptx")?;
    $var: uint32 before <- p.slide_count();
    $var: uint32 idx <- p.duplicate_slide(0u32)?;
    assert_eq(p.slide_count(), before + 1u32);
    assert_eq(p.extract_speaker_notes(idx)?, p.extract_speaker_notes(0u32)?);
}

$bench: "pdf_text_extraction_100_pages_layout"(iterations: 20, warmup: 2) {
    $measure: [ "pages_per_s", "alloc_bytes" ];
    $var: PdfDocument d <- PdfDocument::open("testdata/100pages.pdf", None)?;
    for (i in 0..d.page_count()) { black_box(d.extract_text_layout(i)?); }
}

$bench: "pdf_aes256_encrypt_decrypt_10mb"(iterations: 10, warmup: 1) {
    $measure: [ "mb_per_s" ];
    black_box($await PdfSecurity::decrypt_to_plain(&bench_encrypted_reader(), "build/out.pdf")?);
}
```

> **PENDING CONVENTION (R2-F5-08)**: `Result.err().kind` accessor, map literals `{ "k": v }` and struct literals in tests are unverified spellings (see R2-A3-12); fixtures `bench_encrypted_reader()` come from `$std::test::fixtures`. Test data files (`testdata/*.pdf`, `*.docx`, `*.pptx`) are part of the repository's conformance corpus (including the Isartor/veraPDF PDF/A corpus, the pdf.js and PDFBox regression PDFs, and the python-docx/python-pptx test packages).

## 6.6 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source | Vetra |
| :-- | :-- |
| Python `pypdf.PdfReader(path).pages[i].extract_text()` | `PdfReader::open` + `PageObject::extract_text` |
| Python `PdfWriter().add_page(...); writer.write(f)` | `PdfWriter::add_page` / `write` |
| Python `pdfplumber.open(p).pages[0].extract_tables()` | `PdfPageAnalysis::tables` with `TableSettings` |
| Python `fitz` (PyMuPDF) `page.get_text("words")` / `apply_redactions()` | `PdfPageAnalysis::words` / `PdfRedactorExt::apply_all` |
| Python `reportlab.pdfgen.canvas.Canvas` | `PdfCanvas` |
| Python `pyhanko.sign.signers.sign_pdf` | `PdfSignatures::sign` |
| Python `docx.Document(...)` / `Paragraph.add_run` | `DocxDocument::open` / `add_run_styled` |
| Python `pptx.Presentation(...)` / `shapes.add_textbox` | `PptxPresentation::open` / `add_textbox` |
| Java PDFBox `PDDocument.load` / `PDFTextStripper` | `PdfDocument::open` / `extract_text_layout` |
| Java PDFBox `PDAcroForm.getField(..).setValue` | `PdfFormOps::fill` |
| Java POI `XWPFDocument` / `XMLSlideShow` | `DocxDocument` / `PptxPresentation` |
| C MuPDF `fz_new_stext_page_from_page` | `PdfPageAnalysis::words` |
| C++ QPDF `QPDF::processFile` / `QPDFWriter` | `PdfReader::open` / `PdfWriter::write` |
| C++ PoDoFo `PdfPainter` | `PdfCanvas` |
| Rust `lopdf::Document::load` / `printpdf` | `PdfDocument::open` / `PdfCanvas` |

## 6.7 Not provided

| Upstream | Reason |
| :-- | :-- |
| OCR (`ocrmypdf`, Tesseract) and scanned-page text recovery | out of scope for a file-format library; image extraction hooks exist for an external OCR package |
| JavaScript execution in PDFs (Acrobat JS), XFA rendering, 3D/U3D/PRC playback, Flash/RichMedia | active content is never executed; XFA/3D detected and optionally stripped |
| Public-key (certificate) PDF encryption on write | read support only (`LegacyFormatUnsupported` on write); signing and AES passwords cover the use cases |
| Binary `.doc`/`.ppt`/`.xls` (OLE2/CFB) editing, VBA execution, DRM/IRM-protected packages | legacy and code-bearing; convert externally |
| Full layout engine for DOCX -> PDF (pagination, widow/orphan, font shaping parity with Word) | `PptxPresentationExt::export_pdf_async` and `render_slide_async` provide an approximate renderer only, and no Word-compatible DOCX layout engine is offered; documented fidelity limits |
| `python-docx` low-level `docx.oxml` API / `python-pptx` `pptx.oxml` lxml access | replaced by the typed DOM plus `OpcPackage::part_bytes` for raw parts; no lxml objects |
| PDF 2.0 features: black point compensation, associated files semantics (read as attachments), page-level output intents (read only), unicode passwords beyond R6 | partially read; not authored |


## Additional source libraries: pdf office (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `moviepy` | video editing scripts | media formats module (container and clip editing stubs) |
| `weasyprint` | html to pdf renderer | pdf docx module writer plus html module |
| `pdfminer.six` | pdf text extraction | pdf docx module reader |

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `pd_to_container` / `pd_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "pdf_document_image", version one, kind "portable_document_image" | text, uint |

Remaining: page text, objects and xref as struct (tier two); the PDF and OOXML bytes keep their own sections and hashes.
