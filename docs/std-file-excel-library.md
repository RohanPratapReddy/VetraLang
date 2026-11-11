# EXCEL & SPREADSHEET FILES LIBRARY ($std:$file:excel)

- **NOTE**: This specification defines the complete **Spreadsheet & Excel File Handling Standard Library** (`$std:$file:excel`, `$default` scope), providing full read, write, styling, formula evaluation, and constant-memory million-row streaming support for `.xlsx`, `.xlsm`, `.xls` (BIFF8 Compound File Binary Format), `.xlsb`, and `.ods`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats & Responsibilities | `$vmem` Tier Affinity |
| :--- | :--- | :--- |
| **`$std:$file:excel::workbook`** | `.xlsx`, `.xlsm`, `.xls`, `.xlsb`, `.ods` unified `Workbook`, `Worksheet`, `CellRef` (`A1`, `(r, c)`) | `$vmem.$tier2_dram` |
| **`$std:$file:excel::styles`** | `CellStyle`, fonts, fills, borders, `NumFmt` codes, column widths, merged ranges, frozen panes | `.rodata` / `$tier2_dram` |
| **`$std:$file:excel::stream`** | Constant-memory `XlsxStreamReader` (SAX XML over ZIP64) & `XlsxStreamWriter` (`>1M` rows) | `$vmem.$tier0_cache` / Disk |
| **`$std:$file:excel::formula`** | Formula AST parser & recalc engine (`SUM`, `AVERAGE`, `IF`, `VLOOKUP`, `XLOOKUP`, `INDEX`/`MATCH`) | `$vmem.$tier0_cache` |

---

# 2. WORKBOOK, WORKSHEET, CELL VALUES & STYLES (`$std:$file:excel::workbook` & `styles`)

```vetra
$enum: ExcelFormat : uint8 { Xlsx = 0, XlsmMacro = 1, XlsBiff8 = 2, XlsbBinary = 3, OdsOpenDoc = 4 }

$enum: CellErrorKind : uint8 { DivZero = 0, Value = 1, Ref = 2, Name = 3, Num = 4, Na = 5, NullErr = 6 }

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

$struct: CellStyle {
    $field: Option[String] num_format;     # e.g. "$#,##0.00", "yyyy-mm-dd"
    $field: Option[String] font_name;
    $field: Option[float32] font_size_pt;
    $field: bool bold;
    $field: Option[uint32] fill_argb;
    $field: bool wrap_text;
}

$cls: ($name <- "Worksheet") {
    $attr: sheet_name: String;
    $attr: is_1904_date_system: bool;

    $method: "cell"(uint32 r, uint16 c) -> &CellValue;
    $method: "set_value"(uint32 r, uint16 c, CellValue val) -> Result[void, OutOfRange];
    $method: "set_style"(CellRange range, CellStyle style) -> void;
    $method: "merge_cells"(CellRange range) -> Result[void, FileFormatError];
    $method: "freeze_panes"(uint32 rows, uint16 cols) -> void;
    $method: "set_col_width"(uint16 col, float32 width_chars) -> void;
    $method: "add_conditional_format"(CellRange range, str rule_expr, CellStyle style) -> void;
    $method: "used_range"() -> Option[CellRange];
}

$cls: ($name <- "Workbook") {
    $static $method: "open"(str path) -> Result[Workbook, FileFormatError];
    $static $method: "create_empty"() -> Workbook;
    $method: "sheet"(str name) -> Option[mut &Worksheet];
    $method: "add_sheet"(str name) -> Result[mut &Worksheet, FileFormatError];
    $method: "sheet_names"() -> Vec[String];
    $method: "recalculate_all_formulas"() -> Result[void, FileFormatError];
    $method: "save"(str path, ExcelFormat fmt) -> Result[void, SystemError];
}
```

---

# 3. CONSTANT-MEMORY STREAMING & FORMULA ENGINE (`$std:$file:excel::stream` & `formula`)

- Prevents OOM when exporting or ingesting 1,048,576-row spreadsheets: rows stream directly through ZIP64 deflate without allocating a dense cell DOM or giant Shared Strings Table (`SST`) when inline strings (`inlineStr`) are selected.
- Built-in Zip-Slip and XML entity-bomb guards protect `XlsxStreamReader` against crafted `.xlsx` uploads.

```vetra
$cls: ($name <- "XlsxStreamWriter") {
    $static $method: "create"(str path, bool inline_strings) -> Result[XlsxStreamWriter, SystemError];
    $method: "start_sheet"(str sheet_name) -> Result[void, IoFailure];
    $method: "append_row"(const &[CellValue] cells) -> Result[void, IoFailure];
    $method: "finish"() -> Result[void, SystemError];
}

$cls: ($name <- "XlsxStreamReader") {
    $static $method: "open"(str path) -> Result[XlsxStreamReader, FileFormatError];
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
    $enum:   { ExcelFormat, CellErrorKind, CellValue },
    $struct: { CellCoord, CellRange, CellStyle, $state_xls_zip_opened, $state_xls_sst_built, $state_xls_sheet_writing, $state_xls_styles_written, $state_xls_central_dir },
    $obj:    { Worksheet, Workbook, XlsxStreamWriter, XlsxStreamReader },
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
