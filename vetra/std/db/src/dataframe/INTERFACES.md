# dataframe module: interfaces and conventions

Facade `vpi.vtra`, parts `errors frame ops group join floatcol` (floatcol needs `$lang: 6`; units that import the package build at level nine, see tests/stdlib/db/build_unit.sh). Import `$import: $sd::dataframe;` (compile with `--root sd=<vetra>/std/db/src`); it imports `db_core` for the text sink. All cells live in a caller `DfStore`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Series`, `DataFrame`, Arrow columns | `DfFrame` of `DfCol` descriptors over one `DfStore` (int64 slots, validity bytes, text bytes) | generics, floats |
| `DataFrameError` | constants `ERR_DF_*` (8540 .. 8559); the lazy query error is `ERR_DF_LAZY_PIPELINE` | enums |
| `NA`, dtypes | validity byte; `DF_INT`, `DF_STR`, `DF_BOOL` | nullable extension dtypes |
| copy on write | operations copy kept cells into the store; sources are never modified | refcounted buffers |
| `groupby().agg`, `merge` | `df_group` (one key, `name:column` list), `df_join` (inner, left; one key) | named aggregations, many keys |

Integer arithmetic only: mean is the floor of sum over count, division is floor division.
