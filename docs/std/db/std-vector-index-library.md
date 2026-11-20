# VECTOR INDEX LIBRARY ($std::db::vector_index)

- **NOTE**: One function module for vector similarity search. Source libraries merged: faiss-cpu and faiss-gpu (`IndexFlatL2`, `IndexFlatIP`), hnswlib, usearch, chromadb, qdrant-client, pymilvus, weaviate-client, pinecone, lancedb, pgvector, elasticsearch and opensearch-py `knn`, Rust and Go vector crates. Embedding models are `std-machine-learning-library.md` and `std-deep-learning-library.md`; remote service clients are `std-net-library.md`.
- **NOTE**: Snake_case, no brand names in identifiers. Pure `COMPUTE`. Vectors are int64 here (scale floating point embeddings first; quantized embeddings are integers anyway).

## 1. Purpose and internals
The exact index scans every vector and keeps the k best scores (faiss `IndexFlat`, pgvector exact scan); approximate indexes (HNSW graphs, IVF partitions, product quantization) trade recall for speed and are measured against it. Metrics: squared L2 distance (smaller better), inner product (larger better; stored negated so smaller is always better), cosine (inner product of normalized vectors).

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `IndexFlatL2(d)`, `hnswlib.Index(space='l2')`, `collection.query`, `vector <-> vector` | `vec_init`, `vec_search(..., VEC_L2, ...)` |
| `IndexFlatIP`, `space='ip'`, `<#>` | `vec_search(..., VEC_DOT, ...)` (score is the negated product) |
| `index.add`, `upsert`, `add_items`, `insert` | `vec_add(&index, id, vector)` |
| `remove_ids`, `delete`, `mark_deleted` | `vec_remove(&index, id)` |
| `index.ntotal`, `count` | `vec_count(&index)` |
| distance function | `vec_distance(a, b, metric)` |
| cosine metric, HNSW and IVF indexes, product and scalar quantization, filtered search (metadata predicates), hybrid sparse plus dense search, batching, persistence and memory mapping, sharding, GPU kernels, collections, namespaces, payload storage, client and server APIs | stubs (GAPS.md) |
## 3. Error band
`ERR_VEC_FULL` 1, `ERR_VEC_DIM` 2, `ERR_VEC_EMPTY` 3.
## 4. Design in Vetra code format
```vetra
$fn:"vec_search"(&FlatIndex x, &[int64] q, uint64 k, uint64 metric, &[uint64] out_ids, &[int64] out_scores, &uint64 found) -> int64;
$trait VectorIndex { $fn:"add"(&mut self, uint64 id, &[float32] v); $fn:"search"(&self, &[float32] q, uint64 k) -> $list[Hit]; }   # float rung
```
## 5. Edge cases and notes
Ties keep insertion order. `k` larger than the count returns all vectors. Squared distances overflow int64 when components exceed about 2^30: scale down. Exact search is O(n d) per query; use it for small sets and as the recall oracle.
## 6. Test plan
`tests/stdlib/misc_modules/vector_index_basic`: both metrics, ordering, k beyond count, removal, dimension errors, full index. Later: random sets against a sort based model.

## Value container mapping

The module stores its values in the unified value container (docs/conventions/unified-value-container-format.md section 15), as the storage format only.

* `vec_index_to_container` / `vec_index_from_container` (`vector_index_container` part): a `FlatIndex` as one record (schema text, dim and count uint, id run, rank two tensor count x dim of signed 64 bit elements, big endian payload); decoding needs an index of the same dimension.

| Stored | Domain / subtype | What remains |
| :--- | :--- | :--- |
| vectors | tensor rank two, signed 64 bit elements | float embeddings (bit patterns) not produced by this module; an empty index is refused by the tensor rules |
| ids | scalar unsigned run of 64 bits |  |
| dimension and count | scalar uint | metric is a search argument, not stored state |
