# OBJECT STORE LIBRARY ($std::file::object_store)

- **NOTE**: One function module for the key model of object stores and the abstraction layers over them. Source libraries merged: boto3, botocore, aiobotocore, s3transfer, minio, google-cloud-storage, azure-storage-blob and azure-storage-file-datalake, obstore, fsspec backends (s3fs, gcsfs, adlfs), smart-open, pyfilesystem2, aws-sdk-go-v2, the Azure and Google Go SDKs, aws-lc-rs-free Rust `object_store` style crates, Java SDK clients. Authentication, signing and HTTP transport are `std-net-library.md`, `std-crypto-library.md`; vendor SDK feature surfaces (IAM, lifecycle policies, events) are out of scope.
- **NOTE**: Snake_case, no brand names in identifiers. Pure `COMPUTE`.

## 1. Purpose and internals
Object stores are flat: a bucket maps keys to immutable blobs; "directories" exist only as shared prefixes. Listing returns keys in lexicographic order; with a delimiter it folds every key containing the delimiter after the prefix into one common prefix (S3 `ListObjectsV2` `Prefix`, `Delimiter`, `CommonPrefixes`; GCS `prefix`, `delimiter`, `prefixes`; Azure `walk_blobs`). Large objects upload in numbered parts (S3 multipart: at most 10000 parts, 5 MiB minimum except the last). URIs have the form `scheme://bucket/key`.

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `s3://`, `gs://`, `az://`, `abfs://`, `minio` URLs, `urlparse` of object URLs, `fsspec.core.split_protocol` | `obj_uri_parse(uri, &ObjectUri)` (ranges for scheme, bucket, key) |
| key naming rules (S3 1024 bytes, no control characters) | `obj_key_valid(key)` |
| `list_objects_v2(Prefix, Delimiter)`, `bucket.list_blobs(prefix, delimiter)`, `walk_blobs`, `fs.ls`, `fs.find`, `obstore.list_with_delimiter` | `obj_list(keys, prefix, delimiter, out_off, out_len, out_pre, &count)` over a sorted key text |
| multipart upload planning (`create_multipart_upload`, `TransferConfig(multipart_chunksize)`, `Blob.upload_from_file(chunk_size)`, `stage_block`) | `obj_part_count(total, part, &n)`, `obj_part_range(total, part, idx, &off, &len)` |
| `get_object`, `put_object`, `delete_object`, `head_object`, `copy_object`, `generate_presigned_url`, ranged reads, conditional requests, versioning, lifecycle, tagging, ACLs, server side encryption, event notifications, transfer managers, async clients, credential chains, region endpoints, retries | stubs (GAPS.md): need the http client, signing and credentials |
| local filesystem stores (`fsspec` local, `smart-open` files) | `std-fs-library.md` |
## 3. Error band
`ERR_OBJ_URI` 1, `ERR_OBJ_FULL` 2, `ERR_OBJ_RANGE` 3, `ERR_OBJ_KEY` 4.
## 4. Design in Vetra code format
```vetra
$trait ObjectStore { $fn:"get"(&self, str key, Range r) -> Result[Bytes, StoreError]; $fn:"put"(&self, str key, &[uint8] data) -> Result[void, StoreError];
                     $fn:"list"(&self, str prefix, Option[uint8] delimiter) -> Result[Listing, StoreError]; $fn:"delete"(&self, str key) -> Result[void, StoreError]; }
```
The built layer is the pure part (URI, listing, parts); the trait is implemented per vendor over the http client.
## 5. Edge cases and notes
Listing requires sorted input (stores guarantee it); duplicate common prefixes are suppressed by comparing with the previous entry. A key equal to the prefix is an object. An empty delimiter lists flat. Parts: the last part is shorter, a total of zero bytes is rejected. Security: never build keys from untrusted input without checking `obj_key_valid`; `..` has no meaning in a flat store but breaks local mirrors.
## 6. Test plan
`tests/stdlib/misc_modules/object_store_basic`: URI forms, key validity, listing with and without delimiter, buffer full, part ranges and limits. Later: 10000 key listings against a prefix tree model.

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `object_store_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Object body image | byte run plus content hash address | Tier one, `obj_image_*` |
| Object reference (bucket, key, body hash and size) | record of texts plus content hash address (domain address subtype 2); body bytes not stored | Tier two, `obj_reference_*`; store reference addresses (subtype 3) remain |
