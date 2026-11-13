# UNIVERSAL MULTI-LANE IPC & WIRE PROTOCOL LIBRARY ($lib::sys::ipc)

- **NOTE**: This specification defines the complete Universal Multi-Lane IPC & Wire Protocol Library (`$lib::sys::ipc`). It provides kernel-level authenticated Unix domain sockets (`SO_PEERCRED` / `pidfd`), descriptor passing (`SCM_RIGHTS`), cross-language lane brokers, binary framing with CRC32-C, request/response correlation with deadlines and cancellation, credit-based flow control, shared-memory ring lanes (`memfd` + `eventfd`), and Ed25519 capability tickets.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model, round 2)**: Vetra is Hyper-Async. Every operation that waits on a peer, a socket, a ring doorbell or a handler is **`ASYNC`** (`$handle[Result[T, SysIpcError]]`, completion through `$intr`/`$intr_cycle`; sockets are non-blocking and driven by the reactor, never `read`-blocking an OS thread). Pure byte transformations (`encode_*`, `decode_*`, CRC, ticket canonicalisation, signature verification, `getsockopt(SO_PEERCRED)`) are **`COMPUTE`**. The library has **no `SYNC-GATE`**; ring publication uses release/acquire atomics only, and the one synchronous kernel-assisted check (constant-time Ed25519 verification) is pure computation.
- **NOTE (receivers)**: `&self` / `&mut self` receivers follow the dominant sibling spelling (owner receiver decision pending, `R2-A3-09`). Former `Result[T, string]` spellings are now `Result[T, SysIpcError]`.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::ipc`, package `"lib.sys.ipc"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.ipc" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: OS-level pipes/sockets/signals underneath: [`std-process-library.md`](../../std/systems/std-process-library.md); network transports for cross-host RPC: [`$std::net`](../../std/net/std-net-library.md); Ed25519/BLAKE3/CRC primitives: [`std-crypto-library.md`](../../std/crypto/std-crypto-library.md), [`std-crypto-hash-kdf-library.md`](../../std/crypto/std-crypto-hash-kdf-library.md); daemon control sockets that sit on lanes: [`std-daemon-library.md`](../../std/systems/std-daemon-library.md); queue/stream semantics for fan-out: [`lib-sys-mq-streaming-library.md`](lib-sys-mq-streaming-library.md); sandboxed peers: [`lib-sys-proc-sandbox-library.md`](lib-sys-proc-sandbox-library.md); audit of denied peers: [`lib-sys-observability-security-library.md`](lib-sys-observability-security-library.md).

---

## Table of contents

1. Architecture & sub-namespace layout
2. Wire framing & codec (`wire`)
3. Kernel authentication & capability tickets (`auth`)
4. Multi-lane IPC broker & routing proxy (`lanes`, `proxy`)
5. Transports: UDS, SEQPACKET, shared-memory rings, named pipes
6. Flow control, deadlines, cancellation & ordering
7. Descriptor (fd) passing
8. Formal state machine: IPC frame exchange (`$stmac`)
9. Export declarations (`$export`)
10. Practical ingestion & usage examples
11. Typed error model & edge cases
12. Thread-safety, ownership, execution class & complexity summary
13. Equivalent features in other languages / systems (migration table)
14. Performance & platform notes
15. Testing & benchmark guidance
16. Addendum export declarations (`$export`)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::ipc` coordinates zero-copy cross-process and cross-language communication:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::sys::ipc::lanes`** | Multi-lane architecture (Daemon, Backend, Worker, and Broker lanes), socket lifecycle, lane directories and permissions | `$vmem.$tier2_dram` |
| **`$lib::sys::ipc::wire`** | Binary frame encoding/decoding, CRC32-C verification, framing protocols, fragmentation, stream multiplexing | `$vmem.$tier0_cache` (scratch) / `$vmem.$tier2_dram` (buffers) |
| **`$lib::sys::ipc::auth`** | Kernel peer credential checks (`SO_PEERCRED`, `pidfd`), Ed25519 capability tickets, revocation | Host Kernel Sockets |
| **`$lib::sys::ipc::proxy`** | Local loopback and UDS routing proxies with backpressure management | `$vmem.$tier2_dram` |
| **`$lib::sys::ipc::shm`** | Shared-memory SPSC/MPSC rings (`memfd_create` + sealing), `eventfd` doorbells, zero-copy payload leases | `$vmem.$tier2_dram` (shared mapping) |

---

# 2. WIRE FRAMING & CODEC ($lib::sys::ipc::wire)

All messages exchanged across IPC channels use invariant binary framing.

```vetra
$struct: FrameHeader {
    u16 magic_bytes;            # 0x5349 ("SI" for System IPC)
    u16 protocol_version;       # 0x0100 (v1.0); 0x0101 = v1.1 with FrameExt
    u32 payload_length;
    u32 sequence_number;
    u32 crc32c_checksum;
}

$struct: FrameExt {             # present iff protocol_version >= 0x0101 (8 bytes, directly after FrameHeader)
    u8  frame_type;             # FrameType ordinal
    u8  flags;                  # FrameFlags bit set
    u16 stream_id;              # multiplexed logical stream (0 = connection control)
    u32 deadline_ms;            # relative deadline for requests; 0 = none
}

$enum: FrameType : u8 {
    Request = 1,
    Response = 2,
    Event = 3,           # one-way notification, no response
    Cancel = 4,          # cancels stream_id's outstanding request
    Ping = 5,
    Pong = 6,
    Credit = 7,          # flow-control grant (payload: u32 bytes, u32 frames)
    Reset = 8,           # abort stream; payload = u32 reason
    Goaway = 9           # graceful drain: no new streams
}

$const: u8 FRAME_FLAG_MORE      <- 0x01;   # more fragments follow for this logical message
$const: u8 FRAME_FLAG_FDS       <- 0x02;   # ancillary SCM_RIGHTS descriptors accompany this frame
$const: u8 FRAME_FLAG_COMPRESSED <- 0x04;  # payload is lz4-block compressed
$const: u8 FRAME_FLAG_TICKET    <- 0x08;   # payload is prefixed by a CapabilityTicket (request)

$struct: ControlRequest {
    string operation;
    string target_group;
    $dict<string, string>: headers;
    $buf[u8]: payload;
}

$struct: ControlResponse {
    i32 status_code;
    string status_message;
    $buf[u8]: payload;
}

$class: "WireCodec" {
    $fn:"encode_frame"(ControlRequest request, &mut $buf[u8] out_buffer) -> u64;                       # COMPUTE: appends header(+ext)+body, returns bytes written
    $fn:"decode_frame"(&$buf[u8] in_buffer) -> Result[ControlRequest, SysIpcError];                    # COMPUTE
    $fn:"encode_response"(ControlResponse response, &mut $buf[u8] out_buffer) -> u64;                  # COMPUTE
    $fn:"decode_response"(&$buf[u8] in_buffer) -> Result[ControlResponse, SysIpcError];                # COMPUTE
    $fn:"encode_ext"(FrameType ty, u8 flags, u16 stream_id, u32 deadline_ms, &$buf[u8] body, &mut $buf[u8] out_buffer) -> u64; # COMPUTE: v1.1 frames
    $fn:"peek_header"(&$buf[u8] in_buffer) -> Result[FrameHeader, SysIpcError];                        # COMPUTE: needs 16 bytes; validates magic/version/length only (no CRC, no allocation)
    $fn:"crc32c"(&$buf[u8] bytes, u32 seed) -> u32;                                                    # COMPUTE: hardware CRC32C when present, slice-by-8 fallback
}
```

## 2.1 Layout and rules

| Offset | Size | Field | Rule |
| :-: | :-: | :--- | :--- |
| 0 | 2 | `magic_bytes` | `0x5349`, little-endian on the wire; mismatch -> `ERR_SYS_IPC_INVALID_MAGIC` and the **connection is closed** (resync inside a stream is unsound) |
| 2 | 2 | `protocol_version` | major in the high byte, minor in the low byte; peers negotiate `min(a, b)` via a `Ping` handshake, a different **major** -> `ERR_SYS_IPC_PROTOCOL_MISMATCH(peer_version)` |
| 4 | 4 | `payload_length` | bytes after the header+ext; must be `<= max_frame_bytes` (default `16 MiB`, configurable `1 KiB .. 1 GiB`) before any allocation |
| 8 | 4 | `sequence_number` | per-direction monotonic `u32`, wraps; request/response are correlated by the **same** sequence number |
| 12 | 4 | `crc32c_checksum` | CRC32-C (Castagnoli, polynomial `0x1EDC6F41`, reflected, init `0xFFFFFFFF`, xor-out `0xFFFFFFFF`) over bytes `[0..12)` of the header, the 8-byte ext (v1.1) and the payload, with this field excluded |

- All integers are **little-endian**; strings are `u16` length-prefixed UTF-8 (max 65535 B) in the body encoding of `ControlRequest` (`operation`, `target_group`, then `u16` header count with `u16`-prefixed key/value pairs, then the raw payload tail).
- **Fragmentation**: a logical message larger than `fragment_bytes` (default `256 KiB`) is sent as frames with `FRAME_FLAG_MORE` set on all but the last; fragments of one stream are contiguous per `stream_id` (other streams may interleave), reassembly is bounded by `max_message_bytes` (default `64 MiB`).
- **Compression**: `FRAME_FLAG_COMPRESSED` payloads are LZ4 *block* format with a 4-byte decompressed-size prefix capped by `max_frame_bytes` (zip-bomb guard); never applied to payloads `< 512 B`.
- **Validation order** (all before allocating the payload): length of buffer >= 16 -> magic -> version -> `payload_length <= max` -> buffer holds `16 + ext + payload_length` bytes -> CRC32-C. Constant-memory rejection of malformed input is mandatory.
- The 16-byte header is intentionally a single cache-line prefix; `peek_header` therefore costs one 16-byte load and lets a reactor size its read buffer exactly.

---

# 3. KERNEL AUTHENTICATION & CAPABILITY TICKETS ($lib::sys::ipc::auth)

Guarantees mutual process authentication and scoped operational grants.

```vetra
$struct: PeerCredentials {
    u32 pid;
    u32 uid;
    u32 gid;
}

$struct: PeerIdentity {              # richer result of get_peer_identity
    PeerCredentials creds;
    Option[i32] pidfd;               # SO_PEERPIDFD (Linux >= 6.5): race-free process handle, immune to PID reuse
    Option[string] security_label;   # SO_PEERSEC (SELinux/AppArmor label)
    $list<u32> supplementary_gids;   # read from /proc/<pid>/status via the pidfd when permitted
}

$struct: CapabilityTicket {
    string ticket_id;
    string granted_to_instance;
    $list<string>: permitted_operations;
    u64 expires_at_timestamp;
    $arr[u8, 64]: cryptographic_signature;
}

$struct: TicketClaims {              # canonical, signed view of a ticket
    string ticket_id;
    string granted_to_instance;      # instance name or "uid:<n>"; bound to the peer at verify time
    $list<string> permitted_operations;   # exact names or trailing-"*" prefixes, e.g. "task.*"
    u64 not_before_timestamp;
    u64 expires_at_timestamp;
    u64 nonce;                       # replay window key
    u32 key_id;                      # selects the issuer public key (rotation)
    u32 uses_remaining;              # 0 = unlimited
}

$class: "PeerCredentialValidator" {
    $fn:"get_peer_credentials"(i32 socket_fd) -> Result[PeerCredentials, SysIpcError];                 # COMPUTE: one getsockopt
    $fn:"get_peer_identity"(i32 socket_fd) -> Result[PeerIdentity, SysIpcError];                       # COMPUTE: adds pidfd / label when the kernel supports them
    $fn:"verify_ticket"(CapabilityTicket ticket, string requested_op) -> bool;                        # COMPUTE: legacy boolean form
    $fn:"verify_ticket_for_peer"(&CapabilityTicket ticket, string requested_op, &PeerIdentity peer) -> Result[TicketClaims, SysIpcError]; # COMPUTE: full policy, Section 3.1
    $fn:"revoke_ticket"(string ticket_id, u64 until_timestamp) -> void;                               # COMPUTE: inserts into the revocation Bloom + exact set
}

$class: "TicketIssuer" {
    $fn:"new"(&$arr[u8, 32] ed25519_seed, u32 key_id) -> TicketIssuer;                                 # COMPUTE: seed lives in $tier1 secure memory, zeroized on drop
    $fn:"issue"(TicketClaims claims) -> CapabilityTicket;                                              # COMPUTE: signs canonical bytes
    $fn:"public_key"(&self) -> $arr[u8, 32];                                                           # COMPUTE
}
```

## 3.1 Ticket verification policy (in order, all constant-time where secret-dependent)

1. **Signature**: Ed25519 over the canonical encoding `"VETRA-IPC-TICKET-v1" || key_id || claims` (domain separation) with the issuer key selected by `key_id`; failure -> `ERR_SYS_IPC_TICKET_SIGNATURE_INVALID`. Ed25519 verification runs over public data in constant time; the *reason* a ticket failed is recorded only in the audit log and is never revealed to the peer (signature, time, revocation, binding and operation failures all return the same wire status `403`).
2. **Time**: `not_before <= now < expires_at` using a monotonic-anchored wall clock with `clock_skew_ms` (default `5000`) -> `ERR_SYS_IPC_TICKET_EXPIRED`.
3. **Revocation**: `ticket_id` not in the revocation set -> `ERR_SYS_IPC_TICKET_REVOKED`.
4. **Binding**: `granted_to_instance` matches the **authenticated peer** (`uid:<n>` or the instance name registered for the peer's `pidfd`/cgroup); a ticket is not a bearer token for another uid -> `ERR_SYS_IPC_PEER_CRED_DENIED(uid)`.
5. **Operation**: `requested_op` is covered by `permitted_operations` (exact or `prefix.*`) -> else `ERR_SYS_IPC_TICKET_OPERATION_DENIED(op)`.
6. **Replay**: `(key_id, nonce)` is checked against a per-issuer window (`4096` entries, 5 min) when `uses_remaining` is bounded; a used-up ticket is `ERR_SYS_IPC_TICKET_REVOKED`.

- Signature size is fixed at 64 B; `CapabilityTicket.cryptographic_signature` is the raw Ed25519 `R || S`. Public keys are distributed out of band (lane directory `0600` file) or by [`$std::crypto`](../../std/crypto/std-crypto-library.md) key store.
- `SO_PEERCRED` values are captured **at `connect()` time** by the kernel and are therefore unforgeable by the peer but may be stale if the peer later drops/raises privileges or `exec`s; with `SO_PEERPIDFD` the library additionally re-reads the process's start time through the `pidfd`, so a recycled PID is detected (`ERR_SYS_IPC_PEER_GONE`).

---

# 4. MULTI-LANE IPC BROKER & ROUTING PROXY ($lib::sys::ipc::lanes & $lib::sys::ipc::proxy)

```vetra
$enum: LaneRole { Daemon, Backend, Worker, Broker }

$enum: SocketKind { Stream, SeqPacket, Datagram }

$struct: LaneConfig {
    string name;                       # "workers"
    LaneRole role;
    SocketKind kind;                   # default SeqPacket: message boundaries + reliable + ordered
    u32 mode;                          # socket file mode, default 0o660
    Option[u32] owner_uid;             # chown after bind
    Option[u32] owner_gid;
    bool abstract_namespace;           # Linux "\0name": no filesystem entry, no permission bits (peer checks mandatory)
    u32 listen_backlog;                # default 128
    u32 max_frame_bytes;               # default 16 MiB
    u32 max_inflight_requests;         # per connection, default 256
    bool require_ticket;               # reject any request lacking a verified CapabilityTicket
    $list<u32> allowed_uids;           # empty = same-uid only
}

$class: "MultiLaneIpcBroker" {
    $field: string socket_directory;

    $fn:"new"(string socket_directory) -> MultiLaneIpcBroker;                                                       # COMPUTE: directory created 0o750 if absent
    $fn:"bind_lane"(string lane_name) -> $handle[Result[void, SysIpcError]];                                       # ASYNC: legacy default lane (SeqPacket, 0o660)
    $fn:"bind_lane_with"(LaneConfig cfg) -> $handle[Result[void, SysIpcError]];                                    # ASYNC: stale-socket check (connect probe; ECONNREFUSED -> unlink -> bind), fchmod before listen
    $fn:"send_request"(string target_lane, ControlRequest request) -> $handle[Result[ControlResponse, SysIpcError]]; # ASYNC: connect-on-demand, pooled connection, honours deadline
    $fn:"send_request_with"(string target_lane, ControlRequest request, u32 deadline_ms, Option[CapabilityTicket] ticket) -> $handle[Result[ControlResponse, SysIpcError]]; # ASYNC
    $fn:"send_event"(string target_lane, ControlRequest event) -> $handle[Result[void, SysIpcError]];              # ASYNC: FrameType.Event, completes when queued to the kernel
    $fn:"register_handler"(string operation, fn(ControlRequest) -> ControlResponse handler) -> void;               # COMPUTE: handler runs as a $micro_routine per request
    $fn:"register_async_handler"(string operation, fn(ControlRequest) -> $handle[ControlResponse] handler) -> void; # COMPUTE: handler may await further IPC
    $fn:"unbind_lane"(string lane_name) -> $handle[Result[void, SysIpcError]];                                     # ASYNC: sends Goaway, drains in-flight, unlinks the socket file
    $fn:"lane_stats"(string lane_name) -> Option[LaneStats];                                                       # COMPUTE
}

$struct: LaneStats {
    u64 frames_in;
    u64 frames_out;
    u64 bytes_in;
    u64 bytes_out;
    u64 crc_errors;
    u64 auth_denied;
    u64 backpressure_events;
    u32 connections;
    u32 inflight;
}

$struct: IpcProxyRoute {
    string ingress_uds_path;
    string target_loopback_addr;
    u32 max_inflight_frames;
    u32 high_watermark_bytes;
}

$class: "IpcRoutingProxy" {
    $field: $list<IpcProxyRoute>: routes;

    $fn:"new"() -> IpcRoutingProxy;                                                                  # COMPUTE
    $fn:"add_route"(IpcProxyRoute route) -> Result[void, SysIpcError];                                # COMPUTE: ERR_SYS_IPC_INVALID_CONFIG on duplicate ingress path or watermark < one max frame
    $fn:"forward_with_backpressure"(ControlRequest req) -> $handle[Result[ControlResponse, SysIpcError]]; # ASYNC
}
```

- **Lane roles** set defaults only: `Daemon` lanes require tickets and same-uid peers; `Worker` lanes accept `allowed_uids` of the worker pool; `Broker` lanes forward and never interpret `operation`; `Backend` lanes are the HTTP-side callers. The role never bypasses auth.
- **Socket hygiene**: the lane directory must be owned by the process uid with mode `0o750` and not be world-writable or on a `noexec`-agnostic tmpfs shared across users (checked: `ERR_SYS_IPC_INVALID_CONFIG`). The socket file is created with `umask(0o177)` then `fchmod(cfg.mode)` before `listen`, avoiding a window where it is more permissive than intended.
- **Stale sockets**: `bind` on an existing path first attempts a non-blocking `connect`; success -> `ERR_SYS_IPC_SOCKET_PATH_IN_USE(path)`, `ECONNREFUSED` -> unlink and rebind (race-safe with `flock` on `<path>.lock`).
- Handler panics are contained: the request gets status `500` with `status_message = "handler panicked"`; the broker and other requests continue.

---

# 5. TRANSPORTS: UDS, SEQPACKET, SHARED-MEMORY RINGS, NAMED PIPES

| Transport | Boundaries | Ordering | Throughput (1 core, 64 KiB msgs) | Use |
| :--- | :-: | :-: | :--- | :--- |
| `AF_UNIX` `SOCK_SEQPACKET` | yes | yes | ~ 2-4 GB/s | default control lane (one `recv` = one frame, no reassembly state) |
| `AF_UNIX` `SOCK_STREAM` | no (length-prefix by `FrameHeader`) | yes | ~ 3-6 GB/s | bulk transfer, proxying through TCP |
| `AF_UNIX` `SOCK_DGRAM` | yes | per-socket | ~ 1-2 GB/s | fire-and-forget events (loss possible when receiver queue full) |
| Shared-memory ring (`shm`) | yes | yes (SPSC) | > 10 GB/s, sub-microsecond | data-plane lanes, tensor/media hand-off |
| Windows named pipe (message mode) | yes | yes | ~ 1-2 GB/s | Windows lane transport |
| Loopback TCP (via `IpcRoutingProxy`) | no | yes | ~ 1-3 GB/s | cross-namespace bridge only |

## 5.1 Shared-memory ring lane (`$lib::sys::ipc::shm`)

```vetra
$struct: ShmRingConfig {
    string name;                       # memfd name, visible in /proc/<pid>/fd as "memfd:name"
    u64 capacity_bytes;                # power of two, 64 KiB .. 1 GiB
    bool multi_producer;               # false = SPSC (wait-free), true = MPSC (one CAS per claim)
    bool huge_pages;                   # MAP_HUGETLB / MFD_HUGETLB when available
    u32 slot_align;                    # record alignment, default 64
}

$struct: ShmLease {                    # zero-copy view into the ring; must be committed or aborted
    u64 offset;
    u64 length;
    u32 generation;
}

$class: "ShmRing" {
    $fn:"create"(ShmRingConfig cfg) -> Result[ShmRing, SysIpcError];                                  # COMPUTE: memfd_create(MFD_CLOEXEC|MFD_ALLOW_SEALING), ftruncate, F_SEAL_SHRINK|F_SEAL_GROW, mmap
    $fn:"attach"(i32 memfd) -> Result[ShmRing, SysIpcError];                                          # COMPUTE: verifies seals (ERR_SYS_IPC_SHM_SEAL_FAILED if the peer could still shrink the mapping -> SIGBUS risk)
    $fn:"claim"(&mut self, u32 length) -> Option[ShmLease];                                           # COMPUTE: producer; None when full (never blocks)
    $fn:"commit"(&mut self, ShmLease lease, &FrameHeader header) -> void;                             # COMPUTE: release-store of the record length publishes it
    $fn:"abort"(&mut self, ShmLease lease) -> void;                                                   # COMPUTE: record becomes a skip marker
    $fn:"peek"(&self) -> Option[$buf[u8]];                                                            # COMPUTE: consumer; borrowed view valid until release
    $fn:"release"(&mut self) -> void;                                                                 # COMPUTE: advances tail
    $fn:"wait_readable"(&self, u32 timeout_ms) -> $handle[Result[void, SysIpcError]];                 # ASYNC: eventfd doorbell via the reactor; no spinning beyond the 2 us adaptive spin
    $fn:"fd"(&self) -> i32;                                                                           # COMPUTE: send the memfd to a peer with SCM_RIGHTS (Section 7)
}
```

- **Layout**: a 4 KiB header page (`head`, `tail`, `generation`, `flags`, each on its own 64-byte line to prevent false sharing) followed by the data area; records are `[len:u32 | frame header | payload | pad to slot_align]`, a record length with the top bit set marks a *skip/wrap* marker.
- **Memory ordering**: producer writes payload, then a *release* store of `len`; consumer *acquire*-loads `len`. On ARM64 this is `STLR`/`LDAR`; on x86-64 plain stores/loads suffice (TSO) with a compiler barrier. Doorbell suppression: the producer only writes the eventfd when `flags.consumer_waiting` is set (one syscall per wakeup, not per message).
- **Safety**: sealing (`F_SEAL_SHRINK|GROW|SEAL`) prevents a malicious peer from truncating the memfd to fault the other side; all offsets read from shared memory are bounds-checked against `capacity_bytes` before use; payload CRC32-C is verified *after* copying out when the lane is `untrusted` (TOCTOU: a peer can mutate bytes in place), while `trusted` lanes may verify in place.

---

# 6. FLOW CONTROL, DEADLINES, CANCELLATION & ORDERING

- **Credits**: each side advertises `initial_window = 1 MiB` bytes and `256` frames; a sender may not exceed the peer's granted window. The receiver returns `FrameType.Credit` as it consumes (grant when `consumed >= window / 2`). A sender with no credit parks only the awaiting routine (async), never the thread. `max_inflight_frames` in `IpcProxyRoute` is the proxy-level equivalent.
- **Deadlines**: `deadline_ms` is relative at send and re-based at each hop (`remaining = deadline - elapsed_in_hop`); on expiry the sender's handle completes with `ERR_SYS_IPC_DEADLINE_EXCEEDED` and a `Cancel` frame is sent so the handler's `$micro_routine` is cancelled at its next suspension point.
- **Cancellation**: dropping the `$handle` returned by `send_request*` sends `Cancel(stream_id)`; the peer must reply with `Response` (status `499`) *or* no frame; the client treats either as final. A late `Response` for a cancelled stream is discarded.
- **Ordering**: frames on one `(connection, stream_id)` are delivered in order; responses across streams may complete out of order (correlated by `sequence_number`). Event frames are ordered relative to requests on the same stream.
- **Backpressure** (proxy): when `inflight >= max_inflight_frames` or queued bytes exceed `high_watermark_bytes`, the proxy stops reading from the ingress socket (the kernel receive buffer then throttles the sender). Resume at `low = high / 2` (hysteresis); exceeding hard limit with unreadable peers -> `ERR_SYS_IPC_BACKPRESSURE_FULL`.
- **Keepalive**: `Ping` every `idle_ping_ms` (default `15000`); two missed `Pong` -> connection reset and pending requests fail with `ERR_SYS_IPC_PEER_GONE`.
- **Idempotency**: the library never retries a request implicitly; `send_request_with` callers that retry must use a stable `ticket_id`-scoped `nonce` header (`x-idem`) so handlers can deduplicate.

---

# 7. DESCRIPTOR (fd) PASSING

- A frame with `FRAME_FLAG_FDS` carries up to `16` descriptors (hard kernel limit `SCM_MAX_FD = 253`) in an `SCM_RIGHTS` control message sent in the **same** `sendmsg` as its first payload byte; the receiver uses `recvmsg(MSG_CMSG_CLOEXEC)` so received fds never leak across `exec`.
- Receiving side policy (`LaneConfig.require_ticket` or `accept_fds = false` default): if a peer sends fds on a lane that does not accept them, the frame is rejected, all received fds are closed immediately, and `ERR_SYS_IPC_FD_PASSING_REJECTED` is returned (also protects against fd-exhaustion DoS: a per-connection `max_fds_inflight` of `64`).
- The sender keeps ownership until the `sendmsg` returns; the kernel duplicates into the peer. Passing a `memfd` is the supported way to share large buffers (Section 5.1) and `pidfd`s identify processes without PID races.
- `SCM_CREDENTIALS` is *not* used for identity (it is spoofable by privileged senders and redundant with `SO_PEERCRED`); on macOS/BSD the transport falls back to `LOCAL_PEERCRED` / `getpeereid`.

---

# 8. FORMAL STATE MACHINE: IPC FRAME EXCHANGE ($stmac)

The lifecycle of an authenticated message exchange across IPC sockets is modeled by **`ipc_frame_exchange_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_ipc_idle {
    $id: 0;
    $name: "IPC_IDLE";
    $desc: "Channel open; waiting for incoming frame transmission";
}

$struct: $state_ipc_framing {
    $id: 1;
    $name: "IPC_FRAMING";
    $desc: "Reading binary frame header; verifying CRC32-C checksum";
}

$struct: $state_ipc_peercred_authenticating {
    $id: 2;
    $name: "PEERCRED_AUTHENTICATING";
    $desc: "Validating OS kernel socket credentials and capability ticket";
}

$struct: $state_ipc_dispatching {
    $id: 3;
    $name: "DISPATCHING_OPERATION";
    $desc: "Routing control request to target lane handler; executing operation";
}

$struct: $state_ipc_fault {
    $id: 4;
    $name: "IPC_FAULT";
    $desc: "Corrupted frame, checksum mismatch, or unauthorized access";
}

$struct: $state_ipc_backpressure_throttled {
    $id: 5;
    $name: "BACKPRESSURE_THROTTLED";
    $desc: "Target lane ring buffer full; proxy holding ingress frames";
}

# State machine declaration
$stmac: ($name <- "ipc_frame_exchange_fsm"; $model <- "multi-lane-ipc") {
    $current_state: &$state_ipc_idle;

    $transition: ($from <- &$state_ipc_idle, $to <- &$state_ipc_framing, $guard <- (bytes_available == true)) {
        $current_state <- &$state_ipc_framing;
    }

    $transition: ($from <- &$state_ipc_framing, $to <- &$state_ipc_peercred_authenticating, $guard <- (checksum_valid == true)) {
        $current_state <- &$state_ipc_peercred_authenticating;
    }

    $transition: ($from <- &$state_ipc_framing, $to <- &$state_ipc_fault, $guard <- (checksum_invalid == true)) {
        $current_state <- &$state_ipc_fault;
    }

    $transition: ($from <- &$state_ipc_peercred_authenticating, $to <- &$state_ipc_dispatching, $guard <- (auth_passed == true)) {
        $current_state <- &$state_ipc_dispatching;
    }

    $transition: ($from <- &$state_ipc_peercred_authenticating, $to <- &$state_ipc_fault, $guard <- (auth_failed == true)) {
        $current_state <- &$state_ipc_fault;
    }

    $transition: ($from <- &$state_ipc_dispatching, $to <- &$state_ipc_backpressure_throttled, $guard <- (lane_saturated == true)) {
        $current_state <- &$state_ipc_backpressure_throttled;
    }

    $transition: ($from <- &$state_ipc_backpressure_throttled, $to <- &$state_ipc_dispatching, $guard <- (lane_drained == true)) {
        $current_state <- &$state_ipc_dispatching;
    }

    $transition: ($from <- &$state_ipc_dispatching, $to <- &$state_ipc_idle, $guard <- (response_sent == true)) {
        $current_state <- &$state_ipc_idle;
    }
}
```

- The FSM instance is per **connection**; per-request concurrency (`max_inflight_requests`) is tracked by stream tables, not by additional FSM states.
- `$state_ipc_fault` is terminal for the connection: the socket is closed after an `ERR_SYS_IPC_*` status frame is flushed (best effort), and the audit hook receives `(peer, error, last_header)`; a faulted lane connection never returns to `idle`.
- Authentication runs once per connection for peer credentials (cached) and once per **request** for tickets (tickets are per-operation grants).

---

# 9. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        WireCodec,
        PeerCredentialValidator,
        TicketIssuer,
        MultiLaneIpcBroker,
        IpcRoutingProxy,
        ShmRing
    };
    $struct: {
        FrameHeader,
        FrameExt,
        ControlRequest,
        ControlResponse,
        PeerCredentials,
        PeerIdentity,
        CapabilityTicket,
        TicketClaims,
        LaneConfig,
        LaneStats,
        ShmRingConfig,
        ShmLease,
        IpcProxyRoute,
        $state_ipc_idle,
        $state_ipc_framing,
        $state_ipc_peercred_authenticating,
        $state_ipc_dispatching,
        $state_ipc_fault,
        $state_ipc_backpressure_throttled
    };
    $enum: {
        FrameType,
        LaneRole,
        SocketKind
    };
    $stmac: {
        ipc_frame_exchange_fsm
    }
}
```

---

# 10. PRACTICAL INGESTION & USAGE EXAMPLES

## 10.1 Zero-Copy Local IPC Request
```vetra
at $env:$path::$installed <- "lib.sys.ipc" get { "MultiLaneIpcBroker", "ControlRequest", "ControlResponse", "SysIpcError" }

$async $fn:"invoke_worker_task"() -> Result[$void, SysIpcError] {
    $var: MultiLaneIpcBroker broker <- MultiLaneIpcBroker.new("/run/system/hub");

    $var: ControlRequest req <- ControlRequest(
        operation: "task.execute",
        target_group: "workers",
        headers: { "Priority": "High" },
        payload: $buf[u8].new(0)
    );

    $var: Result[ControlResponse, SysIpcError] res <- await broker.send_request("workers", req);   # ASYNC
    $match (res) {
        Ok(reply) -> { $std::io::println("Worker response: {reply.status_code}"); },
        Err(err)  -> { $std::io::println("IPC error: {sys_ipc_error_message(err)}"); }
    }
    $ret Ok($void);
}
```

## 10.2 Authenticated daemon lane with tickets, deadline and async handler
```vetra
at $env:$path::$installed <- "lib.sys.ipc" get {
    "MultiLaneIpcBroker", "LaneConfig", "LaneRole", "SocketKind", "TicketIssuer", "TicketClaims",
    "CapabilityTicket", "ControlRequest", "ControlResponse", "SysIpcError"
}

$async $fn:"run_control_plane"(&$arr[u8, 32] issuer_seed) -> Result[$void, SysIpcError] {
    $var: MultiLaneIpcBroker hub <- MultiLaneIpcBroker.new("/run/vetra/hub");
    await hub.bind_lane_with(LaneConfig(
        name: "control", role: LaneRole.Daemon, kind: SocketKind.SeqPacket, mode: 0o660,
        owner_uid: None, owner_gid: None, abstract_namespace: false, listen_backlog: 128,
        max_frame_bytes: 4194304, max_inflight_requests: 64, require_ticket: true, allowed_uids: [0, 990]
    ))?;

    hub.register_async_handler("cluster.drain", ($fn(ControlRequest r) -> $handle[ControlResponse] {
        $ret drain_node_async(r);       # may itself await further IPC; cancelled via the Cancel frame
    }));

    $var: TicketIssuer issuer <- TicketIssuer.new(issuer_seed, 1);
    $var: CapabilityTicket t <- issuer.issue(TicketClaims(
        ticket_id: "t-2026-11-0001", granted_to_instance: "uid:990", permitted_operations: ["cluster.*"],
        not_before_timestamp: now_secs(), expires_at_timestamp: now_secs() + 300, nonce: 0xA11CE,
        key_id: 1, uses_remaining: 0
    ));

    $var: ControlResponse resp <- await hub.send_request_with(
        "control",
        ControlRequest(operation: "cluster.drain", target_group: "nodes", headers: {}, payload: $buf[u8].new(0)),
        2000, Some(t)
    )?;                                                           # ASYNC with 2 s deadline
    $std::io::println("drain status {resp.status_code}");
    $ret Ok($void);
}
```

## 10.3 Shared-memory data lane (producer side)
```vetra
$fn:"publish_frame"(&mut ShmRing ring, &$buf[u8] body, &FrameHeader hdr) -> bool {
    $match (ring.claim(body.len() as u32)) {
        Some(lease) -> {
            copy_into_lease(&mut ring, &lease, body);             # direct write into the mapped ring, no intermediate buffer
            ring.commit(lease, hdr);                              # release-store publishes the record
            $ret true;
        },
        None -> { $ret false; }                                   # ring full: caller applies backpressure
    }
}
```

---

# 11. TYPED ERROR MODEL & EDGE CASES (`$lib::sys::ipc`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SysIpcError` -> `@error_band("E10720..E10739")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is full (20 of 20).

```vetra
@error_band("E10720..E10739")
$enum: SysIpcError : uint16 {
    ERR_SYS_IPC_INVALID_MAGIC,                 # 10720: FrameHeader.magic_bytes != 0x5349 (legacy ErrInvalidMagic)
    ERR_SYS_IPC_PROTOCOL_MISMATCH(u16),        # 10721: peer protocol major differs (legacy ErrProtocolMismatch)
    ERR_SYS_IPC_CHECKSUM_MISMATCH,             # 10722: CRC32-C verification failed (legacy ErrChecksumMismatch)
    ERR_SYS_IPC_FRAME_TOO_LARGE(u32),          # 10723: payload_length > max_frame_bytes (legacy ErrFrameTooLarge)
    ERR_SYS_IPC_PEER_CRED_DENIED(u32),         # 10724: unauthorized UID (legacy ErrPeerCredDenied)
    ERR_SYS_IPC_TICKET_EXPIRED,                # 10725: outside [not_before, expires_at) (legacy ErrTicketExpired)
    ERR_SYS_IPC_TICKET_SIGNATURE_INVALID,      # 10726: Ed25519 verification failed (legacy ErrTicketSignatureInvalid)
    ERR_SYS_IPC_BACKPRESSURE_FULL,             # 10727: IpcProxyRoute exceeded max_inflight_frames (legacy ErrBackpressureFull)
    ERR_SYS_IPC_LANE_NOT_BOUND(string),        # 10728: no listener for the lane (legacy ErrLaneNotBound)
    ERR_SYS_IPC_TICKET_REVOKED,                # 10729: ticket_id revoked or uses exhausted
    ERR_SYS_IPC_TICKET_OPERATION_DENIED(string), # 10730: operation not permitted by ticket
    ERR_SYS_IPC_SOCKET_PATH_IN_USE(string),    # 10731: live listener already on the path
    ERR_SYS_IPC_FD_PASSING_REJECTED,           # 10732: fds sent on a lane that forbids them / exceed limits
    ERR_SYS_IPC_DEADLINE_EXCEEDED,             # 10733: request deadline expired
    ERR_SYS_IPC_STREAM_RESET(u16),             # 10734: peer reset the stream (reason code)
    ERR_SYS_IPC_SHM_SEAL_FAILED,               # 10735: memfd not sealed against shrink/grow
    ERR_SYS_IPC_PEER_GONE,                     # 10736: peer exited, PID recycled, keepalive lost
    ERR_SYS_IPC_NOT_SUPPORTED,                 # 10737: transport/feature unavailable on this OS
    ERR_SYS_IPC_INVALID_CONFIG(string),        # 10738: bad LaneConfig / ring size / route
    ERR_SYS_IPC_CANCELLED                      # 10739: handle dropped
}

$fn:"sys_ipc_error_message"(SysIpcError err) -> string;
$fn:"sys_ipc_error_status"(SysIpcError err) -> i32;       # wire status: auth family 403, DEADLINE 504, FRAME_TOO_LARGE 413, others 400/500
```

**Edge cases**:
- `WireCodec.decode_frame` validates `magic_bytes == 0x5349`, `protocol_version == 0x0100`, `payload_length <= max_frame_bytes`, and hardware-accelerated `CRC32-C` *before* allocating payload buffers, preventing memory-exhaustion DoS from malformed frames.
- `PeerCredentialValidator.verify_ticket` checks `expires_at_timestamp > now` and verifies the 64-byte Ed25519 signature in constant time before checking `permitted_operations`.
- `IpcRoutingProxy.forward_with_backpressure` transitions `ipc_frame_exchange_fsm` to `$state_ipc_backpressure_throttled` when `inflight >= max_inflight_frames`, applying socket read pause until drained.
- A `FrameHeader` with `payload_length == 0` is legal (`Ping`/`Pong`/`Cancel`); the CRC covers the header bytes only.
- `sequence_number` wrap-around is benign (correlation uses `(stream_id, sequence_number)` and at most `max_inflight_requests` are live), but a duplicate in-flight sequence on one stream resets the stream (`ERR_SYS_IPC_STREAM_RESET(1)`).
- On `SOCK_DGRAM` lanes a frame larger than the socket send buffer returns `ERR_SYS_IPC_FRAME_TOO_LARGE` instead of silently truncating (`MSG_TRUNC` is always checked on receive).
- Abstract-namespace sockets have **no filesystem permissions**; the library therefore refuses `abstract_namespace = true` unless `allowed_uids` is non-empty or `require_ticket` is set.
- `SIGPIPE` is never raised (`MSG_NOSIGNAL` on every send); a closed peer surfaces as `ERR_SYS_IPC_PEER_GONE`.

---

# 12. THREAD-SAFETY, OWNERSHIP, EXECUTION CLASS & COMPLEXITY SUMMARY

| Type | Send | Sync | Exec class | Ownership | Time Complexity |
| :--- | :-: | :-: | :-: | :--- | :--- |
| `WireCodec` | yes | yes (stateless) | COMPUTE | Writes into caller `$buf[u8]` | `O(N)` CRC32-C (`N` payload bytes) |
| `PeerCredentialValidator` | yes | yes | COMPUTE | Stateless OS socket opt + Ed25519 verify | `O(1)` `SO_PEERCRED` + Ed25519 |
| `TicketIssuer` | yes | yes | COMPUTE | Owns the signing key in secure memory (zeroized on drop) | `O(1)` sign |
| `MultiLaneIpcBroker` | yes | yes (lane map + UDS pool) | ASYNC | Owns bound lane sockets | `O(1)` lane dispatch |
| `IpcRoutingProxy` | yes | yes | ASYNC | Owns route table & watermark atomics | `O(R)` route match |
| `ShmRing` | yes (handle) | SPSC: one producer + one consumer; MPSC: many producers | COMPUTE / ASYNC wait | Owns the mapping; peers hold their own mapping of the same memfd | `O(1)` claim/commit/peek (wait-free SPSC) |

---

# 13. EQUIVALENT FEATURES IN OTHER LANGUAGES / SYSTEMS (MIGRATION TABLE)

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Binary framing + CRC32-C | custom / Cap'n Proto / FlatBuffers | `struct` + `zlib`/`crc32c` | `bytes` + `crc32c` / `tokio-util` `LengthDelimitedCodec` | Netty `LengthFieldBasedFrameDecoder` | `WireCodec`, `FrameHeader` |
| Kernel `SO_PEERCRED` / pidfd | `getsockopt(SO_PEERCRED)`, `pidfd_open` | `socket.getsockopt` | `nix::sys::socket::sockopt::PeerCredentials`, `rustix` | `UnixDomainSocketAddress` (no creds) / JNA | `PeerCredentialValidator` |
| FD passing | `sendmsg`+`SCM_RIGHTS` | `socket.send_fds` / `recv_fds` (3.9+) | `sendfd`, `nix::cmsg_space` | none (JNI) | Section 7 |
| Multi-lane UDS broker | D-Bus / `libuv` / gRPC over UDS | `asyncio` UDS | `tokio::net::UnixListener` | Netty Epoll / `UnixDomainSocketAddress` (16+) | `MultiLaneIpcBroker` |
| Shared-memory ring | `memfd_create`, Boost.Interprocess, `iceoryx` | `multiprocessing.shared_memory` | `shared_memory`, `ipc-channel` | `MappedByteBuffer` | `ShmRing` |
| Capability tokens | macaroons, Biscuit, `libcap` | `pymacaroons` | `biscuit-auth` | Nimbus JOSE | `CapabilityTicket`, `TicketIssuer` |
| RPC with deadlines/cancel | gRPC C++ | `grpcio` | `tonic` | gRPC-Java | `send_request_with`, `Cancel` frame |
| Windows peer identity | `GetNamedPipeClientProcessId`, `ImpersonateNamedPipeClient` | `pywin32` | `windows-sys` | JNA | Section 14 platform notes |

Not provided: D-Bus wire compatibility (use a `DBusBridge` package on top of `WireCodec`), Android Binder, SysV IPC (`msgget`/`shmget`/`semget` — superseded by `memfd`/`eventfd`/UDS), POSIX message queues (`mq_open`; priority queues are in [`lib-sys-mq-streaming-library.md`](lib-sys-mq-streaming-library.md)), and gRPC/Protobuf codecs (see [`$std::backend::api`](../../std/backend/std-backend-api-library.md)).

---

# 14. PERFORMANCE & PLATFORM NOTES

- **Hardware CRC32-C**: `WireCodec` uses x86 SSE4.2 `CRC32` (3 independent streams + `PCLMULQDQ` combine for `> 20 GiB/s`) and ARMv8 `CRC32CX`, making frame integrity verification virtually free; software fallback is slice-by-8 (~ 2 GiB/s).
- **Platforms**: `SO_PEERCRED` maps to `getsockopt(SO_PEERCRED)` on Linux (plus `SO_PEERPIDFD` on >= 6.5), `getpeereid()` / `LOCAL_PEERCRED` on macOS/BSD, and `GetNamedPipeClientProcessId` + token query on Windows. Shared-memory rings use `memfd_create` on Linux, `shm_open` + `unlink` on BSD/macOS, and `CreateFileMapping` on Windows.
- **Syscall budget**: one `recvmsg` per frame on SEQPACKET; batching via `io_uring` multishot receive (ASYNC) amortises to < 0.3 syscalls/frame at 64 B payloads; `sendmmsg`-style batching for datagram lanes.
- **Buffering**: per-connection 64 KiB receive buffer in `$vmem.$tier2_dram` by default; frames <= 4 KiB are decoded in `$vmem.$tier0_cache` scratch without heap allocation.
- **Latency targets** (same-socket, idle): SEQPACKET round trip ~ 8-15 us; shm ring + eventfd doorbell ~ 1.5-3 us; shm ring with consumer spinning ~ 150-300 ns.

---

# 15. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) corrupted CRC32-C bit-flip rejection, (2) wrong `magic_bytes` rejection, (3) expired `CapabilityTicket` rejection, (4) `IpcRoutingProxy` backpressure watermark pause & resume, (5) ticket bound to another uid rejected, (6) revoked + replayed ticket, (7) fd passing refused on a no-fd lane (fds closed, no leak: `/proc/self/fd` count unchanged), (8) `Cancel` stops the handler within one suspension point, (9) unsealed memfd rejected on `attach`, (10) fuzz `decode_frame` with random lengths (must never allocate more than `max_frame_bytes`).
- Benchmark `WireCodec.encode_frame` / `decode_frame` throughput (GiB/s) and UDS round-trip latency (us) across 64 B and 64 KiB payloads; `ShmRing` SPSC messages/s at 64 B/4 KiB.

```vetra
$test: "decode_rejects_oversized_length_before_allocating" {
    $var: $buf[u8] raw <- header_bytes(magic: 0x5349, version: 0x0100, payload_length: 0xFFFFFFF0, seq: 1, crc: 0);
    $match (WireCodec.decode_frame(&raw)) {
        Err(SysIpcError::ERR_SYS_IPC_FRAME_TOO_LARGE(n)) -> { assert_eq(n, 0xFFFFFFF0); },
        other -> { $panic("expected FRAME_TOO_LARGE, got {other}"); }
    }
    assert(allocated_bytes_since_start() < 4096u64);            # nothing was allocated for the claimed payload
}

$test: "ticket_for_other_uid_is_denied" {
    $var: TicketIssuer issuer <- TicketIssuer.new(&test_seed(), 1);
    $var: CapabilityTicket t <- issuer.issue(claims_for("uid:1001", ["task.*"], 300));
    $var: PeerIdentity peer <- fake_peer(uid: 1002);
    $match (PeerCredentialValidator.verify_ticket_for_peer(&t, "task.execute", &peer)) {
        Err(SysIpcError::ERR_SYS_IPC_PEER_CRED_DENIED(uid)) -> { assert_eq(uid, 1002u32); },
        other -> { $panic("ticket must not be a bearer token: {other}"); }
    }
}

$bench: "shm_ring_spsc_64b"(iterations: 1000000, warmup: 10000) {
    $var: ShmRing ring <- ShmRing.create(ShmRingConfig(name: "bench", capacity_bytes: 1048576, multi_producer: false, huge_pages: false, slot_align: 64)).unwrap();
    black_box(publish_frame(&mut ring, &small_body(), &bench_header()));
    ring.peek();
    ring.release();
}
```

---

# 16. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { SysIpcError };
    $fn: { sys_ipc_error_message, sys_ipc_error_status }
}
```
