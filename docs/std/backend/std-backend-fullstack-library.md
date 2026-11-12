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
    $fn:"scan_app_directory"(string app_dir) -> Result<AppRouter, $list<Diagnostic>>;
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
    $fn:"optimize_image"(string src_path, u32 width_px, u8 quality_0_100, string fmt_avif_or_webp) -> Result<HttpResponse, string>;
    $fn:"subset_woff2_font"(string font_path, string unicode_range, string font_display) -> Result<string, string>;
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
