# object_store: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| URI parsing, key validation, prefix and delimiter listing, multipart planning | functions | built | `obj_*` |
| get, put, delete, head, copy, ranged reads, presigned URLs | functions | stub | http client, signing |
| SDK clients (boto3, GCS, Azure, minio, fsspec backends, obstore) | classes | stub | one trait implemented per vendor |
| credentials chains, regions, retries, IAM, lifecycle, events, versioning, ACLs, encryption | functions | out-of-scope | vendor management surface |
