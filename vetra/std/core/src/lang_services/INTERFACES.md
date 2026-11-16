# lang_services: interface conventions

Facade `../lang_services.vtra`, parts in this folder; level 1. Status convention: value or 0 on success, the negated `LangServicesError` code on failure. `Iterator[...]` becomes a state record plus a `next` call (`TokState`, `tokenize_next`); the word lists are `keyword_at(i)`; `Result` is `int64` plus out parameter. Codes E14740..E14748 are taken here pending registry confirmation. Keyword lists hold bare words without the sigil.
