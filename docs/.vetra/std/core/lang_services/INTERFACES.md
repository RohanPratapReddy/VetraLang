# lang_services: interface conventions

Facade `../lang_services.vtra`, parts in this folder; level 1. Status convention: value or 0 on success, the negated `LangServicesError` code on failure. `Iterator[...]` becomes a state record plus a `next` call (`TokState`, `tokenize_next`); the word lists are `keyword_at(i)`; `Result` is `int64` plus out parameter. Codes E14740..E14748 are taken here pending registry confirmation. Keyword lists hold bare words without the sigil.

Wave 1d parts: `stream_readers` (readers and `opcode_name`), `pickle_stream` (`PickleOp`, `lang_pickle_next`, `lang_pickle_op_name`, `lang_pickle_op_proto`, `lang_pickle_dis`), `token_streams` (`LangTok`, `lang_generate_tokens`, `lang_untokenize`, `lang_detect_encoding`, `lang_open_source`, `tab_check_file`, `pretty_flags`). The stub registry `lang_stub` and `stack_effect` were removed.
