# UNIVERSAL OBSERVABILITY, SECURITY & FAULT TRIAGE LIBRARY ($lib::sys::sec)

- **NOTE**: This specification defines the complete Universal Observability, Security & Fault Triage Library (`$lib::sys::sec`, aliased as `$lib::sys::obs`). It provides OpenTelemetry metrics and tracing, high-speed structured logging, mTLS PKI certificate validation, and universal diagnostic fault triage with immutable security gates.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::sec`, package `"lib.sys.sec"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.sec" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::sec` provides enterprise-grade telemetry and non-bypassable security barriers:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::sys::sec::metrics`** | Prometheus counters, gauges, histograms with logarithmic bucket boundaries | `$vmem.$tier0_cache` (Atomic Registers) |
| **`$lib::sys::sec::tracing`** | OpenTelemetry distributed trace spans and context propagation | `$vmem.$tier2_dram` |
| **`$lib::sys::sec::logging`** | High-throughput structured JSON logging with lock-free ring ingestion | `$vmem.$tier2_dram` |
| **`$lib::sys::sec::pki`**     | mTLS certificate validation, Step-CA client, dynamic secret lease renewal | `$vmem.$tier1_sram` (Secure Memory) |
| **`$lib::sys::sec::triage`**  | Diagnostic fault triage (user repairable vs. admin security audit gates) | `$vmem.$tier0_cache` |

- **Interrupt Telemetry & Security Triage Bridge**: Lockdep IRQ-off latency histograms, runaway IRQ storm circuit-breaking, and admin fault-triage gates integrate with `IrqTelemetryStats`, `InterruptStormBreaker`, `IsrErrorBridge`, and `DeadLetterEnvelope` in [`$std::interrupts`](../../std/systems/std-interrupts-library.md).

---

# 2. OBSERVABILITY & DISTRIBUTED TRACING ($lib::sys::sec::metrics & tracing)

```vetra
$struct: MetricPoint {
    string metric_name;
    f64 value;
    $dict<string, string>: labels;
    u64 timestamp_ns;
}

$struct: TraceSpan {
    string trace_id;
    string span_id;
    Option<string> parent_span_id;
    string operation_name;
    u64 start_time_ns;
    u64 end_time_ns;
    $dict<string, string>: attributes;
}

$class: "MetricsCollector" {
    $fn:"increment_counter"(string name, f64 delta, $dict<string, string> labels) -> void;
    $fn:"set_gauge"(string name, f64 value, $dict<string, string> labels) -> void;
    $fn:"record_histogram"(string name, f64 sample, $dict<string, string> labels) -> void;
}

$class: "DistributedTracer" {
    $fn:"start_span"(string operation_name, Option<string> parent_id) -> TraceSpan;
    $fn:"end_span"(&mut TraceSpan span) -> void;
}
```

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

$class: "StructuredLogger" {
    $fn:"log"(LogLevel level, string message, $dict<string, string> context_fields) -> void;
}

$class: "PkiClient" {
    $fn:"verify_peer_certificate"(&$buf[u8] der_cert, string expected_common_name) -> Result[bool, string];
    $fn:"renew_certificate"(string cert_id) -> Result[$buf[u8], string];
}
```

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

$class: "FaultTriageGatekeeper" {
    $fn:"triage_fault"(string raw_error, string context_actor) -> SecurityFaultRecord;
    $fn:"can_auto_remediate"(SecurityFaultRecord record) -> bool;
    $fn:"seal_security_audit"(SecurityFaultRecord record) -> void; # Emits to immutable append-only ledger
}
```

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

---

# 5A. PIPELINED TELEMETRY & AUDIT SEALING (`$pl` / `$tc`)

```vetra
$pl: TelemetryAuditPipeline ($mode: $serial, $topology: $SIME, $tc: "sec_audit_tc") {
    $stage: SpanExtractStage ($routine: $nano_routine) -> TraceSpan;
    $stage: FaultClassifyStage ($routine: $micro_routine) -> SecurityFaultRecord;
    $stage: LedgerSealStage ($routine: $routine) -> bool;
}
```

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
        FaultTriageGatekeeper,
        TelemetryAuditPipeline
    };
    $struct: {
        MetricPoint,
        TraceSpan,
        SecurityFaultRecord,
        $state_sec_intercepted,
        $state_sec_classifying_fault,
        $state_sec_user_repairable,
        $state_sec_security_escalated,
        $state_sec_audited_sealed,
        $state_sec_sandbox_quarantined
    };
    $enum: {
        LogLevel,
        FaultCategory
    };
    $stmac: {
        security_fault_triage_fsm
    }
}
```

---

# 7. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Non-Bypassable Security Fault Auditing
```vetra
at $env:$path::$installed <- "lib.sys.sec" get { "FaultTriageGatekeeper", "SecurityFaultRecord" }

$fn:"handle_runtime_fault"(string error_msg, string actor_id) -> void {
    $var: FaultTriageGatekeeper gatekeeper <- FaultTriageGatekeeper();
    $var: SecurityFaultRecord record <- gatekeeper.triage_fault(error_msg, actor_id);

    if (gatekeeper.can_auto_remediate(record)) {
        $std::io::println("Fixable user input error: {record.error_message}");
    } else {
        # Critical security event: immutable audit seal
        gatekeeper.seal_security_audit(record);
        $std::io::eprintln("SECURITY VIOLATION SEALED IN AUDIT LEDGER. FAULT ID: {record.fault_id}");
    }
}
```

---

# 8. TYPED ERROR MODEL & EDGE CASES (`$lib::sys::sec`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SysSecError` -> `@error_band("E10760..E10779")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10760..E10779")
$enum: SysSecError {
    ErrCertExpired,
    ErrCertChainUntrusted(string),
    ErrCertHostnameMismatch(string),
    ErrCaRenewalFailed(string),
    ErrAuditLedgerWriteFailed,
    ErrTelemetryDropOverflow,
    ErrQuarantineFailed(string)
}

$fn:"sys_sec_error_message"(SysSecError err) -> string;
```

**Edge cases**:
- `FaultTriageGatekeeper.can_auto_remediate` returns `true` **only** for `FaultCategory.UserFixableInput` and `FaultCategory.SystemTransientError`; `SecurityIntegrityViolation` and `SandboxEscapeAttempt` are non-bypassable and always transition `security_fault_triage_fsm` through `$state_sec_security_escalated` -> `$state_sec_audited_sealed` -> `$state_sec_sandbox_quarantined`.
- `PkiClient.verify_peer_certificate` validates X.509 `notBefore`/`notAfter`, SAN/CN matching, and OCSP/CRL revocation before returning `Ok(true)`.
- `MetricsCollector` and `StructuredLogger` write to lock-free per-core ring buffers so logging inside hot paths never blocks on disk or network I/O.

---

# 9. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `MetricsCollector` | yes | yes (lock-free atomic counters/histograms) | Process-global metric registry | `O(1)` counter/gauge/histogram |
| `DistributedTracer` | yes | yes (lock-free span ring) | Owns active span exporter | `O(1)` start/end span |
| `StructuredLogger` | yes | yes (per-thread MPSC ring) | Owns JSON log buffer | `O(L)` format (`L` fields) |
| `PkiClient` | yes | yes | Owns root CA & Step-CA client | `O(C)` chain verify (`C` certs) |
| `FaultTriageGatekeeper` | yes | yes | Owns append-only audit ledger handle | `O(1)` triage + Ed25519 seal |

---

# 10. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Prometheus + OTel | `opentelemetry-cpp` | `opentelemetry-sdk` | `tracing` + `metrics` | Micrometer + OTel | `MetricsCollector`, `DistributedTracer` |
| Structured Logging | `spdlog` | `structlog` | `tracing-subscriber` | Log4j2 / SLF4J | `StructuredLogger` |
| mTLS / Step-CA PKI | OpenSSL `X509_verify_cert` | `cryptography.x509` | `rustls-webpki` | `PKIXCertPathValidator` | `PkiClient` |

---

# 11. PERFORMANCE & PLATFORM NOTES

- **Logarithmic Histograms**: `MetricsCollector.record_histogram` uses HDR-style power-of-two sub-bucket indexing with atomic `u64` increments (`< 15 ns` per sample, zero heap allocation).
- **Audit Seal**: `SecurityFaultRecord.cryptographic_seal` is a 64-byte Ed25519 signature chained over the previous ledger entry hash to prevent silent log truncation.

---

# 12. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) `SandboxEscapeAttempt` non-bypassable escalation & `can_auto_remediate == false`, (2) expired/wrong-SAN X.509 rejection, (3) concurrent `MetricsCollector` increments across 16 `$routine`s.
- Benchmark `StructuredLogger.log` throughput (events/s) and `MetricsCollector.record_histogram` p99 latency (ns).

---

# 13. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { SysSecError };
    $fn: { sys_sec_error_message }
}
```
