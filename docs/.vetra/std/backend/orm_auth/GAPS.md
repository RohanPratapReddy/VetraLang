# backend_orm_auth: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 architecture, tiers | blocked | needs tier decorators |
| 2 models, lookups | subset | lookup catalogue, IN chunking, save/delete SQL; no field catalogue, date/JSON/array lookups |
| 3 QuerySet, transactions, signals | subset | filter/get/all SQL builders, nested atomic blocks with savepoints, retry rule, signal table, database router; no lazy iterators or async |
| 4 migrations | subset | step ordering, apply with checksum verification, lock; no AST diffing |
| 5.1 password hashing | subset | salted iterated hash with verify (constant time); memory hard KDF parameters follow the crypto library |
| 5.2 JWT, JWKS | done | HS256/EdDSA/RS-family sign and verify per RFC 7515 and 7519 test vectors, claims, JWKS lookup; the HTTP fetch is the caller's |
| 5.3 OAuth2, OIDC | subset | authorization URL with state and PKCE, callback check, token request body, ID token verification; the network exchange is the caller's |
| 5.4 refresh rotation | subset | reuse check |
| 6.1 sessions, CSRF | done | signed cookies, expiry, idle limit, CSRF tokens, throttle |
| 6.2 TOTP, HOTP | done | RFC 4226 and 6238 vectors, replay rule, recovery codes |
| 6.3 WebAuthn | subset | CBOR authenticator data, client data check, counter rule for registration and assertion |
| 6.4 RBAC, ABAC | subset | role closure, wildcard permission match, policy evaluation, admin registry |

## Container adapters (part `container`)

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `session_record` | `backend_orm_auth_container_session_record_encode` / `_decode` | session (text), user (text), issued (uint), expires (uint), claims (bytes) |

| Status | Notes |
| :--- | :--- |
| done | adapters and tests `container_orm_auth` (round trip, wrong schema, truncation, hostile count, seal and encryption bit flips) |
