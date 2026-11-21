# csv_tsv module: interfaces and conventions

Facade `../csv_tsv.vtra`, parts `dialect`, `reader`, `writer` in this folder. Import `$import: $sf::csv_tsv;` (compile with `--root sf=<vetra>/std/file`). Nothing allocates and nothing calls the operating system: every buffer is the caller's.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, CsvError]` | status `int64` (0 success, 1 end of input, else the band number 8620 .. 8639) and out parameters | payload enums and generics |
| `CsvDialect` with `str` fields and enums | record of `uint64` (delimiter, quote, escape, flags as 0/1) | enums in records |
| row iterator yielding `$list[str]` | `csv_next` fills a scratch buffer and an end offset table; `csv_field` slices it | lists and iterators |
| classes (`CsvReader`, `CsvWriter`) | records `CsvReader`, `CsvWriter` and functions `csv_*` | classes |

Functions: `csv_dialect_csv/tsv/check`, `csv_sniff`, `csv_reader_init`, `csv_next`, `csv_field`, `csv_writer_init`, `csv_write_field`, `csv_write_end`, `csv_writer_len`. Errors: `ERR_CSV_*` constants of the registered band (`dialect.vtra`).

Part `typed` added (`$lang: 9`): typed cells, formula neutralization, column fold with a closure.

Part `csv_tsv_container` (`$lang: 1`): `csv_to_container`, `csv_from_container`, `csv_table_to_container`, `csv_table_from_container`. Signatures are in the header of the part file.
