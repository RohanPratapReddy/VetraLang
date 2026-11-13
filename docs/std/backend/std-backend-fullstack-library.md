# STANDARD FULL-STACK WEB META-FRAMEWORK & RSC/SSR ENGINE ($std::backend::fullstack)

- **NOTE**: This specification defines **`$std::backend::fullstack`** (a member module of the [`std-backend`](std-backend-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.backend.fullstack" get .`).
- **NOTE**: Delivers React / Next.js App-Router & Pages-Router parity on native servers and edge workers, pairing directly with [`$std::devtools::webui`](../devtools/std-devtools-webui-library.md) (`VNode`, `Signal`, `StreamingSsrRenderer`, `HydrationMode`): convention-based file-system `AppRouter`, **React Server Components (`RSC`) Wire Flight Streamer**, CSRF-protected **`$@ServerAction`** boundaries, **Static Site Generation (`SSG`)**, **Incremental Static Regeneration (`ISR`)**, **Partial Prerendering (`PPR`)**, Edge Middleware, `cookies()` / `headers()` / `draft_mode()` server request context, and image/font asset optimization.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. CONVENTION FILE-SYSTEM APP ROUTER (`fullstack::router`)

Supports full nested layouts, dynamic params, catch-all routes, route groups, parallel `@slots`, and intercepting modal routes:

```vetra
$enum: AppSegmentKind {
    Static(string literal),
    Dynamic(string param),        # [id]
    CatchAll(string param),       # [...slug]
    OptionalCatchAll(string param),# [[...slug]]
    RouteGroup(string group_name),# (marketing) - omitted from URL
    ParallelSlot(string slot_name),# @analytics
    InterceptSameLevel(string seg)# (.)photo
}

$enum: RenderStrategy {
    StaticSsg,
    IncrementalIsr(u64 revalidate_seconds),
    DynamicSsr,
    PartialPrerenderPpr, # Static shell at build/edge + streamed Suspense holes
    EdgeRuntime
}

$struct: AppRouteEntry {
    string file_path;
    string url_pattern;
    $list<string> layout_chain;      # Nested root -> leaf layout wrappers
    Option<string> loading_boundary;
    Option<string> error_boundary;
    Option<string> not_found_boundary;
    RenderStrategy strategy;
}

$class: "AppRouter" {
    $fn:"scan_app_directory"(string app_dir) -> Result[AppRouter, $list<Diagnostic>];
    $fn:"resolve_request"($self_ref, string url_path) -> Option<(AppRouteEntry, $map<string, string>)>;
    $fn:"generate_static_params"(string route_id, $fn() -> $list<$map<string, string>> params_fn) -> u32;
}
```

---

# 2. REACT SERVER COMPONENTS (`RSC` FLIGHT) & `$@ServerAction` (`fullstack::rsc`)

## 1. RSC Wire Flight Stream & Suspense Out-of-Order Resolution

```vetra
$enum: RscChunkKind {
    ModuleReference(string chunk_id, $list<string> export_names), # Client component island boundary
    ServerTreeJson(u32 suspense_id, string vdom_payload_json),
    HintPreload(string asset_url, string asset_type),
    ErrorBoundaryFallback(u32 suspense_id, string digest)
}

$class: "RscFlightStream" {
    $fn:"new"() -> RscFlightStream;
    $fn:"push_server_node"(&mut $self, &VNode node) -> void;
    $fn:"push_client_island"(&mut $self, string module_id, string props_json) -> void;
    $fn:"stream_suspense_boundary"(&mut $self, u32 slot_id, $fn() -> VNode async_loader, VNode fallback) -> void;
    $fn:"to_http_response"($self) -> HttpResponse; # Content-Type: text/x-component; charset=utf-8
}
```

## 2. Server Actions (`$@ServerAction` / `"use server"`)

- Decorated `$fn` functions are assigned a signed cryptographic Action ID, validated against `Origin`/`Host` CSRF headers, decode either multipart form submissions (progressive no-JS enhancement) or JSON action payloads, and return serialized mutations plus `RevalidateTag` headers cleanly:

```vetra
$struct: ServerActionContext {
    string action_id;
    bool csrf_origin_verified;
    Option<string> idempotency_key;
}

$class: "ServerActionRegistry" {
    $fn:"register"(string action_hash, $fn(&ServerActionContext, HttpRequest) -> HttpResponse handler) -> void;
    $fn:"dispatch"($self_ref, string action_id, HttpRequest req) -> HttpResponse;
}
```

---

# 3. RENDERING ENGINE, EDGE MIDDLEWARE, `ISR`/`PPR` CACHE & ASSET PIPELINE

## 1. `ISR` / `PPR` Cache Lifecycle State Machine (`$stmac`)

```vetra
$struct: $state_ppr_edge_hit      { string route_key; u64 age_secs; }
$struct: $state_ppr_streaming_hole{ u32 pending_suspense_slots; string shell_hash; }
$struct: $state_isr_stale_reval   { string cache_tag; u64 stale_secs; }
$struct: $state_isr_rebuilding    { string cache_tag; u64 rebuild_start_ns; }
$struct: $state_isr_purged        { string cache_tag; }

$stmac: ($name <- "fullstack_isr_ppr_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_ppr_edge_hit, $struct:$state_ppr_streaming_hole,
        $struct:$state_isr_stale_reval, $struct:$state_isr_rebuilding,
        $struct:$state_isr_purged
    ];
    $init: $struct:$state_ppr_edge_hit;
    $transition: (from: $state_ppr_edge_hit,       to: $state_ppr_streaming_hole, on: dynamic_hole_detected);
    $transition: (from: $state_ppr_streaming_hole, to: $state_ppr_edge_hit,       on: stream_flushed);
    $transition: (from: $state_ppr_edge_hit,       to: $state_isr_stale_reval,    on: ttl_expired);
    $transition: (from: $state_isr_stale_reval,    to: $state_isr_rebuilding,     on: bg_reval_started); # Stale-While-Revalidate
    $transition: (from: $state_isr_rebuilding,     to: $state_ppr_edge_hit,       on: atomic_swap_ok);
    $transition: (from: *,                         to: $state_isr_purged,         on: on_demand_purge_tag);
    $transition: (from: $state_isr_purged,         to: $state_isr_rebuilding,     on: next_request_miss);
}
```

## 2. On-Demand Revalidation, Request Context & Asset Optimizer

```vetra
$class: "RevalidateTag" {
    $fn:"purge"(string cache_tag) -> void;
    $fn:"purge_path"(string url_path) -> void;
}

$class: "ServerRequestContext" {
    $fn:"cookies"() -> $map<string, string>;
    $fn:"headers"() -> $map<string, string>;
    $fn:"is_draft_mode"() -> bool;
    $fn:"set_draft_mode"(bool enabled, string secret_token) -> HttpResponse;
    $fn:"redirect_server"(string url, u16 code) -> HttpResponse;
    $fn:"not_found_abort"() -> HttpResponse;
}

$class: "EdgeMiddleware" {
    $fn:"new"($list<string> path_matchers, $fn(HttpRequest) -> EdgeAction handler) -> EdgeMiddleware;
}

$enum: EdgeAction { Next, Rewrite(string internal_path), Redirect(string url, u16 code), RespondImmediate(HttpResponse resp) }

$class: "WebAssetOptimizer" {
    $fn:"optimize_image"(string src_path, u32 width_px, u8 quality_0_100, string fmt_avif_or_webp) -> Result[HttpResponse, string];
    $fn:"subset_woff2_font"(string font_path, string unicode_range, string font_display) -> Result[string, string];
}

$test: "fullstack_router_dynamic_and_action_smoke" {
    $var: RscFlightStream flight <- RscFlightStream::new();
    flight.push_client_island("CounterWidget", "{\"initial\":5}");
    $var: HttpResponse res <- flight.to_http_response();
    assert_eq(res.header("Content-Type"), Some("text/x-component; charset=utf-8"));
}
```

---

# 4. RSC SERVER ACTION MUTATION STATE, STREAMING FLIGHT PIPELINE & `$export` MANIFEST

```vetra
$struct: $state_rsc_action_mutating {
    string action_id;
    bool optimistic_ui_pending;
    $list<string> invalidated_tags;
}

$@Hod: "vmem_tier"($tier2_ram)
$fn: "stream_ppr_shell_and_holes_pipeline"(&VNode static_shell, &mut RscFlightStream flight) -> HttpResponse {
    $pl: (serial, SISE) {
        $stage: "flush_prerendered_edge_html_shell" {
            flight.push_server_node(static_shell);
        }
        $stage: "resolve_and_stream_suspense_boundaries" {
            # Stream out-of-order RSC Flight chunks as async DB/API futures resolve
        }
    }
    $ret flight.to_http_response();
}

$export: {
    AppSegmentKind, RenderStrategy, AppRouteEntry, AppRouter,
    RscChunkKind, RscFlightStream, ServerActionContext, ServerActionRegistry,
    RevalidateTag, ServerRequestContext, EdgeMiddleware, EdgeAction,
    WebAssetOptimizer, fullstack_isr_ppr_fsm,
    $state_ppr_edge_hit, $state_ppr_streaming_hole, $state_isr_stale_reval,
    $state_isr_rebuilding, $state_isr_purged, $state_rsc_action_mutating,
    stream_ppr_shell_and_holes_pipeline
};
```

---

# 5. TYPED ERROR MODEL, STREAMING SSR & EDGE CASES (`$std::backend::fullstack`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `FullstackError` -> `@error_band("E10480..E10499")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10480..E10499")
$enum: FullstackError {
    ErrRouteConflict(string),   # Ambiguous dynamic/catch-all segments at same specificity
    ErrInvalidActionId,         # Unknown or tampered $@ServerAction cryptographic ID
    ErrCsrfOriginMismatch,      # Origin/Host header mismatch on ServerAction POST
    ErrSuspenseTimeout(u32),    # Streaming Suspense boundary exceeded render deadline
    ErrIsrRevalidationFailed(string),
    ErrAssetOptimizeFailed(string),
    ErrDraftModeUnauthorized
}

$struct: MetadataHead {
    string title;
    Option<string> description;
    Option<string> canonical_url;
    $map<string, string> open_graph_tags;
}

$class: "StaticSiteGenerator" {
    $fn:"build_all_static_routes"(AppRouter &router, string out_dir) -> Result[u32, FullstackError];
    $fn:"render_metadata_head"(MetadataHead &meta) -> string;
}

$fn:"fullstack_error_message"(FullstackError err) -> string;
```

**Edge cases**:
- Route specificity precedence in `AppRouter.resolve_request`: `Static` > `Dynamic` (`[id]`) > `CatchAll` (`[...slug]`) > `OptionalCatchAll` (`[[...slug]]`); two sibling `[a]` and `[b]` dynamic folders under the same parent fail `scan_app_directory` with `ErrRouteConflict`.
- `RouteGroup` (`(marketing)`) affects layout nesting (`layout_chain`) without appearing in `url_pattern`.
- `ServerActionRegistry.dispatch` rejects requests where `Origin` does not match `Host` (or `X-Forwarded-Host` when trusted) with `403` / `ErrCsrfOriginMismatch`.
- `PartialPrerenderPpr` flushes the static edge shell immediately (`TTFB < 10 ms`) and streams `<template>` + inline `<script>` swap chunks for each `stream_suspense_boundary` slot as async futures complete.

---

# 6. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `AppRouter` | yes | yes (immutable radix tree) | Owns compiled route table | `O(L)` URL segment match (`L` segments) |
| `RscFlightStream` | yes | no (per-request stream) | Owns serialized Flight chunks | `O(N)` nodes streamed |
| `ServerActionRegistry` | yes | yes (immutable hash map) | Owns action ID -> handler table | `O(1)` dispatch |
| `EdgeMiddleware` | yes | yes | Shared across edge workers | `O(M)` matcher evaluation |
| `WebAssetOptimizer` | yes | yes (content-addressed cache) | Owns encoded AVIF/WebP/WOFF2 cache | `O(P)` pixels on cache miss; `O(1)` hit |

---

# 7. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| File-system App Router | none | Next-like custom / Django URLs | Leptos / Dioxus / Axum | Spring MVC | `AppRouter` |
| RSC / Streaming SSR | none | none | Leptos / Dioxus SSR | JTE / Thymeleaf | `RscFlightStream`, `stream_ppr_shell_and_holes_pipeline` |
| Server Actions RPC | none | HTMX / FastHTML | Leptos `#[server]` | Vaadin / HTMX | `$@ServerAction`, `ServerActionRegistry` |
| ISR / PPR cache | Varnish VCL | custom cache | custom | Spring Cache | `fullstack_isr_ppr_fsm`, `RevalidateTag` |

---

# 8. PERFORMANCE & PLATFORM NOTES

- **Edge vs. Node/Native**: `EdgeRuntime` routes compile to lightweight `$micro_routine` handlers with zero filesystem access; `StaticSsg` and `IncrementalIsr` share an atomic lock-free cache tier (`$vmem.$tier2_dram` + disk).
- **Compression**: Always pair `RscFlightStream` with `Brotli` or `Gzip` streaming compression in [`$std::backend::middleware`](std-backend-library.md) and set `X-Accel-Buffering: no` when behind reverse proxies so Suspense chunks flush immediately.

---

# 9. TESTING & BENCHMARK GUIDANCE

- Test `AppRouter` specificity, `(routeGroups)`, `@parallelSlots`, and `(.)intercept` resolution against a fixture directory tree.
- Verify `fullstack_isr_ppr_fsm` transitions: cache hit -> TTL expiry -> background stale-while-revalidate -> atomic swap -> `RevalidateTag.purge()`.
- Benchmark TTFB (ms) for `PartialPrerenderPpr` static shell vs. full `DynamicSsr` and RSC Flight payload size (KiB).

---

# 10. PRACTICAL EXAMPLE: PPR ROUTE WITH SERVER ACTION & REVALIDATION

```vetra
at $env:$path::$default <- "std.backend.fullstack" get {
    "AppRouter", "RscFlightStream", "RevalidateTag", "ServerRequestContext"
}

$fn:"render_dashboard_page"(ServerRequestContext ctx) -> HttpResponse {
    $var: RscFlightStream flight <- RscFlightStream::new();
    $if (ctx.is_draft_mode()) {
        flight.push_client_island("DraftBanner", "{}");
    }
    flight.push_client_island("MetricsChart", "{\"range\":\"7d\"}");
    $ret flight.to_http_response();
}
```

---

# 11. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { FullstackError };
    $struct: { MetadataHead };
    $obj: { StaticSiteGenerator };
    $fn: { fullstack_error_message }
}
```
