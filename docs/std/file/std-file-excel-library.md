# EXCEL & SPREADSHEET FILES LIBRARY ($std:$file:excel)

- **NOTE**: This specification defines the complete **Spreadsheet & Excel File Handling Standard Library** (`$std:$file:excel`, `$default` scope), providing full read, write, styling, formula evaluation, and constant-memory million-row streaming support for `.xlsx`, `.xlsm`, `.xls` (BIFF8 Compound File Binary Format), `.xlsb`, and `.ods` (capability matrix in Section 1.3). For `DataFrame`/`Series` spreadsheet ingestion (`read_excel`, `ExcelFile`) and export (`DataFrame.to_excel`), see [`$std::dataframe`](../db/std-dataframe-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (execution model, Hyper-Async)**: spreadsheet code mixes storage I/O with CPU work. Everything that touches a file, a `$buf` of unknown provenance, or the network (`Workbook::open`, `load_workbook`, `Workbook::save`, `XlsxStreamWriter::*`, `XlsxStreamReader::*`, `ExcelPackage::*`) is **`ASYNC`**: it returns `$handle[Result[T, ExcelError]]` and is awaited with `.await?`. In-memory DOM edits and queries (cell reads/writes, styling, merging, address helpers, formula parse) are **`COMPUTE`** (non-blocking, never park). Whole-workbook recalculation is `ASYNC` (it is `O(cells)` and fans out to `$tc` workers by DAG level). No operation here is a `SYNC-GATE`; the strict durability fence at the end of `save(..., fsync <- true)` is executed by the file layer. In Sections 2-10 a method documented as `ASYNC` in Table 1.4 is written with its **awaited** result type.
- **NOTE (errors)**: every fallible operation returns `Result[T, ExcelError]` (`E8760..E8779`); cell-level formula errors (`#DIV/0!` ...) are *values* of `CellErrorKind`, not `ExcelError`. Python-style names used by earlier drafts (`FileFormatError`, `SystemError`, `IoFailure`, `OutOfRange`) are replaced by `ExcelError` variants (Section 9.1).

---

## TABLE OF CONTENTS

1. Architecture, capability matrix, limits & execution classes
2. Workbook, worksheet, cell objects & styles
3. Sheet-level features: conditional formatting, data validation, tables, filters, protection, print setup, hyperlinks, comments, images
4. Charts
5. Pivot tables
6. Constant-memory streaming and package security
7. Formula engine (parser, function catalog, recalculation, dynamic arrays)
8. State machines
9. Errors, `$export`, ownership, edge cases
10. Cross-language equivalence, migration, worked examples, tests

---

# 1. ARCHITECTURE, CAPABILITY MATRIX, LIMITS & EXECUTION CLASSES

## 1.1 Sub-namespaces

| Sub-Namespace | Formats & Responsibilities | Python Ecosystem Parity (`openpyxl` / `xlsxwriter` / `xlrd` / `odfpy`) |
| :--- | :--- | :--- |
| **`$std:$file:excel::workbook`** | `.xlsx`, `.xlsm`, `.xls`, `.xlsb`, `.ods` `Workbook`, `Worksheet`, `Cell`, `MergedCell`, `Comment`, `DefinedName`, `PageSetup`, `AutoFilter`, `WorkbookProperties`, `ExcelPackage` | `openpyxl` (`load_workbook`, `Workbook`, `Cell`, `coordinate_to_tuple`, `get_column_letter`, `column_index_from_string`) + `xlrd` / `calamine` / `odfpy` |
| **`$std:$file:excel::styles`** | `CellStyle`, `Font`, `PatternFill`, `GradientFill`, `Border`, `Side`, `Alignment`, `Protection`, `NamedStyle`, `ExcelTable`, `ConditionalFormatting`, `ExcelChart`, `Color`, number formats | `openpyxl.styles`, `openpyxl.formatting.rule`, `openpyxl.worksheet.table`, `openpyxl.chart` (`BarChart`/`LineChart`/`PieChart`/`ScatterChart`/`AreaChart`/`BubbleChart`/`RadarChart`/`StockChart`) |
| **`$std:$file:excel::stream`** | Constant-memory `XlsxStreamReader` (`read_only`) & `XlsxStreamWriter` (`write_only` / `constant_memory`, `>1M` rows) | `openpyxl` `read_only`/`write_only` + `xlsxwriter` (`constant_memory`, `inlineStr`, rich strings, sparklines) |
| **`$std:$file:excel::formula`** | Formula AST parser & DAG recalc engine (`SUM`, `AVERAGE`, `IF`, `VLOOKUP`, `XLOOKUP`, `INDEX`/`MATCH`, dynamic arrays, ~330 functions) | `$vmem.$tier0_cache` DAG evaluator; `formulas`/`pycel`/`xlcalculator` parity |
| **`$std:$file:excel::pivot`** | `PivotTableSpec`, pivot cache read/preserve, refresh-on-open definitions | `openpyxl.pivot` (preserve), `xlsxwriter` (none), Apache POI `XSSFPivotTable` |

- **Relation to other file docs**: ZIP/OPC container access uses [`std-file-archive-bundle-library.md`](std-file-archive-bundle-library.md) (ZIP64, Zip-Slip guards); XML pull parsing uses [`std-file-xml-html-library.md`](std-file-xml-html-library.md) (entities disabled); CSV import/export is [`std-file-csv-tsv-library.md`](std-file-csv-tsv-library.md); `.ods` content XML uses the same XML layer; DataFrame bridging in [`std-dataframe-library.md`](../db/std-dataframe-library.md) Section 15.7 (`ExcelFile`/`ExcelWriter`).

## 1.2 Memory tiers

| Structure | Tier | Notes |
| :--- | :--- | :--- |
| Sheet cell DOM (`Workbook`) | `$tier2_dram` | dense `Vec`-of-rows chunks of `1024` rows; empty rows cost one pointer; cell value `16 B` (tag + 8-byte payload/offset) |
| Shared Strings Table (`SST`) | `$tier2_dram` (hash table) | interned `String`s; `XlsxStreamWriter(inline_strings)` bypasses it |
| Formula DAG & range-reduction scratch | `$tier0_cache` (hot nodes) / `$tier2_dram` | vectorised `SUM`/`AVERAGE` over contiguous column slices |
| Package bytes during `load`/`save` | mmap of `$tier5_storage`, decompressed XML parts streamed through `$tier0_cache` tiles | ZIP64 central directory kept in `$tier2_dram` |
| Images / chart caches | `$tier2_dram`, spilled to `$tier3_cxl` / `$tier5_storage` above `64 MiB` | |

## 1.3 Format capability matrix

| Format | Read | Write | Streaming read | Streaming write | Styles | Formulas | Macros | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `.xlsx` (ECMA-376 / ISO 29500 OOXML) | yes | yes | yes | yes | full | read/write + cached values | none | reference format; ZIP64 above 4 GiB / 65,535 entries |
| `.xlsm` | yes | yes | yes | yes | full | yes | `vbaProject.bin` preserved verbatim with `keep_vba <- true`; **never executed** | writing a macro-enabled workbook from an `.xlsx` save is `ERR_EXCEL_MACRO_REJECTED` |
| `.xls` (BIFF8, Compound File Binary) | yes | yes (limited) | yes | no | xf records (max 4,000), no themes | read formulas as tokens; write stores values + token formulas | VBA storage preserved read-only | limits `65,536 x 256`; strings `32,767`; BIFF5/7 read-only |
| `.xlsb` (BIFF12 in OPC) | yes | no (`ERR_EXCEL_UNSUPPORTED_FORMAT_OP`) | yes | no | read | read cached values | preserved read-only | `calamine`-style reader |
| `.ods` (OpenDocument spreadsheet) | yes | yes | yes | no | mapped to xf/styles | `of:` formulas converted to A1 | none | `content.xml` + `styles.xml` |
| `.csv`/`.tsv` | via `import_csv` / `export_csv` helpers (delegating to the CSV library) | | | | none | none | | encoding/BOM options mirror Excel's "CSV UTF-8" |
| Encrypted OOXML (MS-OFFCRYPTO Standard/Agile: AES-128/256-CBC, SHA-1/512, 100,000 spin) | yes with password | yes with password (Agile AES-256) | no | no | | | | `ERR_EXCEL_ENCRYPTED_WORKBOOK` / `ERR_EXCEL_WRONG_PASSWORD` |

## 1.4 Execution classes (this document)

| API | Class | Notes |
| :--- | :--- | :--- |
| `Workbook::open`, `load_workbook`, `save`, `save_to_buffer`, `export_csv`, `import_csv` | `ASYNC` | storage-bound; chunked `$tier5_storage` I/O |
| `Workbook::create_empty`, `add_sheet`, `sheet`, `Worksheet::*` (cell/range/style/merge/table/validation/chart/image edits), `CellCoord::*`, address helpers | `COMPUTE` | in-memory DOM; `O(1)` amortised per cell |
| `Workbook::recalculate_all_formulas`, `Workbook::recalculate_range` | `ASYNC` | `O(cells + edges)`; fans out by DAG level on `$tc` |
| `Formula::parse`, `Formula::evaluate` (single cell, no volatile/external refs) | `COMPUTE` | bounded by formula size |
| `XlsxStreamWriter::*`, `XlsxStreamReader::*`, `ExcelPackage::*` | `ASYNC` | row append returns an already-completed handle while the write-behind buffer has room |
| `Worksheet::to_dataframe` / `from_dataframe` | `COMPUTE` | zero-copy column views where dtypes match |

## 1.5 Excel hard limits enforced by the library

| Limit | Value | Violation |
| :--- | :--- | :--- |
| Rows per worksheet | `1,048,576` (`.xls`: `65,536`) | `ERR_EXCEL_INVALID_CELL_COORD` (coordinate) / `ERR_EXCEL_LIMIT_EXCEEDED` (append past the end) |
| Columns per worksheet | `16,384` (`A..XFD`) (`.xls`: `256`) | same |
| Characters per cell | `32,767` (display `1,024`) | `ERR_EXCEL_LIMIT_EXCEEDED` |
| Formula length | `8,192` characters; nesting `64`; arguments per function `255` | `ERR_EXCEL_FORMULA_PARSE` |
| Sheet name | `1..31` characters, not `[]*?:/\`, not starting/ending with `'`, not `History` (reserved), case-insensitive unique | `ERR_EXCEL_INVALID_SHEET_NAME` / `ERR_EXCEL_DUPLICATE_SHEET_NAME` |
| Unique cell formats (`xf`) | `64,000` (`.xls`: `4,000`) | `ERR_EXCEL_LIMIT_EXCEEDED` |
| Hyperlinks per sheet | `65,530` | `ERR_EXCEL_LIMIT_EXCEEDED` |
| Merged ranges | no overlap; max `~2^31` | `ERR_EXCEL_MERGE_CONFLICT` |
| Defined name | `<= 255` chars, `[A-Za-z_\\][A-Za-z0-9_.]*`, not an A1/R1C1 reference | `ERR_EXCEL_INVALID_WORKBOOK` |
| Date serials | `0..2,958,465` (`1900-01-00 .. 9999-12-31`); 1904 system `0..2,957,003` | `ERR_EXCEL_LIMIT_EXCEEDED` |
| Numeric precision | IEEE-754 binary64, 15 significant digits shown/entered | no error; documented loss on text round trips |

---

# 2. WORKBOOK, WORKSHEET, CELL OBJECTS & STYLES (`$std:$file:excel::workbook` & `styles`)

Full parity with Python `openpyxl` (`Workbook`, `load_workbook`, `Worksheet`, `Cell`, `MergedCell`, `Font`, `PatternFill`, `GradientFill`, `Border`, `Side`, `Alignment`, `Protection`, `NamedStyle`, `Comment`, `DefinedName`, `DataValidation`, `ColorScaleRule`, `FormulaRule`, `CellIsRule`, `Table`, `AutoFilter`, `PageSetup`, `HeaderFooter`, `BarChart`/`LineChart`/`PieChart`/`ScatterChart`, `coordinate_to_tuple`, `get_column_letter`, `column_index_from_string`) plus `xlrd` (`.xls`), `python-calamine` (`.xlsb`), and `odfpy` (`.ods`):

```vetra
$enum: ExcelFormat : uint8 { Xlsx = 0, XlsmMacro = 1, XlsBiff8 = 2, XlsbBinary = 3, OdsOpenDoc = 4 }

# Cell-level error VALUES (what a formula evaluates to). Discriminants 0..6 are the library's historic numbering; `biff_code()` returns the OOXML/BIFF error byte.
# classification enum — exempt from @error_band (registry §8.13)
$enum: CellErrorKind : uint8 {
    DivZero = 0,       # #DIV/0!   (BIFF 0x07)
    Value = 1,         # #VALUE!   (0x0F)
    Ref = 2,           # #REF!     (0x17)
    Name = 3,          # #NAME?    (0x1D)
    Num = 4,           # #NUM!     (0x24)
    Na = 5,            # #N/A      (0x2A)
    NullErr = 6,       # #NULL!    (0x00)
    GettingData = 7,   # #GETTING_DATA (0x2B)
    Spill = 8,         # #SPILL!   dynamic-array result blocked by non-empty cells
    Calc = 9,          # #CALC!    dynamic-array engine error (e.g. empty array)
    Field = 10,        # #FIELD!   missing field of a linked data type
    Connect = 11,      # #CONNECT!
    Blocked = 12,      # #BLOCKED!
    Unknown = 13       # #UNKNOWN!
}

$enum: HorizontalAlign : uint8 { General = 0, Left = 1, Center = 2, Right = 3, Fill = 4, Justify = 5, CenterContinuous = 6, Distributed = 7 }
$enum: VerticalAlign   : uint8 { Top = 0, Center = 1, Bottom = 2, Justify = 3, Distributed = 4 }
$enum: BorderStyleKind : uint8 { None = 0, Thin = 1, Medium = 2, Dashed = 3, Dotted = 4, Thick = 5, Double = 6, Hair = 7, MediumDashed = 8, DashDot = 9, MediumDashDot = 10, DashDotDot = 11, MediumDashDotDot = 12, SlantDashDot = 13 }
$enum: ExcelChartKind  : uint8 { BarChart = 0, LineChart = 1, PieChart = 2, ScatterChart = 3, AreaChart = 4, BubbleChart = 5, RadarChart = 6, StockChart = 7, DoughnutChart = 8, SurfaceChart = 9, ColumnChart = 10 }

$enum: CellValue {
    Empty,
    Text(String),
    Number(float64),
    Bool(bool),
    DateTimeSerial(float64),       # Excel 1900/1904 epoch serial
    Formula(String, Option[Box[CellValue]]),       # formula text WITHOUT the leading "=", plus the cached result (None = not yet calculated)
    Error(CellErrorKind),
    RichText($list[RichTextRun]),                  # inline / shared rich string with per-run fonts
    ArrayFormula(ArrayFormulaSpec, Option[Box[CellValue]])
}

$struct: RichTextRun { $field: String text; $field: Option[FontSpec] font; }
$struct: ArrayFormulaSpec { $field: CellRange ref_range; $field: String formula; $field: bool dynamic_spill; }   # legacy CSE array (`{=...}`) or dynamic-array formula (spills from the anchor cell)

$struct: CellCoord {
    $field: uint32 row;            # 0-based (0..1_048_575)
    $field: uint16 col;            # 0-based (0..16_383, A..XFD)
    $fn:"from_a1"(str a1_addr) -> Result[CellCoord, ExcelError];            # COMPUTE; accepts "B2", "$B$2"; ERR_EXCEL_INVALID_CELL_COORD
    $fn:"to_a1"() -> String;
    $fn:"from_r1c1"(str r1c1, &CellCoord origin) -> Result[CellCoord, ExcelError];   # "R[-1]C[2]" relative to `origin`
}

$struct: CellRange {
    $field: CellCoord start; $field: CellCoord end;
    $fn:"from_a1"(str a1_range) -> Result[CellRange, ExcelError];            # "A1:C10", "A:A", "1:3", "Sheet2!A1:B2" (sheet part returned separately by `parse_qualified`)
    $fn:"intersects"(&CellRange other) -> bool;
    $fn:"contains"(&CellCoord c) -> bool;
    $fn:"to_a1"() -> String;
    $fn:"cell_count"() -> u64;
}

$struct: FontSpec {
    $field: String name; $field: float32 size; $field: bool bold; $field: bool italic;
    $field: bool underline; $field: bool strike; $field: Option[String] color_argb;
    $field: Option[String] vert_align;      # "superscript" | "subscript"
    $field: Option[uint8] family; $field: Option[String] scheme;     # "major" | "minor" theme font
}

$struct: Color { $field: Option[String] rgb_argb; $field: Option[uint8] theme; $field: Option[float32] tint; $field: Option[uint8] indexed; }   # rgb "FF1F4E79" or theme+tint or legacy palette index

$struct: PatternFillSpec { $field: String fill_type; $field: String start_color; $field: Option[String] end_color; }     # fill_type: "solid", "gray125", "lightGrid", ...
$struct: GradientFillSpec { $field: String gradient_type; $field: float64 degree; $field: $list[(float64, String)] stops; }  # "linear" | "path"
$struct: BorderSide      { $field: BorderStyleKind style; $field: Option[String] color_argb; }
$struct: BorderSpec      { $field: BorderSide left; $field: BorderSide right; $field: BorderSide top; $field: BorderSide bottom; $field: Option[BorderSide] diagonal; $field: bool diagonal_up; $field: bool diagonal_down; }
$struct: AlignmentSpec   { $field: HorizontalAlign horizontal; $field: VerticalAlign vertical; $field: bool wrap_text; $field: int16 text_rotation; $field: uint8 indent; $field: bool shrink_to_fit; }
$struct: ProtectionSpec  { $field: bool locked; $field: bool hidden; }

$struct: CellStyle {
    $field: Option[String] num_format;     # e.g. "$#,##0.00", "yyyy-mm-dd"; built-in ids 0..49 resolved by name, custom ids from 164
    $field: Option[String] font_name;
    $field: Option[float32] font_size_pt;
    $field: bool bold;
    $field: Option[uint32] fill_argb;
    $field: bool wrap_text;
    $field: Option[FontSpec] font;
    $field: Option[PatternFillSpec] fill;
    $field: Option[GradientFillSpec] gradient_fill;
    $field: Option[BorderSpec] border;
    $field: Option[AlignmentSpec] alignment;
    $field: Option[ProtectionSpec] protection;
}

$struct: NamedStyle { $field: String name; $field: CellStyle style; }
$struct: CellComment { $field: String text; $field: String author; $field: float32 width_pt; $field: float32 height_pt; $field: bool visible; }
$struct: DefinedName { $field: String name; $field: String attr_text; $field: Option[uint32] local_sheet_id; $field: bool hidden; }
$struct: WorkbookProperties {
    $field: Option[String] creator; $field: Option[String] last_modified_by; $field: Option[String] title; $field: Option[String] subject;
    $field: Option[String] keywords; $field: Option[String] description; $field: Option[String] category;
    $field: Option[String] created_iso8601; $field: Option[String] modified_iso8601;
    $field: $list[(String, String)] custom;
    $field: bool date1904;                  # 1904 date system (Mac Excel legacy)
    $field: bool full_calc_on_load;         # force Excel to recalculate when the file is opened
    $field: bool iterate; $field: uint32 iterate_count; $field: float64 iterate_delta;     # iterative calculation (defaults: false, 100, 0.001)
}

$cls: ($name <- "Cell") {
    $attr: row: uint32;                    # 1-based openpyxl row
    $attr: column: uint16;                 # 1-based openpyxl column
    $attr: coordinate: String;             # e.g. "B2"
    $attr: value: CellValue;
    $attr: data_type: String;              # "s", "n", "b", "f", "e", "d", "inlineStr", "str"
    $attr: number_format: String;
    $attr: comment: Option[CellComment];
    $attr: hyperlink: Option[String];
    $attr: style: CellStyle;
    $method: "offset"(int32 row_off, int32 col_off) -> Result[CellCoord, ExcelError];
    $method: "is_date"() -> bool;                                        # number format classified as date/time (built-in ids 14-22, 45-47 or custom format with date tokens)
    $method: "as_datetime"() -> Result[$std::time::CivilDateTime, ExcelError];    # serial -> civil time honouring the 1900 leap-year bug / 1904 system; ERR_EXCEL_LIMIT_EXCEEDED outside 0..2958465
}

$cls: ($name <- "Worksheet") {
    $attr: sheet_name: String;
    $attr: is_1904_date_system: bool;
    $attr: max_row: uint32;
    $attr: max_column: uint16;
    $attr: sheet_state: SheetState;        # visible | hidden | very_hidden
    $attr: tab_color: Option[Color];
    $attr: zoom_percent: uint16;           # 10..400
    $attr: show_gridlines: bool;
    $attr: right_to_left: bool;

    $method: "cell"(uint32 r, uint16 c) -> &CellValue;
    $method: "cell_obj"(uint32 r_1based, uint16 c_1based) -> &Cell;
    $method: "set_value"(uint32 r, uint16 c, CellValue val) -> Result[void, ExcelError];
    $method: "append"(const &[CellValue] row_values) -> Result[void, ExcelError];
    $method: "iter_rows"(uint32 min_row, uint32 max_row, uint16 min_col, uint16 max_col, bool values_only) -> WorksheetRowIter;
    $method: "iter_cols"(uint16 min_col, uint16 max_col, uint32 min_row, uint32 max_row, bool values_only) -> WorksheetColIter;
    $method: "set_style"(CellRange range, CellStyle style) -> void;
    $method: "merge_cells"(CellRange range) -> Result[void, ExcelError];             # ERR_EXCEL_MERGE_CONFLICT on overlap
    $method: "unmerge_cells"(CellRange range) -> Result[void, ExcelError];
    $method: "freeze_panes"(uint32 rows, uint16 cols) -> void;
    $method: "split_panes"(float32 x_split_pt, float32 y_split_pt) -> void;
    $method: "set_col_width"(uint16 col, float32 width_chars) -> void;
    $method: "set_row_height"(uint32 row, float32 height_pt) -> void;
    $method: "hide_rows"(uint32 first, uint32 last) -> void;     $method: "hide_cols"(uint16 first, uint16 last) -> void;
    $method: "group_rows"(uint32 first, uint32 last, uint8 outline_level, bool collapsed) -> void;      # outline levels 1..7
    $method: "group_cols"(uint16 first, uint16 last, uint8 outline_level, bool collapsed) -> void;
    $method: "set_auto_filter"(CellRange range) -> void;
    $method: "add_table"(ExcelTable tbl) -> Result[void, ExcelError];
    $method: "add_chart"(ExcelChartSpec chart) -> Result[void, ExcelError];
    $method: "add_image"(ExcelImage image, CellCoord anchor) -> Result[void, ExcelError];      # in-memory bytes; file loading goes through load_image (ASYNC)
    $method: "add_conditional_format"(CellRange range, str rule_expr, CellStyle style) -> void;
    $method: "add_conditional_rule"(ConditionalFormattingRule rule) -> Result[void, ExcelError];
    $method: "add_data_validation"(DataValidationRule rule) -> void;
    $method: "insert_rows"(uint32 idx, uint32 amount) -> void;                 # adjusts formulas, merged ranges, tables, validations, names
    $method: "delete_rows"(uint32 idx, uint32 amount) -> void;                 # references into deleted rows become #REF!
    $method: "insert_cols"(uint16 idx, uint16 amount) -> void;
    $method: "delete_cols"(uint16 idx, uint16 amount) -> void;
    $method: "used_range"() -> Option[CellRange];
    $method: "add_hyperlink"(CellCoord at, ExcelHyperlink link) -> Result[void, ExcelError];
    $method: "set_comment"(CellCoord at, CellComment comment) -> void;
    $method: "set_print_area"(CellRange area) -> void;                         # also creates the _xlnm.Print_Area defined name
    $method: "set_print_titles"(Option[(uint32, uint32)] rows, Option[(uint16, uint16)] cols) -> void;
    $method: "set_page_setup"(PageSetupSpec setup) -> void;
    $method: "set_header_footer"(HeaderFooterSpec hf) -> void;
    $method: "protect"(SheetProtection prot) -> void;                          # sheet protection flags + optional password hash (SHA-512, salt, spin 100000)
    $method: "to_dataframe"(bool header, Option[CellRange] range) -> Result[DataFrame, ExcelError];       # COMPUTE: typed columns, dates -> WallClockStamp64 per the dataframe doc
    $method: "from_dataframe"(const &DataFrame df, CellCoord anchor, bool header, bool index) -> Result[CellRange, ExcelError];
}

$enum: SheetState : uint8 { Visible = 0, Hidden = 1, VeryHidden = 2 }

$cls: ($name <- "Workbook") {
    $static $method: "open"(str path) -> Result[Workbook, ExcelError];                                     # ASYNC
    $static $method: "load_workbook"(str path, bool read_only, bool write_only, bool data_only, bool keep_vba) -> Result[Workbook, ExcelError];    # ASYNC; data_only returns cached values instead of formulas
    $static $method: "load_encrypted"(str path, Zeroizing[String] password) -> Result[Workbook, ExcelError];   # ASYNC: MS-OFFCRYPTO; ERR_EXCEL_WRONG_PASSWORD
    $static $method: "load_from_buffer"(const &$buf[u8] bytes, ExcelFormat fmt, bool data_only) -> Result[Workbook, ExcelError];   # ASYNC (decompression is chunked)
    $static $method: "create_empty"() -> Workbook;                                                          # COMPUTE
    $attr: properties: WorkbookProperties;
    $method: "active"() -> mut &Worksheet;
    $method: "sheet"(str name) -> Option[mut &Worksheet];
    $method: "add_sheet"(str name) -> Result[mut &Worksheet, ExcelError];
    $method: "create_sheet"(str title, Option[usize] index) -> Result[mut &Worksheet, ExcelError];
    $method: "copy_worksheet"(str source_name) -> Result[mut &Worksheet, ExcelError];
    $method: "remove_sheet"(str name) -> Result[void, ExcelError];
    $method: "move_sheet"(str name, int32 offset) -> Result[void, ExcelError];
    $method: "sheet_names"() -> Vec[String];
    $method: "add_named_style"(NamedStyle style) -> void;
    $method: "add_defined_name"(DefinedName def_name) -> Result[void, ExcelError];
    $method: "protect_structure"(Zeroizing[String] password, bool lock_structure, bool lock_windows) -> void;
    $method: "recalculate_all_formulas"() -> Result[void, ExcelError];                                       # ASYNC
    $method: "recalculate_range"(str sheet, CellRange range) -> Result[void, ExcelError];                    # ASYNC: dirty-subgraph recalculation
    $method: "save"(str path, ExcelFormat fmt) -> Result[void, ExcelError];                                  # ASYNC; writes atomically (temp file + rename) then the strict durability fence
    $method: "save_encrypted"(str path, Zeroizing[String] password) -> Result[void, ExcelError];             # ASYNC: Agile AES-256, SHA-512, 100,000 spin
    $method: "save_to_buffer"(ExcelFormat fmt) -> Result[$buf[u8], ExcelError];                              # ASYNC
    $method: "load_image"(str path) -> Result[ExcelImage, ExcelError];                                       # ASYNC: PNG/JPEG/GIF/BMP/EMF/SVG-as-PNG, size limit 32 MiB
}

$fn:"coordinate_to_tuple"(str a1_coord) -> Result[(uint32, uint16), ExcelError];
$fn:"get_column_letter"(uint16 col_idx_1based) -> Result[String, ExcelError];
$fn:"column_index_from_string"(str col_str) -> Result[uint16, ExcelError];
$fn:"range_boundaries"(str a1_range) -> Result[(uint16, uint32, uint16, uint32), ExcelError];                 # openpyxl.utils.range_boundaries: (min_col, min_row, max_col, max_row)
$fn:"quote_sheetname"(str sheet) -> String;                                                                   # 'My Sheet'!A1 quoting
$fn:"datetime_to_serial"(const &$std::time::CivilDateTime dt, bool date1904) -> Result[float64, ExcelError];   # honours the fictitious 1900-02-29
$fn:"serial_to_datetime"(float64 serial, bool date1904) -> Result[$std::time::CivilDateTime, ExcelError];
```

> **PENDING CONVENTION (R2-F1-07)**: the number-format code grammar (sections, conditions, colours, elapsed-time brackets) and a `Cell::display_text()` renderer (Apache POI `DataFormatter`, `openpyxl.styles.numbers`) are not specified; format codes are stored and round-tripped verbatim, and `is_date` classifies them by token scan. Proposed: `NumberFormat::parse(code)` + `NumberFormat::render(value, date1904)` in `$std:$file:excel::styles`.

- **Date system**: the 1900 system treats `1900` as a leap year (serial `60` = `1900-02-29`, a phantom date) for Lotus compatibility; serials `1..59` map to `1900-01-01..02-28`, serial `61` = `1900-03-01`; serial `0` is displayed as `1900-01-00`. The 1904 system (Mac) starts at `1904-01-01 = 0` (difference `1462` days). `datetime_to_serial` and `serial_to_datetime` reproduce both; the phantom date round-trips on `.xlsx` read/write unchanged.
- **Cell write rules**: `Text` starting with `=` is stored as text (type `s`/`inlineStr`), never as a formula, unless the caller passes `CellValue::Formula`; this is the formula-injection guard of Section 9.4. `Number` values `NaN`/`Infinity` are rejected with `ERR_EXCEL_LIMIT_EXCEEDED` because Excel cannot store them; the writer maps them to `#NUM!` only when `coerce_nonfinite <- true` in `SaveOptions`.
- **DOM edits and references**: `insert_rows`/`delete_cols` shift references everywhere (formulas in every sheet, defined names, merged ranges, validations, conditional formats, tables, charts' series ranges, print areas, hyperlinks, comments), like Excel; a formula that referenced a deleted range becomes `#REF!` text (`Formula` keeps the original tokens so that `undo`-style tooling can restore).
- **Threading**: a `Workbook` is mutated by editing operations (single owner); parallel *read* access to disjoint worksheets of a loaded workbook is allowed through `Workbook::split_sheets()` (each `Worksheet` becomes independently borrowable; the workbook-level style table is read-only during the split).

---

# 3. SHEET-LEVEL FEATURES: CONDITIONAL FORMATTING, DATA VALIDATION, TABLES, FILTERS, PROTECTION, PRINT SETUP, HYPERLINKS, COMMENTS, IMAGES

```vetra
$struct: ExcelTable {
    $field: String display_name;           # workbook-unique, `[A-Za-z_][A-Za-z0-9_.]*`, not an A1 reference
    $field: CellRange ref_range;           # header row + data rows (+ optional totals row)
    $field: String style_name;             # e.g. "TableStyleMedium9"
    $field: bool show_first_column;
    $field: bool show_last_column;
    $field: bool show_row_stripes;
    $field: bool show_column_stripes;
    $field: bool totals_row_shown;
    $field: Option[$list[TableColumnSpec]] columns;
    $field: Option[AutoFilterSpec] autofilter;
}
$struct: TableColumnSpec { $field: String name; $field: Option[String] totals_function; $field: Option[String] calculated_column_formula; }   # totals_function: "sum" | "average" | "count" | "min" | "max" | "stdDev" | "var" | "custom"

$struct: AutoFilterSpec { $field: CellRange ref_range; $field: $list[FilterColumn] columns; $field: Option[SortSpec] sort; }
$struct: FilterColumn   { $field: uint16 col_id; $field: FilterKind kind; $field: $list[String] values; $field: Option[String] operator1; $field: Option[String] operator2; $field: Option[(String, String)] custom; }
$enum: FilterKind : uint8 { Values = 0, Custom = 1, Top10 = 2, Dynamic = 3, Color = 4, Icon = 5 }
$struct: SortSpec { $field: CellRange ref_range; $field: $list[(uint16, bool)] keys_descending; $field: bool case_sensitive; }

# Conditional formatting: all OOXML rule kinds
$enum: CfRuleKind : uint8 { CellIs = 0, Expression = 1, ColorScale2 = 2, ColorScale3 = 3, DataBar = 4, IconSet = 5, Top10 = 6, AboveAverage = 7, DuplicateValues = 8, UniqueValues = 9, ContainsText = 10, NotContainsText = 11, BeginsWith = 12, EndsWith = 13, ContainsBlanks = 14, NotContainsBlanks = 15, ContainsErrors = 16, NotContainsErrors = 17, TimePeriod = 18 }

$struct: ConditionalFormattingRule {
    $field: CellRange range;
    $field: String rule_kind;              # "color_scale", "cell_is", "formula", "data_bar" (string form kept for compatibility; see `kind`)
    $field: String formula_or_op;
    $field: CellStyle dxf_style;
    $field: Option[CfRuleKind] kind;       # typed form of rule_kind
    $field: Option[uint32] priority;       # lower = evaluated first
    $field: bool stop_if_true;
    $field: Option[CfColorScale] color_scale;
    $field: Option[CfDataBar] data_bar;
    $field: Option[CfIconSet] icon_set;
    $field: Option[(String, String)] operands;   # for CellIs: operator ("between", "greaterThan", ...) + operands
}
$struct: CfColorScale { $field: $list[(String, String)] cfvo_and_color; }       # ("min"|"percentile:50"|"num:0"|"max", "FF63BE7B")
$struct: CfDataBar    { $field: String color_argb; $field: bool show_value; $field: bool gradient; $field: Option[String] negative_color_argb; $field: (uint8, uint8) length_pct; }
$struct: CfIconSet    { $field: String icon_set; $field: bool reverse; $field: bool show_value; $field: $list[(String, float64)] thresholds; }   # "3TrafficLights1", "5Arrows", "4Rating", ...

# Data validation
$enum: ValidationType : uint8 { Any = 0, Whole = 1, Decimal = 2, List = 3, Date = 4, Time = 5, TextLength = 6, Custom = 7 }
$enum: ValidationOperator : uint8 { Between = 0, NotBetween = 1, Equal = 2, NotEqual = 3, GreaterThan = 4, LessThan = 5, GreaterThanOrEqual = 6, LessThanOrEqual = 7 }
$enum: ValidationAlert : uint8 { Stop = 0, Warning = 1, Information = 2 }

$struct: DataValidationRule {
    $field: CellRange target_range;
    $field: String formula1_constraint;
    $field: bool show_error_alert;
    $field: ValidationType kind;           # List: formula1 is a range ("$A$1:$A$9") or a quoted comma list ("\"Yes,No\""), <= 255 chars inline
    $field: ValidationOperator operator;
    $field: Option[String] formula2;       # upper bound for Between / NotBetween
    $field: ValidationAlert alert_style;
    $field: Option[String] error_title;    $field: Option[String] error_message;  # <= 32 / 255 chars
    $field: Option[String] prompt_title;   $field: Option[String] prompt_message; $field: bool show_input_message;
    $field: bool allow_blank;              $field: bool in_cell_dropdown;
}

$struct: ExcelHyperlink { $field: String target; $field: Option[String] location; $field: Option[String] tooltip; $field: Option[String] display; }   # URL schemes limited to http/https/mailto/ftp/file; others rejected (ERR_EXCEL_UNTRUSTED_INPUT_REJECTED)
$struct: ExcelImage { $field: $buf[u8] bytes; $field: String mime; $field: uint32 width_px; $field: uint32 height_px; $field: Option[String] description; }

$struct: PageSetupSpec { $field: str orientation; $field: uint8 paper_size; $field: uint16 scale_pct; $field: Option[(uint16, uint16)] fit_to_pages; $field: ((float32, float32), (float32, float32)) margins_in; $field: bool horizontal_centered; $field: bool vertical_centered; $field: bool black_and_white; $field: Option[uint32] first_page_number; }
$struct: HeaderFooterSpec { $field: Option[String] odd_header; $field: Option[String] odd_footer; $field: Option[String] even_header; $field: Option[String] even_footer; $field: Option[String] first_header; $field: Option[String] first_footer; $field: bool different_odd_even; $field: bool different_first; }   # codes: &L &C &R sections, &P page, &N pages, &D date, &T time, &F file, &A sheet, &"Font,Style", &nn size
$struct: SheetProtection { $field: bool sheet; $field: bool objects; $field: bool scenarios; $field: bool format_cells; $field: bool format_columns; $field: bool format_rows; $field: bool insert_columns; $field: bool insert_rows; $field: bool insert_hyperlinks; $field: bool delete_columns; $field: bool delete_rows; $field: bool select_locked_cells; $field: bool select_unlocked_cells; $field: bool sort; $field: bool auto_filter; $field: bool pivot_tables; $field: Option[Zeroizing[String]] password; }
```

- **Conditional formatting evaluation**: rules are evaluated in `priority` order; `stop_if_true` stops later rules; `DataBar`/`ColorScale`/`IconSet` use the range's computed min/max/percentile (computed by the viewer; the library only stores definitions, and evaluates them for `to_dataframe`-style rendering helpers with `Worksheet::evaluate_cf`). Color-scale cfvo kinds: `min`, `max`, `num`, `percent`, `percentile`, `formula`.
- **Validation caps**: inline list `<= 255` characters including separators; `error_title <= 32`, `error_message <= 255`, `prompt_title <= 32`, `prompt_message <= 255` characters; violations are `ERR_EXCEL_LIMIT_EXCEEDED` when the rule is added.
- **Tables**: names unique in the workbook and not equal to any defined name; overlapping tables or a table crossing a merged range are `ERR_EXCEL_TABLE_INVALID`; header cells must be unique text (duplicates are auto-suffixed `Column1`, `Column2` only when `repair_headers <- true`; otherwise `ERR_EXCEL_TABLE_INVALID`). Structured references (`Table1[[#This Row],[Amount]]`, `Table1[Amount]`, `Table1[#Totals]`) are parsed and resolved by the formula engine (Section 7).
- **Sheet protection** stores a password *hash* (SHA-512 + 16-byte salt + `spinCount = 100000`; the legacy 16-bit hash is read but never written); this is a UI-level guard, not encryption (document it as such in applications; use `save_encrypted` for confidentiality).
- **Hyperlinks** with scheme `file:` or relative paths are kept; `javascript:` / `vbscript:` / `data:` are rejected.

---

# 4. CHARTS

```vetra
$enum: ChartGrouping : uint8 { Standard = 0, Stacked = 1, PercentStacked = 2, Clustered = 3 }
$enum: AxisKind : uint8 { Category = 0, Value = 1, Date = 2, Series = 3 }

$struct: ChartSeries {
    $field: Option[String] title_ref;            # cell reference of the series name
    $field: Option[String] title_literal;
    $field: CellRange values_ref;
    $field: Option[CellRange] categories_ref;
    $field: Option[CellRange] x_values_ref;      # scatter / bubble
    $field: Option[CellRange] bubble_sizes_ref;
    $field: Option[String] fill_color_argb;      $field: Option[String] line_color_argb;  $field: Option[float32] line_width_pt;
    $field: Option[String] marker;               # "circle" | "square" | "diamond" | "triangle" | "x" | "star" | "none"
    $field: bool smooth;                         $field: bool secondary_axis;
    $field: Option[ChartTrendline] trendline;    $field: Option[ChartErrorBars] error_bars;
    $field: bool data_labels;
}
$struct: ChartTrendline { $field: String kind; $field: Option[uint8] order; $field: Option[uint16] period; $field: bool display_equation; $field: bool display_r_squared; }   # kind: linear | exp | log | poly | power | movingAvg
$struct: ChartErrorBars { $field: String kind; $field: float64 value; }
$struct: ChartAxisSpec { $field: AxisKind kind; $field: Option[String] title; $field: Option[(float64, float64)] min_max; $field: Option[float64] major_unit; $field: bool log_scale; $field: Option[String] number_format; $field: bool delete; $field: bool major_gridlines; $field: bool reverse_order; }

$struct: ExcelChartSpec {
    $field: ExcelChartKind kind;
    $field: String title;
    $field: CellRange data_ref;                  # shorthand: one series per column (or row when `series_in_rows`); explicit `series` below overrides it
    $field: Option[CellRange] categories_ref;
    $field: CellCoord anchor_cell;
    $field: Option[$list[ChartSeries]] series;
    $field: Option[ChartGrouping] grouping;
    $field: bool series_in_rows;
    $field: (uint32, uint32) size_emu;           # width, height in EMU (default 4,572,000 x 2,743,200 = 480 x 288 px at 96 dpi)
    $field: Option[ChartAxisSpec] x_axis;  $field: Option[ChartAxisSpec] y_axis;  $field: Option[ChartAxisSpec] y2_axis;
    $field: Option[String] legend_position;      # "r" | "l" | "t" | "b" | "tr" | "none"
    $field: Option[uint8] style_id;              # 1..48
    $field: Option[Box[ExcelChartSpec]] combo_with;   # combo chart on shared axes (e.g. bars + line)
    $field: bool vary_colors;
}
```

- **Charts store references, not data**: Excel recomputes cached values on open; the writer embeds numeric/string caches (`c:numCache` / `c:strCache`) from the current cell values so that non-recalculating viewers still render; `refresh_chart_caches()` refreshes them after DOM edits.
- **Validation**: a series range spanning more than one row *and* column (non-vector) is `ERR_EXCEL_CHART_INVALID`; pie charts accept one series; scatter requires `x_values_ref` or defaults to `1..n`; `secondary_axis` needs `y2_axis`.
- **Pass-through**: charts of unknown kinds found while loading are preserved byte-for-byte (`opaque drawing parts`) and re-emitted on `save`, never dropped.

---

# 5. PIVOT TABLES

```vetra
$enum: PivotAggregation : uint8 { Sum = 0, Count = 1, Average = 2, Max = 3, Min = 4, Product = 5, CountNums = 6, StdDev = 7, StdDevP = 8, Var = 9, VarP = 10 }
$struct: PivotField { $field: String source_column; $field: Option[String] caption; $field: Option[PivotAggregation] aggregation; $field: Option[String] number_format; $field: Option[String] show_values_as; }   # show_values_as: "percentOfTotal", "percentOfRow", "runningTotal", ...
$struct: PivotTableSpec {
    $field: String name;
    $field: String source_sheet; $field: CellRange source_range;      # header row required
    $field: CellCoord target_anchor; $field: Option[String] target_sheet;
    $field: $list[PivotField] row_fields; $field: $list[PivotField] column_fields; $field: $list[PivotField] data_fields; $field: $list[PivotField] filter_fields;
    $field: bool grand_totals_rows; $field: bool grand_totals_columns; $field: bool refresh_on_open;
}
$cls: ($name <- "PivotBuilder") {
    $static $method: "create"(&mut Worksheet target, PivotTableSpec spec) -> Result[PivotTableHandle, ExcelError];   # writes pivotCacheDefinition + records + pivotTableDefinition and also renders the computed result grid
    $method: "render_values"(&Worksheet source) -> Result[void, ExcelError];       # `COMPUTE`: aggregates the source range in-memory (hash group-by) and writes the result cells
}
```

- **Scope**: the library *creates* pivot tables from a structured spec (cache definition + records + table definition, `refresh_on_open <- true` by default so Excel rebuilds layout) and *preserves* existing pivot parts verbatim on load/save (like `openpyxl`); evaluating a pivot into cells without Excel (`render_values`) supports row/column/data/filter fields with `Sum/Count/Average/Min/Max`. Calculated fields/items, grouping by dates, slicers and timelines are not provided (N-A: UI features) and are preserved opaque.

---

# 6. CONSTANT-MEMORY STREAMING & PACKAGE SECURITY (`$std:$file:excel::stream`)

- Prevents OOM when exporting or ingesting 1,048,576-row spreadsheets: rows stream directly through ZIP64 deflate without allocating a dense cell DOM or giant Shared Strings Table (`SST`) when inline strings (`inlineStr`) are selected.
- Built-in Zip-Slip and XML entity-bomb guards protect `XlsxStreamReader` against crafted `.xlsx` uploads (limits below).
- All stream operations are **ASYNC**: `append_row` returns an already-completed handle while the write-behind buffer (default `1 MiB`, `$tier2_dram`) has room, and completes after the flush when it does not (natural backpressure); a producer that awaits every handle never holds more than the buffer plus one row.

```vetra
$struct: SaveOptions {
    bool fsync <- true;                 # strict durability fence before the handle completes
    bool atomic_rename <- true;         # write to "<path>.tmp-<random>" then rename
    uint8 deflate_level <- 6;           # 0 = store, 1..9
    bool zip64 <- false;                # auto-enabled when a part exceeds 4 GiB or entries exceed 65,535
    bool coerce_nonfinite <- false;     # NaN / Infinity -> #NUM! instead of ERR_EXCEL_LIMIT_EXCEEDED
    bool write_cached_values <- true;   # store the last calculated value next to each formula
    bool force_full_calc_on_load <- false;
}

$struct: ExcelSecurityLimits {
    uint64 max_uncompressed_bytes <- 4294967296;     # 4 GiB total uncompressed size
    float64 max_compression_ratio <- 100.0;          # per entry; zip-bomb guard
    uint32 max_entries <- 10000;                     # package parts
    uint64 max_sst_bytes <- 1073741824;              # shared strings table
    uint32 max_xml_depth <- 128;
    uint64 max_cell_text_bytes <- 131072;            # 32,767 chars * up to 4 bytes (UTF-8)
    bool allow_external_links <- false;              # externalLink parts are preserved as opaque, never fetched
    bool allow_dtd <- false;                         # DOCTYPE / external entities always rejected (XXE)
    bool allow_activex_and_ole <- false;             # embedded OLE/ActiveX parts dropped unless keep_embedded <- true
}

$cls: ($name <- "XlsxStreamWriter") {
    $static $method: "create"(str path, bool inline_strings) -> Result[XlsxStreamWriter, ExcelError];        # ASYNC
    $static $method: "create_with"(str path, bool inline_strings, SaveOptions opts) -> Result[XlsxStreamWriter, ExcelError];   # ASYNC
    $method: "start_sheet"(str sheet_name) -> Result[void, ExcelError];                    # ASYNC; ERR_EXCEL_INVALID_SHEET_NAME / ERR_EXCEL_DUPLICATE_SHEET_NAME; closes the previous sheet
    $method: "add_format"(CellStyle style) -> uint32;                                       # COMPUTE: returns the xf id (interned; `ERR_EXCEL_LIMIT_EXCEEDED` is raised by the next row write once 64,000 is exceeded)
    $method: "set_column"(uint16 first_col, uint16 last_col, float32 width_chars, Option[uint32] format_id, bool hidden) -> Result[void, ExcelError];   # must precede the first row of the sheet (columns precede sheetData in the XML)
    $method: "set_freeze_panes"(uint32 rows, uint16 cols) -> Result[void, ExcelError];      # must precede the first row
    $method: "set_autofilter"(CellRange range) -> Result[void, ExcelError];                 # emitted after sheetData at sheet close
    $method: "merge_range"(CellRange range) -> Result[void, ExcelError];                    # recorded, emitted at sheet close; overlap -> ERR_EXCEL_MERGE_CONFLICT
    $method: "append_row"(const &[CellValue] cells) -> Result[void, ExcelError];            # ASYNC: next row; > 16,384 cells -> ERR_EXCEL_LIMIT_EXCEEDED
    $method: "append_row_styled"(const &[CellValue] cells, const &[Option[uint32]] format_ids, Option[float32] height_pt) -> Result[void, ExcelError];
    $method: "write_cell"(uint32 row, uint16 col, CellValue value, Option[uint32] format_id) -> Result[void, ExcelError];   # rows/cells must be written in ascending order: ERR_EXCEL_ROW_ORDER_VIOLATION otherwise
    $method: "write_formula"(uint32 row, uint16 col, str formula, Option[CellValue] cached_value, Option[uint32] format_id) -> Result[void, ExcelError];
    $method: "write_rich_string"(uint32 row, uint16 col, const &[(CellStyle, String)] fragments) -> Result[void, ExcelError];
    $method: "write_url"(uint32 row, uint16 col, ExcelHyperlink link, Option[uint32] format_id) -> Result[void, ExcelError];
    $method: "add_sparkline"(CellRange target_cell, str data_range, str spark_type) -> void;     # spark_type: "line" | "column" | "win_loss"; COMPUTE (recorded)
    $method: "finish"() -> Result[void, ExcelError];                                       # ASYNC: closes the last sheet, writes styles, sharedStrings (if used), rels, workbook.xml and the ZIP64 central directory, fsync
    $method: "abort"() -> void;                                                            # COMPUTE: removes the temp file, drops buffers
}

$cls: ($name <- "XlsxStreamReader") {
    $static $method: "open"(str path) -> Result[XlsxStreamReader, ExcelError];             # ASYNC
    $static $method: "open_with"(str path, ExcelSecurityLimits limits, Option[Zeroizing[String]] password) -> Result[XlsxStreamReader, ExcelError];   # ASYNC
    $method: "sheet_names"() -> Vec[String];                                               # COMPUTE
    $method: "dimensions"(str sheet_name) -> Option[CellRange];                            # from <dimension ref>; may be absent/wrong in third-party files
    $method: "select_sheet"(str sheet_name) -> Result[void, ExcelError];
    $method: "next_row"() -> Result[Option[Vec[CellValue]], ExcelError];                    # ASYNC; None at end; sparse rows are padded to the right-most non-empty cell with `Empty`
    $method: "next_row_with_index"() -> Result[Option[(uint32, Vec[CellValue])], ExcelError];   # ASYNC; keeps blank-row gaps visible
    $method: "next_rows"(uint32 max_rows) -> Result[Vec[(uint32, Vec[CellValue])], ExcelError];  # ASYNC; batched
    $method: "close"() -> void;                                                            # COMPUTE
}

# Low-level OPC package access (parts, relationships, content types) used by the DOM loader and by tools that patch single parts without a full load.
$cls: ($name <- "ExcelPackage") {
    $static $method: "open"(str path, ExcelSecurityLimits limits) -> Result[ExcelPackage, ExcelError];          # ASYNC
    $method: "part_names"() -> Vec[String];
    $method: "read_part"(str name) -> Result[$buf[u8], ExcelError];                         # ASYNC; ERR_EXCEL_UNTRUSTED_INPUT_REJECTED for ../ or absolute names
    $method: "replace_part"(str name, const &$buf[u8] data) -> Result[void, ExcelError];    # ASYNC (rewrites the container on save)
    $method: "save"(str path, SaveOptions opts) -> Result[void, ExcelError];                 # ASYNC
}
```

- **Writer contract**: streaming requires **row-major ascending** order and per-sheet metadata (`set_column`, `set_freeze_panes`) before the first row, mirroring `xlsxwriter` `constant_memory`; `write_cell` at a lower row/column than the cursor is `ERR_EXCEL_ROW_ORDER_VIOLATION`. Peak memory is `O(row width + buffer + interned-format table)`; with `inline_strings <- false` the SST grows as `O(unique strings)` and is spilled to `$tier5_storage` above `256 MiB` (documented slow path).
- **Reader contract**: `XlsxStreamReader` is a pull parser over `sheetN.xml` plus `sharedStrings.xml` (loaded as an offset index: strings are sliced from an mmap'd part on demand, `O(1)` per string, `O(#strings)` RAM for offsets only). Formulas are returned as `CellValue::Formula(text, cached)`.
- **Package security**: every entry name is normalised and rejected if it escapes the package root (`..`, absolute, drive letters, NUL, backslashes) -> `ERR_EXCEL_UNTRUSTED_INPUT_REJECTED`; the compression-ratio and total-size limits stop zip bombs; XML parsers run with DTD/entities disabled; `externalLink` targets are never dereferenced; `oleObject`/`activeX` parts are dropped unless `keep_embedded`; macros are never executed.
- **Throughput targets** (single core, AVX2, deflate level 6): write `~1.2-1.8 M cells/s` (inline strings), read `~3-5 M cells/s`; scales with `$tc` workers for multi-sheet workbooks (one worker per sheet part).

---

# 7. FORMULA ENGINE (`$std:$file:excel::formula`)

## 7.1 Parser, AST and evaluation semantics

```vetra
$enum: FormulaNode {
    Number(float64), Text(String), Bool(bool), Error(CellErrorKind),
    CellRef(CellRefSpec), RangeRef(RangeRefSpec), NameRef(String), StructuredRef(String),
    Unary(UnaryOp, Box[FormulaNode]), Binary(BinaryOp, Box[FormulaNode], Box[FormulaNode]),
    Percent(Box[FormulaNode]), Call(String, $list[FormulaNode]), ArrayLiteral($list[$list[FormulaNode]]),
    SpillRef(Box[FormulaNode]), ImplicitIntersection(Box[FormulaNode]), Lambda($list[String], Box[FormulaNode]), Let($list[(String, FormulaNode)], Box[FormulaNode])
}
$struct: CellRefSpec { $field: Option[String] sheet; $field: CellCoord coord; $field: bool row_abs; $field: bool col_abs; }
$struct: RangeRefSpec { $field: Option[String] sheet; $field: Option[String] sheet_end; $field: CellRange range; $field: bool start_row_abs; $field: bool start_col_abs; $field: bool end_row_abs; $field: bool end_col_abs; }   # sheet..sheet_end = 3-D reference
$enum: UnaryOp : uint8 { Neg = 0, Plus = 1 }
$enum: BinaryOp : uint8 { Add = 0, Sub = 1, Mul = 2, Div = 3, Pow = 4, Concat = 5, Eq = 6, Ne = 7, Lt = 8, Le = 9, Gt = 10, Ge = 11, Range = 12, Intersect = 13, Union = 14 }

$cls: ($name <- "Formula") {
    $static $method: "parse"(str text, Option[&CellCoord] origin) -> Result[Formula, ExcelError];      # COMPUTE; ERR_EXCEL_FORMULA_PARSE with a column offset; length <= 8,192; depth <= 64
    $method: "ast"() -> &FormulaNode;
    $method: "to_a1"() -> String;                                                                       # canonical text
    $method: "to_r1c1"(&CellCoord origin) -> String;
    $method: "references"() -> Vec[RangeRefSpec];                                                       # dependency edges
    $method: "is_volatile"() -> bool;
    $method: "evaluate"(&FormulaContext ctx) -> Result[CellValue, ExcelError];                          # COMPUTE for non-volatile, non-external formulas over in-memory cells
    $method: "shift"(int32 d_row, int32 d_col) -> Formula;                                              # fill-down/right semantics (relative refs move, absolute stay)
}
$struct: FormulaContext { $field: &Workbook wb; $field: CellRefSpec current; $field: float64 now_serial; $field: uint64 rand_seed; $field: bool excel_compat_snap; }
```

- **Operator precedence** (high to low): reference operators `:` (range), ` ` (intersection), `,` (union); unary `-`/`+`; `%`; `^` (left-associative: `=2^3^2` is `64`, and unary minus binds tighter than `^`: `=-2^2` is `4`); `*` `/`; `+` `-`; `&`; `=` `<>` `<` `<=` `>` `>=`.
- **Coercion**: arithmetic converts numeric text (`"3"` -> `3`), `TRUE`/`FALSE` -> `1`/`0`, dates are numbers; non-numeric text -> `#VALUE!`; blank -> `0` (arithmetic) / `""` (concatenation). Comparison ordering: numbers < text < logical; text compares case-insensitively; errors propagate left-to-right (first error wins).
- **Implicit intersection / dynamic arrays**: legacy formulas (flag `cm` absent) use implicit intersection for range operands in scalar contexts; dynamic-array formulas *spill* into a rectangular range anchored at the cell; if a non-empty cell blocks the range the formula evaluates to `#SPILL!`; `A1#` addresses the whole spill range; `@` forces implicit intersection.
- **Numerics**: IEEE-754 binary64; with `excel_compat_snap` (default `true`) a `+`/`-` result whose magnitude is below `2^-49` times the larger operand is snapped to `0` (Excel's "near-zero" behaviour, so `=1.1-1-0.1` is `0`), and results are displayed with 15 significant digits; `^` of a negative base with a non-integer exponent -> `#NUM!`; division by zero -> `#DIV/0!`; integer-valued results above `2^53` lose precision as in Excel.
- **Volatile functions** (recalculated on every calculation): `NOW`, `TODAY`, `RAND`, `RANDARRAY`, `RANDBETWEEN`, `OFFSET`, `INDIRECT`, `INFO`, `CELL` (some arguments); `evaluate` returns `ERR_EXCEL_FORMULA_PARSE` only for syntax; volatility is a flag (`is_volatile`) that places the cell in every recalculation set.
- **Not evaluated**: external workbook references (`[Book.xlsx]Sheet!A1`) use the cached value unless `external_links <- cached`, else `#REF!`; functions requiring services (`WEBSERVICE`, `FILTERXML` over URLs, `RTD`, `STOCKHISTORY`, add-in/COM UDFs) evaluate to `#NAME?` / `#CONNECT!` (formulas never touch the network); `CUBE*` functions -> `#NAME?`; `LAMBDA` recursion through defined names -> `#CALC!`.

## 7.2 Function catalog (evaluated natively; names are the English function names)

| Category | Functions |
| :--- | :--- |
| Math & trig | `ABS`, `ACOS`, `ACOSH`, `ACOT`, `ASIN`, `ASINH`, `ATAN`, `ATAN2`, `ATANH`, `BASE`, `CEILING`, `CEILING.MATH`, `COMBIN`, `COMBINA`, `COS`, `COSH`, `COT`, `CSC`, `DECIMAL`, `DEGREES`, `EVEN`, `EXP`, `FACT`, `FACTDOUBLE`, `FLOOR`, `FLOOR.MATH`, `GCD`, `INT`, `LCM`, `LN`, `LOG`, `LOG10`, `MDETERM`, `MINVERSE`, `MMULT`, `MOD`, `MROUND`, `MULTINOMIAL`, `ODD`, `PI`, `POWER`, `PRODUCT`, `QUOTIENT`, `RADIANS`, `RAND`, `RANDARRAY`, `RANDBETWEEN`, `ROMAN`, `ROUND`, `ROUNDDOWN`, `ROUNDUP`, `SEC`, `SEQUENCE`, `SIGN`, `SIN`, `SINH`, `SQRT`, `SQRTPI`, `SUBTOTAL`, `SUM`, `SUMIF`, `SUMIFS`, `SUMPRODUCT`, `SUMSQ`, `SUMX2MY2`, `SUMX2PY2`, `SUMXMY2`, `TAN`, `TANH`, `TRUNC`, `AGGREGATE` |
| Statistical | `AVERAGE`, `AVERAGEA`, `AVERAGEIF`, `AVERAGEIFS`, `BINOM.DIST`, `CORREL`, `COUNT`, `COUNTA`, `COUNTBLANK`, `COUNTIF`, `COUNTIFS`, `COVARIANCE.P`, `COVARIANCE.S`, `DEVSQ`, `EXPON.DIST`, `FORECAST`, `FORECAST.LINEAR`, `FREQUENCY`, `GEOMEAN`, `GROWTH`, `HARMEAN`, `INTERCEPT`, `KURT`, `LARGE`, `LINEST`, `LOGEST`, `MAX`, `MAXA`, `MAXIFS`, `MEDIAN`, `MIN`, `MINA`, `MINIFS`, `MODE.MULT`, `MODE.SNGL`, `NORM.DIST`, `NORM.INV`, `NORM.S.DIST`, `NORM.S.INV`, `PEARSON`, `PERCENTILE.EXC`, `PERCENTILE.INC`, `PERCENTRANK.EXC`, `PERCENTRANK.INC`, `PERMUT`, `POISSON.DIST`, `QUARTILE.EXC`, `QUARTILE.INC`, `RANK.AVG`, `RANK.EQ`, `RSQ`, `SKEW`, `SKEW.P`, `SLOPE`, `SMALL`, `STANDARDIZE`, `STDEV.P`, `STDEV.S`, `STDEVA`, `STEYX`, `T.DIST`, `T.INV`, `T.TEST`, `TREND`, `TRIMMEAN`, `VAR.P`, `VAR.S`, `Z.TEST`, `CHISQ.DIST`, `CHISQ.INV`, `F.DIST`, `F.INV`, `CONFIDENCE.NORM`, `CONFIDENCE.T` |
| Logical | `AND`, `FALSE`, `IF`, `IFERROR`, `IFNA`, `IFS`, `LET`, `LAMBDA`, `MAP`, `REDUCE`, `SCAN`, `BYROW`, `BYCOL`, `MAKEARRAY`, `NOT`, `OR`, `SWITCH`, `TRUE`, `XOR` |
| Lookup & reference | `ADDRESS`, `AREAS`, `CHOOSE`, `CHOOSECOLS`, `CHOOSEROWS`, `COLUMN`, `COLUMNS`, `DROP`, `EXPAND`, `FILTER`, `FORMULATEXT`, `HLOOKUP`, `HSTACK`, `INDEX`, `INDIRECT`, `LOOKUP`, `MATCH`, `OFFSET`, `ROW`, `ROWS`, `SORT`, `SORTBY`, `TAKE`, `TOCOL`, `TOROW`, `TRANSPOSE`, `UNIQUE`, `VLOOKUP`, `VSTACK`, `WRAPCOLS`, `WRAPROWS`, `XLOOKUP`, `XMATCH` |
| Text | `ARRAYTOTEXT`, `ASC`, `CHAR`, `CLEAN`, `CODE`, `CONCAT`, `CONCATENATE`, `DOLLAR`, `EXACT`, `FIND`, `FIXED`, `LEFT`, `LEN`, `LOWER`, `MID`, `NUMBERVALUE`, `PROPER`, `REPLACE`, `REPT`, `RIGHT`, `SEARCH`, `SUBSTITUTE`, `T`, `TEXT`, `TEXTAFTER`, `TEXTBEFORE`, `TEXTJOIN`, `TEXTSPLIT`, `TRIM`, `UNICHAR`, `UNICODE`, `UPPER`, `VALUE`, `VALUETOTEXT`, `REGEXTEST`, `REGEXEXTRACT`, `REGEXREPLACE` |
| Date & time | `DATE`, `DATEDIF`, `DATEVALUE`, `DAY`, `DAYS`, `DAYS360`, `EDATE`, `EOMONTH`, `HOUR`, `ISOWEEKNUM`, `MINUTE`, `MONTH`, `NETWORKDAYS`, `NETWORKDAYS.INTL`, `NOW`, `SECOND`, `TIME`, `TIMEVALUE`, `TODAY`, `WEEKDAY`, `WEEKNUM`, `WORKDAY`, `WORKDAY.INTL`, `YEAR`, `YEARFRAC` |
| Financial | `ACCRINT`, `AMORDEGRC`, `AMORLINC`, `COUPDAYS`, `CUMIPMT`, `CUMPRINC`, `DB`, `DDB`, `DISC`, `DURATION`, `EFFECT`, `FV`, `FVSCHEDULE`, `IPMT`, `IRR`, `ISPMT`, `MDURATION`, `MIRR`, `NOMINAL`, `NPER`, `NPV`, `PDURATION`, `PMT`, `PPMT`, `PRICE`, `PV`, `RATE`, `RRI`, `SLN`, `SYD`, `TBILLEQ`, `VDB`, `XIRR`, `XNPV`, `YIELD` |
| Information | `CELL` (subset: `address`, `col`, `row`, `contents`, `type`, `format`), `ERROR.TYPE`, `INFO` (subset), `ISBLANK`, `ISERR`, `ISERROR`, `ISEVEN`, `ISFORMULA`, `ISLOGICAL`, `ISNA`, `ISNONTEXT`, `ISNUMBER`, `ISODD`, `ISOMITTED`, `ISREF`, `ISTEXT`, `N`, `NA`, `SHEET`, `SHEETS`, `TYPE` |
| Engineering | `BIN2DEC`, `BIN2HEX`, `BIN2OCT`, `BITAND`, `BITLSHIFT`, `BITOR`, `BITRSHIFT`, `BITXOR`, `COMPLEX`, `CONVERT`, `DEC2BIN`, `DEC2HEX`, `DEC2OCT`, `DELTA`, `ERF`, `ERFC`, `GESTEP`, `HEX2BIN`, `HEX2DEC`, `HEX2OCT`, `IMABS`, `IMAGINARY`, `IMREAL`, `IMSUM`, `IMPRODUCT`, `OCT2BIN`, `OCT2DEC`, `OCT2HEX` |
| Database | `DAVERAGE`, `DCOUNT`, `DCOUNTA`, `DGET`, `DMAX`, `DMIN`, `DPRODUCT`, `DSTDEV`, `DSTDEVP`, `DSUM`, `DVAR`, `DVARP` |
| Web / cube / add-in | not evaluated (Section 7.1) |

- **Evaluation of aggregates** over `Range` operands reads contiguous column slices and uses the same fixed pairwise-sum tree as the dataframe library (`SUM`/`AVERAGE` are bit-identical regardless of worker count); `COUNTIF`/`SUMIF` criteria (`">=5"`, `"<>"`, `"a*"`, `"?b"`, `"~*"` literals) are parsed once per call; `VLOOKUP`/`MATCH` with `approximate` use binary search (`O(log n)`) and require sorted data like Excel (unsorted data gives Excel-identical results, not an error); `XLOOKUP`/`XMATCH` support exact/wildcard/next-smaller/next-larger and binary search modes.
- **Unknown function names** parse as `Call(name, ...)` and evaluate to `#NAME?` (and are preserved verbatim on save), so files using newer functions round-trip unchanged.

## 7.3 Recalculation

```vetra
$enum: CalcMode : uint8 { Auto = 0, Manual = 1, AutoExceptTables = 2 }

$struct: CalcStats { uint64 cells_evaluated; uint32 dag_levels; uint32 cycles_found; uint64 volatile_cells; uint32 iterations_used; float64 elapsed_ms; }

# additive members of the Workbook class declared in Section 2 (class bodies are additive; the `$export` block lists `Workbook` once)
$cls: ($name <- "Workbook") {
    $method: "set_calc_mode"(CalcMode mode) -> void;
    $method: "recalculate_with_stats"() -> Result[CalcStats, ExcelError];       # ASYNC
    $method: "dependents_of"(str sheet, CellCoord at) -> Vec[(String, CellCoord)];   # COMPUTE: transitive dependents
    $method: "precedents_of"(str sheet, CellCoord at) -> Vec[(String, CellCoord)];
}
```

> **PENDING CONVENTION (R2-F1-08)**: the block above re-opens `Workbook` to add members next to the Section 2 body (additive class bodies, as the DataFrame doc does for `DataFrame`/`DataFrameGroupBy`); if conventions require one body per class, the members move into Section 2 unchanged.

- **Algorithm**: build the dependency graph (cell and range nodes; a range node depends on its cells and is shared by all formulas that mention that range, so `SUM(A1:A100000)` over `10^5` formulas is one range node), topologically sort into levels, evaluate each level in parallel on `$tc` workers, vectorising `SUM/AVERAGE/COUNT/MIN/MAX` and lookups over contiguous slices; incremental recalculation re-evaluates only the dirty subgraph (changed cells, volatile cells, and their transitive dependents).
- **Cycles**: a strongly connected component of size `> 1` (or a self-reference) is `ERR_EXCEL_CIRCULAR_FORMULA`; with `WorkbookProperties.iterate <- true` the component is iterated up to `iterate_count` times (default `100`) until the maximum change is `<= iterate_delta` (default `0.001`) like Excel; cells remain `0` on non-convergence.
- **Complexity**: `O(cells + edges)` per full pass plus `O(range_cells)` per vectorised reduction; memory `O(edges)` in `$tier2_dram` (edges stored as 8-byte ids); typical `10^6` simple formulas recalculate in `~0.2-0.5 s` on 8 workers.

---

# 8. STATE MACHINES

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_xls_zip_opened     { $id: 0; $name: "XLSX_ZIP_STREAM_OPENED"; }
$struct: $state_xls_sst_built      { $id: 1; $name: "XLSX_SHARED_STRINGS_STAGED"; }
$struct: $state_xls_sheet_writing  { $id: 2; $name: "XLSX_SHEET_ROWS_STREAMING"; $rows_written: uint64; }
$struct: $state_xls_styles_written { $id: 3; $name: "XLSX_STYLES_RELS_EMITTED"; }
$struct: $state_xls_central_dir    { $id: 4; $name: "XLSX_ZIP64_FINALIZED"; }

$stmac: ($name <- "xlsx_streaming_workbook_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_xls_zip_opened;

    $transition: ($from <- &$state_xls_zip_opened, $to <- &$state_xls_sst_built, $guard <- (headers_prepared == true)) {
        $current_state <- &$state_xls_sst_built;
    }
    $transition: ($from <- &$state_xls_sst_built, $to <- &$state_xls_sheet_writing, $guard <- (sheet_started == true)) {
        $current_state <- &$state_xls_sheet_writing;
    }
    $transition: ($from <- &$state_xls_sheet_writing, $to <- &$state_xls_styles_written, $guard <- (all_sheets_closed == true)) {
        $current_state <- &$state_xls_styles_written;
    }
    $transition: ($from <- &$state_xls_styles_written, $to <- &$state_xls_central_dir, $guard <- (zip64_committed == true)) {
        $current_state <- &$state_xls_central_dir;
    }
}

# Recalculation lifecycle (the formula-DAG state is the third state of this machine; its pre-existing `$id: 5` was never part of the streaming machine and is renumbered `2`)
$struct: $state_xls_dag_built          { $id: 0; $name: "XLSX_FORMULA_DAG_BUILT"; $nodes: uint64; $edges: uint64; }
$struct: $state_xls_levels_evaluating  { $id: 1; $name: "XLSX_FORMULA_LEVELS_EVALUATING"; $level: uint32; $levels_total: uint32; }
$struct: $state_xls_formula_dag_evaluated {
    $id: 2;
    $name: "XLSX_FORMULA_TOPOLOGICAL_DAG_RECALCULATED";
    $cells_evaluated: uint64;
}
$struct: $state_xls_cycle_detected     { $id: 3; $name: "XLSX_FORMULA_CYCLE_DETECTED"; $cycle_len: uint32; }

$stmac: ($name <- "xlsx_recalc_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_xls_dag_built;
    $transition: ($from <- &$state_xls_dag_built, $to <- &$state_xls_levels_evaluating, $guard <- (acyclic_or_iterating == true)) { $current_state <- &$state_xls_levels_evaluating; }
    $transition: ($from <- &$state_xls_dag_built, $to <- &$state_xls_cycle_detected, $guard <- (cycle_without_iteration == true)) { $current_state <- &$state_xls_cycle_detected; }
    $transition: ($from <- &$state_xls_levels_evaluating, $to <- &$state_xls_levels_evaluating, $guard <- (more_levels == true)) { $current_state <- &$state_xls_levels_evaluating; }
    $transition: ($from <- &$state_xls_levels_evaluating, $to <- &$state_xls_formula_dag_evaluated, $guard <- (all_levels_done == true)) { $current_state <- &$state_xls_formula_dag_evaluated; }
}

# vmem tier placement: $tier2_dram (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "recalculate_workbook_formula_dag_pipeline"(mut &Workbook wb) -> Result[void, ExcelError] {
    $pl: (serial, SIME) {
        $stage: "topological_sort_cell_dependencies" {
            # Detect circular reference cycles and partition independent formula levels
        }
        $stage: "vectorized_range_reductions" {
            # Evaluate SUM/AVERAGE/XLOOKUP across contiguous column slices
        }
    }
    $ret wb.recalculate_all_formulas();      # ASYNC: the awaited form is `wb.recalculate_all_formulas().await?`
}
```

---

# 9. ERRORS, `$export`, OWNERSHIP & EDGE CASES

## 9.1 Error taxonomy (`ExcelError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ExcelError` -> `@error_band("E8760..E8779")`; `CellErrorKind` (spreadsheet *values*, not failures) is a classification enum exempt from `@error_band` (registry §8.13, Section 2). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The former short names are the "legacy name" column.

```vetra
@error_band("E8760..E8779")
$enum: ExcelError : uint16 {
    ERR_EXCEL_INVALID_WORKBOOK        = 8760,   # legacy InvalidWorkbook: corrupt OOXML ZIP, missing [Content_Types].xml, legacy BIFF mismatch, bad defined name
    ERR_EXCEL_SHEET_NOT_FOUND         = 8761,   # legacy SheetNotFound: requested worksheet name or index does not exist
    ERR_EXCEL_DUPLICATE_SHEET_NAME    = 8762,   # legacy DuplicateSheetName: sheet name already exists (case-insensitive)
    ERR_EXCEL_INVALID_CELL_COORD      = 8763,   # legacy InvalidCellCoord: out-of-bounds row (>1,048,576) or column (>16,384 / XFD), malformed A1 text
    ERR_EXCEL_CIRCULAR_FORMULA        = 8764,   # legacy CircularFormula: topological DAG detected a cycle during recalculation
    ERR_EXCEL_ENCRYPTED_WORKBOOK      = 8765,   # legacy EncryptedWorkbook: password-protected OOXML (Agile/Standard) without a password
    ERR_EXCEL_WRONG_PASSWORD          = 8766,   # password does not verify (HMAC / verifier hash mismatch)
    ERR_EXCEL_UNSUPPORTED_FORMAT_OP   = 8767,   # operation unsupported for the format (write .xlsb, stream-write .xls, ...)
    ERR_EXCEL_LIMIT_EXCEEDED          = 8768,   # row/column/xf/hyperlink/text-length/serial limit of Section 1.5
    ERR_EXCEL_FORMULA_PARSE           = 8769,   # formula syntax error / too long / nesting > 64 / > 255 arguments
    ERR_EXCEL_INVALID_SHEET_NAME      = 8770,   # >31 chars, forbidden characters, leading/trailing quote, reserved name
    ERR_EXCEL_ROW_ORDER_VIOLATION     = 8771,   # streaming writer: row/column written out of ascending order or metadata after rows
    ERR_EXCEL_UNTRUSTED_INPUT_REJECTED = 8772,  # zip-slip entry name, zip bomb, DTD/XXE, dangerous hyperlink scheme, external link fetch
    ERR_EXCEL_STYLE_INVALID           = 8773,   # unparsable colour, number format or font spec; > 64,000 xf
    ERR_EXCEL_MERGE_CONFLICT          = 8774,   # overlapping merged ranges
    ERR_EXCEL_TABLE_INVALID           = 8775,   # overlapping tables, duplicate/blank headers, bad table name
    ERR_EXCEL_CHART_INVALID           = 8776,   # non-vector series range, pie with several series, missing axis
    ERR_EXCEL_IO                      = 8777,   # underlying storage failure (wraps the file-layer error in the cause chain)
    ERR_EXCEL_CANCELLED               = 8778,   # $handle cancelled
    ERR_EXCEL_MACRO_REJECTED          = 8779    # macro payload where none is allowed (xlsx save with vbaProject), or macro execution requested
}
```

## 9.2 Authoritative `$export`

```vetra
$export: {
    $enum:   { ExcelFormat, CellErrorKind, HorizontalAlign, VerticalAlign, BorderStyleKind, ExcelChartKind, CellValue, SheetState,
               CfRuleKind, FilterKind, ValidationType, ValidationOperator, ValidationAlert, ChartGrouping, AxisKind, PivotAggregation,
               FormulaNode, UnaryOp, BinaryOp, CalcMode, ExcelError },
    $struct: { CellCoord, CellRange, FontSpec, Color, PatternFillSpec, GradientFillSpec, BorderSide, BorderSpec, AlignmentSpec, ProtectionSpec, CellStyle, NamedStyle,
               CellComment, DefinedName, WorkbookProperties, RichTextRun, ArrayFormulaSpec,
               ExcelTable, TableColumnSpec, AutoFilterSpec, FilterColumn, SortSpec, ConditionalFormattingRule, CfColorScale, CfDataBar, CfIconSet,
               DataValidationRule, ExcelHyperlink, ExcelImage, PageSetupSpec, HeaderFooterSpec, SheetProtection,
               ChartSeries, ChartTrendline, ChartErrorBars, ChartAxisSpec, ExcelChartSpec,
               PivotField, PivotTableSpec, SaveOptions, ExcelSecurityLimits, CellRefSpec, RangeRefSpec, FormulaContext, CalcStats,
               $state_xls_zip_opened, $state_xls_sst_built, $state_xls_sheet_writing, $state_xls_styles_written, $state_xls_central_dir,
               $state_xls_dag_built, $state_xls_levels_evaluating, $state_xls_formula_dag_evaluated, $state_xls_cycle_detected },
    $cls:    { Cell, Worksheet, Workbook, XlsxStreamWriter, XlsxStreamReader, ExcelPackage, Formula, PivotBuilder },
    $fn:     { coordinate_to_tuple, get_column_letter, column_index_from_string, range_boundaries, quote_sheetname, datetime_to_serial, serial_to_datetime,
               recalculate_workbook_formula_dag_pipeline },
    $stmac:  { xlsx_streaming_workbook_fsm, xlsx_recalc_fsm }
}
```

## 9.3 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Execution class | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Workbook` | In-memory DOM of all sheets, styles, SST, charts (`$tier2_dram`) | mutating operations for edits; read-only operations; `split_sheets()` for parallel disjoint-sheet reads | O(cells) RAM | DOM `COMPUTE`; open/save/recalc `ASYNC` | Use `XlsxStreamWriter` for >100k rows |
| `Worksheet` | Row-chunk vector; merged/validation/table lists | borrowed from the workbook | cell access O(1) amortised | `COMPUTE` | |
| `XlsxStreamWriter` | Constant-memory streaming ZIP64 + inline/SST writer | mutating operations; sequential row append only | O(1) RAM, O(cells) I/O | `ASYNC` | `finish()` emits styles, rels, and ZIP64 EOCD |
| `XlsxStreamReader` | Streaming XML pull parser over sheet XML + sharedStrings | mutating operations | O(SST offsets) + O(row_width) RAM | `ASYNC` | Avoids loading full DOM |
| `Formula` | Immutable AST (`$tier2_dram`) | `Send + Sync` | parse O(len), evaluate O(operands) | `COMPUTE` | |
| `ExcelPackage` | Owns file handle / mmap | mutating operations for `replace_part` | O(parts) | `ASYNC` | Patch one part without a DOM load |

## 9.4 Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| Sheet name `> 31` chars or containing `[]*?:/\` | Rejected with `ERR_EXCEL_INVALID_SHEET_NAME`; duplicates (case-insensitive) -> `ERR_EXCEL_DUPLICATE_SHEET_NAME` |
| Excel 1900 leap-year bug (`1900-02-29`, serial `60`) | Preserved on `.xlsx` read/write round-trip for 100% Excel compatibility |
| Shared Strings Table (`SST`) deduplication | `XlsxStreamWriter(use_sst = true)` interns repeated strings in O(1) hash table |
| Formula injection (`=`, `+`, `-`, `@` in text cell) | Stored as XML `<t>` string type (not `<f>` formula) so Excel does not evaluate text as formula; `CellValue::Text` is never promoted to a formula |
| Circular formula in `recalculate_all_formulas()` | Returns `Err(ERR_EXCEL_CIRCULAR_FORMULA)` unless iterative calculation is explicitly enabled |
| Streaming writer: `append_row` after `finish` | `Err(ERR_EXCEL_ROW_ORDER_VIOLATION)` (state machine is terminal) |
| `.xlsb` save | `Err(ERR_EXCEL_UNSUPPORTED_FORMAT_OP)` |
| `.xls` workbook with `> 65,536` rows | `Err(ERR_EXCEL_LIMIT_EXCEEDED)` on save (never silently truncates) |
| Open an encrypted workbook with the wrong password | `Err(ERR_EXCEL_WRONG_PASSWORD)` after a constant-time verifier compare; no partial workbook is created |
| Zip entry `../../etc/passwd` | `Err(ERR_EXCEL_UNTRUSTED_INPUT_REJECTED)` |
| Spill range blocked by a non-empty cell | the anchor cell evaluates to `#SPILL!` (value), not an `ExcelError` |
| `=A1/0` | `#DIV/0!` value; cached in the file; no `ExcelError` |
| Dates before `1900-01-01` | `Err(ERR_EXCEL_LIMIT_EXCEEDED)` when converting to a serial (Excel cannot represent them) |
| Deleting a row referenced by a formula | the formula token becomes `#REF!`; evaluation yields `#REF!` |
| `save` interrupted / cancelled | temp file removed; the destination is unchanged (atomic rename) |

---

# 10. CROSS-LANGUAGE EQUIVALENCE, MIGRATION, WORKED EXAMPLES & TESTS

## 10.1 Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::excel`) | C (`libxlsxwriter`) | C++ (`OpenXLSX` / `xlnt`) | Python (`openpyxl` / `xlsxwriter`) | Rust (`calamine` / `rust_xlsxwriter`) | Java (`Apache POI`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| DOM Workbook | `Workbook`, `Worksheet` | `lxw_workbook` | `xlnt::workbook` | `openpyxl.Workbook` | `umya_spreadsheet` | `XSSFWorkbook` |
| Streaming Writer | `XlsxStreamWriter` | `workbook_new_opt(constant_memory)` | N/A | `xlsxwriter` (`constant_memory`) | `rust_xlsxwriter` (`constant_memory`) | `SXSSFWorkbook` |
| Streaming Reader | `XlsxStreamReader` | N/A | N/A | `openpyxl(read_only=True)` | `calamine::Xlsx` | `XSSFReader` (SAX) / `StreamingReader` |
| Legacy `.xls` | `ExcelFormat::XlsBiff8` | N/A | N/A | `xlrd` (read), `xlwt` | `calamine::Xls` | `HSSFWorkbook` |
| `.xlsb` | read via `load_workbook` | N/A | N/A | `pyxlsb` | `calamine::Xlsb` | `XSSF` (no), `xlsb` readers |
| `.ods` | `ExcelFormat::OdsOpenDoc` | N/A | N/A | `odfpy`, `pyexcel-ods3` | `calamine::Ods` | `ODFDOM` |
| Formula evaluation | `Formula`, `recalculate_all_formulas` | N/A | N/A | `formulas`, `pycel`, `xlcalculator` | `formualizer` (partial) | `FormulaEvaluator` |
| Charts | `ExcelChartSpec` | `lxw_chart` | N/A | `openpyxl.chart`, `xlsxwriter.chart` | `rust_xlsxwriter::Chart` | `XDDFChart` |
| Pivot tables | `PivotTableSpec` | N/A | N/A | `openpyxl.pivot` (preserve) | N/A | `XSSFPivotTable` |
| Encryption | `load_encrypted` / `save_encrypted` | N/A | N/A | `msoffcrypto-tool` | N/A | `EncryptionInfo` / `Encryptor` |
| Not provided | VBA execution, COM automation (`xlwings`), UDF add-ins, slicers/timelines, external data connections (queries), Power Query/Power Pivot data model | - | - | - | - | - |

## 10.2 Migration table

| From | Call | Vetra |
| :--- | :--- | :--- |
| `openpyxl` | `wb = load_workbook("f.xlsx", data_only=True)` | `Workbook::load_workbook("f.xlsx", false, false, true, false).await?` |
| `openpyxl` | `ws.append([1, "a"])` | `ws.append(&[CellValue::Number(1.0), CellValue::Text("a")])?` |
| `openpyxl` | `ws.merge_cells("A1:C1")` | `ws.merge_cells(CellRange::from_a1("A1:C1")?)?` |
| `openpyxl` | `ws.conditional_formatting.add("A1:A9", ColorScaleRule(...))` | `ws.add_conditional_rule(ConditionalFormattingRule { kind: Some(CfRuleKind::ColorScale3), ... })?` |
| `openpyxl` | `ws.add_data_validation(DataValidation(type="list", formula1='"Yes,No"'))` | `ws.add_data_validation(DataValidationRule { kind: ValidationType::List, formula1_constraint: "\"Yes,No\"", ... })` |
| `xlsxwriter` | `wb = Workbook("o.xlsx", {"constant_memory": True})` | `XlsxStreamWriter::create("o.xlsx", true).await?` |
| `xlsxwriter` | `ws.write_row(r, 0, row)` | `w.append_row(&row).await?` |
| `xlsxwriter` | `ws.set_column("A:C", 20, fmt)` | `w.set_column(0, 2, 20.0, Some(fmt), false)?` (before the first row) |
| `calamine` | `open_workbook_auto(p)?.worksheet_range("S")` | `XlsxStreamReader::open(p).await?` + `select_sheet("S")` + `next_row()` loop |
| Apache POI | `new SXSSFWorkbook(100)` | `XlsxStreamWriter::create(path, true).await?` (write-behind buffer replaces the 100-row window) |
| Apache POI | `FormulaEvaluator.evaluateAll()` | `wb.recalculate_all_formulas().await?` |
| `pandas` | `df.to_excel("o.xlsx", sheet_name="S")` | `df.to_excel("o.xlsx", "S", true).await?` ([dataframe doc](../db/std-dataframe-library.md)) |

## 10.3 Worked examples

### 10.3.1 Styled report with table, validation, conditional formatting, chart and formulas

```vetra
$fn:"example_sales_report"() -> Result[void, ExcelError] {
    $var: Workbook wb <- Workbook::create_empty();
    $var: mut &Worksheet ws <- wb.add_sheet("Sales")?;

    # header + data
    ws.append(&[CellValue::Text("Region"), CellValue::Text("Q1"), CellValue::Text("Q2"), CellValue::Text("Total")])?;
    $var: $list[(str, float64, float64)] data <- [("North", 120.5, 133.0), ("South", 98.0, 101.25), ("East", 143.75, 150.0), ("West", 87.0, 92.5)];
    for i from 0 to 4 {
        $var: (str, float64, float64) row <- data[i];
        $var: uint32 r <- (i as uint32) + 2u32;                                  # Excel rows are 1-based: header is row 1
        ws.append(&[CellValue::Text(row.0), CellValue::Number(row.1), CellValue::Number(row.2),
                    CellValue::Formula(format("SUM(B{}:C{})", r, r), None)])?;
    }
    ws.append(&[CellValue::Text("Total"), CellValue::Formula("SUM(B2:B5)", None), CellValue::Formula("SUM(C2:C5)", None), CellValue::Formula("SUM(D2:D5)", None)])?;

    # styles: header bold on a blue fill, currency format for numbers
    $var: CellStyle hdr <- CellStyle::default();
    hdr.bold <- true;
    hdr.fill_argb <- Some(0xFF1F4E79u32);
    hdr.font <- Some(FontSpec { name: "Calibri", size: 11.0f32, bold: true, italic: false, underline: false, strike: false, color_argb: Some("FFFFFFFF"), vert_align: None, family: None, scheme: None });
    ws.set_style(CellRange::from_a1("A1:D1")?, hdr);
    $var: CellStyle money <- CellStyle::default();
    money.num_format <- Some("#,##0.00");
    ws.set_style(CellRange::from_a1("B2:D6")?, money);
    ws.freeze_panes(1u32, 0u16);
    ws.set_col_width(0u16, 14.0f32);

    # structured table over A1:D5 with banded rows
    ws.add_table(ExcelTable { display_name: "SalesTbl", ref_range: CellRange::from_a1("A1:D5")?, style_name: "TableStyleMedium9", show_first_column: false, show_last_column: false, show_row_stripes: true, show_column_stripes: false, totals_row_shown: false, columns: None, autofilter: None })?;

    # validation: Q1 cells must be decimals >= 0
    ws.add_data_validation(DataValidationRule { target_range: CellRange::from_a1("B2:C5")?, formula1_constraint: "0", show_error_alert: true, kind: ValidationType::Decimal, operator: ValidationOperator::GreaterThanOrEqual, formula2: None, alert_style: ValidationAlert::Stop, error_title: Some("Invalid value"), error_message: Some("Sales must be >= 0"), prompt_title: None, prompt_message: None, show_input_message: false, allow_blank: true, in_cell_dropdown: true });

    # conditional format: data bars on the totals column
    ws.add_conditional_rule(ConditionalFormattingRule { range: CellRange::from_a1("D2:D5")?, rule_kind: "data_bar", formula_or_op: "", dxf_style: CellStyle::default(), kind: Some(CfRuleKind::DataBar), priority: Some(1u32), stop_if_true: false, color_scale: None, data_bar: Some(CfDataBar { color_argb: "FF638EC6", show_value: true, gradient: true, negative_color_argb: None, length_pct: (10u8, 90u8) }), icon_set: None, operands: None })?;

    # chart: clustered columns for Q1/Q2 per region
    ws.add_chart(ExcelChartSpec { kind: ExcelChartKind::ColumnChart, title: "Sales by region", data_ref: CellRange::from_a1("B1:C5")?, categories_ref: Some(CellRange::from_a1("A2:A5")?), anchor_cell: CellCoord::from_a1("F2")?, series: None, grouping: Some(ChartGrouping::Clustered), series_in_rows: false, size_emu: (4572000u32, 2743200u32), x_axis: None, y_axis: Some(ChartAxisSpec { kind: AxisKind::Value, title: Some("Units"), min_max: None, major_unit: None, log_scale: false, number_format: None, delete: false, major_gridlines: true, reverse_order: false }), y2_axis: None, legend_position: Some("r"), style_id: None, combo_with: None, vary_colors: false })?;

    wb.recalculate_all_formulas().await?;                                    # ASYNC: fills cached values (D2..D6, B6..D6)
    wb.save("reports/sales.xlsx", ExcelFormat::Xlsx).await?;                  # ASYNC, atomic, fsync
    $ret Ok(());
}
```

### 10.3.2 One million rows with constant memory

```vetra
$fn:"example_stream_one_million_rows"() -> Result[void, ExcelError] {
    $var: XlsxStreamWriter w <- XlsxStreamWriter::create("reports/ledger.xlsx", true).await?;
    w.start_sheet("Q4_Transactions").await?;
    w.set_column(0u16, 0u16, 12.0f32, None, false)?;                           # column metadata BEFORE the first row
    w.set_freeze_panes(1u32, 0u16)?;
    w.append_row(&[CellValue::Text("id"), CellValue::Text("amount"), CellValue::Text("ok")]).await?;
    for i from 0 to 1000000 {
        w.append_row(&[CellValue::Number(i as float64), CellValue::Number((i % 997) as float64 * 1.25), CellValue::Bool(i % 2 == 0)]).await?;   # backpressure: awaits only when the 1 MiB buffer is full
    }
    w.finish().await?;                                                          # writes styles, rels, ZIP64 central directory, fsync
    $ret Ok(());
}
```

### 10.3.3 Streaming read with sparse rows and typed access

```vetra
$fn:"example_stream_read_sum"(str path) -> Result[float64, ExcelError] {
    $var: XlsxStreamReader r <- XlsxStreamReader::open_with(path, ExcelSecurityLimits::default(), None).await?;
    r.select_sheet("Q4_Transactions")?;
    $var: float64 total <- 0.0;
    $var: bool first <- true;
    loop {
        $var: Option[(uint32, Vec[CellValue])] row <- r.next_row_with_index().await?;
        match row {
            None => { break; }
            Some((idx, cells)) => {
                if first { first <- false; continue; }                              # header
                if cells.len() > 1usize {
                    match cells[1] { CellValue::Number(v) => { total <- total + v; }  _ => {} }
                }
            }
        }
    }
    r.close();
    $ret Ok(total);
}
```

## 10.4 Tests & benchmarks

```vetra
$test: "excel_column_coord_roundtrip" {
    assert_eq(get_column_letter(1u16)?, "A");
    assert_eq(get_column_letter(26u16)?, "Z");
    assert_eq(get_column_letter(27u16)?, "AA");
    assert_eq(get_column_letter(16384u16)?, "XFD");
    assert_eq(column_index_from_string("XFD")?, 16384u16);
    assert_eq(coordinate_to_tuple("$B$7")?, (7u32, 2u16));
    assert_eq(range_boundaries("A1:C10")?, (1u16, 1u32, 3u16, 10u32));
    assert_eq(get_column_letter(16385u16).unwrap_err(), ExcelError::ERR_EXCEL_INVALID_CELL_COORD);
}

$test: "excel_date_serials_and_1900_bug" {
    assert_eq(datetime_to_serial(&CivilDateTime::from_ymd_hms(1900, 1, 1, 0, 0, 0), false)?, 1.0);
    assert_eq(datetime_to_serial(&CivilDateTime::from_ymd_hms(1900, 2, 28, 0, 0, 0), false)?, 59.0);
    assert_eq(datetime_to_serial(&CivilDateTime::from_ymd_hms(1900, 3, 1, 0, 0, 0), false)?, 61.0);        # serial 60 is the phantom 1900-02-29
    assert_eq(datetime_to_serial(&CivilDateTime::from_ymd_hms(2024, 1, 1, 0, 0, 0), false)?, 45292.0);
    assert_eq(datetime_to_serial(&CivilDateTime::from_ymd_hms(2024, 1, 1, 0, 0, 0), true)?, 43830.0);      # 1904 system: 1462 days earlier
    assert_eq(datetime_to_serial(&CivilDateTime::from_ymd_hms(1899, 12, 31, 0, 0, 0), false).unwrap_err(), ExcelError::ERR_EXCEL_LIMIT_EXCEEDED);
    $var: CivilDateTime back <- serial_to_datetime(45292.5, false)?;
    assert_eq(back.hour(), 12u8);
}

$test: "excel_formula_parse_precedence_and_errors" {
    $var: Formula f <- Formula::parse("-2^2", None)?;
    $var: FormulaContext ctx <- FormulaContext { wb: &Workbook::create_empty(), current: CellRefSpec { sheet: None, coord: CellCoord { row: 0u32, col: 0u16 }, row_abs: false, col_abs: false }, now_serial: 45292.0, rand_seed: 1u64, excel_compat_snap: true };
    assert_eq(f.evaluate(&ctx)?, CellValue::Number(4.0));                        # unary minus binds tighter than ^
    assert_eq(Formula::parse("2^3^2", None)?.evaluate(&ctx)?, CellValue::Number(64.0));   # left associative
    assert_eq(Formula::parse("1/0", None)?.evaluate(&ctx)?, CellValue::Error(CellErrorKind::DivZero));
    assert_eq(Formula::parse("1.1-1-0.1", None)?.evaluate(&ctx)?, CellValue::Number(0.0));   # near-zero snap
    assert_eq(Formula::parse("SUM(", None).unwrap_err(), ExcelError::ERR_EXCEL_FORMULA_PARSE);
    assert_true(Formula::parse("RAND()", None)?.is_volatile());
}

$test: "excel_sheet_name_and_limits" {
    $var: Workbook wb <- Workbook::create_empty();
    wb.add_sheet("Data")?;
    assert_eq(wb.add_sheet("data").unwrap_err(), ExcelError::ERR_EXCEL_DUPLICATE_SHEET_NAME);       # case-insensitive
    assert_eq(wb.add_sheet("a/b").unwrap_err(), ExcelError::ERR_EXCEL_INVALID_SHEET_NAME);
    assert_eq(wb.add_sheet("0123456789012345678901234567890X").unwrap_err(), ExcelError::ERR_EXCEL_INVALID_SHEET_NAME);   # 32 chars
}

$test: "excel_circular_formula_detected_and_text_not_formula" {
    $var: Workbook wb <- Workbook::create_empty();
    $var: mut &Worksheet ws <- wb.add_sheet("S")?;
    ws.set_value(0u32, 0u16, CellValue::Formula("B1+1", None))?;
    ws.set_value(0u32, 1u16, CellValue::Formula("A1+1", None))?;
    assert_eq(wb.recalculate_all_formulas().await.unwrap_err(), ExcelError::ERR_EXCEL_CIRCULAR_FORMULA);
    ws.set_value(1u32, 0u16, CellValue::Text("=HYPERLINK(\"http://x\")"))?;                       # remains text: never promoted to a formula
    assert_eq(ws.cell_obj(2u32, 1u16).data_type, "s");
}

$test: "excel_stream_writer_roundtrip_and_order_violation" {
    $var: XlsxStreamWriter w <- XlsxStreamWriter::create("build/t.xlsx", true).await?;
    w.start_sheet("S").await?;
    w.append_row(&[CellValue::Text("h"), CellValue::Number(1.0)]).await?;
    assert_eq(w.write_cell(0u32, 0u16, CellValue::Number(2.0), None).await.unwrap_err(), ExcelError::ERR_EXCEL_ROW_ORDER_VIOLATION);
    assert_eq(w.set_freeze_panes(1u32, 0u16).unwrap_err(), ExcelError::ERR_EXCEL_ROW_ORDER_VIOLATION);   # metadata after rows
    w.finish().await?;
    $var: XlsxStreamReader r <- XlsxStreamReader::open("build/t.xlsx").await?;
    r.select_sheet("S")?;
    $var: Option[Vec[CellValue]] row <- r.next_row().await?;
    assert_eq(row.unwrap()[1], CellValue::Number(1.0));
}

$test: "excel_zip_slip_and_bomb_rejected" {
    assert_eq(ExcelPackage::open("testdata/zipslip.xlsx", ExcelSecurityLimits::default()).await.unwrap_err(), ExcelError::ERR_EXCEL_UNTRUSTED_INPUT_REJECTED);
    assert_eq(ExcelPackage::open("testdata/bomb.xlsx", ExcelSecurityLimits::default()).await.unwrap_err(), ExcelError::ERR_EXCEL_UNTRUSTED_INPUT_REJECTED);
}

$bench: "xlsx_stream_write_100k_rows" {
    $var: XlsxStreamWriter w <- XlsxStreamWriter::create("build/bench.xlsx", true).await?;
    w.start_sheet("Data").await?;
    for i from 0 to 100000 {
        w.append_row(&[CellValue::Number(i as float64), CellValue::Text("ok")]).await?;
    }
    w.finish().await?;
}

$bench: "excel_recalc_1m_sum_formulas" {
    $var: Workbook wb <- Workbook::create_empty();
    $var: mut &Worksheet ws <- wb.add_sheet("S")?;
    for i from 0 to 1000000 { ws.set_value(i as uint32, 0u16, CellValue::Number(i as float64))?; }
    for i from 0 to 1000 { ws.set_value(i as uint32, 1u16, CellValue::Formula(format("SUM(A1:A{})", (i + 1) * 1000), None))?; }
    $var: CalcStats st <- wb.recalculate_with_stats().await?;
}
```

- **Round-trip suite**: every feature of Sections 2-5 has a `save` -> `load_workbook` -> compare test, and a differential test against files produced by Excel/LibreOffice (opened read-only by the test harness); unknown parts must round-trip byte-identically (`ExcelPackage::replace_part` of one part leaves all other parts unchanged).
- **Fuzzing**: `Workbook::load_from_buffer`, `XlsxStreamReader::next_row`, and `Formula::parse` have structure-aware `$fuzz` targets (mutated OPC package, mutated sheet XML, mutated formula text); they must return `ERR_EXCEL_*` and never abort.
- **Conformance**: Excel's published function examples (docs for each function in Section 7.2) are vendored as `$test` vectors; LibreOffice is used as a second oracle; numeric results are compared at 15 significant digits.

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `xl_to_container` / `xl_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "excel_workbook_image", version one, kind "excel_package_image" | text, uint |

Remaining: cells and sheets as columns (tier two): the workbook model is entangled with the formula evaluator.
