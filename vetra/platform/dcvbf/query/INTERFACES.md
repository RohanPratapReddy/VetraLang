# dcvbf_query: interfaces and conventions

Facade `../query/vpi.vtra` (import `$dcv::query`), part lookup; level one; docs/platform/dcvbf/20 section 3. One session per process: `dcv_q_load` decodes RSYM, RRNG, RTOK, RPAR (an empty slice is an empty table); queries are symbol_at, node_at, type_of, definition_of, references_of, rename_edits, tokens_in, expansions_at, diagnostics, check_perr, check_macx. Range ids index the flattened RRNG rows.
