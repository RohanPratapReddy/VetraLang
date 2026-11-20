# CONTAINER IMAGES LIBRARY ($std::systems::container_images)

- **NOTE**: One function module for the pure parts of container tooling clients. Source libraries merged: docker (Docker Engine SDK), podman (API client), kubernetes client, pyhelm and Helm wrappers, nomad clients, testcontainers, skopeo and buildah wrappers, `compose` utilities, Go and Rust container client crates. The daemon API calls (create, start, logs, exec, pull) are `std-http-client-library.md` over a Unix socket and are stubs here. Snake_case, no brand names in identifiers.

## 1. Purpose and internals
An image reference follows the distribution reference grammar: `[registry[:port]/]repository[:tag][@digest]`; the first path component is a registry host when it contains `.` or `:` or is `localhost`; otherwise the whole path is the repository and the default registry (docker.io) applies, and a single component repository gets the implicit `library/` prefix there; repository components are lower case `[a-z0-9._-]`; the default tag is `latest`; a digest is `sha256:` plus 64 hex (or `sha512:` plus 128). Kubernetes resource quantities are decimal numbers with suffix `m` (milli), decimal `k M G T P E` or binary `Ki Mi Gi Ti Pi Ei`; this port returns thousandths of the base unit.

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `docker.from_env().images.pull(ref)` argument parsing, `podman` image names, `kubernetes` `container.image`, testcontainers `DockerImage`, `skopeo copy docker://ref`, Go `reference.ParseNormalizedNamed` | `cont_image_parse(text, &ImageRef)` |
| digest checks (`ParseDigest`, OCI image spec digest rules) | `cont_digest_valid(text)` |
| `kubernetes.utils.parse_quantity`, `resource.MustParse` (`cpu: 500m`, `memory: 2Gi`) | `cont_quantity_milli(text, &milli)` |
| Engine and cluster calls: `containers.run`, `create`, `start`, `stop`, `logs`, `exec_run`, `networks`, `volumes`, `images.build`, `push`; `CoreV1Api`, `AppsV1Api`, watches, `kubeconfig` loading, `helm install`, compose files, nomad jobs, testcontainers wait strategies, OCI layout and manifest parsing, registry token auth | stubs (GAPS.md): http client over the engine socket, yaml and json modules |
## 3. Error band
`ERR_CONT_SYNTAX` 1, `ERR_CONT_DIGEST` 2, `ERR_CONT_RANGE` 3.
## 4. Design in Vetra code format
```vetra
$fn:"cont_image_parse"(&[uint8] s, &ImageRef r) -> int64;
$trait ContainerEngine { $fn:"run"(&self, &ImageRef i, &RunOptions o) -> Result[ContainerId, ContainerError]; }   # over the http client
```
## 5. Edge cases and notes
Upper case in a repository is rejected (the grammar). A tag may not be empty. A repository with two components whose first has no dot or colon is not a registry (`org/app`). Quantity suffixes `P`, `Pi`, `E`, `Ei` and exponent forms (`1e3`) are stubs; values above about 9e12 base units return `ERR_CONT_RANGE`. Digests must be checked before any content is trusted.
## 6. Test plan
`tests/stdlib/misc_modules/container_images_basic`: reference forms (single, registry, port, tag plus digest), error cases, digest validity, quantities. Later: the full grammar test vectors of the reference implementation.
