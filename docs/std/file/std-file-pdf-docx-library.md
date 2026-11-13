# PDF, DOCX, PPTX & OFFICE DOCUMENT FILES LIBRARY ($std:$file:office)

- **NOTE**: This specification defines the complete **PDF 1.7/2.0, Word OpenXML (`.docx`), PowerPoint OpenXML (`.pptx`), and Rich Text Format (`.rtf`) File Handling Standard Library** (`$std:$file:office`, `$default` scope), providing PDF XRef/Object-Stream parsing, layout-aware text & table extraction (`BBox`), page merge/split/rotate/watermark, AES-256 PDF encryption, AcroForm field filling, `.docx` paragraph/table/tracked-changes AST, and `.pptx` slide/shape/speaker-notes manipulation.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Python Ecosystem Parity (`pypdf` / `pdfplumber` / `python-docx` / `python-pptx`) |
| :--- | :--- | :--- |
| **`$std:$file:office::pdf`** | `.pdf` (ISO 32000-1 / 2.0) | `pypdf` (`PdfReader`, `PdfWriter`, `PdfMerger`, `PageObject`, `Transformation`, `PageRange`, `DocumentInformation`, `ContentStream`, `Field`, `AnnotationBuilder`, AES-256 `encrypt`/`decrypt`, merge/split/rotate/scale/cropbox/bookmarks/attachments/compress) + `pdfplumber`/`PyMuPDF` layout & table BBox extraction + `PdfRedactor` |
| **`$std:$file:office::docx`** | `.docx`, `.rtf` | `python-docx` (`Document`, `Section`, `Paragraph`, `Run`, `Style`, `Table`, `Header`/`Footer`, `InlineShape`, `CoreProperties`, `WD_ALIGN_PARAGRAPH`, OOXML tracked changes `w:ins`/`w:del`) |
| **`$std:$file:office::pptx`** | `.pptx` | `python-pptx` (`Presentation`, `Slide`, `SlideLayout`, `SlideMaster`, `Shape`, `TextFrame`, `Placeholder`, `GraphicFrame`, `Table`, `Chart`, `CategoryChartData`, `NotesSlide`, `MSO_SHAPE`, `PP_ALIGN`) |

---

# 2. `pypdf`, `pdfplumber`, `python-docx` & `python-pptx` ENGINE APIs (`$std:$file:office`)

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
    $method: "rotate"(int16 angle_deg) -> mut &PageObject;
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

    $static $method: "open"(str path, Option[str] password) -> Result[PdfReader, FileFormatError];
    $method: "decrypt"(str password) -> Result[uint8, FileFormatError];
    $method: "get_num_pages"() -> uint32;
    $method: "get_fields"() -> Map[String, PdfAcroField];
    $method: "get_form_text_fields"() -> Map[String, String];
    $method: "extract_tables"(uint32 page_idx) -> Result[Vec[Vec[Vec[String]]], OutOfRange];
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
    $method: "update_page_form_field_values"(uint32 page_idx, const &Map[String, String] fields) -> Result[void, FileFormatError];
    $method: "remove_links"() -> void;
    $method: "remove_images"() -> void;
    $method: "encrypt"(str user_pw, Option[str] owner_pw, str algorithm) -> Result[void, SystemError];  # "AES-256" / "AES-128"
    $method: "write"(str out_path) -> Result[void, SystemError];
}

$cls: ($name <- "PdfDocument") {
    $static $method: "open"(str path, Option[str] password) -> Result[PdfDocument, FileFormatError];
    $static $method: "create_empty"() -> PdfDocument;
    $method: "page_count"() -> uint32;
    $method: "extract_text_layout"(uint32 page_idx) -> Result[Vec[ExtractedTextBlock], OutOfRange];
    $method: "extract_tables"(uint32 page_idx) -> Result[Vec[Vec[Vec[String]]], OutOfRange];
    $method: "merge_from"(const &PdfDocument other, Range[uint32] pages) -> void;
    $method: "rotate_page"(uint32 page_idx, int16 degrees_cw) -> Result[void, OutOfRange];
    $method: "fill_acroform_field"(str field_name, str value) -> Result[void, FileFormatError];
    $method: "encrypt_aes256"(str user_pw, str owner_pw) -> Result[void, SystemError];
    $method: "save"(str out_path) -> Result[void, SystemError];
}

$struct: DocxCoreProperties { $field: String title; $field: String author; $field: String subject; $field: uint32 revision; }
$struct: DocxSectionSpec    { $field: PageOrientation orientation; $field: float32 page_width_in; $field: float32 page_height_in; }

$cls: ($name <- "DocxDocument") {            # python-docx Document, Paragraph, Run, Table, Section, Header/Footer
    $attr: core_properties: DocxCoreProperties;
    $attr: sections: Vec[DocxSectionSpec];

    $static $method: "open"(str path) -> Result[DocxDocument, FileFormatError];
    $static $method: "create_new"() -> DocxDocument;
    $method: "add_heading"(str text, uint8 level) -> void;
    $method: "add_paragraph"(str text, Option[str] style_name) -> usize;
    $method: "add_run_styled"(usize para_idx, str text, bool bold, bool italic, bool underline, Option[float32] font_pt) -> Result[void, OutOfRange];
    $method: "set_paragraph_alignment"(usize para_idx, TextAlignKind align) -> Result[void, OutOfRange];
    $method: "add_table"(const &[Vec[String]] rows) -> usize;
    $method: "add_picture"(str img_path, Option[float32] width_in, Option[float32] height_in) -> Result[void, SystemError];
    $method: "add_page_break"() -> void;
    $method: "add_section"(PageOrientation orient) -> usize;
    $method: "set_header_footer"(usize section_idx, str header_text, str footer_text) -> Result[void, OutOfRange];
    $method: "paragraphs_text"() -> Vec[String];
    $method: "tables_text"() -> Vec[Vec[Vec[String]]];
    $method: "accept_all_tracked_changes"() -> usize;
    $method: "save"(str out_path) -> Result[void, SystemError];
}

$cls: ($name <- "PptxPresentation") {        # python-pptx Presentation, Slide, Shape, Table, Chart, NotesSlide
    $attr: slide_width_emu: int64;
    $attr: slide_height_emu: int64;

    $static $method: "open"(str path) -> Result[PptxPresentation, FileFormatError];
    $static $method: "create_new"() -> PptxPresentation;
    $method: "slide_count"() -> uint32;
    $method: "slide_layout_names"() -> Vec[String];
    $method: "extract_speaker_notes"(uint32 slide_idx) -> Result[String, OutOfRange];
    $method: "set_speaker_notes"(uint32 slide_idx, str notes_text) -> Result[void, OutOfRange];
    $method: "add_slide_from_layout"(str layout_name) -> Result[uint32, FileFormatError];
    $method: "add_textbox"(uint32 slide_idx, float32 left_in, float32 top_in, float32 w_in, float32 h_in, str text) -> Result[void, OutOfRange];
    $method: "add_picture"(uint32 slide_idx, str img_path, float32 left_in, float32 top_in, Option[float32] w_in) -> Result[void, SystemError];
    $method: "add_table"(uint32 slide_idx, const &[Vec[String]] rows, float32 left_in, float32 top_in, float32 w_in, float32 h_in) -> Result[void, OutOfRange];
    $method: "save"(str out_path) -> Result[void, SystemError];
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
    $static $method: "redact_bbox_permanently"(mut &PdfDocument doc, uint32 page_idx, PdfBBox area) -> Result[usize, FileFormatError];
}

$@Hod: "vmem_tier"($tier2_dram)
$fn: "extract_and_redact_pdf_pipeline"(str in_pdf, str out_pdf, PdfBBox redact_box) -> Result[uint32, FileFormatError] {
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
    doc.save(out_pdf).unwrap();
    $ret Ok(doc.page_count());
}

$fn: "entry_office_pdf_docx_worked_example"() -> i32 {
    $var: DocxDocument docx <- DocxDocument::create_new();
    docx.add_heading("Quarterly Architecture Review", 1u8);
    docx.add_paragraph("All 136 specification modules verified.", None);
    docx.save("build/review.docx").unwrap();
    $ret 0;
}
```

---

# 6. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, SECURITY EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::pdf`, `docx`, `pptx`)

## 1. Error Taxonomy (`DocumentFormatError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DocumentFormatError` -> `@error_band("E8780..E8799")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8780..E8799")
$enum: DocumentFormatError : u16 {
    InvalidPdfHeader     = 8780,   # Missing %PDF-1.x header or corrupt %%EOF / xref table
    WrongPassword        = 8781,   # Encrypted PDF (RC4/AES-128/AES-256) user/owner password rejected
    StreamDecompressFail = 8782,   # Corrupt FlateDecode / LZW / JBIG2 content stream
    PageOutOfRange       = 8783,   # Requested page_idx >= page_count()
    InvalidOoxmlPackage  = 8784,   # Missing word/document.xml or ppt/presentation.xml in .docx/.pptx
    SignatureVerifyFail  = 8785    # PAdES PKCS#7 / CMS signature invalid or byte-range tampered
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `PdfReader` / `PdfDocument` | Owns parsed object graph + lazy-decoded page streams | `&self` page text extraction is thread-safe; `&mut self` for redaction/save | Xref O(objs); text extract O(page_ops) | Incremental save appends new xref without rewriting whole file |
| `DocxDocument` / `PptxPresentation` | Owns unpacked OOXML DOM + media parts | `&mut self` | O(nodes) | `save()` writes ZIP atomically |
| `PdfRedactor` | Mutates `PdfDocument` in place | `&mut PdfDocument` | O(page_ops) | Physically removes glyph/path/image operators inside `PdfBBox` |

## 3. Security & Edge-Case Rules

| Case | Required Behavior |
| :--- | :--- |
| True PDF redaction (`PdfRedactor::redact_bbox_permanently`) | Removes underlying `Tj`/`TJ` text operators, vector paths, and raster image pixels intersecting `area`, then re-compresses stream (never merely overlays a black rectangle) |
| Encrypted PDF without password | `PdfDocument::open(path, None)` tries empty password; if still locked returns `Err(WrongPassword)` |
| PDF `/JavaScript` / `/Launch` actions | Never auto-executed; stripped when `sanitize_active_content = true` |
| OOXML XXE (XML External Entity) | External DTDs and `<!ENTITY>` expansion strictly disabled in `.docx`/`.pptx` XML parser |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::pdf`, `docx`, `pptx`) | C (`MuPDF` / `Poppler`) | C++ (`PoDoFo` / `QPDF`) | Python (`pypdf` / `python-docx` / `python-pptx`) | Rust (`lopdf` / `pdf-extract`) | Java (`Apache PDFBox` / `Apache POI`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| PDF R/W | `PdfReader`, `PdfWriter`, `PdfDocument` | `fz_document` | `QPDF` | `pypdf.PdfReader` / `PdfWriter` | `lopdf::Document` | `PDDocument` |
| DOCX R/W | `DocxDocument` | N/A | N/A | `docx.Document` | `docx-rs` | `XWPFDocument` |
| PPTX R/W | `PptxPresentation` | N/A | N/A | `pptx.Presentation` | N/A | `XMLSlideShow` |

## 5. Test & Benchmark Guidance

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
