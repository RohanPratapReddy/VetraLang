# VNDI: OBSERVABILITY

- **NOTE**: Status **DESIGN**. Transport and format of metrics, traces and logs are those of the platform; this file fixes names and content.
- **NOTE (normative security)**: an implementation of this file MUST satisfy NX4, PI12, PI15 of [`21-execution-and-ingestion-security.md`](21-execution-and-ingestion-security.md); no option disables them.

## Table of Contents

1. [Metrics](#1-metrics)
2. [Traces](#2-traces)
3. [Logs](#3-logs)
4. [Audit](#4-audit)
5. [Redaction](#5-redaction)
6. [Health](#6-health)
7. [Cross-Links](#7-cross-links)

---

# 1. Metrics

Labels have bounded value sets. Names, filters, principals and urls are never labels; `mount` is the configured prefix.

| Metric | Kind | Labels |
| :--- | :--- | :--- |
| `vndi_operations_total` | counter | `operation`, `mount`, `provider`, `code` |
| `vndi_operation_seconds` | histogram | `operation`, `mount`, `provider` |
| `vndi_in_flight` | gauge | `mount` |
| `vndi_retries_total` | counter | `mount`, `code` |
| `vndi_unknown_outcomes_total` | counter | `mount` |
| `vndi_denials_total` | counter | `action`, `scheme` |
| `vndi_connections_open` | gauge | `mount` |
| `vndi_connect_failures_total` | counter | `mount`, `stage` (`resolve`, `connect`, `tls`, `authenticate`) |
| `vndi_cache_lookups_total` | counter | `mount`, `result` (`hit`, `miss`, `negative_hit`, `revalidated`, `stale`) |
| `vndi_cache_bytes`, `vndi_cache_entries` | gauge | |
| `vndi_watches_open` | gauge | `mount` |
| `vndi_watch_events_total` | counter | `mount`, `kind` |
| `vndi_watch_lost_total` | counter | `mount` |
| `vndi_referrals_total` | counter | `mount`, `disposition` (`reported`, `followed`, `refused`) |
| `vndi_decode_refusals_total` | counter | `provider`, `reason` |

# 2. Traces

One span `vndi.<operation>` per public operation, with children for `connect`, `authenticate`, `provider_call`, `referral_follow`. Attributes: mount, provider, scheme, depth of the name, result code, attempts, freshness, entry count. Trace context is passed in `operation_options.trace`; it is sent to a broker, and to no directory server.

# 3. Logs

| Level | Event |
| :--- | :--- |
| error | provider contract violation, protocol violation |
| warn | connection loss, unknown outcome, watch lost, dropped control |
| info | session open and close with mount count |
| debug | per operation summary |

Logging a value never triggers a lookup, and no log layer interprets a message (the Log4Shell lesson).

# 4. Audit

```vetra
$struct: audit_record {
    uint64 time_unix_ns;
    str    program_identity;
    [uint8:32] principal_digest;
    str    action;                     # snake_case operation name
    str    scheme;
    str    authority;
    str    name_text;                  # escaped, truncated at 256 bytes
    uint64 code;                       # 0 for success
    Option[binding_version] version;
    Option[uint64] trace_id;
}
```

Denials are always recorded; mutations when `naming.observe.audit` is `mutations` (default) or `all`; reads when `all`. The audit sink is bounded; when it is full, mutations fail with `ERR_VNDI_RESOURCE_EXHAUSTED` before being sent, and denial records are counted.

The sink is held in memory: the program takes the records (`drain_audit`), and records not taken are gone when the process ends. The library holds no output of its own to finish at exit (files are written and synchronised inside the operation that changes them), so it registers no exit hook.

# 5. Redaction

Values, secret attribute values, credentials, filter assertion values and server diagnostic text above debug level are never emitted. Filters appear as shapes (`(&(objectClass=?)(mail=?))`). Names can be personal data: a mount option `redact_names` replaces them with a keyed digest.

# 6. Health

`session.health()` returns per mount: connected or idle, last success time, last fault code, features in effect. It performs no network traffic unless `probe` is requested. `vetra naming doctor` is its interactive form.

# 7. Cross-Links

[`13-security-capabilities-and-privilege.md`](13-security-capabilities-and-privilege.md) · [`15-command-line-interface.md`](15-command-line-interface.md) · [`../vre/6-memory-limits-security-policy-and-diagnostics.md`](../vre/6-memory-limits-security-policy-and-diagnostics.md)
