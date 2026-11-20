# DCVBF: RECOVERY LINKED TO INODES

- **NOTE**: Status **DESIGN**, revision **2.2** (`dcv_minor 1` unchanged; needs VBF `2.2`). The full syntax view (source tree, trivia, tokens, ranges, symbols) hangs off the VBF **inode ids** of [`../vbf/26-inode-linked-structure.md`](../vbf/26-inode-linked-structure.md) instead of forming a separate tree. Navigation is the same `O(1)` array navigation. Tier, encryption and authorization rules of [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) and [`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md) apply unchanged. Sizes are **ESTIMATE**.

## 1. New Section

The DCVBF band 48 to 63 is exhausted, so the new section takes kind **64** `RLNK` (non-core, tier 1, encrypted) as **PENDING CONVENTION (R10-DCV-13)** for the number; a reader treats 64 as `RLNK` once the convention lands and skips it as reserved (`OPTIONAL`) before. `DCVM.recovery_features` gains one bit for `RLNK`.

| Row group | Key | Content |
| :--- | :--- | :--- |
| syntax anchor | VBF inode id | the `RAST` node index of the construct that produced the inode (zero if none), source file id of `RSRC`, range id of `RRNG` |
| node parent | `RAST` node index | the inode owning the node (the **nearest inode ancestor**), so every syntax node maps to an inode in `O(1)` |
| trivia and tokens | inode id | first and last `RTRV` row, first and last `RTOK` token of the construct (delta `ULEB`, two per inode) |
| name | inode id | `RNAM` row (`O(1)`, the row is positional when names are dense) |
| symbol | inode id | `RSYM` row index (role, definition range, use-list head); the use list equals the VBF def-use row of the inode |

Syntax nodes that are **not** entities (expressions, statements, punctuation) stay in the `RAST` subtree of their function exactly as in [`20-recovery-instead-of-syntax-tree.md`](20-recovery-instead-of-syntax-tree.md); the **owning inode** and the node range of that subtree are in `RLNK`, so the syntax tree of a function is the contiguous node range `[first_node, last_node)` of one inode, not a pointer tree.

## 2. Navigation

| Query | Answer | Cost |
| :--- | :--- | :-: |
| `syntax_of(inode)` | `RAST` node range | `O(1)` |
| `inode_at(file, offset)` | `RRNG` to node, node parent to inode | `O(log n)` |
| `parent_syntax(node)` and siblings | `RAST` preorder with `subtree_end` per node, same rules as `INOD` | `O(1)` |
| `trivia_of(inode)`, `tokens_of(inode)` | row range of `RLNK` | `O(1)` |
| `children_of(inode)`, `ancestors`, `subtree` | VBF inode API (no decryption needed) | `O(k)`, `O(1)` |
| `references_of(inode)`, `rename(inode, name)` | `RSYM` through `RLNK`, VBF def-use rows | `O(k)` |

Only the segments of the functions touched are decrypted (per-function granularity of file 20).

## 3. Streaming, Merge, Verifier

| Topic | Rule |
| :--- | :--- |
| emission | after each `FREC` and its `INOD` chunk, the function's `RLNK` rows are appended as one AEAD segment keyed by the same provisional inode ids; fix-ups follow the VBF fix-up rows |
| merge | `RLNK` keys and inode references are remapped through the VBF id remap table; `RAST` node indexes are rebased by the node count of the left side; no existing row is rewritten |
| canonical finish | keys become canonical inode ids, rows sorted ascending by key |
| verifier (check 18 `recovery`) | rules `VR-01` every key is an inode id in range and of a kind that may carry recovery data; `VR-02` node parent targets are ancestors-or-self in the inode tree and node ranges nest inside the owning function range; `VR-03` row ranges inside `RTRV`, `RTOK`, `RNAM`, `RSYM` and no overlap between sibling inodes; `VR-04` keys strictly ascending in canonical form; `VR-05` anchors agree with `DIAG` and `PERR` rows; failures are `ERR_DCV_MANIFEST_INVALID` (structure) or `ERR_DCV_SOURCE_INVALID` (rows), both with cause `ERR_INTERP_BYTECODE_VERIFY`; no new code (band `E7680..E7699` is full) |
| hash and seal | `RLNK` is non-core, tier 1, in `full_hash` and in the plaintext hash of its segment; stripping recovery removes it with the other recovery sections and leaves `INOD` untouched ([`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md)) |

# Cross-Links

[`20-recovery-instead-of-syntax-tree.md`](20-recovery-instead-of-syntax-tree.md) · [`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) · [`../vbf/26-inode-linked-structure.md`](../vbf/26-inode-linked-structure.md)
