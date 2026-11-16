# import_system: interface conventions

Facade `../import_system.vtra`, parts in this folder; level 1. Status convention: value or 0 on success, the negated code of `ImportErrorKind` on failure (the enum is named `ImportErrorKind` because `ImportError` is the doc band name). `Result[str, ImportError]` becomes `int64` plus a `&str` out parameter whose text lives in a static buffer until the next call of the same part. Codes E14760..E14770 are taken here pending registry confirmation. The bytecode cache path is `<dir>/vbc_cache/<stem>.vbc`, to be confirmed with the VBC owner.
