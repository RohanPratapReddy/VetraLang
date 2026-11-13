# STANDARD FULL-STACK WEB META-FRAMEWORK & RSC/SSR ENGINE ($std::backend::fullstack)

- **NOTE**: This specification defines **`$std::backend::fullstack`** (a member module of the [`std-backend`](std-backend-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.backend.fullstack" get .`).
- **NOTE**: Delivers React / Next.js App-Router & Pages-Router parity on native servers and edge workers, pairing directly with [`$std::devtools::webui`](../devtools/std-devtools-webui-library.md) (`VNode`, `Signal`, `StreamingSsrRenderer`, `HydrationMode`): convention-based file-system `AppRouter`, **React Server Components (`RSC`) Wire Flight Streamer**, CSRF-protected **`$@ServerAction`** boundaries, **Static Site Generation (`SSG`)**, **Incremental Static Regeneration (`ISR`)**, **Partial Prerendering (`PPR`)**, Edge Middleware, `cookies()` / `headers()` / `draft_mode()` server request context, route handlers, metadata/SEO files, i18n routing, data-cache/full-route-cache layers, and image/font asset optimization.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (round 2)**: Types are spelled in the conventions form (`str`, `u8..u64`, `$void`, `Option[T]`, `Result[T, E]`, `$list<T>`/`$map<K, V>`; the angle collection form used by this package is retained). Receivers use the dominant `&self`/`&mut self` form (gap `R2-A5-02`). **Execution classes**: route scanning and manifest generation are `ASYNC` (file-system walk through [`$std::fs`](../core/std-fs-library.md)); route *matching*, cookie/header accessors, metadata rendering and chunk encoding are `COMPUTE`; rendering, data fetching, cache I/O, server actions, image/font optimisation and revalidation are `ASYNC` and return `$handle[T]`. This module owns **no `SYNC-GATE`**: the only gate it touches is the atomic cache-entry swap, which is a single `__pipeline__`-committed pointer exchange performed by `$std::sync` (`AtomicArc`), not by this library.
- **NOTE (round 2)**: The previous revision's `$@Hod: "vmem_tier"(...)` decorator and `$tier2_ram` spelling were removed; the canonical tier is `$tier2_dram` and tier placement is expressed in prose/tables (gap `R2-D5-02`, reused).

## Table of contents

1. Convention file-system `AppRouter` (`fullstack::router`)
2. File conventions, route handlers, metadata files, i18n routing
3. React Server Components (RSC Flight) and `$@ServerAction`
4. Rendering engine, caching layers and the `ISR`/`PPR` state machine
5. Edge middleware, request context, assets (images, fonts, scripts)
6. Pages-Router compatibility (`getStaticProps` family)
7. Mutation state, streaming pipeline and `$export` manifest
8. Typed error model (`FullstackError`, `E10480..E10499`)
9. Thread-safety, ownership and complexity
10. Equivalent features in other languages and migration table
11. Performance and platform notes
12. Testing and benchmark guidance
13. Worked examples
14. Addendum `$export` declarations

---

# 1. CONVENTION FILE-SYSTEM APP ROUTER (`fullstack::router`)

Supports full nested layouts, dynamic params, catch-all routes, route groups, parallel `@slots`, and intercepting modal routes:

```vetra
$enum: AppSegmentKind {
    Static(str literal),
    Dynamic(str param),             # [id]
    CatchAll(str param),            # [...slug]
    OptionalCatchAll(str param),    # [[...slug]]
    RouteGroup(str group_name),     # (marketing) - omitted from URL
    ParallelSlot(str slot_name),    # @analytics
    InterceptSameLevel(str seg),    # (.)photo
    InterceptParent(str seg),       # (..)photo
    InterceptGrandparent(str seg),  # (..)(..)photo
    InterceptRoot(str seg),         # (...)photo
    PrivateFolder(str name)         # _components - never routable
}

$enum: RenderStrategy {
    StaticSsg,
    IncrementalIsr(u64 revalidate_seconds),
    DynamicSsr,
    PartialPrerenderPpr, # Static shell at build/edge + streamed Suspense holes
    EdgeRuntime
}

$struct: AppRouteEntry {
    str file_path;
    str url_pattern;
    $list<str> layout_chain;      # Nested root -> leaf layout wrappers
    Option[str] loading_boundary;
    Option[str] error_boundary;
    Option[str] not_found_boundary;
    Option[str] template_chain_head;
    $map<str, str> parallel_slots;   # slot name -> entry file
    RenderStrategy strategy;
}

$class: "AppRouter" {
    $fn:"scan_app_directory"(str app_dir) -> $handle[Result[AppRouter, $list<Diagnostic>]];    # ASYNC
    $fn:"resolve_request"(&self, str url_path) -> Option[(AppRouteEntry, $map<str, str>)];       # COMPUTE
    $fn:"generate_static_params"(str route_id, $fn() -> $handle[$list<$map<str, str>>] params_fn) -> $handle[u32];   # ASYNC
    $fn:"routes"(&self) -> $list<AppRouteEntry>;                                                 # COMPUTE
    $fn:"manifest_json"(&self) -> str;                                                           # COMPUTE; deterministic
}
```

## 1.1 Segment syntax table

| Folder name | `AppSegmentKind` | URL effect | Next.js equivalent |
| :--- | :--- | :--- | :--- |
| `blog` | `Static("blog")` | `/blog` | `app/blog` |
| `[id]` | `Dynamic("id")` | one segment, value in params | `[id]` |
| `[...slug]` | `CatchAll("slug")` | one or more segments, `$list<str>` joined with `/` | `[...slug]` |
| `[[...slug]]` | `OptionalCatchAll("slug")` | zero or more segments (also matches the parent URL) | `[[...slug]]` |
| `(marketing)` | `RouteGroup("marketing")` | none; scopes layouts only | `(group)` |
| `@analytics` | `ParallelSlot("analytics")` | none; rendered into the parent layout's `slots["analytics"]` | `@slot` |
| `(.)photo` / `(..)photo` / `(..)(..)photo` / `(...)photo` | `Intercept*` | soft navigation shows the intercepted route inside the current layout (modal), a hard load shows the full route | intercepting routes |
| `_lib` | `PrivateFolder` | never routable (colocation) | `_folder` |

## 1.2 Resolution algorithm

1. Split the path on `/`, percent-decode each segment once, reject `.`/`..`/empty interior segments (400), apply `trailing_slash` policy (`redirect_308` default).
2. Descend the radix tree. At each level priority is `Static` > `Dynamic` > `CatchAll` > `OptionalCatchAll`; no backtracking after a `Static` match fails below it **except** one retry into the `Dynamic` child (so `/a/new` can fall back to `/a/[id]` only when `/a/new` has no page file).
3. Collect `layout_chain` from root to leaf (route-group layouts contribute, URL does not), `loading`, `error`, `not-found` boundaries nearest-wins.
4. Intercepting routes are consulted only when the request carries the soft-navigation header `Vetra-Router-State` produced by the client router of [`std-devtools-webui-library.md`](../devtools/std-devtools-webui-library.md).
5. Result: `Some((entry, params))` or `None` -> the nearest `not-found` boundary is rendered with HTTP 404.

Parameters are `$map<str, str>`; catch-all values are `/`-joined and split by the typed `Params` extractor (Section 2.1).

---

# 2. FILE CONVENTIONS, ROUTE HANDLERS, METADATA FILES & I18N

## 2.1 Reserved file names

| File | Role | Render class |
| :--- | :--- | :-: |
| `page.vetra` | leaf UI for the segment (`$fn:"Page"(Params, SearchParams) -> $handle[VNode]`) | ASYNC |
| `layout.vetra` | shared wrapper; receives `children: VNode` and `slots` | ASYNC |
| `template.vetra` | like `layout` but re-mounted on navigation | ASYNC |
| `loading.vetra` | automatic `Suspense` fallback for the segment | COMPUTE |
| `error.vetra` | client-side error boundary (`$fn(error: ErrorInfo, reset: $fn() -> $void) -> VNode`) | COMPUTE |
| `global-error.vetra` | root error boundary (replaces the root layout) | COMPUTE |
| `not-found.vetra` | UI for `not_found_abort()` and unmatched URLs | COMPUTE |
| `route.vetra` | HTTP route handler (exports `GET`, `POST`, ... as `$fn`s) | ASYNC |
| `default.vetra` | fallback for a parallel slot with no match | COMPUTE |
| `middleware.vetra` | project-root edge middleware (Section 5.1) | ASYNC |
| `instrumentation.vetra` | server start hook (`register()`, `on_request_error(...)`) | ASYNC |
| `opengraph-image.vetra`, `icon.vetra`, `apple-icon.vetra`, `sitemap.vetra`, `robots.vetra`, `manifest.vetra` | generated metadata files | ASYNC |

(`.vetra` is the source extension used by the CLI and module docs.)

```vetra
$struct: Params        { $map<str, str> values; }
$struct: SearchParams  { $map<str, $list<str>> values; }

$struct: RouteHandlerContext {
    Params params;
    SearchParams search;
    ServerRequestContext request;
}

# route.vetra: one exported $fn per HTTP method; unsupported methods answer 405 with Allow:
$fn:"GET"(HttpRequest req, RouteHandlerContext ctx) -> $handle[HttpResponse];
$fn:"POST"(HttpRequest req, RouteHandlerContext ctx) -> $handle[HttpResponse];
```

Route handlers and pages are **mutually exclusive** in one segment (a `page` and a `route` in the same folder is `ErrRouteConflict`). A `GET` route handler is cached as static when it uses no dynamic API (`cookies`, `headers`, request object) and `dynamic <- "auto"`.

## 2.2 Metadata API

```vetra
$struct: MetadataHead {
    str title;
    Option[str] description;
    Option[str] canonical_url;
    $map<str, str> open_graph_tags;
    $map<str, str> twitter_tags;
    Option[str] robots;                       # "index,follow" ...
    $list<(str, str)> alternates;             # (hreflang, href)
    Option[str] theme_color;
    $list<str> json_ld;                       # schema.org documents, serialized JSON
    Option[str] manifest_url;
    $list<MetadataIcon> icons;
}

$struct: MetadataIcon { str rel; str href; Option[str] sizes; Option[str] mime; }

$struct: MetadataTemplate { str title_template; str default_title; }       # "%s | Site"
```

Metadata merge: root layout -> leaf page, shallow per-key override (`title` template applies to the nearest segment's `title` string). `generate_metadata(params)` may be `ASYNC`; fetches it performs are de-duplicated with the page's own (request memoization, Section 4.2). Metadata is resolved **before** the first byte of body when the response is not streaming; under streaming the `<head>` is flushed with the shell and later metadata updates are applied through a `<script>` hoisting chunk.

SEO file generators: `sitemap.vetra` returns `$list<SitemapEntry>` (rendered to `application/xml`, split at 50,000 URLs/50 MiB into an index per sitemaps.org), `robots.vetra` returns `RobotsRules`, `manifest.vetra` returns `WebManifest`.

## 2.3 Internationalised routing

```vetra
$struct: I18nConfig {
    $list<str> locales;            # BCP 47: ["en", "de", "pt-BR"]
    str default_locale;
    I18nDetection detection;       # Header | Cookie | Path | Domain
    bool prefix_default;           # `/en/...` for the default locale too
    $map<str, str> domains;        # domain -> locale
}

$enum: I18nDetection { AcceptLanguage, Cookie(str name), PathPrefix, Domain }
```

`PathPrefix` turns `app/[lang]/...` into `/de/...`; negotiation uses `Negotiator::choose_language` of [`std-backend-api-library.md`](std-backend-api-library.md) Section 4; the chosen locale is stored in a `NEXT_LOCALE`-style cookie (`vetra_locale`, `SameSite=Lax`) and mirrored in `hreflang` alternates. Dictionaries are loaded by server components only (zero client bytes) via `$fn:"get_dictionary"(str lang) -> $handle[Dictionary]`.

---

# 3. REACT SERVER COMPONENTS (`RSC` FLIGHT) & `$@ServerAction` (`fullstack::rsc`)

## 3.1 RSC wire Flight stream & Suspense out-of-order resolution

```vetra
$enum: RscChunkKind {
    ModuleReference(str chunk_id, $list<str> export_names), # Client component island boundary
    ServerTreeJson(u32 suspense_id, str vdom_payload_json),
    HintPreload(str asset_url, str asset_type),
    ErrorBoundaryFallback(u32 suspense_id, str digest),
    TextChunk(u32 id, str text),
    BlobRef(u32 id, str mime, u64 length)
}

$class: "RscFlightStream" {
    $fn:"new"() -> RscFlightStream;                                                              # COMPUTE
    $fn:"push_server_node"(&mut self, &VNode node) -> $void;                                     # COMPUTE (serialises into the chunk buffer)
    $fn:"push_client_island"(&mut self, str module_id, str props_json) -> $void;                 # COMPUTE
    $fn:"stream_suspense_boundary"(&mut self, u32 slot_id, $fn() -> $handle[VNode] async_loader, VNode fallback) -> $void;   # COMPUTE to register; loader is ASYNC
    $fn:"push_hint"(&mut self, str asset_url, str asset_type) -> $void;                          # COMPUTE: `HL` preload hint chunk
    $fn:"to_http_response"(self) -> HttpResponse; # Content-Type: text/x-component; charset=utf-8; COMPUTE (body is a pull stream)
    $fn:"abort"(&mut self, str reason) -> $void;                                                 # COMPUTE: flushes error chunks for open holes
}
```

Flight row format (UTF-8, newline-delimited): `<id-hex>:<tag><json>\n`. Tags used by the encoder: `I` module reference, `J`/(none) model row, `E` error, `H`/`HL` hints, `T` text chunk, `B` binary blob row. Row ids are assigned monotonically per response; a model row may reference another row with `$<id-hex>` before it has been sent (lazy reference = the out-of-order Suspense mechanism). A reference to a row never sent by response end is converted into an `ErrorBoundaryFallback` chunk with a digest (a hash of the error that is logged server-side; the message is never sent in `$release`).

Serialisation rules for props crossing the server->client boundary: plain data (`str`, numbers, `bool`, `Option`, `$list`, `$map`, `$struct` of plain data, `Date` as ISO-8601, `u64` and bigger integers as decimal strings), `VNode` trees, `$handle` of those (streamed as a lazy reference), and **server-action references**. Functions, class instances with methods, and handles to OS resources are rejected at compile time (`FullstackError::ErrNonSerializableProp`).

## 3.2 Server actions (`$@ServerAction` / `"use server"`)

- Decorated `$fn` functions are assigned a signed cryptographic Action ID, validated against `Origin`/`Host` CSRF headers, decode either multipart form submissions (progressive no-JS enhancement) or JSON action payloads, and return serialized mutations plus `RevalidateTag` headers cleanly:

```vetra
$struct: ServerActionContext {
    str action_id;
    bool csrf_origin_verified;
    Option[str] idempotency_key;
    ServerRequestContext request;
}

$class: "ServerActionRegistry" {
    $fn:"register"(str action_hash, $fn(&ServerActionContext, HttpRequest) -> $handle[HttpResponse] handler) -> $void;    # COMPUTE
    $fn:"dispatch"(&self, str action_id, HttpRequest req) -> $handle[HttpResponse];                                       # ASYNC
    $fn:"action_id_for"(&self, str module_path, str fn_name, &$buf[u8] build_salt) -> str;                                # COMPUTE
    $fn:"rotate_keys"(&mut self, &$buf[u8] new_key) -> $void;                                                             # COMPUTE: previous key accepted for one generation
}
```

Action ID: `base32(HMAC-SHA-256(build_key, module_path || 0x00 || fn_name || 0x00 || build_salt)[0..20])` (a **non-guessable**, per-build identifier; unused actions are dead-code-eliminated and their IDs removed from the manifest). Closed-over variables of an action defined inside a server component are **encrypted** (AES-256-GCM, key from `ServerActionRegistry`) into the payload sent to the client and decrypted/authenticated on dispatch, so a client cannot read or forge them.

Dispatch pipeline: (1) method must be `POST`; (2) `Origin` host must equal `Host` or an `allowed_origins` entry (otherwise `ErrCsrfOriginMismatch`, 403); (3) decode: `multipart/form-data` (`$ACTION_ID_<id>` hidden field, no-JS path) or `text/plain`/JSON with the `Next-Action`-style header `Vetra-Action: <id>`; (4) run handler; (5) merge `RevalidateTag`/`revalidate_path` calls made during the action into one `Vetra-Revalidated` response header; (6) return the redirect (303 for form posts) or a Flight stream with the updated tree. Body size is bounded by `server_actions.body_size_limit` (default 1 MiB; `ErrPayloadTooLarge` mapped to 413). Actions are **never idempotent by default**: if the client sends `Idempotency-Key` the `IdempotencyStore` of the API module is consulted.

```vetra
$@ServerAction
$fn:"add_to_cart"(ServerActionContext ctx, FormData form) -> $handle[Result[$void, ProblemDetails]] {
    $var: str sku <- form.get("sku").ok_or(ProblemDetails::new(400, "missing sku", ""))?;
    await cart_service_add(ctx.request.session_id(), sku)?;
    RevalidateTag::purge("cart");
    $ret Ok(());
}
```

---

# 4. RENDERING ENGINE, CACHING LAYERS & `ISR`/`PPR` STATE MACHINE

## 4.1 Four caches (Next.js parity, explicit)

| Cache | Scope | Key | Lifetime | Storage | Invalidation |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Request memoization | one render pass | `(method, url, headers-subset)` of `fetch` | the request | `$tier2_dram` arena | automatic (end of request) |
| Data cache | server, persistent across requests/deploys | `(url, options)` + `tags` | until revalidated | `$tier2_dram` + `$tier5_storage` (via `$std::fs`) | `revalidate_tag`, `revalidate_path`, time (`revalidate_seconds`) |
| Full-route cache | server, per static route | route + params | build or ISR interval | `$tier5_storage` + hot `$tier2_dram` | `RevalidateTag`, redeploy |
| Router cache | client, per tab | URL segments | session / 30 s dynamic, 5 min static | browser | `router.refresh()`, server action |

Cache keys are `xxh3-128`; entries are immutable blobs; swapping an entry is an atomic pointer exchange. The cache backend is pluggable (`CacheHandler` trait: `get`, `set`, `revalidate_tag`, `refresh_tags`) so multiple replicas can share Redis/S3 (see [`std-backend-workers-library.md`](std-backend-workers-library.md) `SingleflightCache` which is used to prevent stampedes on regeneration).

## 4.2 `ISR` / `PPR` cache lifecycle state machine (`$stmac`)

```vetra
$struct: $state_ppr_edge_hit      { str route_key; u64 age_secs; }
$struct: $state_ppr_streaming_hole{ u32 pending_suspense_slots; str shell_hash; }
$struct: $state_isr_stale_reval   { str cache_tag; u64 stale_secs; }
$struct: $state_isr_rebuilding    { str cache_tag; u64 rebuild_start_ns; }
$struct: $state_isr_purged        { str cache_tag; }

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

Semantics: stale content is served during `stale_reval` and `rebuilding` (never blocks a request); on rebuild failure the previous entry is kept and `ErrIsrRevalidationFailed` is logged, the next request retries after `retry_backoff` (default 10 s, x2 up to 5 min). `isr_purged` is *miss-on-next-request* (blocking regeneration), whereas `revalidate_tag(tag, "stale")` marks entries stale (SWR) -- the two behaviours are `RevalidateMode::Expire` and `RevalidateMode::StaleWhileRevalidate`.

## 4.3 On-demand revalidation, `fetch` options, static generation

```vetra
$enum: RevalidateMode { Expire, StaleWhileRevalidate }

$class: "RevalidateTag" {
    $fn:"purge"(str cache_tag) -> $void;                                       # COMPUTE: records intent; applied at action/handler end
    $fn:"purge_path"(str url_path) -> $void;
    $fn:"purge_with"(str cache_tag, RevalidateMode mode) -> $void;
    $fn:"apply"(&mut self) -> $handle[Result[u32, FullstackError]];           # ASYNC: flushes to the CacheHandler, returns entries affected
}

$struct: FetchCacheOptions {
    Option[u64] revalidate_seconds;      # None = default for the route; Some(0) = never cache
    $list<str> tags;
    FetchCacheMode mode;                 # Default | ForceCache | NoStore | OnlyIfCached
}

$enum: FetchCacheMode { Default, ForceCache, NoStore, OnlyIfCached }

$class: "StaticSiteGenerator" {
    $fn:"build_all_static_routes"(&AppRouter router, str out_dir) -> $handle[Result[u32, FullstackError]];    # ASYNC; parallel across routes (bounded by $tc)
    $fn:"render_metadata_head"(&MetadataHead meta) -> str;                                                     # COMPUTE
    $fn:"export_static"(&AppRouter router, str out_dir, StaticExportOptions opts) -> $handle[Result[u32, FullstackError]];
}

$struct: StaticExportOptions { bool trailing_slash; bool images_unoptimized; str base_path; }
```

`export_static` (Next.js `output: "export"`) refuses routes that need a server (`DynamicSsr`, server actions, route handlers not statically evaluable, middleware) with `ErrStaticExportUnsupported`.

---

# 5. EDGE MIDDLEWARE, REQUEST CONTEXT & ASSET PIPELINE

## 5.1 Request context and middleware

```vetra
$class: "ServerRequestContext" {
    $fn:"cookies"() -> $map<str, str>;                                          # COMPUTE (reading marks the route dynamic)
    $fn:"headers"() -> $map<str, str>;                                          # COMPUTE (reading marks the route dynamic)
    $fn:"set_cookie"(&mut self, str name, str value, CookieOptions opts) -> $void;   # COMPUTE; only in actions/route handlers/middleware
    $fn:"is_draft_mode"() -> bool;
    $fn:"set_draft_mode"(bool enabled, str secret_token) -> HttpResponse;
    $fn:"redirect_server"(str url, u16 code) -> HttpResponse;                   # 307/308 (303 from actions)
    $fn:"not_found_abort"() -> HttpResponse;
    $fn:"session_id"(&self) -> Option[str];
}

$struct: CookieOptions { Option[u64] max_age_secs; bool http_only; bool secure; str same_site; Option[str] domain; str path; bool partitioned; }

$class: "EdgeMiddleware" {
    $fn:"new"($list<str> path_matchers, $fn(HttpRequest) -> $handle[EdgeAction] handler) -> EdgeMiddleware;
}

$enum: EdgeAction { Next, Rewrite(str internal_path), Redirect(str url, u16 code), RespondImmediate(HttpResponse resp), NextWithHeaders($map<str, str> request_headers, $map<str, str> response_headers) }
```

Matchers use the `ApiRouter` path syntax plus negative lookahead exclusion lists (`exclude <- ["/_assets/*", "/api/health"]`) and `has`/`missing` conditions over headers, cookies and query. Middleware runs **before** the cache and before routing, in a restricted runtime: `$micro_routine` budget (default 50 ms CPU), no file-system access, no `$std::process`, `fetch` and `$std::crypto` allowed; exceeding the budget returns `ErrEdgeBudgetExceeded` (500) in the default fail-closed mode (`fail_open <- true` continues with `Next`).

## 5.2 Asset optimisation

```vetra
$class: "WebAssetOptimizer" {
    $fn:"optimize_image"(str src_path, u32 width_px, u8 quality_0_100, str fmt_avif_or_webp) -> $handle[Result[HttpResponse, FullstackError]];
    $fn:"subset_woff2_font"(str font_path, str unicode_range, str font_display) -> $handle[Result[str, FullstackError]];
    $fn:"image_srcset"(&self, str src_path, &$list<u32> widths, &$list<str> formats) -> $handle[Result[ImageSet, FullstackError]];   # ASYNC
    $fn:"blur_placeholder"(str src_path) -> $handle[Result[str, FullstackError]];                 # data: URI, 8x8 LQIP
}

$struct: ImageSet { str srcset; str sizes; str fallback_src; u32 intrinsic_width; u32 intrinsic_height; }
```

Image optimisation: allowed widths are the configured device/image sizes only (arbitrary `w` is rejected to prevent cache-flooding), `Accept` negotiates AVIF > WebP > original, output is content-addressed (`xxh3(src, w, q, fmt)`) and served with `Cache-Control: public, max-age=31536000, immutable`; decoding happens in a `$tc` worker with a hard pixel limit (default 100 MP, `ErrAssetOptimizeFailed("too large")`) and SVG sanitisation. Font subsetting: `unicode-range` splits, `font-display` (`swap|optional|fallback|block`), `size-adjust` fallback metrics to reduce CLS, WOFF2 output with Brotli level 11 ahead of time.

Script loading strategies mirror `next/script`: `BeforeInteractive`, `AfterInteractive` (default), `LazyOnload`, `Worker` (offloaded to a Web Worker).

```vetra
$test: "fullstack_router_dynamic_and_action_smoke" {
    $var: RscFlightStream flight <- RscFlightStream::new();
    flight.push_client_island("CounterWidget", "{\"initial\":5}");
    $var: HttpResponse res <- flight.to_http_response();
    assert_eq(res.header("Content-Type"), Some("text/x-component; charset=utf-8"));
}
```

---

# 6. PAGES-ROUTER COMPATIBILITY (`fullstack::pages`)

For migration, a `pages/` directory is supported next to `app/` (the App Router wins on conflicts):

| Pages-router API | Vetra | Class |
| :--- | :--- | :-: |
| `getStaticProps` / `getStaticPaths(fallback: false\|true\|'blocking')` | `$fn:"get_static_props"(Params) -> $handle[StaticProps]`, `$fn:"get_static_paths"() -> $handle[StaticPaths]` | ASYNC |
| `getServerSideProps` | `$fn:"get_server_side_props"(RouteHandlerContext) -> $handle[ServerProps]` | ASYNC |
| `_app`, `_document`, `_error` | `_app.vetra`, `_document.vetra`, `_error.vetra` | ASYNC |
| `pages/api/*` | route handlers (`route.vetra`) semantics, mounted under `/api` | ASYNC |
| `next/router` | client router of the webui library | n/a |

```vetra
$struct: StaticProps  { str props_json; Option[u64] revalidate_seconds; bool not_found; Option[str] redirect; }
$struct: StaticPaths  { $list<$map<str, str>> paths; StaticFallback fallback; }
$enum:   StaticFallback { False, True, Blocking }
$struct: ServerProps  { str props_json; bool not_found; Option[str] redirect; }
```

---

# 7. RSC SERVER ACTION MUTATION STATE, STREAMING FLIGHT PIPELINE & `$export` MANIFEST

```vetra
$struct: $state_rsc_action_mutating {
    str action_id;
    bool optimistic_ui_pending;
    $list<str> invalidated_tags;
}

# Tier note: the shell and hole buffers live on $vmem.$tier2_dram (gap R2-D5-02: no tier decorator is defined).
$fn: "stream_ppr_shell_and_holes_pipeline"(&VNode static_shell, &mut RscFlightStream flight) -> HttpResponse {
    $pl: ($name <- "ppr_shell_and_holes"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
        $tc: "fullstack_render_tc";
        $stage: "flush_prerendered_edge_html_shell" <- $micro_routine:"push_static_shell"(static_shell, flight) |> $latch[SHELL_HOLES];
        $stage: "resolve_and_stream_suspense_boundaries" <- $micro_routine:"drain_suspense_slots"(flight);
        # Stream out-of-order RSC Flight chunks as async DB/API futures resolve
    }
    $ret flight.to_http_response();
}

$export: {
    AppSegmentKind, RenderStrategy, AppRouteEntry, AppRouter,
    Params, SearchParams, RouteHandlerContext,
    RscChunkKind, RscFlightStream, ServerActionContext, ServerActionRegistry,
    RevalidateMode, RevalidateTag, FetchCacheOptions, FetchCacheMode,
    ServerRequestContext, CookieOptions, EdgeMiddleware, EdgeAction,
    WebAssetOptimizer, ImageSet, I18nConfig, I18nDetection, MetadataIcon, MetadataTemplate,
    StaticProps, StaticPaths, StaticFallback, ServerProps, StaticExportOptions,
    fullstack_isr_ppr_fsm,
    $state_ppr_edge_hit, $state_ppr_streaming_hole, $state_isr_stale_reval,
    $state_isr_rebuilding, $state_isr_purged, $state_rsc_action_mutating,
    stream_ppr_shell_and_holes_pipeline
};
```

---

# 8. TYPED ERROR MODEL, STREAMING SSR & EDGE CASES (`$std::backend::fullstack`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `FullstackError` -> `@error_band("E10480..E10499")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10480..E10499")
$enum: FullstackError {
    ErrRouteConflict(str)            <- 10480, # Ambiguous dynamic/catch-all segments at same specificity
    ErrInvalidActionId               <- 10481, # Unknown or tampered $@ServerAction cryptographic ID
    ErrCsrfOriginMismatch            <- 10482, # Origin/Host header mismatch on ServerAction POST
    ErrSuspenseTimeout(u32)          <- 10483, # Streaming Suspense boundary exceeded render deadline
    ErrIsrRevalidationFailed(str)    <- 10484,
    ErrAssetOptimizeFailed(str)      <- 10485,
    ErrDraftModeUnauthorized         <- 10486,
    ErrNonSerializableProp(str)      <- 10487, # function/handle/class instance crossing the server->client boundary
    ErrStaticExportUnsupported(str)  <- 10488, # dynamic feature in an `export_static` build
    ErrEdgeBudgetExceeded            <- 10489, # middleware CPU/time budget
    ErrActionPayloadInvalid(str)     <- 10490, # undecryptable closure / malformed action body
    ErrCacheHandlerFailed(str)       <- 10491, # CacheHandler get/set/revalidate failure
    ErrMetadataInvalid(str)          <- 10492, # bad canonical URL, oversized title, bad JSON-LD
    ErrI18nUnsupportedLocale(str)    <- 10493,
    ErrManifestStale                 <- 10494  # client references an old build id (skew protection)
}

$fn:"fullstack_error_message"(FullstackError err) -> str;
$fn:"fullstack_error_http_status"(FullstackError err) -> u16;
```

Reserved for future use: `10495..10499` (5 codes). Deployment skew: every Flight response and action carries the build id; a client with an older id receives `ErrManifestStale` (409) and performs a hard navigation.

**Edge cases**:
- Route specificity precedence in `AppRouter.resolve_request`: `Static` > `Dynamic` (`[id]`) > `CatchAll` (`[...slug]`) > `OptionalCatchAll` (`[[...slug]]`); two sibling `[a]` and `[b]` dynamic folders under the same parent fail `scan_app_directory` with `ErrRouteConflict`.
- `RouteGroup` (`(marketing)`) affects layout nesting (`layout_chain`) without appearing in `url_pattern`; two groups may define the same URL only if exactly one has a `page`.
- `ServerActionRegistry.dispatch` rejects requests where `Origin` does not match `Host` (or `X-Forwarded-Host` when trusted) with `403` / `ErrCsrfOriginMismatch`; requests without `Origin` are accepted only for same-site `Sec-Fetch-Site: same-origin`.
- `PartialPrerenderPpr` flushes the static edge shell immediately (`TTFB < 10 ms`) and streams `<template>` + inline `<script>` swap chunks for each `stream_suspense_boundary` slot as async futures complete. A hole that exceeds `suspense_timeout_ms` (default 30 000) is replaced by its error fallback (`ErrSuspenseTimeout`).
- Using `cookies()`/`headers()` in a static route flips it to dynamic at build time (`DynamicSsr`); under `PartialPrerenderPpr` only the enclosing `Suspense` becomes dynamic.
- Streaming cannot change the status code after the first flush: `not_found_abort` after the shell yields a meta-refresh-free `noindex` fallback with HTTP 200 and `ErrSuspenseTimeout`-style telemetry, matching Next.js behaviour; for SEO-critical routes disable streaming (`dynamic <- "force-blocking"`).

---

# 9. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `AppRouter` | yes | yes (immutable radix tree) | Owns compiled route table | `O(L)` URL segment match (`L` segments) |
| `RscFlightStream` | yes | no (per-request stream) | Owns serialized Flight chunks | `O(N)` nodes streamed |
| `ServerActionRegistry` | yes | yes (immutable hash map) | Owns action ID -> handler table | `O(1)` dispatch |
| `EdgeMiddleware` | yes | yes | Shared across edge workers | `O(M)` matcher evaluation |
| `WebAssetOptimizer` | yes | yes (content-addressed cache) | Owns encoded AVIF/WebP/WOFF2 cache | `O(P)` pixels on cache miss; `O(1)` hit |
| `RevalidateTag` | yes | yes (intent list is per-request) | Borrows `CacheHandler` | `O(T)` tags |
| `StaticSiteGenerator` | yes | no | Owns output directory during build | `O(R * C)` routes x render cost |

---

# 10. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| File-system App Router | none | Next-like custom / Django URLs | Leptos / Dioxus / Axum | Spring MVC | `AppRouter` |
| RSC / Streaming SSR | none | none | Leptos / Dioxus SSR | JTE / Thymeleaf | `RscFlightStream`, `stream_ppr_shell_and_holes_pipeline` |
| Server Actions RPC | none | HTMX / FastHTML | Leptos `#[server]` | Vaadin / HTMX | `$@ServerAction`, `ServerActionRegistry` |
| ISR / PPR cache | Varnish VCL | custom cache | custom | Spring Cache | `fullstack_isr_ppr_fsm`, `RevalidateTag` |
| Route handlers / API routes | custom | Django views / FastAPI | Axum handlers | Spring `@RestController` | `route.vetra` |
| Metadata / SEO files | none | `django-meta`, `django.contrib.sitemaps` | `leptos_meta` | Spring `Thymeleaf` fragments | `MetadataHead`, `sitemap.vetra`, `robots.vetra` |
| i18n routing | gettext | Django `i18n_patterns` | `leptos_i18n` | Spring `LocaleResolver` | `I18nConfig` |
| Image optimisation | `libvips` | `Pillow`, `django-imagekit` | `image`, `ravif` | `Thumbnailator` | `WebAssetOptimizer` |
| Edge middleware | none | ASGI middleware | `tower` layers | Servlet filters | `EdgeMiddleware` |
| Not provided | -- | WSGI sync request threads | -- | JSP/servlet container | -- |

Migration (Next.js 15 -> Vetra): `app/` tree maps 1:1 (`page.tsx` -> `page.vetra`); `use client` islands -> `push_client_island` module references authored in the webui library; `fetch(url, {next:{tags,revalidate}})` -> `FetchCacheOptions`; `revalidateTag/Path` -> `RevalidateTag`; `cookies()/headers()/draftMode()` -> `ServerRequestContext`; `generateMetadata` -> `generate_metadata`; `next/image` -> `WebAssetOptimizer::image_srcset`; `middleware.ts` -> `middleware.vetra`.

---

# 11. PERFORMANCE & PLATFORM NOTES

- **Edge vs. Node/Native**: `EdgeRuntime` routes compile to lightweight `$micro_routine` handlers with zero filesystem access; `StaticSsg` and `IncrementalIsr` share an atomic lock-free cache tier (`$vmem.$tier2_dram` + disk).
- **Compression**: Always pair `RscFlightStream` with `Brotli` or `Gzip` streaming compression in [`$std::backend::middleware`](std-backend-library.md) and set `X-Accel-Buffering: no` when behind reverse proxies so Suspense chunks flush immediately.
- **Flight encoding** is incremental: each chunk is flushed with `Transfer-Encoding: chunked` (HTTP/1.1) or its own `DATA` frame (HTTP/2/3); a chunk is `<= 16 KiB` by default so first-paint data is not delayed behind large JSON.
- **Static build** renders routes in parallel (one `$routine` per route, bounded by `$tc` concurrency) and writes outputs through `$std::fs::atomic` (temp + rename), so an interrupted build never leaves a half-written route.
- **Platform**: x86-64 and ARM64 identical; image decoding uses the SIMD kernels of [`std-simd-library.md`](../systems/std-simd-library.md) where available (SSE4.2/AVX2/NEON), scalar fallback otherwise. `$baremetal` builds exclude the module.

---

# 12. TESTING & BENCHMARK GUIDANCE

- Test `AppRouter` specificity, `(routeGroups)`, `@parallelSlots`, and `(.)intercept` resolution against a fixture directory tree.
- Verify `fullstack_isr_ppr_fsm` transitions: cache hit -> TTL expiry -> background stale-while-revalidate -> atomic swap -> `RevalidateTag.purge()`.
- Benchmark TTFB (ms) for `PartialPrerenderPpr` static shell vs. full `DynamicSsr` and RSC Flight payload size (KiB).

```vetra
$test: "fullstack_resolve_specificity" {
    $var: AppRouter r <- await AppRouter::scan_app_directory("tests/fixtures/app")?;
    $var: (AppRouteEntry, $map<str, str>) hit <- r.resolve_request("/blog/new").unwrap();
    assert_eq(hit.0.url_pattern, "/blog/new");                     # Static beats [slug]
    $var: (AppRouteEntry, $map<str, str>) dyn <- r.resolve_request("/blog/hello").unwrap();
    assert_eq(dyn.1.get("slug"), Some("hello"));
    assert_true(r.resolve_request("/docs").is_some());              # [[...rest]] also matches its parent
}

$test: "fullstack_action_csrf_rejects_cross_origin" {
    $var: ServerActionRegistry reg <- ServerActionRegistry::for_test();
    $var: HttpRequest req <- HttpRequest::for_test(HttpMethod::POST, "/").with_header("Origin", "https://evil.example").with_header("Host", "app.example");
    $var: HttpResponse res <- await reg.dispatch("abc", req);
    assert_eq(res.status_code, 403u16);
}

$bench: "fullstack_flight_encode_1k_nodes" {
    $var: VNode tree <- VNode::generated_for_bench(1000);
    bench_iter(|| { $var: RscFlightStream f <- RscFlightStream::new(); f.push_server_node(&tree); f.to_http_response() });
}
```

---

# 13. WORKED EXAMPLES

## 13.1 PPR route with server action & revalidation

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

## 13.2 Streaming a Suspense hole with a data fetch and a cache tag

```vetra
$fn:"orders_page"(Params p, SearchParams q) -> $handle[VNode] {
    $var: RscFlightStream flight <- RscFlightStream::new();
    flight.push_server_node(&h1("Orders"));
    flight.stream_suspense_boundary(
        1u32,
        ($fn() -> $handle[VNode] {
            $var: str body <- await fetch_json("https://api.internal/orders", FetchCacheOptions { revalidate_seconds: Some(60u64), tags: ["orders"], mode: FetchCacheMode::Default });
            $ret orders_table_vnode(body);
        }),
        p_skeleton("loading orders...")
    );
    $ret flight.into_vnode();
}

$@ServerAction
$fn:"cancel_order"(ServerActionContext ctx, FormData form) -> $handle[Result[$void, ProblemDetails]] {
    await orders_cancel(form.get_u64("id")?)?;
    RevalidateTag::purge("orders");          # next request regenerates; SWR variant: purge_with("orders", RevalidateMode::StaleWhileRevalidate)
    $ret Ok(());
}
```

## 13.3 Middleware: locale redirect + auth gate

```vetra
$var: EdgeMiddleware mw <- EdgeMiddleware::new(
    ["/((?!_assets|api/health).*)"],
    ($fn(HttpRequest req) -> $handle[EdgeAction] {
        $if (req.cookie("session").is_none() && req.path.starts_with("/account")) {
            $ret EdgeAction::Redirect("/login?next=" + percent_encode(req.path), 307u16);
        }
        $ret EdgeAction::Next;
    })
);
```

---

# 14. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { FullstackError };
    $struct: { MetadataHead };
    $obj: { StaticSiteGenerator };
    $fn: { fullstack_error_message, fullstack_error_http_status }
}
```
