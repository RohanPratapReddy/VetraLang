# PDF, DOCX, PPTX & OFFICE DOCUMENT FILES LIBRARY ($std:$file:office)

- **NOTE**: This specification defines the complete **PDF 1.7/2.0, Word OpenXML (`.docx`), PowerPoint OpenXML (`.pptx`), and Rich Text Format (`.rtf`) File Handling Standard Library** (`$std:$file:office`, `$default` scope), providing PDF XRef/Object-Stream parsing, layout-aware text & table extraction (`BBox`), page merge/split/rotate/watermark, AES-256 PDF encryption, AcroForm field filling, `.docx` paragraph/table/tracked-changes AST, and `.pptx` slide/shape/speaker-notes manipulation.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Core Operations |
| :--- | :--- | :--- |
| **`$std:$file:office::pdf`** | `.pdf` (ISO 32000-1 / 2.0) | XRef/ObjStm parser, text/table BBox extractor, split/merge/rotate, watermark, AES-256 encrypt, AcroForm |
| **`$std:$file:office::docx`** | `.docx`, `.rtf` | Paragraphs, runs, styles, tables, headers/footers, embedded media, OOXML tracked changes (`w:ins`/`w:del`) |
| **`$std:$file:office::pptx`** | `.pptx` | Slide master/layout/slide hierarchy, shapes, text frames, speaker notes, tables, charts |

---

# 2. PDF ENGINE, LAYOUT EXTRACTION, `.docx` & `.pptx` APIs (`$std:$file:office`)

```vetra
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

$cls: ($name <- "DocxDocument") {
    $static $method: "open"(str path) -> Result[DocxDocument, FileFormatError];
    $static $method: "create_new"() -> DocxDocument;
    $method: "add_heading"(str text, uint8 level) -> void;
    $method: "add_paragraph"(str text, Option[str] style_name) -> void;
    $method: "add_table"(const &[Vec[String]] rows) -> void;
    $method: "accept_all_tracked_changes"() -> usize;
    $method: "save"(str out_path) -> Result[void, SystemError];
}

$cls: ($name <- "PptxPresentation") {
    $static $method: "open"(str path) -> Result[PptxPresentation, FileFormatError];
    $method: "slide_count"() -> uint32;
    $method: "extract_speaker_notes"(uint32 slide_idx) -> Result[String, OutOfRange];
    $method: "add_slide_from_layout"(str layout_name) -> Result[uint32, FileFormatError];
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
    $struct: { PdfBBox, ExtractedTextBlock, $state_pdf_trailer_loaded, $state_pdf_auth_decrypted, $state_pdf_stream_decoded, $state_pdf_layout_ordered, $state_pdf_xref_rebuilt },
    $obj:    { PdfDocument, DocxDocument, PptxPresentation },
    $stmac:  { pdf_xref_stream_pipeline_fsm }
}
```

