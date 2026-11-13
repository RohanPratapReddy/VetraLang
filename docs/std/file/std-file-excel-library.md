# EXCEL & SPREADSHEET FILES LIBRARY ($std:$file:excel)

- **NOTE**: This specification defines the complete **Spreadsheet & Excel File Handling Standard Library** (`$std:$file:excel`, `$default` scope), providing full read, write, styling, formula evaluation, and constant-memory million-row streaming support for `.xlsx`, `.xlsm`, `.xls` (BIFF8 Compound File Binary Format), `.xlsb`, and `.ods`. For `DataFrame`/`Series` spreadsheet ingestion (`read_excel`, `ExcelFile`) and export (`DataFrame.to_excel`), see [`$std::dataframe`](../db/std-dataframe-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats & Responsibilities | Python Ecosystem Parity (`openpyxl` / `xlsxwriter` / `xlrd` / `odfpy`) |
| :--- | :--- | :--- |
| **`$std:$file:excel::workbook`** | `.xlsx`, `.xlsm`, `.xls`, `.xlsb`, `.ods` `Workbook`, `Worksheet`, `Cell`, `MergedCell`, `Comment`, `DefinedName`, `PageSetup`, `AutoFilter` | `openpyxl` (`load_workbook`, `Workbook`, `Cell`, `coordinate_to_tuple`, `get_column_letter`, `column_index_from_string`) + `xlrd` / `calamine` / `odfpy` |
| **`$std:$file:excel::styles`** | `CellStyle`, `Font`, `PatternFill`, `GradientFill`, `Border`, `Side`, `Alignment`, `Protection`, `NamedStyle`, `ExcelTable`, `ConditionalFormatting`, `ExcelChart` | `openpyxl.styles`, `openpyxl.formatting.rule`, `openpyxl.worksheet.table`, `openpyxl.chart` (`BarChart`/`LineChart`/`PieChart`/`ScatterChart`) |
| **`$std:$file:excel::stream`** | Constant-memory `XlsxStreamReader` (`read_only`) & `XlsxStreamWriter` (`write_only` / `constant_memory`, `>1M` rows) | `openpyxl` `read_only`/`write_only` + `xlsxwriter` (`constant_memory`, `inlineStr`, rich strings, sparklines) |
| **`$std:$file:excel::formula`** | Formula AST parser & DAG recalc engine (`SUM`, `AVERAGE`, `IF`, `VLOOKUP`, `XLOOKUP`, `INDEX`/`MATCH`) | `$vmem.$tier0_cache` DAG evaluator |

---

# 2. `openpyxl` / `xlsxwriter` WORKBOOK, WORKSHEET, CELL OBJECTS, CHARTS & STYLES (`$std:$file:excel::workbook` & `styles`)

Full parity with Python `openpyxl` (`Workbook`, `load_workbook`, `Worksheet`, `Cell`, `MergedCell`, `Font`, `PatternFill`, `GradientFill`, `Border`, `Side`, `Alignment`, `Protection`, `NamedStyle`, `Comment`, `DefinedName`, `DataValidation`, `ColorScaleRule`, `FormulaRule`, `CellIsRule`, `Table`, `AutoFilter`, `PageSetup`, `HeaderFooter`, `BarChart`/`LineChart`/`PieChart`/`ScatterChart`, `coordinate_to_tuple`, `get_column_letter`, `column_index_from_string`) plus `xlrd` (`.xls`), `python-calamine` (`.xlsb`), and `odfpy` (`.ods`):

```vetra
$enum: ExcelFormat : uint8 { Xlsx = 0, XlsmMacro = 1, XlsBiff8 = 2, XlsbBinary = 3, OdsOpenDoc = 4 }

@error_band("E13650..E13669", discr: "external")
$enum: CellErrorKind : uint8 { DivZero = 0, Value = 1, Ref = 2, Name = 3, Num = 4, Na = 5, NullErr = 6 }

$enum: HorizontalAlign : uint8 { General = 0, Left = 1, Center = 2, Right = 3, Fill = 4, Justify = 5 }
$enum: VerticalAlign   : uint8 { Top = 0, Center = 1, Bottom = 2, Justify = 3 }
$enum: BorderStyleKind : uint8 { None = 0, Thin = 1, Medium = 2, Dashed = 3, Dotted = 4, Thick = 5, Double = 6 }
$enum: ExcelChartKind  : uint8 { BarChart = 0, LineChart = 1, PieChart = 2, ScatterChart = 3, AreaChart = 4 }

$enum: CellValue {
    Empty,
    Text(String),
    Number(float64),
    Bool(bool),
    DateTimeSerial(float64),       # Excel 1900/1904 epoch serial
    Formula(String, Option[Box[CellValue]]),
    Error(CellErrorKind)
}

$struct: CellCoord {
    $field: uint32 row;            # 0-based (0..1_048_575)
    $field: uint16 col;            # 0-based (0..16_383, A..XFD)
    $fn:"from_a1"(str a1_addr) -> Result[CellCoord, FileFormatError];
    $fn:"to_a1"(&self) -> String;
}

$struct: CellRange { $field: CellCoord start; $field: CellCoord end; }

$struct: FontSpec {
    $field: String name; $field: float32 size; $field: bool bold; $field: bool italic;
    $field: bool underline; $field: bool strike; $field: Option[String] color_argb;
}

$struct: PatternFillSpec { $field: String fill_type; $field: String start_color; $field: Option[String] end_color; }
$struct: BorderSide      { $field: BorderStyleKind style; $field: Option[String] color_argb; }
$struct: BorderSpec      { $field: BorderSide left; $field: BorderSide right; $field: BorderSide top; $field: BorderSide bottom; }
$struct: AlignmentSpec   { $field: HorizontalAlign horizontal; $field: VerticalAlign vertical; $field: bool wrap_text; $field: int16 text_rotation; }
$struct: ProtectionSpec  { $field: bool locked; $field: bool hidden; }

$struct: CellStyle {
    $field: Option[String] num_format;     # e.g. "$#,##0.00", "yyyy-mm-dd"
    $field: Option[String] font_name;
    $field: Option[float32] font_size_pt;
    $field: bool bold;
    $field: Option[uint32] fill_argb;
    $field: bool wrap_text;
    $field: Option[FontSpec] font;
    $field: Option[PatternFillSpec] fill;
    $field: Option[BorderSpec] border;
    $field: Option[AlignmentSpec] alignment;
    $field: Option[ProtectionSpec] protection;
}

$struct: NamedStyle { $field: String name; $field: CellStyle style; }
$struct: CellComment { $field: String text; $field: String author; }
$struct: DefinedName { $field: String name; $field: String attr_text; $field: Option[uint32] local_sheet_id; }

$struct: ExcelTable {
    $field: String display_name;
    $field: CellRange ref_range;
    $field: String style_name;             # e.g. "TableStyleMedium9"
    $field: bool show_first_column;
    $field: bool show_row_stripes;
}

$struct: ConditionalFormattingRule {
    $field: CellRange range;
    $field: String rule_kind;              # "color_scale", "cell_is", "formula", "data_bar"
    $field: String formula_or_op;
    $field: CellStyle dxf_style;
}

$struct: ExcelChartSpec {
    $field: ExcelChartKind kind;
    $field: String title;
    $field: CellRange data_ref;
    $field: Option[CellRange] categories_ref;
    $field: CellCoord anchor_cell;
}

$cls: ($name <- "Cell") {
    $attr: row: uint32;                    # 1-based openpyxl row
    $attr: column: uint16;                 # 1-based openpyxl column
    $attr: coordinate: String;             # e.g. "B2"
    $attr: value: CellValue;
    $attr: data_type: String;              # "s", "n", "b", "f", "e"
    $attr: number_format: String;
    $attr: comment: Option[CellComment];
    $attr: hyperlink: Option[String];
    $method: "offset"(int32 row_off, int32 col_off) -> Result[CellCoord, OutOfRange];
}

$cls: ($name <- "Worksheet") {
    $attr: sheet_name: String;
    $attr: is_1904_date_system: bool;
    $attr: max_row: uint32;
    $attr: max_column: uint16;

    $method: "cell"(uint32 r, uint16 c) -> &CellValue;
    $method: "cell_obj"(uint32 r_1based, uint16 c_1based) -> &Cell;
    $method: "set_value"(uint32 r, uint16 c, CellValue val) -> Result[void, OutOfRange];
    $method: "append"(const &[CellValue] row_values) -> Result[void, OutOfRange];
    $method: "iter_rows"(uint32 min_row, uint32 max_row, uint16 min_col, uint16 max_col, bool values_only) -> WorksheetRowIter;
    $method: "iter_cols"(uint16 min_col, uint16 max_col, uint32 min_row, uint32 max_row, bool values_only) -> WorksheetColIter;
    $method: "set_style"(CellRange range, CellStyle style) -> void;
    $method: "merge_cells"(CellRange range) -> Result[void, FileFormatError];
    $method: "unmerge_cells"(CellRange range) -> Result[void, FileFormatError];
    $method: "freeze_panes"(uint32 rows, uint16 cols) -> void;
    $method: "set_col_width"(uint16 col, float32 width_chars) -> void;
    $method: "set_row_height"(uint32 row, float32 height_pt) -> void;
    $method: "set_auto_filter"(CellRange range) -> void;
    $method: "add_table"(ExcelTable tbl) -> Result[void, FileFormatError];
    $method: "add_chart"(ExcelChartSpec chart) -> Result[void, FileFormatError];
    $method: "add_image"(str image_path, CellCoord anchor) -> Result[void, SystemError];
    $method: "add_conditional_format"(CellRange range, str rule_expr, CellStyle style) -> void;
    $method: "add_data_validation"(DataValidationRule rule) -> void;
    $method: "insert_rows"(uint32 idx, uint32 amount) -> void;
    $method: "delete_rows"(uint32 idx, uint32 amount) -> void;
    $method: "insert_cols"(uint16 idx, uint16 amount) -> void;
    $method: "delete_cols"(uint16 idx, uint16 amount) -> void;
    $method: "used_range"() -> Option[CellRange];
}

$cls: ($name <- "Workbook") {
    $static $method: "open"(str path) -> Result[Workbook, FileFormatError];
    $static $method: "load_workbook"(str path, bool read_only, bool write_only, bool data_only, bool keep_vba) -> Result[Workbook, FileFormatError];
    $static $method: "create_empty"() -> Workbook;
    $method: "active"() -> mut &Worksheet;
    $method: "sheet"(str name) -> Option[mut &Worksheet];
    $method: "add_sheet"(str name) -> Result[mut &Worksheet, FileFormatError];
    $method: "create_sheet"(str title, Option[usize] index) -> Result[mut &Worksheet, FileFormatError];
    $method: "copy_worksheet"(str source_name) -> Result[mut &Worksheet, FileFormatError];
    $method: "remove_sheet"(str name) -> Result[void, FileFormatError];
    $method: "sheet_names"() -> Vec[String];
    $method: "add_named_style"(NamedStyle style) -> void;
    $method: "add_defined_name"(DefinedName def_name) -> void;
    $method: "recalculate_all_formulas"() -> Result[void, FileFormatError];
    $method: "save"(str path, ExcelFormat fmt) -> Result[void, SystemError];
}

$fn:"coordinate_to_tuple"(str a1_coord) -> Result[(uint32, uint16), FileFormatError];
$fn:"get_column_letter"(uint16 col_idx_1based) -> Result[String, OutOfRange];
$fn:"column_index_from_string"(str col_str) -> Result[uint16, FileFormatError];
```

---

# 3. CONSTANT-MEMORY STREAMING (`xlsxwriter` / `read_only`) & FORMULA ENGINE (`$std:$file:excel::stream` & `formula`)

- Prevents OOM when exporting or ingesting 1,048,576-row spreadsheets: rows stream directly through ZIP64 deflate without allocating a dense cell DOM or giant Shared Strings Table (`SST`) when inline strings (`inlineStr`) are selected.
- Built-in Zip-Slip and XML entity-bomb guards protect `XlsxStreamReader` against crafted `.xlsx` uploads.

```vetra
$cls: ($name <- "XlsxStreamWriter") {
    $static $method: "create"(str path, bool inline_strings) -> Result[XlsxStreamWriter, SystemError];
    $method: "start_sheet"(str sheet_name) -> Result[void, IoFailure];
    $method: "add_format"(CellStyle style) -> uint32;
    $method: "append_row"(const &[CellValue] cells) -> Result[void, IoFailure];
    $method: "write_rich_string"(uint32 row, uint16 col, const &[(CellStyle, String)] fragments) -> Result[void, IoFailure];
    $method: "add_sparkline"(CellRange target_cell, str data_range, str spark_type) -> void;
    $method: "finish"() -> Result[void, SystemError];
}

$cls: ($name <- "XlsxStreamReader") {
    $static $method: "open"(str path) -> Result[XlsxStreamReader, FileFormatError];
    $method: "sheet_names"() -> Vec[String];
    $method: "select_sheet"(str sheet_name) -> Result[void, FileFormatError];
    $method: "next_row"() -> Result[Option[Vec[CellValue]], FileFormatError];
}
```

---

# 4. FORMAL STATE MACHINE: STREAMING WORKBOOK LIFECYCLE (`xlsx_streaming_workbook_fsm`)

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
```

---

# 5. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { ExcelFormat, CellErrorKind, HorizontalAlign, VerticalAlign, BorderStyleKind, ExcelChartKind, CellValue },
    $struct: { CellCoord, CellRange, FontSpec, PatternFillSpec, BorderSide, BorderSpec, AlignmentSpec, ProtectionSpec, CellStyle, NamedStyle, CellComment, DefinedName, ExcelTable, ConditionalFormattingRule, ExcelChartSpec, DataValidationRule, $state_xls_zip_opened, $state_xls_sst_built, $state_xls_sheet_writing, $state_xls_styles_written, $state_xls_central_dir },
    $obj:    { Cell, Worksheet, Workbook, XlsxStreamWriter, XlsxStreamReader },
    $fn:     { coordinate_to_tuple, get_column_letter, column_index_from_string },
    $stmac:  { xlsx_streaming_workbook_fsm }
}
```

---

# 6. PIVOT TABLES, DATA VALIDATION RULES, DAG FORMULA PIPELINE & WORKED EXAMPLE

```vetra
$struct: $state_xls_formula_dag_evaluated {
    $id: 5;
    $name: "XLSX_FORMULA_TOPOLOGICAL_DAG_RECALCULATED";
    $cells_evaluated: uint64;
}

$struct: DataValidationRule {
    $field: CellRange target_range;
    $field: String formula1_constraint;
    $field: bool show_error_alert;
}

$@Hod: "vmem_tier"($tier2_dram)
$fn: "recalculate_workbook_formula_dag_pipeline"(mut &Workbook wb) -> Result[void, FileFormatError] {
    $pl: (serial, SIME) {
        $stage: "topological_sort_cell_dependencies" {
            # Detect circular reference cycles and partition independent formula levels
        }
        $stage: "vectorized_range_reductions" {
            # Evaluate SUM/AVERAGE/XLOOKUP across contiguous column slices
        }
    }
    $ret wb.recalculate_all_formulas();
}

$fn: "entry_excel_worked_example"() -> i32 {
    $var: XlsxStreamWriter stream <- XlsxStreamWriter::create("reports/ledger.xlsx", true).unwrap();
    stream.start_sheet("Q4_Transactions").unwrap();
    stream.append_row([CellValue::Text("TX-001"), CellValue::Number(1450.75), CellValue::Bool(true)]).unwrap();
    stream.finish().unwrap();
    $ret 0;
}
```

---

# 7. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::excel`)

## 1. Error Taxonomy (`ExcelError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ExcelError` -> `@error_band("E8760..E8779")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8760..E8779")
$enum: ExcelError : u16 {
    InvalidWorkbook     = 8760,   # Corrupt OOXML ZIP, missing [Content_Types].xml, or legacy BIFF mismatch
    SheetNotFound       = 8761,   # Requested worksheet name or index does not exist
    DuplicateSheetName  = 8762,   # Sheet name already exists or exceeds 31-char Excel limit
    InvalidCellCoord    = 8763,   # Out-of-bounds row (>1,048,576) or column (>16,384 / XFD)
    CircularFormula     = 8764,   # Topological DAG detected cycle during formula recalculation
    EncryptedWorkbook   = 8765    # Password-protected OOXML Agile Encryption without password
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `Workbook` | In-memory DOM of all sheets, styles, SST, charts | `&mut self` for edits; `&self` read-only | O(cells) RAM | Use `XlsxStreamWriter` for >100k rows |
| `XlsxStreamWriter` | Constant-memory streaming ZIP64 + inline/SST writer | `&mut self`; sequential row append only | O(1) RAM, O(cells) I/O | `finish()` emits styles, rels, and ZIP64 EOCD |
| `XlsxStreamReader` | Streaming XML pull parser over sheet XML + sharedStrings | `&mut self` | O(SST) + O(row_width) RAM | Avoids loading full DOM |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| Sheet name `> 31` chars or containing `[]*?:/\` | Rejected with `DuplicateSheetName` / `InvalidWorkbook` per Excel OOXML limits |
| Excel 1900 leap-year bug (`1900-02-29`, serial `60`) | Preserved on `.xlsx` read/write round-trip for 100% Excel compatibility |
| Shared Strings Table (`SST`) deduplication | `XlsxStreamWriter(use_sst = true)` interns repeated strings in O(1) hash table |
| Formula injection (`=`, `+`, `-`, `@` in text cell) | Stored as XML `<t>` string type (not `<f>` formula) so Excel does not evaluate text as formula |
| Circular formula in `recalculate_all_formulas()` | Returns `Err(CircularFormula)` unless iterative calculation is explicitly enabled |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::excel`) | C (`libxlsxwriter`) | C++ (`OpenXLSX` / `xlnt`) | Python (`openpyxl` / `xlsxwriter`) | Rust (`calamine` / `rust_xlsxwriter`) | Java (`Apache POI`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| DOM Workbook | `Workbook`, `Worksheet` | `lxw_workbook` | `xlnt::workbook` | `openpyxl.Workbook` | `umya_spreadsheet` | `XSSFWorkbook` |
| Streaming Writer | `XlsxStreamWriter` | `workbook_new_opt(constant_memory)` | N/A | `xlsxwriter` (`constant_memory`) | `rust_xlsxwriter` | `SXSSFWorkbook` |
| Streaming Reader | `XlsxStreamReader` | N/A | N/A | `openpyxl(read_only=True)` | `calamine::Xlsx` | `XSSFReader` (SAX) |

## 5. Test & Benchmark Guidance

```vetra
$test: "excel_column_coord_roundtrip" {
    assert_eq(get_column_letter(1u32), "A");
    assert_eq(get_column_letter(16384u32), "XFD");
    assert_eq(column_index_from_string("XFD")?, 16384u32);
}

$bench: "xlsx_stream_write_100k_rows" {
    $var: XlsxStreamWriter w <- XlsxStreamWriter::create("build/bench.xlsx", true)?;
    w.start_sheet("Data")?;
    for i from 0 to 100000 {
        w.append_row([CellValue::Number(i as f64), CellValue::Text("ok")])?;
    }
    w.finish()?;
}
```
