# html_entities: interfaces

Facade `vpi.vtra`; import `$import: $sc::html_entities;`. Level 1, no allocation, static table of the 252 HTML 4 entities.

* Statuses: 0 ok, 1 `ERR_HTML_ENTITY_UNKNOWN`, 2 `ERR_HTML_ENTITY_FULL`.
* `table`: `html_entity_count`, `html_entity_codepoint`, `html_entity_name`, `html_entity_name_at`, `html_entity_unescape_one`.
