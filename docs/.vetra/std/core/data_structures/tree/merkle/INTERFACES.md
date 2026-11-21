# tree/merkle (doc section 39: MerkleTree, SparseMerkleTree, MerklePatriciaTrie)

Hashing is sha256 from `$sc::hash::digest::sha256`. Statuses use the ERR_TREE band: a proof that does not lead to the root answers ERR_TREE_SNAPSHOT_CORRUPT (the band has no MerkleProofVerificationError slot; the band is full).

## hash_tree (MerkleTree)
Leaf hash sha256(0x00 || data), node hash sha256(0x01 || left || right), an odd node of a level is promoted unchanged. Leaves are data plus an offset table (n + 1 entries); tab holds all levels (32 bytes per node).
- merkle_memory_bytes(n) -> int64; merkle_build_sha256(data, offs, n, tab) -> status; merkle_root(tab, n, out)
- merkle_generate_proof(tab, n, idx, ph, pd) -> proof length or error; pd[k] = 1 when the sibling is on the right
- merkle_verify_proof(leaf, ph, pd, plen, root) -> status; merkle_leaf_hash, merkle_node_hash, merkle_level_start, merkle_level_count, merkle_levels
- doc -> real: build_sha256 = merkle_build_sha256; root = merkle_root; generate_proof = merkle_generate_proof; verify_proof = merkle_verify_proof; memory_bytes = merkle_memory_bytes.
- build_blake3: not built (hash_alg_supported(Blake3_256) is false in the crypto package and std/core does not import it); recorded in GAPS.md.

## sparse_tree (SparseMerkleTree)
256 bit keys, sorted key table plus leaf hash table, empty leaf = 32 zero bytes, default hashes per height; proofs are the 256 sibling hashes (8192 bytes).
- smt_init, smt_update(keys, lh, st, key, value, root), smt_erase, smt_root, smt_prove, smt_verify_inclusion, smt_verify_exclusion, smt_contains
- doc -> real: new = smt_init; update = smt_update; verify_exclusion = smt_verify_exclusion (plus inclusion).

## patricia_trie (MerklePatriciaTrie)
Hex nibble branch / extension / leaf nodes in an int64 node table with nibble and value arenas, all hashed with sha256 (encoding in the file header). Not the Ethereum RLP/keccak encoding (keccak is in the crypto package, not importable from std/core).
- mpt_init, mpt_put (empty value refused, capacity checked before any change), mpt_get, mpt_state_root, mpt_count
- doc -> real: new = mpt_init; put = mpt_put; get = mpt_get; state_root = mpt_state_root.
