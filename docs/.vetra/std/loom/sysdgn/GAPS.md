# sysdesign: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in the matching folder under `tests/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3 scopes and ids | subset | scope rules, snowflake pack and unpack, UUIDv7 pack; no generator state objects, no clock |
| 4 error band | done | constants plus local not-implemented |
| 5 stack FSM | subset | transition functions without guards or actions |
| hash | subset | mix (not xxh64), jump hash, HRW, ring, Bloom; no vector verification against swarm-hash |
| components | subset | bucket, three layer limiter, p2c, WRR, queue, shard, backoff, autoscale target; no broker, cache cluster, scheduler, CDN, DNS, database, object store, observability, search, logging, proxy bodies |
| nodes | subset | 40 role numbers, domain, default port; no daemon registry strings |
| dcompute and fabric | subset | 14 message codes, L3 frame, fence, hop, replay, lease lifecycle; no codec, signing, transport |
| templates | done | `template.vtra`: Tera style engine (variables, filters, if/elif/else, for with loop variables, comments, white space control); no macros, includes, inheritance or Askama compile time path |
| .sscl pipelines | done | `pipeline.vtra`: syntax fixed by the module (the document names only the sections); compile with validation, order and levels, execute with real commands, approval and require gates, rollback |
| .shs simulations | done | `simulate.vtra`: deterministic tick simulation with latency, loss, kill, revive, partition, heal and assertions; syntax fixed by the module; no message payloads, no node behaviour beyond up and down |
| split DNS | subset | `dns.vtra`: horizon classification, DNS over TCP query and response codec (compression, A, AAAA, CNAME, MX, TXT, NS, PTR), CNAME chasing across horizons; no UDP, EDNS, DNSSEC, caching. Tested against a mock server written for the test, not a real resolver |
| CDN edge cache | subset | `cdn.vtra`: HTTP/1.1 over plain TCP, LRU byte budget, max-age, no-store, ETag and Last-Modified revalidation, stale on error, chunked bodies; no TLS, redirects, ranges, Vary. Tested against a Python origin written for the test |
| process control | subset | `process.vtra`: local supervisor with real child processes, restart policies and back off, SIGTERM then SIGKILL; the PROCESS-LAYER tables, Redis claims and Mongo mirror of the document (shared stores) are not built |
| hub-ipc | subset | `hubipc.vtra`: framed requests over a Unix socket (wire format of this module, tested against a Python mock); no memfd or SCM_RIGHTS descriptor passing |
| etcd lease | subset | `etcd.vtra`: grant, exclusive take by transaction, keepalive, revoke, read, over the JSON gateway on plain HTTP; no TLS, auth, watches. Tested only against a Python mock of the gateway (no etcd on this machine) |
| message broker | subset | `broker.vtra`: NATS core protocol client, JetStream style publish acknowledgement, queue groups, wildcard subscriptions, jump hash partitions; Kafka, TLS, auth, headers, stream management not built. Tested only against a Python mock of the NATS text protocol. `sd_mix` and `sd_jump_hash` in `hash.vtra` trapped on overflow and now wrap |
| mesh membership | subset | `mesh.vtra`: SWIM failure detector (ping, ping-req, suspicion, incarnation refutation, infection style updates) as a state machine with no I/O; tested on a simulated network; dead is final for an id; no encryption of gossip, no anti-entropy full sync |
| fabric frames | subset | `fabric.vtra`: 10 byte header plus a 29 byte section (layout chosen here), HLC, 500 ms drift and 30 s replay bounds, duplicate window, hop limit, HMAC-SHA-256 signature (tested against an independent Python HMAC); compression flags are carried, not applied; no Ed25519 |
| dcompute engine | subset | `dcengine.vtra`: all 14 messages, quorum lease mode (HRW home, majority votes, heartbeats, expiry and takeover), fencing, four way handoff, checkpoint, result, error, cancel; message layout chosen here; central and shard Raft modes refused; no CRIU or cuda-checkpoint, no fat binary execution; tested on a simulated network |
| stubs | none left | `stubs.vtra` is removed; no entry answers ERR_SD_NOT_IMPLEMENTED any more |

## Container adapters (part `container`)

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses `ERR_VALUE_CONTAINER_*`; seal or encrypt the written bytes with `seal_value` / `encrypt_value` of `secure_transport`. The 10 byte `sd_frame_write` header stays the external frame format.

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `sysdgn_frame` | `sysdgn_container_frame_encode` / `_decode` | flags (uint, at most 255), header (bytes, at most 65535), body (bytes) |
| `sysdgn_dc_message` | `sysdgn_container_dc_message_encode` / `_decode` | message code (uint, 1 to 14), lease epoch (uint), hop count (uint), timestamp in milliseconds (uint), payload (bytes) |

| Status | Notes |
| :--- | :--- |
| done | adapters and test `container_sysdgn` (round trip, wrong schema, truncation, hostile count, seal and encryption bit flips) |
| subset | the 14 dcompute messages share one envelope record; per message payload fields are the caller's bytes |
