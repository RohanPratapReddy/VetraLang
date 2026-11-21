# object_store: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| URI parsing, key validation, prefix and delimiter listing, multipart planning | functions | built | `obj_*` |
| get, put, delete, head, copy, ranged reads, presigned URLs | functions | stub | http client, signing |
| SDK clients (boto3, GCS, Azure, minio, fsspec backends, obstore) | classes | stub | one trait implemented per vendor |
| credentials chains, regions, retries, IAM, lifecycle, events, versioning, ACLs, encryption | functions | out-of-scope | vendor management surface |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `object_store_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Object body image | byte run plus content hash address | Tier one, `obj_image_*` |
| Object reference (bucket, key, body hash and size) | record of texts plus content hash address (domain address subtype 2); body bytes not stored | Tier two, `obj_reference_*`; store reference addresses (subtype 3) remain |
