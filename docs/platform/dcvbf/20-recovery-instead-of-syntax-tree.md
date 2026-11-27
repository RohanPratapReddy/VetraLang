# DCVBF: RECOVERY INSTEAD OF A SYNTAX TREE

- **NOTE**: Status **DESIGN**, revision 2.1 (`dcv_minor 1`). The compiler keeps no whole-program syntax tree ([`../vbf/24-replacing-the-syntax-tree.md`](../vbf/24-replacing-the-syntax-tree.md)). Everything tools need from source structure is **emitted per function, streamed next to the VBF function record, and held in DCVBF recovery sections**: tiers and encryption of [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) apply unchanged. `RAST` (kind 55) is now a **per-function subtree sequence** written as each function finishes (one tree per function in memory at a time, never the program).

## 1. Streaming Emission

| Rule | Statement |
| :--- | :--- |
| unit | after each `FREC`, the front end appends the recovery chunks of that function (`RMAP`, `RAST` subtree, `RTRV`, `RLIT`, `RSYM` rows, `RRNG` rows, `RTOK` span) keyed by the function's provisional uid, then discards them |
| encryption | each recovery chunk is a separate AEAD segment (segment index = chunk sequence), so a stream consumer can append without rewriting; canonical finish concatenates segments by tier |
| order | recovery chunks follow their `FREC`; a module-level recovery chunk (imports, residue) comes at the end |

## 2. New Sections

Ids 60 to 63 were reserved for later DCVBF minors; they are ASSIGNED here (no clash, nothing PENDING).

| Kind | Name | Tier | Content |
| :-: | :--- | :-: | :--- |
| 60 | `RSYM` | 1 | symbol and type index: rows sorted by uid (role, definition range id, type uid, use count) plus a use list (range ids) for rename and find-references; names in `RTX1` |
| 61 | `RRNG` | 1 | range index of `RAST`: sorted non-overlapping range table (start, length delta, node index) per file so a cursor offset maps to a node and uid in `O(log n)` without decoding the tree |
| 62 | `RTOK` | 2 | pre-expansion token section: the raw token stream per function (kind, length delta, spelling in `RTX2`) plus expansion records (macro uid, call-site range, expansion range, hygiene id) matching `MACX` of VBF |
| 63 | `RPAR` | 2 | partial-module recovery: error nodes (range, expected kind, found kind), skipped token range, resynchronization point, linked to `PERR` rows of VBF |

`DCVM.recovery_features` gains bits for `RSYM`, `RRNG`, `RTOK`, `RPAR`; a back-conversion reader that does not know a bit refuses only the features it needs; lowering never needs them.

# 3. Query API

Tools (editor, linter, formatter, refactoring) open a module through `dcvbf_session` (library part `query`, proposal) holding the decryption authorization of [`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md):

| Query | Answer from |
| :--- | :--- |
| `symbol_at(file, offset)` | `RRNG` to node, uid from the node |
| `type_of(uid)` and hover | `RSYM` type uid, spelling through `RNAM` and `TYPS` |
| `definition_of(uid)`, `references_of(uid)` | `RSYM` definition range and use list |
| `rename(uid, new_name)` | edits = the `RSYM` use ranges; names are rewritten in `RNAM`/`RTX1` and the source files by `RSRC` layout; `core_hash` stays unchanged because VBF has no names |
| `tokens_before_expansion(range)` | `RTOK` |
| `diagnostics(file)` | `RPAR` plus `DIAG`/`PERR` of VBF |
| `format(file)` | `RAST` plus `RTRV` through the canonical formatter |
| `inlined_frames(pc)` and variables | VBF `DBGI` (non-core, plain) |

Per-function granularity: a query decrypts and decodes only the segments of the functions it touches.

# 4. Summary Table

| Caveat | DCVBF answer |
| :--- | :--- |
| IDE, rename, hover | `RSYM`, `RRNG`, `RMAP`, `RTRV`, Section 3 |
| macros | `RTOK` pre-expansion tokens and expansion records |
| error messages | `RPAR` plus VBF `DIAG`, `PERR` |
| debugging | VBF `DBGL`, `DBGS`, `DBGI`; `RMAP` for source |
| generics | `RSYM` rows of instances point to the generic uid through the VBF `INST` provenance |

Revision 2.2: every recovery row above may be keyed by VBF inode id and navigated in `O(1)` through the inode arrays; see [`21-recovery-inode-links.md`](21-recovery-inode-links.md). Under the Unified 64-Bit (8-Byte) Word Framing (`[Classifier:8 | Header:24 | Payload/IDs:32]`), streamed `RTRV`/`RLIT`/`RSRC`/`RTX2` records carry classifier `0x81` and module/container records carry `0x84`, while bulk `INOD`/`ELNK` DAG arrays and `RTX1`/`RTX2` text runs pack into UVCF `domain 26 subtype 3` (`N = 64`) and `compressed=1`/`encrypted=1`/`sealed=1` wrappers ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)).

# 5. Revision Notes

See [`1-overview-and-goals.md`](1-overview-and-goals.md) Section 9. Cross-links: [`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) · [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) · [`17-versioning-and-compatibility.md`](17-versioning-and-compatibility.md)
