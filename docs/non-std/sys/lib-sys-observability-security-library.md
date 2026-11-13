# UNIVERSAL OBSERVABILITY, SECURITY & FAULT TRIAGE LIBRARY ($lib::sys::sec)

- **NOTE**: This specification defines the complete Universal Observability, Security & Fault Triage Library (`$lib::sys::sec`, aliased as `$lib::sys::obs`). It provides OpenTelemetry-compatible metrics, tracing and logs (W3C Trace Context, samplers, OTLP export, Prometheus/OpenMetrics exposition), high-speed structured logging with redaction, mTLS PKI certificate validation (RFC 5280 path validation, OCSP/CRL, SPIFFE identities, lease renewal), and universal diagnostic fault triage with immutable, hash-chained security audit gates.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model, round 2)**: Vetra is Hyper-Async. Instrument updates and log emission on the hot path are **`COMPUTE`** (one atomic add or one ring-slot claim, never a syscall, never parking). Everything that crosses a process or network boundary — OTLP/Prometheus push, certificate renewal, OCSP fetch, audit-ledger append — is **`ASYNC`** (`$handle[Result[T, SysSecError]]`). The audit ledger append completes only after the **strict durability fence** (`SYNC-GATE`, executed by the ledger flusher routine on `$vmem.$tier5_storage`, never on the caller); the constant-time zeroization of secret material on drop is the second gate this library relies on. No other synchronous gate is introduced.
- **NOTE (receivers)**: `&self` / `&mut self` receivers follow the dominant sibling spelling (owner receiver decision pending, `R2-A3-09`). Former `Option<T>` is `Option[T]`; `Result[T, string]` signatures are `Result[T, SysSecError]`.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::sec`, package `"lib.sys.sec"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.sec" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: X.509/PKI primitives: [`std-crypto-x509-pki-library.md`](../../std/crypto/std-crypto-x509-pki-library.md); TLS stacks: [`std-ssl-tls-library.md`](../../std/crypto/std-ssl-tls-library.md); signing/hashing: [`std-crypto-library.md`](../../std/crypto/std-crypto-library.md), [`std-crypto-hash-kdf-library.md`](../../std/crypto/std-crypto-hash-kdf-library.md); logging/profiling in std: [`std-profiler-library.md`](../../std/core/std-profiler-library.md); error/trap model: [`std-errors-and-exceptions-library.md`](../../std/core/std-errors-and-exceptions-library.md); interrupt telemetry: [`std-interrupts-library.md`](../../std/systems/std-interrupts-library.md); sandbox quarantine cells: [`lib-sys-proc-sandbox-library.md`](lib-sys-proc-sandbox-library.md); enclave attestation sources: [`lib-virt-enclave-library.md`](../virt/lib-virt-enclave-library.md); security engine: [`security-and-cryptography.md`](../../engines/security-and-cryptography.md).

---

## Table of contents

1. Architecture & sub-namespace layout
2. Observability & distributed tracing (`metrics`, `tracing`)
3. Structured logging & PKI (`logging`, `pki`)
4. Universal diagnostic fault triage & security gates (`triage`)
5. Formal state machine: security fault triage (`$stmac`)
5A. Pipelined telemetry & audit sealing (`$pl` / `$tc`)
6. Export declarations (`$export`)
7. Practical ingestion & usage examples
8. Typed error model & edge cases
9. Thread-safety, ownership, execution class & complexity summary
10. Equivalent features in other languages / systems (migration table)
11. Performance & platform notes
12. Testing & benchmark guidance
13. Addendum export declarations (`$export`)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::sec` provides enterprise-grade telemetry and non-bypassable security barriers:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::sys::sec::metrics`** | Prometheus/OpenMetrics counters, gauges, histograms (explicit + exponential/base-2 buckets), summaries via HDR, cardinality guard, exposition and OTLP export | `$vmem.$tier0_cache` (Atomic Registers) |
| **`$lib::sys::sec::tracing`** | OpenTelemetry distributed trace spans, W3C `traceparent`/`tracestate`/baggage propagation, samplers | `$vmem.$tier2_dram` |
| **`$lib::sys::sec::logging`** | High-throughput structured JSON logging with lock-free ring ingestion, redaction, rate-limited sampling, trace correlation | `$vmem.$tier2_dram` |
| **`$lib::sys::sec::pki`**     | mTLS certificate validation, Step-CA/ACME client, SPIFFE identities, revocation (OCSP/CRL), dynamic secret lease renewal | `$vmem.$tier1_secure_sram` (alias of the secure `$tier1_vram` region) |
| **`$lib::sys::sec::triage`**  | Diagnostic fault triage (user repairable vs. admin security audit gates), hash-chained audit ledger | `$vmem.$tier0_cache` |

- **Interrupt Telemetry & Security Triage Bridge**: Lockdep IRQ-off latency histograms, runaway IRQ storm circuit-breaking, and admin fault-triage gates integrate with `IrqTelemetryStats`, `InterruptStormBreaker`, `IsrErrorBridge`, and `DeadLetterEnvelope` in [`$std::interrupts`](../../std/systems/std-interrupts-library.md).
- Data flow: instruments/log records/spans are written to per-core rings (`COMPUTE`), a collector `$micro_routine` drains rings into batches, and exporter `$routine`s push batches (`ASYNC`). Rings never block producers: on overflow the **oldest-lowest-severity** record is dropped and `telemetry_dropped_total{signal}` is incremented (surfaced as `ERR_SYS_SEC_TELEMETRY_DROP_OVERFLOW` only through the self-metrics, never as a hot-path error).

---

# 2. OBSERVABILITY & DISTRIBUTED TRACING ($lib::sys::sec::metrics & tracing)

```vetra
$struct: MetricPoint {
    string metric_name;
    f64 value;
    $dict<string, string>: labels;
    u64 timestamp_ns;
}

$enum: SpanKind { Internal, Server, Client, Producer, Consumer }

$enum: SpanStatus { Unset, Ok, Error }

$struct: TraceSpan {
    string trace_id;                          # 32 lowercase hex = 16 bytes, never all-zero
    string span_id;                           # 16 lowercase hex = 8 bytes, never all-zero
    Option[string] parent_span_id;
    string operation_name;
    u64 start_time_ns;
    u64 end_time_ns;
    $dict<string, string>: attributes;
    SpanKind kind;
    SpanStatus status;
    u8 trace_flags;                           # bit 0 = sampled (W3C)
    Option[string] trace_state;               # W3C tracestate, <= 512 bytes, <= 32 members
    $list<SpanEvent> events;
    $list<SpanLink> links;
}

$struct: SpanEvent { string name; u64 time_ns; $dict<string, string> attributes; }
$struct: SpanLink  { string trace_id; string span_id; $dict<string, string> attributes; }

$struct: TraceContext {                        # parsed `traceparent: 00-<trace_id>-<span_id>-<flags>`
    string trace_id;
    string span_id;
    u8 flags;
    Option[string] trace_state;
    $dict<string, string> baggage;             # W3C baggage, <= 180 members, <= 8192 bytes
}

$enum: HistogramKind {
    Explicit,          # caller-given bucket boundaries (Prometheus classic)
    Exponential,       # OTel base-2 exponential: scale -10..20, bucket index = ceil(log2(v) * 2^scale) - 1
    Hdr                # HDR, 2 significant digits, power-of-two sub-buckets
}

$struct: MetricOptions {
    string unit;                               # UCUM, e.g. "s", "By", "1"
    string description;
    HistogramKind histogram_kind;              # histograms only
    $list<f64> explicit_bounds;                # sorted ascending, finite
    u32 max_label_cardinality;                 # per metric name, default 10000; excess folds into {overflow="true"}
}

$class: "MetricsCollector" {
    $fn:"increment_counter"(string name, f64 delta, $dict<string, string> labels) -> void;            # COMPUTE: monotonic; delta < 0 is ignored and counted in self-metrics
    $fn:"set_gauge"(string name, f64 value, $dict<string, string> labels) -> void;                    # COMPUTE
    $fn:"record_histogram"(string name, f64 sample, $dict<string, string> labels) -> void;            # COMPUTE: NaN is dropped, +-Inf lands in the overflow bucket
    $fn:"register"(string name, MetricOptions options) -> Result[void, SysSecError];                   # COMPUTE: ERR_SYS_SEC_INVALID_CONFIG on bad bounds / duplicate type
    $fn:"snapshot"(&self) -> $list<MetricPoint>;                                                       # COMPUTE: consistent per-metric snapshot, no stop-the-world
    $fn:"render_prometheus"(&self, bool openmetrics) -> string;                                        # COMPUTE: text exposition 0.0.4 or OpenMetrics 1.0 (# EOF, _created, exemplars)
    $fn:"export_otlp"(string endpoint, string protocol) -> $handle[Result[u32, SysSecError]];         # ASYNC: "grpc" | "http/protobuf"; returns data points sent
    $fn:"serve_scrape"(string bind_addr) -> $handle[Result[void, SysSecError]];                        # ASYNC: /metrics endpoint until cancelled
}

$class: "DistributedTracer" {
    $fn:"start_span"(string operation_name, Option[string] parent_id) -> TraceSpan;                    # COMPUTE: ids from a per-core CSPRNG-seeded counter-mixed generator
    $fn:"start_span_from"(string operation_name, &TraceContext remote, SpanKind kind) -> TraceSpan;    # COMPUTE: continues a remote trace
    $fn:"end_span"(&mut TraceSpan span) -> void;                                                       # COMPUTE: stamps end time and enqueues to the span ring when sampled
    $fn:"inject"(&self, &TraceSpan span, &mut $dict<string, string> carrier) -> void;                  # COMPUTE: writes traceparent / tracestate / baggage
    $fn:"extract"(&self, &$dict<string, string> carrier) -> Result[Option[TraceContext], SysSecError]; # COMPUTE: malformed header -> ERR_SYS_SEC_INVALID_TRACE_CONTEXT
    $fn:"set_sampler"(Sampler sampler) -> void;                                                        # COMPUTE
    $fn:"flush"() -> $handle[Result[u32, SysSecError]];                                                # ASYNC: forces export of buffered spans
}

$enum: Sampler {
    AlwaysOn,
    AlwaysOff,
    TraceIdRatio(f64),                         # deterministic: sampled iff (low 8 bytes of trace_id as u64) < ratio * 2^64
    ParentBased                                # honour the remote sampled flag; root spans use the fallback ratio
}
```

## 2.1 Rules and formats

- **W3C Trace Context** (`traceparent`): `00-<32 hex trace-id>-<16 hex parent-id>-<2 hex flags>`; all-zero ids and version `ff` are invalid; unknown *higher* versions are parsed using the version-00 prefix if the field layout matches. `tracestate` entries are `key=value` pairs, ordered, max 32 members and 512 bytes, with the most recent mutator first.
- **Determinism of `TraceIdRatio`**: the same trace id yields the same decision in every service, so a trace is wholly sampled or wholly dropped (head sampling); **tail sampling** (error/latency-based) is done in the collector with a bounded decision wait (default `30 s`, `64 MiB` buffer), never in the app hot path.
- **Prometheus exposition**: counters get the `_total` suffix; histograms emit `_bucket{le="..."}` (cumulative), `_sum`, `_count` with the mandatory `+Inf` bucket; label values are escaped (`\\`, `\"`, `\n`); metric/label names match `[a-zA-Z_:][a-zA-Z0-9_:]*` (checked at `register`).
- **Exponential histograms**: relative error bound `(2^(2^-scale) - 1)`; at `scale = 3` that is 9.05% worst-case bucket width, auto-downscaled when the bucket count would exceed `max_buckets` (default 160). Zero values use a dedicated zero bucket; negative values are not supported (separate positive/negative bucket ranges are available when `signed = true`).
- **Label hygiene**: labels are interned (`u32` id) on first use; the cardinality guard (`max_label_cardinality`) prevents unbounded growth from user-controlled values (request path, user id): excess series collapse into one `overflow="true"` series and `ERR_SYS_SEC_CARDINALITY_LIMIT` is reported once per metric to the logger (not per call).
- **Counter semantics**: monotonically non-decreasing in-process; a restart is a reset that scrapers detect via the `_created`/start-timestamp; use `Sum` temporality `Cumulative` for Prometheus and `Delta` where the OTLP backend requests it.
- **Span rules**: `end_time_ns >= start_time_ns` is enforced (clock regression clamps to equal); a span ended twice is a no-op; a span never ended is exported as `end = last_event_time` at drop with attribute `otel.dropped_unended=true`. Attribute values are limited to `128 attributes`, `4096 bytes` each (excess is truncated and counted as `dropped_attributes_count`).

---

# 3. STRUCTURED LOGGING & PKI ($lib::sys::sec::logging & pki)

```vetra
$enum: LogLevel {
    Debug,
    Info,
    Warn,
    Error,
    Critical
}

$struct: LogRecord {
    u64 timestamp_ns;
    LogLevel level;
    string message;
    $dict<string, string> fields;
    Option[string] trace_id;                  # auto-filled from the current span
    Option[string] span_id;
    string target;                            # module path / logger name
    u32 severity_number;                      # OTel 1..24 (Debug=5, Info=9, Warn=13, Error=17, Critical=21)
}

$struct: RedactionRule {
    string field_pattern;                     # glob on field name, e.g. "*password*", "authorization"
    string replacement;                       # default "[REDACTED]"
    bool hash_instead;                        # true: keyed BLAKE3 truncated to 8 hex (correlation without disclosure)
}

$struct: LogPolicy {
    LogLevel min_level;
    u32 ring_capacity;                        # per-core slots, power of two, default 8192
    u32 rate_limit_per_sec;                   # per (target, level) token bucket; excess counted, 1 summary line/sec
    $list<RedactionRule> redaction;
    bool include_caller;
    string format;                            # "json" | "logfmt" | "otlp"
}

$class: "StructuredLogger" {
    $fn:"log"(LogLevel level, string message, $dict<string, string> context_fields) -> void;           # COMPUTE: ring slot claim + format on the collector, not the caller
    $fn:"configure"(LogPolicy policy) -> Result[void, SysSecError];                                     # COMPUTE
    $fn:"with_fields"(&self, $dict<string, string> fields) -> StructuredLogger;                         # COMPUTE: child logger (MDC-like), immutable merge
    $fn:"flush"() -> $handle[Result[u32, SysSecError]];                                                 # ASYNC: drains rings to sinks
}

$enum: RevocationMode { None, SoftFail, HardFail, Staple }

$struct: PkiPolicy {
    $list<$buf[u8]> trust_anchors;            # DER root certificates
    RevocationMode revocation;                # default SoftFail for OCSP outage, HardFail for CRL on high-security profiles
    u32 clock_skew_seconds;                   # default 300
    u32 max_chain_depth;                      # default 8
    bool require_san;                         # CN-only matching is rejected when true (default true, RFC 6125)
    Option[string] spiffe_trust_domain;       # when set, URI SAN must be spiffe://<domain>/...
    $list<string> allowed_key_algorithms;     # e.g. ["ed25519", "ecdsa-p256", "rsa-3072+"]
}

$struct: CertInfo {
    string subject;
    string issuer;
    string serial_hex;
    u64 not_before;
    u64 not_after;
    $list<string> dns_sans;
    $list<string> uri_sans;
    $list<string> ip_sans;
    string key_algorithm;
    $arr[u8, 32] sha256_fingerprint;
}

$class: "PkiClient" {
    $fn:"new"(PkiPolicy policy) -> Result[PkiClient, SysSecError];                                                  # COMPUTE: parses anchors
    $fn:"verify_peer_certificate"(&$buf[u8] der_cert, string expected_common_name) -> $handle[Result[bool, SysSecError]]; # ASYNC (may fetch OCSP/CRL); legacy single-cert form
    $fn:"verify_chain"(&$list<$buf[u8]> chain_der, string server_name, u64 now_unix) -> $handle[Result[CertInfo, SysSecError]]; # ASYNC: full RFC 5280 path validation + SAN match + revocation
    $fn:"verify_chain_offline"(&$list<$buf[u8]> chain_der, string server_name, u64 now_unix) -> Result[CertInfo, SysSecError]; # COMPUTE: no network, no revocation (stapled response optional)
    $fn:"renew_certificate"(string cert_id) -> $handle[Result[$buf[u8], SysSecError]];                              # ASYNC: Step-CA/ACME (RFC 8555) order; returns new leaf DER
    $fn:"watch_and_renew"(string cert_id, f64 renew_at_fraction) -> $handle[Result[void, SysSecError]];             # ASYNC: renews at 2/3 of lifetime (default 0.66) with jitter, hot-swaps into the TLS acceptor
    $fn:"spiffe_id"(&self, &CertInfo cert) -> Option[string];                                                       # COMPUTE
}

$struct: SecretLease { string lease_id; u64 expires_at; bool renewable; u64 max_ttl_s; }

$class: "SecretLeaseManager" {
    $fn:"acquire"(string path) -> $handle[Result[SecretLease, SysSecError]];                  # ASYNC: dynamic secret (DB creds, tokens) with TTL
    $fn:"renew"(string lease_id) -> $handle[Result[SecretLease, SysSecError]];                # ASYNC: ERR_SYS_SEC_LEASE_EXPIRED when past max_ttl
    $fn:"revoke"(string lease_id) -> $handle[Result[void, SysSecError]];                      # ASYNC
}
```

## 3.1 Certificate validation order (`verify_chain`)

1. **Parse & algorithm policy**: reject MD5/SHA-1 signatures, RSA < 2048, unknown critical extensions. 2. **Path building** to a trust anchor (depth `<= max_chain_depth`); name constraints, basic constraints (`CA:TRUE` + `pathLen`) and key usage (`keyCertSign` for CAs; `digitalSignature` + EKU `serverAuth`/`clientAuth` for leaves) enforced. 3. **Validity**: `not_before - skew <= now <= not_after + skew` -> `ERR_SYS_SEC_CERT_NOT_YET_VALID` / `ERR_SYS_SEC_CERT_EXPIRED`. 4. **Name match** (RFC 6125): DNS SAN with left-most single-label wildcard only (`*.example.com` matches `a.example.com`, not `a.b.example.com`, not `example.com`); IP SAN exact; CN fallback only when `require_san = false` and no SAN exists -> `ERR_SYS_SEC_CERT_HOSTNAME_MISMATCH(name)`. 5. **SPIFFE**: exactly one URI SAN with scheme `spiffe`, trust domain equal to policy -> `ERR_SYS_SEC_SPIFFE_ID_MISMATCH`. 6. **Revocation**: stapled OCSP (if present and fresh) -> OCSP responder (AIA, 2 s timeout, nonce-less cached by `nextUpdate`) -> CRL (delta CRLs honoured); policy decides soft/hard failure; `ERR_SYS_SEC_CERT_REVOKED(serial)` or `ERR_SYS_SEC_OCSP_UNAVAILABLE(url)`. 7. **Chain trust**: anchor not found -> `ERR_SYS_SEC_CERT_CHAIN_UNTRUSTED(reason)`.

- Pinning (`SPKI sha256`) is supported as an *additional* constraint, never a replacement for chain validation.
- Certificate rotation uses double-buffered credentials: the new leaf is validated, installed with an atomic pointer swap, and the old one stays valid for in-flight handshakes; the private key lives in `$vmem.$tier1_secure_sram` secure memory and is zeroized on drop with constant-time zeroization (never `memset`-elided).

---

# 4. UNIVERSAL DIAGNOSTIC FAULT TRIAGE & SECURITY GATES ($lib::sys::sec::triage)

Enforces strict separation between user-fixable errors and non-bypassable security violations:

```vetra
@error_band("E13440..E13459", discr: "external")
$enum: FaultCategory {
    UserFixableInput,
    SystemTransientError,
    SecurityIntegrityViolation,
    SandboxEscapeAttempt
}

$struct: SecurityFaultRecord {
    string fault_id;
    FaultCategory category;
    string error_message;
    string client_identity;
    $arr[u8, 64]: cryptographic_seal;
}

$struct: AuditEntry {
    u64 index;                                # dense, starts at 0
    u64 timestamp_ns;
    $arr[u8, 32] prev_hash;                   # BLAKE3 of the previous entry (zeros for index 0)
    $arr[u8, 32] record_hash;                 # BLAKE3(index || timestamp || prev_hash || canonical(record))
    SecurityFaultRecord record;
}

$struct: AuditProof {                         # Merkle inclusion proof (RFC 9162 style) against a signed tree head
    u64 leaf_index;
    u64 tree_size;
    $list<$arr[u8, 32]> path;
    $arr[u8, 32] root_hash;
    $arr[u8, 64] root_signature;
}

$class: "FaultTriageGatekeeper" {
    $fn:"triage_fault"(string raw_error, string context_actor) -> SecurityFaultRecord;                # COMPUTE: rule table + signature set; never allocates beyond the record
    $fn:"can_auto_remediate"(SecurityFaultRecord record) -> bool;                                     # COMPUTE
    $fn:"seal_security_audit"(SecurityFaultRecord record) -> $handle[Result[u64, SysSecError]];       # ASYNC: Emits to immutable append-only ledger; completes after the durability fence; returns entry index
    $fn:"quarantine"(string client_identity) -> $handle[Result[void, SysSecError]];                   # ASYNC: moves the actor into a restricted sandbox cell (lib::sys::proc)
}

$class: "AuditLedger" {
    $fn:"open"(string path, &$arr[u8, 32] signing_seed) -> Result[AuditLedger, SysSecError];          # COMPUTE: replays + verifies the chain on open (O(N)); ERR_SYS_SEC_AUDIT_CHAIN_BROKEN(index) on tamper
    $fn:"append"(SecurityFaultRecord record) -> $handle[Result[AuditEntry, SysSecError]];             # ASYNC (durability fence by the flusher)
    $fn:"verify_range"(&self, u64 from_index, u64 to_index) -> Result[void, SysSecError];             # COMPUTE
    $fn:"prove_inclusion"(&self, u64 index) -> Result[AuditProof, SysSecError];                       # COMPUTE
    $fn:"signed_tree_head"(&self) -> AuditProof;                                                      # COMPUTE: periodic checkpoint for external witnesses
}
```

- `triage_fault` classification is a **monotone** rule table: security rules run first and cannot be overridden by user-input rules (a message that matches both is a `SecurityIntegrityViolation`). Examples: parse/validation/`EINVAL`-class failures -> `UserFixableInput`; `EAGAIN`/timeouts/`E7xxx` network errors -> `SystemTransientError`; capability trap, ECC uncorrectable (`E8312`), signature/MAC failure, unauthorised `nat-elevate`-class denials -> `SecurityIntegrityViolation`; seccomp kill / Landlock denial / namespace escape syscalls -> `SandboxEscapeAttempt`.
- `cryptographic_seal` = Ed25519 signature over `record_hash` of the entry the record was appended as, using a key held only by the ledger (never by the triaged actor).
- Tamper evidence: because each entry hashes its predecessor, deleting or editing an entry breaks every later `prev_hash`; **truncation** (dropping the tail) is detected by publishing signed tree heads to external witnesses on a schedule (default every 60 s or 1024 entries) — an offline attacker cannot rewrite history without the signing key, and an online one cannot hide a gap between witnessed heads.
- Append-only is enforced by the storage layer (file opened `O_APPEND`, `FS_APPEND_FL` / `chattr +a` when available, segment files sealed read-only on roll); the library exposes no delete/edit API.

---

# 5. FORMAL STATE MACHINE: SECURITY FAULT TRIAGE ($stmac)

The triage and escalation of faults is modeled by **`security_fault_triage_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_sec_intercepted {
    $id: 0;
    $name: "FAULT_INTERCEPTED";
    $desc: "Exception or error signal caught by diagnostic runtime layer";
}

$struct: $state_sec_classifying_fault {
    $id: 1;
    $name: "CLASSIFYING_FAULT";
    $desc: "Evaluating whether error is user input or security boundary breach";
}

$struct: $state_sec_user_repairable {
    $id: 2;
    $name: "USER_REPAIRABLE";
    $desc: "Input syntax or parameter error; remediation advice returned to user";
}

$struct: $state_sec_security_escalated {
    $id: 3;
    $name: "SECURITY_ESCALATED";
    $desc: "Integrity breach or unauthorized privilege elevation; admin alert triggered";
}

$struct: $state_sec_audited_sealed {
    $id: 4;
    $name: "AUDITED_SEALED";
    $desc: "Cryptographic signature stamped on fault record; saved to immutable audit trail";
}

$struct: $state_sec_sandbox_quarantined {
    $id: 5;
    $name: "SANDBOX_QUARANTINED";
    $desc: "Violating actor isolated into restricted quarantine cell pending admin review";
}

# State machine declaration
$stmac: ($name <- "security_fault_triage_fsm"; $model <- "security-triage") {
    $current_state: &$state_sec_intercepted;

    $transition: ($from <- &$state_sec_intercepted, $to <- &$state_sec_classifying_fault, $guard <- (triage_invoked == true)) {
        $current_state <- &$state_sec_classifying_fault;
    }

    $transition: ($from <- &$state_sec_classifying_fault, $to <- &$state_sec_user_repairable, $guard <- (is_user_input_error == true)) {
        $current_state <- &$state_sec_user_repairable;
    }

    $transition: ($from <- &$state_sec_classifying_fault, $to <- &$state_sec_security_escalated, $guard <- (is_security_breach == true)) {
        $current_state <- &$state_sec_security_escalated;
    }

    $transition: ($from <- &$state_sec_security_escalated, $to <- &$state_sec_audited_sealed, $guard <- (sealed_to_ledger == true)) {
        $current_state <- &$state_sec_audited_sealed;
    }

    $transition: ($from <- &$state_sec_audited_sealed, $to <- &$state_sec_sandbox_quarantined, $guard <- (quarantine_enforced == true)) {
        $current_state <- &$state_sec_sandbox_quarantined;
    }
}
```

- `SystemTransientError` is classified from `$state_sec_classifying_fault` into `$state_sec_user_repairable`'s *retry-advice* path (guard `is_user_input_error == true` is set for the remediable categories, i.e. the same state is used for "caller may fix or retry"); only the two non-bypassable categories enter `$state_sec_security_escalated`. This keeps the machine to the documented six states.
- The escalated -> sealed -> quarantined order is strict: **seal before quarantine** (the evidence is durable before the actor's state is altered); a failure to seal (`ERR_SYS_SEC_AUDIT_LEDGER_WRITE_FAILED`) keeps the actor blocked at the gate (fail closed) and retries the append with back-off, it never skips to quarantine silently nor releases the actor.

---

# 5A. PIPELINED TELEMETRY & AUDIT SEALING (`$pl` / `$tc`)

```vetra
$pl: TelemetryAuditPipeline ($mode: $serial, $topology: $SIME, $tc: "sec_audit_tc") {
    $stage: SpanExtractStage ($routine: $nano_routine) -> TraceSpan;
    $stage: FaultClassifyStage ($routine: $micro_routine) -> SecurityFaultRecord;
    $stage: LedgerSealStage ($routine: $routine) -> bool;
}
```

- `$tc: "sec_audit_tc"` gives `LedgerSealStage` strict priority over telemetry batches: audit records are never dropped (back-pressure applies to *producers of faults*, i.e. the actor stays blocked), while span/metric/log rings may drop under pressure (Section 1).
- Stage budgets: `SpanExtractStage` `< 100 ns`, `FaultClassifyStage` `< 2 us`, `LedgerSealStage` bounded by the durability fence group commit (default `<= 2 ms` batch window).

---

# 6. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        MetricsCollector,
        DistributedTracer,
        StructuredLogger,
        PkiClient,
        SecretLeaseManager,
        FaultTriageGatekeeper,
        AuditLedger,
        TelemetryAuditPipeline
    };
    $struct: {
        MetricPoint,
        MetricOptions,
        TraceSpan,
        SpanEvent,
        SpanLink,
        TraceContext,
        LogRecord,
        LogPolicy,
        RedactionRule,
        PkiPolicy,
        CertInfo,
        SecretLease,
        SecurityFaultRecord,
        AuditEntry,
        AuditProof,
        $state_sec_intercepted,
        $state_sec_classifying_fault,
        $state_sec_user_repairable,
        $state_sec_security_escalated,
        $state_sec_audited_sealed,
        $state_sec_sandbox_quarantined
    };
    $enum: {
        LogLevel,
        FaultCategory,
        SpanKind,
        SpanStatus,
        HistogramKind,
        Sampler,
        RevocationMode
    };
    $stmac: {
        security_fault_triage_fsm
    }
}
```

---

# 7. PRACTICAL INGESTION & USAGE EXAMPLES

## 7.1 Non-Bypassable Security Fault Auditing
```vetra
at $env:$path::$installed <- "lib.sys.sec" get { "FaultTriageGatekeeper", "SecurityFaultRecord", "SysSecError" }

$async $fn:"handle_runtime_fault"(string error_msg, string actor_id) -> Result[$void, SysSecError] {
    $var: FaultTriageGatekeeper gatekeeper <- FaultTriageGatekeeper();
    $var: SecurityFaultRecord record <- gatekeeper.triage_fault(error_msg, actor_id);

    if (gatekeeper.can_auto_remediate(record)) {
        $std::io::println("Fixable user input error: {record.error_message}");
    } else {
        # Critical security event: immutable audit seal (completes after the durability fence)
        $var: u64 idx <- await gatekeeper.seal_security_audit(record)?;
        await gatekeeper.quarantine(actor_id)?;                                   # seal first, then quarantine
        $std::io::eprintln("SECURITY VIOLATION SEALED IN AUDIT LEDGER (entry {idx}). FAULT ID: {record.fault_id}");
    }
    $ret Ok($void);
}
```

## 7.2 Traced, logged and metered request handler with context propagation
```vetra
at $env:$path::$installed <- "lib.sys.sec" get {
    "DistributedTracer", "TraceSpan", "SpanKind", "MetricsCollector", "StructuredLogger", "LogLevel", "SysSecError"
}

$async $fn:"handle_http"(&$dict<string, string> headers, &$buf[u8] body, DistributedTracer tracer, MetricsCollector m, StructuredLogger log) -> Result[u16, SysSecError] {
    $var: Option[TraceContext] remote <- tracer.extract(headers)?;                   # COMPUTE; malformed header -> Err(ERR_SYS_SEC_INVALID_TRACE_CONTEXT)
    $var: TraceSpan span <- tracer.start_span("GET /orders", None);
    $match (remote) {
        Some(ctx) -> { span <- tracer.start_span_from("GET /orders", &ctx, SpanKind.Server); },   # continue the caller's trace
        None -> { }
    }
    $var: u64 t0 <- span.start_time_ns;

    log.log(LogLevel.Info, "request received", { "path": "/orders", "bytes": "{body.len()}" });   # trace_id/span_id auto-attached
    m.increment_counter("http_requests", 1.0, { "route": "/orders", "method": "GET" });

    $var: u16 status <- 200;                                                          # ... handler work, awaits omitted ...
    m.record_histogram("http_request_duration_seconds", (now_ns() - t0) as f64 / 1e9, { "route": "/orders" });
    tracer.end_span(&mut span);
    $ret Ok(status);
}
```

## 7.3 mTLS peer verification with SPIFFE + revocation
```vetra
at $env:$path::$installed <- "lib.sys.sec" get { "PkiClient", "PkiPolicy", "RevocationMode", "CertInfo", "SysSecError" }

$async $fn:"authorize_peer"(&$list<$buf[u8]> chain, $list<$buf[u8]> roots) -> Result[string, SysSecError] {
    $var: PkiClient pki <- PkiClient.new(PkiPolicy(
        trust_anchors: roots, revocation: RevocationMode.SoftFail, clock_skew_seconds: 300, max_chain_depth: 6,
        require_san: true, spiffe_trust_domain: Some("prod.example.org"), allowed_key_algorithms: ["ed25519", "ecdsa-p256"]
    ))?;
    $var: CertInfo cert <- await pki.verify_chain(chain, "orders.prod.example.org", now_unix())?;
    $match (pki.spiffe_id(&cert)) {
        Some(id) -> { $ret Ok(id); },
        None -> { $ret Err(SysSecError::ERR_SYS_SEC_SPIFFE_ID_MISMATCH("no spiffe URI SAN")); }
    }
}
```

---

# 8. TYPED ERROR MODEL & EDGE CASES (`$lib::sys::sec`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SysSecError` -> `@error_band("E10760..E10779")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is full (20 of 20). `FaultCategory` (Section 4) is a *classification* enum registered separately in §8.13 (`E13440..E13459`, `discr: "external"`), not an error code.

```vetra
@error_band("E10760..E10779")
$enum: SysSecError : uint16 {
    ERR_SYS_SEC_CERT_EXPIRED,                  # 10760: now > not_after + skew (legacy ErrCertExpired)
    ERR_SYS_SEC_CERT_CHAIN_UNTRUSTED(string),  # 10761: no path to a trust anchor / policy violation (legacy ErrCertChainUntrusted)
    ERR_SYS_SEC_CERT_HOSTNAME_MISMATCH(string),# 10762: SAN/CN mismatch (legacy ErrCertHostnameMismatch)
    ERR_SYS_SEC_CA_RENEWAL_FAILED(string),     # 10763: Step-CA/ACME order failed (legacy ErrCaRenewalFailed)
    ERR_SYS_SEC_AUDIT_LEDGER_WRITE_FAILED,     # 10764: append/fence failed (legacy ErrAuditLedgerWriteFailed)
    ERR_SYS_SEC_TELEMETRY_DROP_OVERFLOW,       # 10765: ring overflow (self-metric classification; legacy ErrTelemetryDropOverflow)
    ERR_SYS_SEC_QUARANTINE_FAILED(string),     # 10766: could not isolate actor (legacy ErrQuarantineFailed)
    ERR_SYS_SEC_CERT_REVOKED(string),          # 10767: carries serial (hex)
    ERR_SYS_SEC_OCSP_UNAVAILABLE(string),      # 10768: responder unreachable (HardFail only)
    ERR_SYS_SEC_CERT_NOT_YET_VALID,            # 10769: now < not_before - skew
    ERR_SYS_SEC_AUDIT_CHAIN_BROKEN(u64),       # 10770: first bad entry index
    ERR_SYS_SEC_EXPORT_FAILED(string),         # 10771: OTLP/scrape/sink failure
    ERR_SYS_SEC_INVALID_TRACE_CONTEXT(string), # 10772: malformed traceparent/tracestate/baggage
    ERR_SYS_SEC_CARDINALITY_LIMIT(string),     # 10773: label explosion guard (metric name)
    ERR_SYS_SEC_LEASE_EXPIRED(string),         # 10774: secret lease past max_ttl
    ERR_SYS_SEC_SPIFFE_ID_MISMATCH(string),    # 10775: URI SAN missing/foreign trust domain
    ERR_SYS_SEC_NOT_SUPPORTED,                 # 10776: algorithm/protocol unsupported
    ERR_SYS_SEC_INVALID_CONFIG(string),        # 10777: bad policy/metric options
    ERR_SYS_SEC_TIMEOUT,                       # 10778: exporter/OCSP/CA timeout
    ERR_SYS_SEC_CANCELLED                      # 10779: handle dropped
}

$fn:"sys_sec_error_message"(SysSecError err) -> string;                 # never includes secrets, tokens or full certificates
$fn:"sys_sec_error_is_security_event"(SysSecError err) -> bool;         # true: CERT_REVOKED, CHAIN_UNTRUSTED, AUDIT_CHAIN_BROKEN, SPIFFE mismatch -> must be sealed by the caller
```

**Edge cases**:
- `FaultTriageGatekeeper.can_auto_remediate` returns `true` **only** for `FaultCategory.UserFixableInput` and `FaultCategory.SystemTransientError`; `SecurityIntegrityViolation` and `SandboxEscapeAttempt` are non-bypassable and always transition `security_fault_triage_fsm` through `$state_sec_security_escalated` -> `$state_sec_audited_sealed` -> `$state_sec_sandbox_quarantined`.
- `PkiClient.verify_peer_certificate` validates X.509 `notBefore`/`notAfter`, SAN/CN matching, and OCSP/CRL revocation before returning `Ok(true)`.
- `MetricsCollector` and `StructuredLogger` write to lock-free per-core ring buffers so logging inside hot paths never blocks on disk or network I/O.
- Logging inside the **logger/exporter itself** (recursion): emissions made while a thread-local `in_telemetry` flag is set go to a bounded fallback stderr sink with a `1/s` limit, so an exporter failure cannot trigger a log storm that triggers more exports.
- Redaction applies **before** any ring write; a field matching a `RedactionRule` never reaches a sink or the OTLP encoder. Redaction cannot be disabled per call, only per policy by an admin-signed `LogPolicy`.
- Clock regression: spans and records use a monotonic clock for durations and wall clock only for timestamps; a backwards step is clamped, never producing a negative duration.
- A `CERT_EXPIRED` condition is a *transient-operational* failure for the caller but the verification result itself is a **security event** when an *unexpired-looking* chain fails signature checks; the two are distinguished by `sys_sec_error_is_security_event`.
- On `ERR_SYS_SEC_AUDIT_CHAIN_BROKEN`, `AuditLedger.open` refuses to open for append (fail closed); a read-only forensic open (`verify_range`) remains available.

---

# 9. THREAD-SAFETY, OWNERSHIP, EXECUTION CLASS & COMPLEXITY SUMMARY

| Type | Send | Sync | Exec class | Ownership | Time Complexity |
| :--- | :-: | :-: | :-: | :--- | :--- |
| `MetricsCollector` | yes | yes (lock-free atomic counters/histograms) | COMPUTE hot path / ASYNC export | Process-global metric registry | `O(1)` counter/gauge/histogram |
| `DistributedTracer` | yes | yes (lock-free span ring) | COMPUTE / ASYNC flush | Owns active span exporter | `O(1)` start/end span |
| `StructuredLogger` | yes | yes (per-thread MPSC ring) | COMPUTE / ASYNC flush | Owns JSON log buffer | `O(L)` format (`L` fields) |
| `PkiClient` | yes | yes | ASYNC (network) / COMPUTE (offline) | Owns root CA & Step-CA client | `O(C)` chain verify (`C` certs) |
| `SecretLeaseManager` | yes | yes | ASYNC | Owns leases (secrets in secure memory) | `O(1)` |
| `FaultTriageGatekeeper` | yes | yes | COMPUTE classify / ASYNC seal | Owns append-only audit ledger handle | `O(1)` triage + Ed25519 seal |
| `AuditLedger` | yes | yes (single appender lock-free queue) | ASYNC append / COMPUTE verify | Owns ledger segments | `O(1)` append; `O(log N)` inclusion proof; `O(N)` full verify |

---

# 10. EQUIVALENT FEATURES IN OTHER LANGUAGES / SYSTEMS (MIGRATION TABLE)

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Prometheus + OTel metrics | `prometheus-cpp`, `opentelemetry-cpp` | `prometheus_client`, `opentelemetry-sdk` | `prometheus`, `metrics`, `opentelemetry` | Micrometer + OTel | `MetricsCollector`, `DistributedTracer` |
| Exponential histograms / HDR | `HdrHistogram_c` | `hdrhistogram` | `hdrhistogram` | `HdrHistogram` | `HistogramKind` |
| W3C Trace Context / baggage / samplers | `opentelemetry-cpp` propagators | `opentelemetry.propagate` | `opentelemetry` propagators, `tracing-opentelemetry` | OTel API | `inject` / `extract`, `Sampler` |
| Structured Logging | `spdlog` | `structlog`, `logging` | `tracing`, `tracing-subscriber`, `slog` | Log4j2 / SLF4J / Logback MDC | `StructuredLogger` |
| Log redaction | custom | `structlog` processors | `tracing` layers | Logback masking | `RedactionRule` |
| mTLS / path validation | OpenSSL `X509_verify_cert` | `cryptography.x509`, `certifi` | `rustls-webpki`, `x509-parser` | `PKIXCertPathValidator` | `PkiClient` |
| Step-CA / ACME | `libacme` | `acme`, `certbot` | `instant-acme` | `acme4j` | `renew_certificate`, `watch_and_renew` |
| SPIFFE/SPIRE SVIDs | `spiffe-cpp` | `spiffe` | `spiffe` | `java-spiffe` | `PkiPolicy.spiffe_trust_domain`, `spiffe_id` |
| Dynamic secrets (Vault leases) | `libvault` | `hvac` | `vaultrs` | Spring Vault | `SecretLeaseManager` |
| Tamper-evident log / transparency | `trillian`, `certificate-transparency` | `pymerkle` | `rs_merkle`, `sigstore-rs` | `trillian-java` | `AuditLedger`, `AuditProof` |
| Fault triage / security gate | auditd + SELinux AVC | n/a | n/a | n/a | `FaultTriageGatekeeper` |

Not provided: full APM UIs/backends, eBPF-based auto-instrumentation (use [`$std::profiler`](../../std/core/std-profiler-library.md)), SIEM correlation rules, HSM/PKCS#11 key custody (see [`std-crypto-library.md`](../../std/crypto/std-crypto-library.md)), and OCSP *responder* serving (client only).

---

# 11. PERFORMANCE & PLATFORM NOTES

- **Logarithmic Histograms**: `MetricsCollector.record_histogram` uses HDR-style power-of-two sub-bucket indexing with atomic `u64` increments (`< 15 ns` per sample, zero heap allocation). The base-2 exponential index is computed from the IEEE-754 exponent/mantissa bits (`ilogb` + shift) at `scale <= 0` without a `log` call.
- **Counters**: per-core striped counters (one 64-byte line per core per series) summed on snapshot, so `increment_counter` never contends; snapshot cost is `O(cores)` per series.
- **Audit Seal**: `SecurityFaultRecord.cryptographic_seal` is a 64-byte Ed25519 signature chained over the previous ledger entry hash to prevent silent log truncation; sealing batches (group commit) amortise one Ed25519 sign (~ 20-30 us) and one durability fence across all entries in the window, giving > 20 k sealed events/s on one core.
- **Ring ingestion**: per-core MPSC rings of `ring_capacity x 256 B` slots in `$vmem.$tier2_dram`; hot-path cost of `StructuredLogger.log` is one `fetch_add` + one slot write (< 40 ns); formatting to JSON happens on the collector so caller latency is independent of field count.
- **Span id generation**: per-core xoshiro256++ seeded from the OS CSPRNG and re-seeded every `2^32` ids, with the core index mixed into the low bits so two cores never emit the same span id inside one trace; ids are identifiers, not secrets, and a span is always addressed by `(trace_id, span_id)`, so cross-trace span-id coincidence is harmless.
- **Platforms**: PKI validation uses the platform trust store *in addition to* explicit anchors only when `PkiPolicy.trust_anchors` is empty (opt-in); OCSP/CRL fetch uses the library's own async HTTP client, never blocking OS APIs (`CryptoAPI`/`SecTrust`).
- **Export defaults**: OTLP batches of 512 spans / 2048 metric points / 1024 log records or `5 s`, whichever first; gzip compressed; exponential retry back-off (`1 s .. 30 s`, jitter) honouring `Retry-After` and `RetryInfo`; failed batches beyond `max_queue_bytes` (default `64 MiB`) are dropped oldest-first and counted.

---

# 12. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) `SandboxEscapeAttempt` non-bypassable escalation & `can_auto_remediate == false`, (2) expired/wrong-SAN X.509 rejection (including wildcard multi-label rejection), (3) concurrent `MetricsCollector` increments across 16 `$routine`s, (4) `traceparent` round-trip + malformed header rejection (all-zero ids, version `ff`, wrong length), (5) `TraceIdRatio` decisions identical across processes for the same trace id, (6) cardinality guard folds excess series, (7) audit chain: edit one byte -> `ERR_SYS_SEC_AUDIT_CHAIN_BROKEN(index)` at the right index, tail truncation caught by tree-head witness, (8) redaction applied before sink, (9) OCSP outage under SoftFail vs HardFail, (10) log ring overflow drops lowest severity first.
- Benchmark `StructuredLogger.log` throughput (events/s) and `MetricsCollector.record_histogram` p99 latency (ns).

```vetra
$test: "traceparent_roundtrip_and_rejects_zero_ids" {
    $var: DistributedTracer tr <- DistributedTracer();
    $var: $dict<string, string> carrier <- {};
    $var: TraceSpan s <- tr.start_span("op", None);
    tr.inject(&s, &mut carrier);
    $var: TraceContext ctx <- tr.extract(&carrier).unwrap().unwrap();
    assert_eq(ctx.trace_id, s.trace_id);
    carrier["traceparent"] <- "00-00000000000000000000000000000000-0000000000000000-01";
    assert_eq(tr.extract(&carrier), Err(SysSecError::ERR_SYS_SEC_INVALID_TRACE_CONTEXT("all-zero trace-id")));
}

$test: "audit_chain_detects_edited_entry" {
    $var: AuditLedger led <- AuditLedger.open("/tmp/vetra_test_audit", &test_seed()).unwrap();
    for (i in 0..10) { led.append(sample_fault(i)).await_blocking_in_test().unwrap(); }
    corrupt_byte_in_entry("/tmp/vetra_test_audit", 4);
    assert_eq(led.verify_range(0, 9), Err(SysSecError::ERR_SYS_SEC_AUDIT_CHAIN_BROKEN(4)));
}

$bench: "metrics_histogram_record"(iterations: 100000, warmup: 1000) {
    $var: MetricsCollector m <- MetricsCollector();
    black_box(m.record_histogram("latency_seconds", 0.0123, { "route": "/x" }));
}
```

---

# 13. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { SysSecError };
    $fn: { sys_sec_error_message, sys_sec_error_is_security_event }
}
```
