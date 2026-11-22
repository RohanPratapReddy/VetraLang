# backend_fullstack: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with a reference implementation.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 app router segments, resolution | done | segment grammar, route table, priority, params, hostile paths (tests `fullstack/router`); no filesystem scan |
| 2.1 route handler methods, pages directory | done | method tables, HEAD/OPTIONS/405, pages mapping |
| 2.2 metadata head | subset | HTML head rendering with escaping and checks; merge of layouts and sitemap/robots/manifest generators not built |
| 2.3 i18n | subset | Accept-Language negotiation (q values, language fallback); cookie, domain and path detection and dictionaries not built |
| 3.1 RSC Flight rows, Suspense holes | subset | row encoder (J, I, E, H, HL, T, B), hole table, out of order resolution, timeout digest; component trees and the lazy `$id` reference graph not built |
| 3.2 server actions | subset | HMAC-SHA-256 action ids (checked against openssl), Origin/Host check, dispatch order; AES-GCM closure encryption, multipart parsing beyond the id field, idempotency store not built |
| 4.1 caches | subset | tagged route/data cache with stale-while-revalidate and eviction; persistent backend, xxh3-128 keys (FNV-1a is used), singleflight not built |
| 4.2 ISR/PPR machine | done | bfs_isr_next |
| 4.3 revalidation, static export | subset | tag and path revalidation, export file paths and refusal rules; the site build loop needs the renderer and filesystem |
| 5.1 middleware | subset | pattern matching with excludes, rule decisions, open redirect and dot segment refusal; the micro routine CPU budget needs the runtime (a segment count budget is used) |
| 5.2 assets | subset | width allow list, pixel limit, format negotiation, content addressed key; decoding, resizing, font subsetting, blur placeholders need image codecs |
| 7 streaming SSR | subset | chunked body with shell, holes and failure fallbacks |

Language blockers are recorded in `docs/std/language-feature-requests.md`.
