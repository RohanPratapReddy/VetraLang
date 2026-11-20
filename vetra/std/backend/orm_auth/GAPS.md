# backend_orm_auth: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 architecture, tiers | blocked | needs tier decorators |
| 2 $@Model fields, Meta, lookups | subset | lookup catalogue (17 plain lookups) and IN chunking; no models, no field catalogue, date/JSON/array lookups not built |
| 3 QuerySet, transactions, signals | blocked | needs generics, closures, async; stubs |
| 4 migrations and safety FSM | blocked | needs AST types and $stmac; stubs |
| 5.1 password hashing | blocked | policy length check only; hashing needs hash_kdf wiring |
| 5.2 JWT, JWKS | subset | time-claim check; signing blocked (floats not needed; needs base64url, JSON, crypto wiring) |
| 5.3 OAuth2, OIDC | blocked | network; stubs |
| 5.4 refresh rotation | subset | reuse check only |
| 6.1 sessions, CSRF | blocked | stub |
| 6.2 TOTP, HOTP | subset | dynamic truncation, counter, replay rule; HMAC and base32 not wired; recovery codes blocked |
| 6.3 WebAuthn | blocked | stub |
| 6.4 RBAC, ABAC | subset | wildcard permission match |

## Container adapters (part `container`)

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `session_record` | `backend_orm_auth_container_session_record_encode` / `_decode` | session (text), user (text), issued (uint), expires (uint), claims (bytes) |

| Status | Notes |
| :--- | :--- |
| done | adapters and tests `container_orm_auth` (round trip, wrong schema, truncation, hostile count, seal and encryption bit flips) |
| subset | the record shapes are defined by this part from the documented concepts (the module has no record types of its own yet); compression and key lookup are the caller's |
