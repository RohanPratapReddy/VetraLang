# vector_index: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| flat exact index: add, remove, count, search, distance (L2, dot) | functions | built | `vec_*` |
| cosine metric, normalization | functions | stub | float rung |
| HNSW, IVF, product quantization indexes | classes | stub | |
| filtered and hybrid search, payloads, collections | functions | stub | |
| persistence, memory mapping, sharding, GPU | functions | stub | |
| service clients (chromadb, qdrant, milvus, weaviate, pinecone, lancedb, pgvector, opensearch) | classes | stub | http client |

## Value container mapping

| Stored | Domain / subtype | What remains |
| :--- | :--- | :--- |
| vectors | tensor rank two, signed 64 bit elements | float embeddings (bit patterns) not produced by this module; an empty index is refused by the tensor rules |
| ids | scalar unsigned run of 64 bits |  |
| dimension and count | scalar uint | metric is a search argument, not stored state |
