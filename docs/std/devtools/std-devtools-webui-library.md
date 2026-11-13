# STANDARD WEB UI/UX DEVELOPMENT TOOLS LIBRARY ($std::devtools::webui)

- **NOTE**: This specification defines **`$std::devtools::webui`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.webui" get .`).
- **NOTE**: Provides exhaustive Web UI/UX engineering primitives: fine-grained reactive Signals/Effects, keyed LIS VDOM & streaming SSR/Hydration/Islands/Resumability, CSSOM specificity & `@layer` cascade, W3C Design Tokens + OKLCH gamut mapping, Flexbox/Grid/Subgrid layout box inspection, Radix `Router` + View Transitions + `FLIP`/WAAPI animations, Web Components & `ShadowRoot`, Schema `FormStore` & ICU i18n/RTL, static + live DOM **WCAG 2.2 / APCA / ARIA 1.2 / Keyboard-Nav** auditing, ESM/WASM **HMR** bundler, SourceMap v3, Core Web Vitals (`LCP`, `INP`, `CLS`) telemetry, security headers (CSP/Trusted Types), PWA manifest/service-worker generation and Web Platform observers. Pairs with server-rendered RSC/App-Router/ISR backends in [`$std::backend::fullstack`](../backend/std-backend-fullstack-library.md) and live multi-browser E2E UI automation/DOM testing in [`$std::browser`](../net/std-browser-scraping-library.md) (`Playwright` / `Selenium`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (round 2)**: Types follow the conventions form (`str`, `u8..u64`, `f64`, `$void`, `Option[T]`, `Result[T, E]`; `Signal<T>` / `$list<T>` / `$map<K, V>` angle forms are retained, and the odd `$list<VAttr>: attrs;` struct field spelling of the previous revision is normalised to `$list<VAttr> attrs;`). Receivers use `&self`/`&mut self` (gap `R2-A5-02`). Former `Result[.., string]` returns are `Result[.., WebuiError]` (Section 13). **Execution classes**: signal reads/writes, VDOM diffing, SSR string rendering, CSS/token/contrast computation, ICU formatting and all auditors are `COMPUTE` (pure, no waiting); `stream_with_suspense`, router navigation with data loaders, `HmrServer`, `SourceMapV3` file output, bundling, form submission and every `HeadlessDomHarness` interaction that flushes tasks are `ASYNC` and return `$handle[T]`. This module has **no `SYNC-GATE`**.

## Table of contents

1. Sub-namespace architecture
2. Reactive graph, keyed VDOM, streaming SSR, islands, resumability, Web Components (`webui::reactive`, `webui::dom`)
3. Components, hooks-equivalent lifecycle, context, error boundaries and Suspense (`webui::component`)
4. CSSOM cascade, design tokens, OKLCH, container/anchor queries, layout inspector (`webui::style`)
5. Router, View Transitions, forms, ICU i18n/RTL, animations (`webui::ux`)
6. Accessibility auditing (`webui::a11y`)
7. Security headers, CSP, Trusted Types, PWA/service worker (`webui::platform`)
8. HMR bundler, SourceMaps, Core Web Vitals and test harness (`webui::bundler`)
9. Worked examples
10. Error-overlay state and `$export` manifest
11. Typed error model (`WebuiError`, `E10640..E10659`) and edge cases
12. Thread-safety, ownership and complexity
13. Equivalent features in other languages and migration table
14. Performance and platform notes
15. Testing and benchmark guidance
16. Addendum `$export` declarations

---

# 1. SUB-NAMESPACE ARCHITECTURE (`$std::devtools::webui`)

| Module Group | Core Types & Capabilities | Primary Targets |
| :--- | :--- | :--- |
| **`webui::reactive`** | `Signal<T>`, `Derived<T>`, `Effect`, `Resource<T>`, `Store<T>`, `batch_updates`, `untrack`, dependency graph cycle guard | Zero-glitch Glitch-Free DAG Reactivity |
| **`webui::dom`** | `VNode`, `KeyedReconciler` (LIS move diff), `StreamingSsrRenderer`, `IslandBoundary`, `QrlChunk`, `CustomElement` / `ShadowRoot`, `PlatformObservers` | Browser DOM / Streaming SSR / Islands |
| **`webui::component`** | `Component`, `Context<T>`, `ErrorBoundary`, `Suspense`, lifecycle, `Portal`, `Transition` scheduling lanes | Component model |
| **`webui::style`** | `CssSpecificity`, `CssCascadeResolver`, `DesignTokenCompiler` (`light`/`dark`/`hc`), `OklchColor`, `LayoutBoxInspector` (Flex/Grid/Subgrid), `ContainerQuery`, `AnchorPosition` | CSSOM / Design Systems / Colorimetry |
| **`webui::ux`** | `RadixRouter`, `ViewTransitionSpec`, `FlipAnimator`, `WaapiTrack`, `FormStore<T>`, `IcuFormatter`, `BidiChecker`, `Navigator` | Navigation / Motion / Forms / L10n |
| **`webui::a11y`** | `WcagContrastChecker` (WCAG 2.2 + APCA), `AriaValidator` (ARIA 1.2), `FocusAudit` (roving tabindex, focus traps, 24px target size) | Automated Accessibility & UX QA |
| **`webui::platform`** | `SecurityHeaders`, `CspBuilder`, `TrustedTypesPolicy`, `WebManifest`, `ServiceWorkerGen`, `CacheStrategy` | Security / PWA |
| **`webui::bundler`** | `ModuleGraph`, `HmrRuntime`, `SourceMapV3`, `CoreWebVitalsCollector` (`LCP`/`INP`/`CLS`), `HeadlessDomHarness` | Build / HMR / Telemetry / Testing |

Memory: VDOM trees, signal graphs and the module graph live in `$vmem.$tier2_dram`; compiled client bundles and the SSR cache spill to `$tier5_storage` via `$std::fs`. Nothing in this module targets GPU memory.

---

# 2. REACTIVE GRAPH, KEYED VDOM & STREAMING SSR / ISLANDS (`webui::reactive`, `webui::dom`)

## 2.1 Fine-grained glitch-free signals (`Signal<T>`, `Derived<T>`, `Effect`)

```vetra
$class: "Signal<T>" {
    $field: u64 signal_id;
    $field: T current_value;
    $field: u64 version;

    $fn:"new"(T initial) -> Signal<T>;
    $fn:"get"(&self) -> T;                       # Auto-tracks inside active Derived/Effect
    $fn:"get_untracked"(&self) -> T;             # Reads without subscribing
    $fn:"set"(&mut self, T next_value) -> $void;
    $fn:"update"(&mut self, $fn(T) -> T mutator) -> $void;
    $fn:"set_if_changed"(&mut self, T next_value) -> bool;     # structural equality gate; returns whether subscribers were notified
    $fn:"subscribe"(&self, $fn(T) -> $void cb) -> Subscription;
}

$struct: Subscription { u64 id; $fn:"cancel"(&mut self) -> $void; }

$class: "Derived<T>" {
    $fn:"memo"($fn() -> T compute_fn) -> Derived<T>;
    $fn:"get"(&self) -> T;
    $fn:"subscriber_count"(&self) -> u32;
}

$class: "Effect" {
    $fn:"watch"($fn() -> $void effect_fn) -> Effect;
    $fn:"on_cleanup"(&self, $fn() -> $void cleanup_fn) -> $void;
    $fn:"dispose"(&mut self) -> $void;
}

$class: "Resource<T>" {                                   # async data source (React Suspense / Solid createResource / SWR)
    $fn:"new"($fn() -> $handle[Result[T, WebuiError]] fetcher) -> Resource<T>;
    $fn:"state"(&self) -> ResourceState;                  # Pending | Ready | Errored | Refreshing
    $fn:"read"(&self) -> Option[T];                       # inside a Suspense boundary: suspends when Pending
    $fn:"refetch"(&mut self) -> $handle[$void];
    $fn:"mutate"(&mut self, T optimistic) -> $void;
}
$enum: ResourceState { Pending, Ready, Errored, Refreshing }

$class: "Store<T>" {                                      # nested reactive object (Solid createStore / Vue reactive)
    $fn:"new"(T initial) -> Store<T>;
    $fn:"path_get"(&self, str json_pointer) -> Option[str];
    $fn:"path_set"(&mut self, str json_pointer, str value_json) -> Result[$void, WebuiError];
    $fn:"snapshot"(&self) -> T;
}

$fn:"batch_updates"($fn() -> $void tx_body) -> $void;
$fn:"untrack"($fn() -> $void body) -> $void;                  # reads inside do not subscribe
```

Scheduling: the graph is a push-pull hybrid (Reactively/Preact-signals algorithm): `set` marks downstream nodes `Dirty`/`Check` and enqueues effects; reads pull `Derived` values lazily in topological order so a diamond evaluates its sink exactly once. Effects run in a microtask-equivalent flush (`$intr_cycle` task), de-duplicated per flush. `batch_updates` defers the flush to the end of the closure. `Resource` integrates with `Suspense` (Section 3.3). Cycle detection: depth counter per propagation; re-entrance of a node already `Running` raises `ErrSignalCycleDetected(signal_id)`.

## 2.2 Keyed VDOM, custom elements (`ShadowRoot`), streaming SSR & islands

```vetra
$enum: HydrationMode {
    EagerLoad,
    OnVisible,      # IntersectionObserver hydration trigger
    OnIdle,         # requestIdleCallback
    OnInteraction,  # click / focusin / keydown
    ServerOnly,     # Zero client JS shipped
    ResumableQrl,   # Lazy closure deserialize on event
    OnMedia(str media_query)   # Astro `client:media`
}

$enum: EncapsulationMode { OpenShadow, ClosedShadow, LightDom }

$struct: VAttr { str key; str value; bool is_event; }

$struct: VNode {
    str tag;
    Option[str] key;
    $list<VAttr> attrs;
    $list<VNode> children;
    Option[str] text_content;
    Option[HydrationMode] island_mode;
    Option[str] ns;               # "svg" | "math" | None (html namespace)
    Option[str] ref_id;           # element reference handle for imperative access
}

$enum: DomPatchOp {
    CreateElement(VNode node),
    RemoveNode(u64 node_id),
    ReplaceNode(u64 node_id, VNode next),
    SetAttr(u64 node_id, str key, str value),
    RemoveAttr(u64 node_id, str key),
    MoveChild(u64 parent_id, u64 child_id, u32 to_index),
    SetText(u64 node_id, str text),
    SetProp(u64 node_id, str prop, str json_value),       # DOM property (value, checked), not attribute
    AddListener(u64 node_id, str event, u32 handler_id),
    RemoveListener(u64 node_id, str event, u32 handler_id)
}

$class: "KeyedReconciler" {
    # Uses head/tail skip + O(n log n) Longest Increasing Subsequence to minimize DOM moves
    $fn:"diff"(Option[&VNode] prev, Option[&VNode] next) -> $list<DomPatchOp>;      # COMPUTE
}

$class: "StreamingSsrRenderer" {
    $fn:"render_to_html"(&VNode root, bool include_hydration_markers) -> str;        # COMPUTE
    $fn:"stream_with_suspense"(&VNode root, $fn(str chunk) -> $void on_flush) -> $handle[Result[$void, WebuiError]]; # ASYNC; Emits out-of-order <template> swaps
    $fn:"render_to_stream"(&VNode root, SsrOptions opts) -> $handle[$stream[$buf[u8]]];   # ASYNC byte stream (see R2-G1-03)
}

$struct: SsrOptions { bool include_hydration_markers; bool allow_unsafe_html; u64 suspense_timeout_ms; Option[str] nonce; }

$struct: WebComponentSpec {
    str tag_name; # Must contain hyphen (e.g., "ui-data-grid")
    EncapsulationMode shadow_mode;
    $list<str> observed_attributes;
    $list<str> adopted_stylesheets;
    bool form_associated;
    bool delegates_focus;
    Option[str] slot_assignment;      # "named" | "manual"
}
```

SSR safety rules: text content and attribute values are HTML-escaped (`& < > " '` and U+0000 -> U+FFFD); attribute *names* matching `on*` are only emitted when `is_event` is set and are then rendered as `data-vh="<id>"` hydration hooks, **never** inline handlers (CSP-safe); `allow_unsafe_html` is required to emit pre-escaped HTML (`dangerouslySetInnerHTML` equivalent) and any such node is tagged for the lint `W_WEBUI_UNSAFE_HTML`. Void elements (`area, base, br, col, embed, hr, img, input, link, meta, source, track, wbr`) never get close tags; `<script>`/`<style>` bodies escape `</`. Hydration markers are comment nodes (`<!--$-->`, `<!--/$-->`, `<!--$?-->` for pending Suspense) so hydration can detect mismatches (`ErrHydrationMismatch` is a dev-mode diagnostic; release recovers by client re-render of the boundary).

Reconciler rules: keys are compared as strings; equal-tag nodes patch in place; different tag replaces; `attrs` diff is by key; event listeners are delegated (one root listener per event type); `SetProp` is chosen for `value`/`checked`/`selected`/`indeterminate`/`muted`. Complexity `O(N log N)` per child list (LIS), `O(N)` total attrs.

## 2.3 Platform observers

```vetra
$enum: ObserverKind { Intersection, Resize, Mutation, Performance, ReportingApi }

$struct: ObserverSpec { ObserverKind kind; str target_selector; $map<str, str> options; u32 handler_id; }

$class: "PlatformObservers" {
    $fn:"register"(&mut self, ObserverSpec spec) -> u32;
    $fn:"intersection_hydration_trigger"(f64 root_margin_px, f64 threshold) -> ObserverSpec;
}
```

(The simulated equivalents in `HeadlessDomHarness` are deterministic: `IntersectionObserver` entries are computed from `ComputedLayoutBox` rects.)

---

# 3. COMPONENTS, CONTEXT, ERROR BOUNDARIES & SUSPENSE (`webui::component`)

```vetra
$trait: Component {
    $fn:"view"(&self, &ComponentCtx ctx) -> VNode;                        # COMPUTE: runs inside a tracking scope
}

$class: "ComponentCtx" {
    $fn:"on_mount"(&self, $fn() -> $void cb) -> $void;                    # after first commit (client only)
    $fn:"on_cleanup"(&self, $fn() -> $void cb) -> $void;                  # unmount
    $fn:"use_context"(&self, &str key) -> Option[$buf[u8]];               # typed accessor generated by Context<T>
    $fn:"provide_context"(&self, str key, $buf[u8] value) -> $void;
    $fn:"id"(&self) -> str;                                               # stable hydration-safe unique id (useId)
    $fn:"defer"(&self, TaskLane lane, $fn() -> $void task) -> $void;
}

$class: "Context<T>" {
    $fn:"new"(str key, T default_value) -> Context<T>;
    $fn:"provide"(&self, &ComponentCtx ctx, T value) -> $void;
    $fn:"consume"(&self, &ComponentCtx ctx) -> T;
}

$enum: TaskLane { Sync, InputContinuous, Default, Transition, Idle }       # scheduling priorities (React lanes)

$class: "Suspense" {
    $fn:"boundary"(VNode fallback, VNode content, u64 timeout_ms) -> VNode;
}

$class: "ErrorBoundary" {
    $fn:"boundary"($fn(WebuiError, $fn() -> $void) -> VNode fallback, VNode content) -> VNode;   # fallback receives the error and a `reset`
}

$class: "Portal" { $fn:"to"(str target_selector, VNode content) -> VNode; }
```

Rules: effects created in `view` are owned by the component's scope and disposed at unmount (leaks are impossible by construction); a throw/`Err` inside `view` is caught by the nearest `ErrorBoundary` (else becomes a page-level error overlay in dev and an HTTP 500 in SSR); `Suspense` shows `fallback` while any `Resource::read` inside is `Pending`; during SSR the boundary is streamed (shell with fallback first, content swapped when resolved, `suspense_timeout_ms` bounds the wait); `TaskLane::Transition` updates may be interrupted by `InputContinuous`/`Sync` lanes (time-slicing at a 5 ms budget). Concurrent-rendering invariants: a render pass reads signals only through a snapshot version; a commit applies the whole patch list atomically w.r.t. event handling.

---

# 4. CSSOM CASCADE, DESIGN TOKENS, OKLCH & LAYOUT INSPECTOR (`webui::style`)

## 4.1 Specificity, `@layer` cascade & perceptually uniform OKLCH color

```vetra
$struct: CssSpecificity {
    u16 id_selectors;
    u16 class_attr_pseudo;
    u16 type_pseudo_elem;

    $fn:"compare"(&self, &CssSpecificity other) -> i8;
    $fn:"of_selector"(str selector) -> Result[CssSpecificity, WebuiError];     # `:is/:not/:has` take the max of args; `:where` = 0; CSS Selectors 4
}

$enum: CascadeOrigin { UserAgent, User, Author, AuthorImportant, UserImportant, UserAgentImportant, Transition, Animation }

$class: "CssCascadeResolver" {
    $fn:"resolve"(&$list<CssDeclaration> decls, &$list<str> layer_order) -> $map<str, CssDeclaration>;   # origin > !important inversion > @layer order (unlayered wins over layered) > scope proximity > specificity > source order
}

$struct: CssDeclaration { str property; str value; CascadeOrigin origin; Option[str] layer; CssSpecificity specificity; u32 source_order; bool important; Option[str] scope_root; }

$struct: OklchColor {
    f64 l;      # Lightness [0.0 .. 1.0]
    f64 c;      # Chroma    [0.0 .. ~0.4]
    f64 h_deg;  # Hue       [0.0 .. 360.0)
    f64 alpha;  # [0.0 .. 1.0]

    $fn:"from_srgb_hex"(str hex) -> Result[OklchColor, WebuiError];
    $fn:"to_srgb_hex"(&self) -> str;
    $fn:"to_display_p3_css"(&self) -> str;
    $fn:"to_css"(&self) -> str;                              # `oklch(0.7 0.1 250 / 0.5)`
    $fn:"is_inside_srgb_gamut"(&self) -> bool;
    $fn:"gamut_map_srgb"(&self) -> OklchColor; # CSS Color 4 chroma-reduction gamut mapping
    $fn:"mix"(&self, &OklchColor other, f64 t, HueInterpolation hue) -> OklchColor;      # color-mix(in oklch, ...)
    $fn:"relative"(&self, f64 dl, f64 dc, f64 dh) -> OklchColor;                         # `oklch(from c calc(l + dl) ...)`
    $fn:"delta_e_ok"(&self, &OklchColor other) -> f64;                                   # Euclidean distance in OKLab
}
$enum: HueInterpolation { Shorter, Longer, Increasing, Decreasing }
```

Cascade notes (CSS Cascade 5): precedence is origin and importance first (author normal < author `!important` is inverted for user/UA origins), then context, then `@layer` order (later layer wins for normal declarations, earlier layer wins for `!important`; unlayered author styles beat every layer for normal declarations), then specificity, then `@scope` proximity, then order of appearance. `CssCascadeResolver.resolve` implements exactly this order.

OKLCH conversion uses the Ottosson OKLab matrices (linear-sRGB -> LMS -> cube root -> Lab); gamut mapping is the CSS Color 4 algorithm (binary search on chroma with JND `deltaEOK < 0.02` clip), so results match browsers byte for byte for 8-bit sRGB.

## 4.2 Design tokens (W3C DTCG)

```vetra
$struct: DesignToken {
    str path;          # e.g., "color.surface.elevated" or "space.gap.md"
    str kind;          # "color", "dimension", "fontFamily", "cubicBezier", "shadow"
    str value_expr;
    Option[str] dark_override;
    Option[str] high_contrast_override;
    Option[str] description;
    Option[str] alias_of;           # `{color.brand.primary}` references; cycles rejected
}

$class: "DesignTokenCompiler" {
    $fn:"from_file"(str w3c_tokens_json_path) -> $handle[Result[DesignTokenCompiler, WebuiError]];      # ASYNC (reads file)
    $fn:"from_json"(str tokens_json) -> Result[DesignTokenCompiler, WebuiError];                        # COMPUTE
    $fn:"emit_css_variables"(&self, str selector_root) -> str;
    $fn:"emit_fluid_clamp"(f64 min_px, f64 max_px, f64 min_vw, f64 max_vw) -> str;
    $fn:"emit_tailwind_theme"(&self) -> str;                                  # theme extension object (JSON)
    $fn:"emit_typed_constants"(&self, str module_name) -> str;                # Vetra source of `$const` tokens
    $fn:"validate_contrast"(&self, ContrastLevel level) -> $list<Diagnostic>;
    $fn:"resolve"(&self, str path) -> Result[str, WebuiError];                # follows aliases
}
```

`emit_fluid_clamp` returns `clamp(min, intercept + slope * 100vw, max)` computed as `slope = (max - min) / (max_vw - min_vw)` in `rem` with a 16 px root assumption documented in the output comment. Tokens with `$type: "color"` accept hex, `oklch()`, `color(display-p3 ...)`; `@property` registrations (`syntax`, `inherits`, `initial-value`) are emitted for typed custom properties so they can transition.

## 4.3 Container queries, anchor positioning, modern selectors

```vetra
$struct: ContainerQuerySpec { str container_name; str condition; }       # `(min-width: 40ch)`, style queries `style(--theme: dark)`
$struct: AnchorPositionSpec { str anchor_name; str position_area; str fallbacks; }   # CSS Anchor Positioning (position-anchor, anchor(), position-try)

$class: "CssModernFeatures" {
    $fn:"supports"(str feature_query) -> bool;                            # table of Baseline status for `@supports`-style checks (build-time data)
    $fn:"lower_nesting"(str css) -> str;                                  # CSS nesting -> flat rules (for old targets)
    $fn:"lower_has_selector"(str css) -> $list<Diagnostic>;               # flags `:has()` use below Baseline target
}
```

Linting: the style auditor flags physical properties in RTL-capable code (`margin-left` -> `margin-inline-start`), `px` font sizes, missing `prefers-reduced-motion`/`prefers-color-scheme`/`forced-colors` handling, `!important` outside utility layers, and z-index > 1000 outside the token scale.

## 4.4 Flexbox / Grid / Subgrid layout box-model inspector

```vetra
$struct: BoxRect { f64 x; f64 y; f64 width; f64 height; }

$struct: ComputedLayoutBox {
    u64 dom_node_id;
    str display_mode;     # "flex", "grid", "subgrid", "block", "inline-flex"
    BoxRect content_box;
    BoxRect padding_box;
    BoxRect border_box;
    BoxRect margin_box;
    bool has_horizontal_overflow;
    bool has_cls_shift_risk;
    $list<str> grid_track_sizes;
    Option[str] container_type;          # "inline-size" | "size" | "normal"
    Option[f64] baseline;
}

$class: "LayoutBoxInspector" {
    $fn:"inspect_subtree"(u64 root_dom_id, f64 viewport_w, f64 viewport_h) -> $list<ComputedLayoutBox>;      # COMPUTE: layout simulation (Taffy-class flex/grid solver)
    $fn:"find_overflow_offenders"($list<ComputedLayoutBox> boxes, f64 viewport_w) -> $list<Diagnostic>;
    $fn:"cls_risk_report"(&$list<ComputedLayoutBox> boxes) -> $list<Diagnostic>;   # images/iframes without intrinsic size or aspect-ratio, late-injected content above fold
}
```

Layout simulation follows CSS Flexbox L1 (resolve flexible lengths with min/max clamping and freezing loop), CSS Grid L2 (track sizing algorithm, `auto-fill/fit`, `fr`, `minmax`, subgrid inheritance), CSS Box Sizing 4, and block layout with margin collapsing; text measurement uses a deterministic font-metric table (no OS fonts) so results are reproducible in CI.

---

# 5. ROUTER, VIEW TRANSITIONS, FORMS, I18N / RTL & ANIMATION (`webui::ux`)

## 5.1 Router, view transitions, FLIP, WAAPI

```vetra
$struct: RouteNode {
    str pattern; # Radix URLPattern: "/orgs/:orgId/settings/*"
    Option[HydrationMode] mode;
    $list<RouteNode> children;
    Option[str] loader_id;          # data loader run before render (parallel with parent loaders)
    Option[str] guard_id;           # returns allow | redirect(url) | deny
}

$struct: FlipSnapshot {
    BoxRect first_rect;
    BoxRect last_rect;
    f64 duration_ms;
    str easing_css; # e.g., "cubic-bezier(0.22, 1, 0.36, 1)"
}

$class: "RadixRouter" {
    $fn:"compile"($list<RouteNode> routes) -> Result[RadixRouter, WebuiError];
    $fn:"match_url"(&self, str url_path) -> Option[$map<str, str>];
    $fn:"view_transition_css"(str transition_name, FlipSnapshot flip) -> str;
    $fn:"navigate"(&mut self, str url, NavigationKind kind) -> $handle[Result[$void, WebuiError]];     # ASYNC: guards + loaders, then history update
    $fn:"link_prefetch_policy"(&self, str url) -> PrefetchPolicy;
}
$enum: NavigationKind { Push, Replace, Traverse, Reload }
$enum: PrefetchPolicy { None, Hover, Viewport, Intent, Eager }

$struct: ViewTransitionSpec { str name; str old_animation; str new_animation; bool respect_reduced_motion; }

$class: "FlipAnimator" {
    $fn:"first"(&mut self, u64 node_id, BoxRect rect) -> $void;
    $fn:"last_and_play"(&mut self, u64 node_id, BoxRect rect, FlipSnapshot opts) -> WaapiTrack;
}

$struct: WaapiKeyframe { f64 offset; $map<str, str> props; Option[str] easing; }
$struct: WaapiTrack { u64 node_id; $list<WaapiKeyframe> keyframes; f64 duration_ms; f64 delay_ms; str fill; u32 iterations; }
```

Match rules: static > `:param` > `*` (same priority as the backend routers); `:param` supports a regex suffix `:id(\d+)` (linear-time class only); trailing slash policy configurable. View transitions: `document.startViewTransition()` is emitted only when `ViewTransitionSpec.respect_reduced_motion` is false or `prefers-reduced-motion: no-preference`; cross-document transitions use `@view-transition { navigation: auto; }`. Animations: only `transform`/`opacity`/`filter` are composited (compositor-only keyframes); the linter `W_WEBUI_LAYOUT_ANIMATION` flags keyframes that animate `top/left/width/height/margin`.

## 5.2 Forms

```vetra
$struct: FormFieldError { str field_path; str message; }

$class: "FormStore<T>" {
    $field: T draft_values;
    $field: bool is_dirty;
    $field: bool is_submitting;
    $field: $list<FormFieldError> errors;

    $fn:"new"(T initial_state, $fn(&T) -> $list<FormFieldError> validator) -> FormStore<T>;
    $fn:"set_field"(&mut self, str path, str raw_val) -> $void;
    $fn:"touch"(&mut self, str path) -> $void;
    $fn:"reset"(&mut self) -> $void;
    $fn:"field_errors"(&self, str path) -> $list<str>;
    $fn:"submit_optimistic"(&mut self, $fn(&T) -> $handle[Result[$void, str]] rpc_fn) -> $handle[Result[$void, WebuiError]]; # ASYNC; Rolls back on Err
}
```

Validation timing modes: `on_blur` (default), `on_change`, `on_submit`; async validators are debounced (default 300 ms) and cancelled on the next input (dropping the handle). Native constraint-validation attributes (`required`, `pattern`, `min/max`, `type=email`) are emitted from `$@Schema` metadata of the backend ([`std-backend-api-library.md`](../backend/std-backend-api-library.md) Section 1.2) so client and server share one rule set.

## 5.3 ICU i18n, RTL, bidi

```vetra
$class: "IcuFormatter" {
    $fn:"format_message"(str locale_bcp47, str icu_pattern, $map<str, str> args) -> Result[str, WebuiError];   # MessageFormat 2 subset: {n, plural, one{..} other{..}}, select, selectordinal, number/date/time skeletons
    $fn:"is_rtl_locale"(str locale_bcp47) -> bool;
    $fn:"audit_logical_css_properties"(str css_source) -> $list<Diagnostic>; # Flags margin-left vs margin-inline-start
    $fn:"plural_category"(str locale_bcp47, f64 n) -> str;                  # CLDR: zero|one|two|few|many|other
    $fn:"format_number"(str locale_bcp47, f64 v, str style) -> str;
    $fn:"format_relative_time"(str locale_bcp47, i64 delta, str unit) -> str;
    $fn:"format_list"(str locale_bcp47, &$list<str> items, str kind) -> str;
}

$class: "BidiChecker" {
    $fn:"audit_text"(str text, str base_direction) -> $list<Diagnostic>;      # UAX #9 isolates, Trojan-Source controls (U+202A..U+202E, U+2066..U+2069)
}
```

Locale data comes from CLDR (`$std::strings::locale`), embedded per used locale (tree-shaken); plural rules are generated code, `O(1)`.

---

# 6. ACCESSIBILITY (`WCAG 2.2` / `APCA` / `ARIA 1.2`) & KEYBOARD UX AUDITOR (`webui::a11y`)

```vetra
$enum: ContrastLevel { AA_Normal, AA_Large, AAA_Normal, AAA_Large, ApcaLc75, ApcaLc90 }

$struct: ContrastMetrics {
    f64 wcag_ratio;     # [1.0 .. 21.0]
    f64 apca_lc;        # [-108.0 .. +106.0] perceptual Lc
    bool passes_aa;
    bool passes_aaa;
}

$class: "A11yAuditor" {
    $fn:"compute_contrast"(OklchColor fg, OklchColor bg) -> ContrastMetrics;
    $fn:"audit_vdom_accessibility"(&VNode root, $list<ComputedLayoutBox> boxes) -> $list<Diagnostic>;
    $fn:"check_wcag_target_size"(ComputedLayoutBox target) -> bool; # WCAG 2.2 SC 2.5.8 (>= 24x24 CSS px)
    $fn:"verify_keyboard_focus_order"(&VNode root) -> $list<Diagnostic>; # Flags positive tabindex, missing focus-trap escape, missing skip-link
    $fn:"verify_reduced_motion_fallback"(str css_source) -> $list<Diagnostic>;
    $fn:"validate_aria"(&VNode root) -> $list<Diagnostic>;               # ARIA 1.2 roles/states/properties: allowed attributes per role, required owned elements, required parent, valid idref, prohibited names
    $fn:"accessible_name"(&VNode root, u64 node_id) -> Option[str];     # Accessible Name and Description Computation 1.2
    $fn:"landmark_report"(&VNode root) -> $list<Diagnostic>;           # one main, labelled duplicate landmarks, heading order skips
    $fn:"check_focus_visible"(str css_source) -> $list<Diagnostic>;     # SC 2.4.7/2.4.11/2.4.13 focus appearance
    $fn:"check_forced_colors"(str css_source) -> $list<Diagnostic>;     # @media (forced-colors: active) usage of system colours
}
```

Contrast: WCAG 2.x ratio `(L1 + 0.05) / (L2 + 0.05)` with sRGB relative luminance; APCA-W3 0.1.9 Lc (`SAPC` with soft-clamp at 0.022, exponents 0.56/0.57 normal polarity, 0.65/0.62 reverse). Thresholds: AA normal 4.5, AA large (>= 24 px or >= 18.66 px bold) 3, AAA normal 7, AAA large 4.5; non-text UI components 3:1 (SC 1.4.11). Rules audited (WCAG 2.2 AA, grouped): 1.1.1 text alternatives (img alt, svg title, icon-only buttons need a name), 1.3.1 info & relationships (labels, table headers, fieldset/legend), 1.4.x contrast/reflow/text-spacing, 2.1.x keyboard (no traps, focusable controls, visible order), 2.4.x (skip link, page title, focus order, link purpose, focus not obscured 2.4.11), 2.5.x pointer (target size 2.5.8, dragging alternatives 2.5.7), 3.2.x (consistent help 3.2.6), 3.3.x (redundant entry 3.3.7, accessible authentication 3.3.8 -- flags paste-blocked password fields), 4.1.2 name/role/value.

Limits: static audits cannot judge meaning (alt text quality) or user flows; they report `Diagnostic { severity: Warning, rule_id, wcag_sc }` and are a complement to manual testing, not a conformance claim.

---

# 7. SECURITY HEADERS, CSP, TRUSTED TYPES & PWA (`webui::platform`)

```vetra
$class: "CspBuilder" {
    $fn:"new"() -> CspBuilder;
    $fn:"default_src"(&mut self, $list<str> sources) -> $void;
    $fn:"script_src_nonce"(&mut self) -> str;                              # returns a fresh 128-bit base64 nonce, adds 'nonce-..' and 'strict-dynamic'
    $fn:"require_trusted_types_for_script"(&mut self) -> $void;
    $fn:"report_to"(&mut self, str group) -> $void;
    $fn:"build"(&self) -> str;
    $fn:"audit"(str policy) -> $list<Diagnostic>;                          # flags 'unsafe-inline', 'unsafe-eval', wildcards, missing object-src/base-uri
}

$class: "SecurityHeaders" {
    $fn:"recommended"(bool hsts_preload) -> $map<str, str>;               # CSP, HSTS, X-Content-Type-Options, Referrer-Policy, Permissions-Policy, COOP/COEP/CORP, X-Frame-Options (legacy)
}

$struct: TrustedTypesPolicy { str name; $list<str> sinks; }              # innerHTML/outerHTML/document.write/script.src/eval

$struct: WebManifest { str name; str short_name; str start_url; str display; str theme_color; str background_color; $list<ManifestIcon> icons; $list<ManifestShortcut> shortcuts; str scope; Option[str] id; }
$struct: ManifestIcon { str src; str sizes; str mime; str purpose; }
$struct: ManifestShortcut { str name; str url; }

$enum: CacheStrategy { CacheFirst, NetworkFirst, StaleWhileRevalidate, NetworkOnly, CacheOnly }

$class: "ServiceWorkerGen" {
    $fn:"generate"(&$list<(str, CacheStrategy)> route_strategies, &$list<str> precache_urls, str build_id) -> str;   # Workbox-class worker source; versioned cache names; skipWaiting opt-in
    $fn:"audit_offline_readiness"(&$list<str> urls) -> $list<Diagnostic>;
}
```

The HTML renderer applies the CSP nonce to every inline `<script>`/`<style>` it emits (hydration payloads); `Trusted Types` enforcement makes `innerHTML` assignments in generated client code go through a named policy; `SecurityHeaders::recommended` is also consumed by [`std-backend-library.md`](../backend/std-backend-library.md) `Middleware::security_headers`.

---

# 8. HMR BUNDLER, SOURCEMAPS, CORE WEB VITALS & WEB TEST HARNESS (`webui::bundler`)

## 8.1 Incremental ESM module graph & HMR state machine (`$stmac`)

```vetra
$struct: $state_hmr_cold         { u32 entrypoints; }
$struct: $state_hmr_graph_ready  { u32 module_count; u64 cold_build_ms; }
$struct: $state_hmr_invalidating { str changed_file; $list<str> affected_boundaries; }
$struct: $state_hmr_pushing_ws   { u32 connected_clients; str update_hash; }
$struct: $state_hmr_full_reload  { str reason; }

$stmac: ($name <- "webui_hmr_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_hmr_cold, $struct:$state_hmr_graph_ready,
        $struct:$state_hmr_invalidating, $struct:$state_hmr_pushing_ws,
        $struct:$state_hmr_full_reload, $struct:$state_hmr_error_overlay
    ];
    $init: $struct:$state_hmr_cold;
    $transition: (from: $state_hmr_cold,         to: $state_hmr_graph_ready,  on: graph_built);
    $transition: (from: $state_hmr_graph_ready,  to: $state_hmr_invalidating, on: file_modified);
    $transition: (from: $state_hmr_invalidating, to: $state_hmr_pushing_ws,   on: boundary_found);
    $transition: (from: $state_hmr_invalidating, to: $state_hmr_full_reload,  on: boundary_missed);
    $transition: (from: $state_hmr_invalidating, to: $state_hmr_error_overlay, on: compile_error);
    $transition: (from: $state_hmr_error_overlay, to: $state_hmr_graph_ready, on: file_fixed);
    $transition: (from: $state_hmr_pushing_ws,   to: $state_hmr_graph_ready,  on: ack_received);
    $transition: (from: $state_hmr_full_reload,  to: $state_hmr_graph_ready,  on: reloaded);
}

$struct: ModuleNode { str id; $list<str> imports; $list<str> dynamic_imports; u64 content_hash; bool accepts_hmr; bool side_effect_free; }

$class: "ModuleGraph" {
    $fn:"build"(&$list<str> entrypoints, &BundlerOptions opts) -> $handle[Result[ModuleGraph, WebuiError]];     # ASYNC: parallel parse (one routine per module)
    $fn:"affected_boundaries"(&self, str changed_file) -> $list<str>;       # nearest accepting ancestors (HMR boundaries)
    $fn:"tree_shake"(&mut self) -> u32;                                      # removes unreachable exports via sideEffects flags; returns bytes saved
    $fn:"split_chunks"(&self, ChunkStrategy strat) -> $list<Chunk>;
    $fn:"topological_order"(&self) -> Result[$list<str>, WebuiError];        # ErrModuleCycle for non-ESM-live-binding cycles
}

$struct: BundlerOptions { str target; bool minify; bool sourcemap; $map<str, str> define; $list<str> external; bool wasm_support; bool css_modules; }
$enum: ChunkStrategy { Single, PerEntry, VendorSplit, PerRoute }
$struct: Chunk { str name; $list<str> modules; u64 bytes; str hash; }
```

HMR protocol (Vite-compatible shape): WebSocket messages `{type: "update", updates: [{path, acceptedPath, timestamp}]}`, `full-reload`, `error` (diagnostic + frame), `css-update`; modules call `hot.accept(deps, cb)` / `hot.dispose(cb)` / `hot.data`; state-preserving refresh for components is done by re-running `view` with the previous `Signal` graph when the component module accepts itself (Fast-Refresh equivalent: signal values survive, effects re-created).

## 8.2 SourceMap v3, Core Web Vitals (`LCP` / `INP` / `CLS`) & headless harness

```vetra
$struct: CoreWebVitalsReport {
    f64 lcp_ms;   # Good <= 2500 ms
    f64 inp_ms;   # Good <= 200 ms
    f64 cls_score;# Good <= 0.1
    f64 fcp_ms;
    f64 ttfb_ms;
    u64 js_bundle_gzip_bytes;
    f64 tbt_ms;                 # lab-only: Total Blocking Time (Lighthouse), proxy for INP
    Option[VitalsAttribution] lcp_attribution;
}

$struct: VitalsAttribution { str element_selector; str url; u64 resource_load_delay_ms; u64 resource_load_time_ms; u64 element_render_delay_ms; }

$class: "SourceMapV3" {
    $fn:"new"(str generated_file) -> SourceMapV3;
    $fn:"add_mapping"(&mut self, u32 gen_line, u32 gen_col, str src_file, u32 src_line, u32 src_col, Option[str] name) -> $void;
    $fn:"to_json"(&self) -> str;
    $fn:"lookup_original"(&self, u32 gen_line, u32 gen_col) -> Option[SourceSpan];
    $fn:"compose"(&self, &SourceMapV3 upstream) -> SourceMapV3;              # chain maps through multiple transforms
    $fn:"from_json"(str json) -> Result[SourceMapV3, WebuiError];
    $fn:"inline_sources"(&mut self, &$list<(str, str)> sources) -> $void;    # sourcesContent
}

$class: "HmrServer" {
    $fn:"start"(str root_dir, str entry_html, u16 port) -> $handle[Result[HmrServer, WebuiError]];       # ASYNC
    $fn:"inject_css_patch"(&mut self, str css_id, str new_css) -> $handle[$void];
    $fn:"collect_vitals"(&self) -> CoreWebVitalsReport;
    $fn:"stop"(&mut self) -> $handle[$void];
}

$class: "CoreWebVitalsCollector" {
    $fn:"classify"(&CoreWebVitalsReport r) -> $map<str, str>;                # metric -> "good"|"needs-improvement"|"poor" (2500/4000, 200/500, 0.1/0.25)
    $fn:"budget_check"(&CoreWebVitalsReport r, &PerfBudget b) -> $list<Diagnostic>;
}
$struct: PerfBudget { u64 max_js_gzip_bytes; f64 max_lcp_ms; f64 max_inp_ms; f64 max_cls; }

$class: "HeadlessDomHarness" {
    $fn:"mount"(VNode root, f64 viewport_w, f64 viewport_h) -> HeadlessDomHarness;
    $fn:"click_selector"(&mut self, str css_selector) -> $handle[Result[$void, WebuiError]];         # ASYNC: dispatches pointer + click events, flushes the effect queue
    $fn:"type_text"(&mut self, str css_selector, str text) -> $handle[Result[$void, WebuiError]];
    $fn:"press_key"(&mut self, str key_spec) -> $handle[Result[$void, WebuiError]];                # "Tab", "Shift+Tab", "Enter"
    $fn:"query_role_name"(&self, str aria_role, str accessible_name) -> Option[u64];
    $fn:"inner_text"(&self, u64 node_id) -> str;
    $fn:"advance_time"(&mut self, u64 ms) -> $void;                                              # virtual clock for timers/transitions
    $fn:"snapshot_html"(&self) -> str;
    $fn:"assert_no_a11y_violations"(&self) -> $void;
}
```

`SourceMapV3`: VLQ base-64 segments (`[genCol, srcIdx, srcLine, srcCol, nameIdx]` deltas), `mappings` ';'-separated per generated line, supports `sourceRoot`, `sourcesContent`, `ignoreList`, index maps (`sections`) on read. Vitals thresholds follow web.dev (LCP 2.5/4 s, INP 200/500 ms, CLS 0.1/0.25, TTFB 800/1800 ms, FCP 1.8/3 s).

---

# 9. WORKED EXAMPLES

## 9.1 `Signal` counter island + accessible button + test

```vetra
at $env:$path::$default <- "std.devtools.webui" get .

$fn:"render_theme_toggle_island"(bool initial_dark) -> VNode {
    $var: Signal<bool> is_dark <- Signal<bool>::new(initial_dark);
    $var: Derived<str> label <- Derived<str>::memo(|| {
        $if (is_dark.get()) { "Switch to Light Theme" } $else { "Switch to Dark Theme" }
    });

    $ret VNode {
        tag: "button",
        key: Some("theme-toggle"),
        attrs: [
            VAttr { key: "aria-label", value: label.get(), is_event: false },
            VAttr { key: "aria-pressed", value: $if (is_dark.get()) { "true" } $else { "false" }, is_event: false }
        ],
        children: [],
        text_content: Some(label.get()),
        island_mode: Some(HydrationMode::OnInteraction),
        ns: None,
        ref_id: None
    };
}

$test: "webui_island_a11y_and_ssr_smoke" {
    $var: VNode dom <- render_theme_toggle_island(false);
    $var: str html <- StreamingSsrRenderer::render_to_html(&dom, true);
    assert_true(html.contains("aria-label=\"Switch to Dark Theme\""));

    $var: HeadlessDomHarness page <- HeadlessDomHarness::mount(dom, 1280.0, 800.0);
    assert_true(page.query_role_name("button", "Switch to Dark Theme").is_some());
    page.assert_no_a11y_violations();
}
```

## 9.2 Design tokens -> CSS variables with contrast gate

```vetra
$fn:"build_theme"(str tokens_json) -> Result[str, WebuiError] {
    $var: DesignTokenCompiler c <- DesignTokenCompiler::from_json(tokens_json)?;
    $var: $list<Diagnostic> bad <- c.validate_contrast(ContrastLevel::AA_Normal);
    $if (!bad.is_empty()) { $ret Err(WebuiError::ErrA11yViolationCount(bad.len() as u32)); }
    $ret Ok(c.emit_css_variables(":root") + c.emit_fluid_clamp(16.0, 20.0, 320.0, 1280.0));
}

$test: "webui_oklch_gamut_map_in_srgb" {
    $var: OklchColor vivid <- OklchColor { l: 0.7, c: 0.38, h_deg: 145.0, alpha: 1.0 };
    assert_true(!vivid.is_inside_srgb_gamut());
    assert_true(vivid.gamut_map_srgb().is_inside_srgb_gamut());
    $var: ContrastMetrics m <- A11yAuditor::compute_contrast(OklchColor::from_srgb_hex("#000000")?, OklchColor::from_srgb_hex("#ffffff")?);
    assert_true(m.wcag_ratio > 20.9);
}
```

## 9.3 Resource + Suspense + error boundary (SSR streamed)

```vetra
$struct: UserCard { Resource<User> user; }

$impl: Component for UserCard {
    $fn:"view"(&self, &ComponentCtx ctx) -> VNode {
        $ret ErrorBoundary::boundary(
            ($fn(WebuiError e, $fn() -> $void reset) -> VNode { p_with_retry("could not load user", reset) }),
            Suspense::boundary(
                skeleton("user-card"),
                $match (self.user.read()) {
                    Some(u) => { card(u.name, u.avatar_url) },
                    None    => { skeleton("user-card") }
                },
                5000u64
            )
        );
    }
}
```

---

# 10. HMR SYNTAX/TYPE ERROR OVERLAY STATE & UNIFIED `$export` MANIFEST

```vetra
$struct: $state_hmr_error_overlay {
    Diagnostic compile_diagnostic;
    str source_frame_html;
}

$export: {
    Signal, Derived, Effect, Resource, ResourceState, Store, batch_updates, untrack, Subscription, HydrationMode, EncapsulationMode,
    VAttr, VNode, DomPatchOp, KeyedReconciler, StreamingSsrRenderer, SsrOptions,
    WebComponentSpec, ObserverKind, ObserverSpec, PlatformObservers,
    Component, ComponentCtx, Context, TaskLane, Suspense, ErrorBoundary, Portal,
    CssSpecificity, CascadeOrigin, CssDeclaration, CssCascadeResolver, OklchColor, HueInterpolation,
    DesignToken, DesignTokenCompiler, ContainerQuerySpec, AnchorPositionSpec, CssModernFeatures,
    BoxRect, ComputedLayoutBox, LayoutBoxInspector, RouteNode, NavigationKind, PrefetchPolicy, ViewTransitionSpec,
    FlipSnapshot, FlipAnimator, WaapiKeyframe, WaapiTrack,
    RadixRouter, FormFieldError, FormStore, IcuFormatter, BidiChecker, ContrastLevel,
    ContrastMetrics, A11yAuditor, CspBuilder, SecurityHeaders, TrustedTypesPolicy, WebManifest, ManifestIcon, ManifestShortcut,
    CacheStrategy, ServiceWorkerGen,
    ModuleNode, ModuleGraph, BundlerOptions, ChunkStrategy, Chunk,
    CoreWebVitalsReport, VitalsAttribution, CoreWebVitalsCollector, PerfBudget, SourceMapV3, HmrServer,
    HeadlessDomHarness, webui_hmr_fsm,
    $state_hmr_cold, $state_hmr_graph_ready, $state_hmr_invalidating,
    $state_hmr_pushing_ws, $state_hmr_full_reload, $state_hmr_error_overlay
};
```

---

# 11. TYPED ERROR MODEL & EDGE CASES (`$std::devtools::webui`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `WebuiError` -> `@error_band("E10640..E10659")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
$struct: ContrastPair { f64 actual_ratio; f64 required_ratio; }

@error_band("E10640..E10659")
$enum: WebuiError {
    ErrSignalCycleDetected(u64)       <- 10640, # Effect/Derived read its own upstream Signal in a cycle
    ErrTokenParseFailed(str)          <- 10641,
    ErrContrastBelowThreshold(ContrastPair) <- 10642, # payload struct: (actual_ratio, required_ratio)
    ErrA11yViolationCount(u32)        <- 10643,
    ErrRouterPatternConflict(str)     <- 10644,
    ErrHmrPortInUse(u16)              <- 10645,
    ErrDomSelectorNotFound(str)       <- 10646,
    ErrHydrationMismatch(str)         <- 10647, # dev-mode: server HTML differs from first client render (path)
    ErrInvalidSelector(str)           <- 10648, # CSS selector parse failure
    ErrTokenAliasCycle(str)           <- 10649,
    ErrModuleCycle(str)               <- 10650, # non-ESM-compatible import cycle
    ErrBundleFailed(str)              <- 10651,
    ErrSourceMapInvalid(str)          <- 10652,
    ErrIcuPatternInvalid(str)         <- 10653,
    ErrColorParse(str)                <- 10654,
    ErrNavigationBlocked(str)         <- 10655, # guard denied / loader failed
    ErrSuspenseTimeout(u64)           <- 10656,
    ErrCspViolation(str)              <- 10657, # inline script without nonce emitted under a strict policy
    ErrComponentPanic(str)            <- 10658, # uncaught error in `view` (no ErrorBoundary)
    ErrServiceWorkerInvalid(str)      <- 10659
}

$fn:"webui_error_message"(WebuiError err) -> str;
```

The band `E10640..E10659` is now fully allocated (20 of 20).

**Edge cases**:
- `Signal<T>` / `Derived<T>` enforce glitch-free topological propagation inside `batch_updates`: a `Derived` node whose two dependencies both change in one batch evaluates **once**, never twice with a stale intermediate state.
- `KeyedReconciler.diff` requires unique `key` strings among sibling `VNode`s; duplicate keys emit a `Warning` diagnostic and fall back to positional diffing.
- `OklchColor.gamut_map_srgb` reduces chroma `c` via binary search at fixed lightness `l` and hue `h_deg` until `is_inside_srgb_gamut() == true` (matching CSS Color Module Level 4). `l >= 1` maps to white and `l <= 0` to black without searching.
- `A11yAuditor.check_wcag_target_size` enforces `>= 24x24 CSS px` (WCAG 2.2 SC 2.5.8) for interactive elements unless inline within a sentence of text, or an undersized target has equivalent spacing (a 24 px circle centred on it does not intersect another target).
- SSR: a signal read after the shell has flushed (inside a streamed Suspense hole) is rendered with the value at the time the hole resolves; effects never run on the server (only `Derived` and initial reads), so `on_mount` is client-only.
- Hydration of `ServerOnly` islands ships zero JS; their `HeadlessDomHarness` events are inert (a click returns `Ok` and changes nothing), matching production.
- `RadixRouter::compile` rejects two routes whose patterns are equivalent after param renaming (`/a/:x` vs `/a/:y`) with `ErrRouterPatternConflict`.
- Source maps: columns are UTF-16 code units (JS convention) in `lookup_original`, whereas Vetra spans are UTF-8 byte offsets; the conversion is done by `SourceMapV3` using the generated file text.

---

# 12. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `Signal<T>` / `Derived<T>` | no | no (UI/render thread) | Owns reactive value & subscriber set | `O(1)` read; `O(S)` topological notify |
| `Resource<T>` | no | no | Owns in-flight handle + cache | `O(1)` read |
| `KeyedReconciler` | yes | yes | Stateless VDOM differ | `O(N log N)` LIS move minimization |
| `StreamingSsrRenderer` | yes | yes | Stateless | `O(N)` nodes |
| `DesignTokenCompiler` | yes | yes | Owns parsed W3C token graph | `O(T)` emit (`T` tokens) |
| `RadixRouter` | yes | yes (immutable trie) | Owns compiled route trie | `O(L)` URL match (`L` segments) |
| `A11yAuditor` | yes | yes | Stateless | `O(N)` over the tree |
| `ModuleGraph` | yes | no (mutated during rebuild) | Owns module nodes | `O(M + E)` build, `O(E)` incremental invalidation |
| `HmrServer` | yes | yes (internally synchronised) | Owns WS clients + watchers | `O(C)` broadcast |
| `HeadlessDomHarness` | no | no | Owns simulated DOM + layout tree | `O(N)` query/audit |

"UI/render thread" means one `$routine` affinity: signals carry an owner-routine id and a cross-routine `set` is a typed error at compile time unless wrapped in `post_to_owner(...)` (queue to the owner routine's mailbox).

---

# 13. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Signals + Keyed VDOM | none | `Reflex` / `NiceGUI` | `leptos` / `sycamore` / `dioxus` | Vaadin | `Signal<T>`, `KeyedReconciler` |
| Design Tokens + OKLCH | none | `colormath` | `palette` / `style-dictionary` | none | `DesignTokenCompiler`, `OklchColor` |
| WCAG / APCA / ARIA Audit | `axe-core` (JS) | `axe-selenium` | custom | `axe-core-java` | `A11yAuditor` |
| ESM HMR + SourceMap v3 | `esbuild` (Go) | none | `rolldown` / `parcel_sourcemap` | none | `HmrServer`, `SourceMapV3` |
| Suspense / error boundaries | none | none | `leptos` `Suspense`/`ErrorBoundary` | none | `Suspense`, `ErrorBoundary` |
| Router + loaders | none | Django URLs | `leptos_router`, `dioxus-router` | Spring MVC | `RadixRouter` |
| ICU / CLDR | ICU4C (`MessageFormat`) | `Babel` | `icu4x`, `fluent` | ICU4J, `java.text` | `IcuFormatter` |
| CSP / Trusted Types | none | `django-csp` | `tower-helmet` | Spring Security headers | `CspBuilder`, `TrustedTypesPolicy` |
| PWA / service worker | none | none | `workbox` via JS | none | `ServiceWorkerGen` |
| DOM testing | none | `BeautifulSoup`/`pytest-playwright` | `wasm-bindgen-test` | `jsoup`/`HtmlUnit` | `HeadlessDomHarness` |
| Web Vitals | `web-vitals` (JS) | none | none | none | `CoreWebVitalsReport` |
| Not provided | -- | `Jinja2` templating (see std-backend), `Django` forms | `wasm-bindgen`/`js-sys` bridges (targets-md WASM docs) | JSF/Swing | -- |

Migration notes: React `useState` -> `Signal<T>`; `useMemo` -> `Derived<T>::memo`; `useEffect` -> `Effect::watch` + `on_cleanup`; `useId` -> `ComponentCtx::id`; `Suspense`/`lazy`/`use(promise)` -> `Suspense` + `Resource`; Vue `ref/computed/watch` -> `Signal/Derived/Effect`; Svelte stores -> `Signal` + `subscribe`; Lit `ReactiveElement` -> `WebComponentSpec`; Astro `client:*` directives -> `HydrationMode`; Qwik `$()` closures -> `ResumableQrl`; Vite `import.meta.hot` -> `HmrRuntime`; axe-core rules -> `A11yAuditor::validate_aria`.

---

# 14. PERFORMANCE & PLATFORM NOTES

- **Streaming SSR**: `StreamingSsrRenderer.stream_with_suspense` flushes the synchronous shell immediately and emits `<template id="S:n">` + inline `<script>` swap chunks as async islands resolve, keeping `TTFB` and `FCP` minimal.
- **Core Web Vitals Targets**: `CoreWebVitalsReport` flags `lcp_ms > 2500`, `inp_ms > 200`, or `cls_score > 0.1` as performance regressions in CI.
- **Incremental builds**: `ModuleGraph::build` parses modules in parallel (one `$routine` per file, bounded by `$tc`); a single-file edit re-parses one module and recomputes affected chunks only (`O(E)`); content-hash keyed on-disk cache lives in `$tier5_storage` (`.vetra/cache/webui`).
- **Reconciler**: LIS uses patience sorting with binary search (`O(n log n)`), with a fast path for append/prepend-only and single-move lists; the head/tail skip makes the common "list unchanged" case `O(n)` pointer comparisons.
- **Platform**: bundler and harness are identical on x86-64/ARM64; the WASM client target is documented in [`targets.md`](../../vetra/targets.md); layout simulation is deterministic across platforms (fixed-point `f64` operations in the order defined by the spec, no fused multiply-add).

---

# 15. TESTING & BENCHMARK GUIDANCE

- Run `HeadlessDomHarness.assert_no_a11y_violations()` and `A11yAuditor.verify_keyboard_focus_order` in every component unit test; use [`$std::browser`](../net/std-browser-scraping-library.md) for real-browser Chromium/WebKit/Firefox E2E tests.
- Benchmark `KeyedReconciler.diff` on `1_000`-row shuffled lists (`< 0.5 ms`) and `Signal` diamond graphs (`10_000` derived nodes).
- Conformance vectors: CSS Color 4 gamut-mapping vectors, APCA reference table (`APCA-W3` test colours), WCAG contrast examples, ARIA in HTML conformance checker cases, sourcemap-spec test suite (`source-map-tests`), URLPattern WPT subset.

```vetra
$test: "webui_diamond_glitch_free" {
    $var: Signal<i64> a <- Signal<i64>::new(1);
    $var: Derived<i64> b <- Derived<i64>::memo(|| a.get() + 1);
    $var: Derived<i64> c <- Derived<i64>::memo(|| a.get() * 2);
    $var: u32 evals <- 0u;
    $var: Derived<i64> d <- Derived<i64>::memo(|| { evals <- evals + 1u; b.get() + c.get() });
    assert_eq(d.get(), 4);
    evals <- 0u;
    batch_updates(|| { a.set(10); });
    assert_eq(d.get(), 31);
    assert_eq(evals, 1u);                                  # exactly one evaluation after the batch
}

$test: "webui_keyed_move_minimal_ops" {
    $var: VNode prev <- ul_of(["a", "b", "c", "d"]);
    $var: VNode next <- ul_of(["d", "a", "b", "c"]);
    $var: $list<DomPatchOp> ops <- KeyedReconciler::diff(Some(&prev), Some(&next));
    assert_eq(ops.iter().filter(|o| o.is_move()).count(), 1u);     # LIS keeps a,b,c in place, moves d once
}

$test: "webui_sourcemap_roundtrip" {
    $var: SourceMapV3 m <- SourceMapV3::new("out.js");
    m.add_mapping(0u32, 4u32, "src/a.vetra", 10u32, 2u32, Some("fn_a"));
    $var: SourceMapV3 m2 <- SourceMapV3::from_json(m.to_json())?;
    assert_eq(m2.lookup_original(0u32, 4u32).unwrap().line, 10u32);
}

$bench: "webui_reconcile_1000_shuffled" {
    $var: (VNode, VNode) pair <- shuffled_lists(1000u32, 42u64);
    bench_iter(|| { KeyedReconciler::diff(Some(&pair.0), Some(&pair.1)) });      # target < 0.5 ms
}
```

---

# 16. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { WebuiError };
    $struct: { ContrastPair };
    $fn: { webui_error_message }
}
```

> **PENDING CONVENTION (R2-G1-05)**: generic traits and `$impl: Trait for Type` (`Component`, `Context<T>`): see [R2-G1-05](../devtools/std-devtools-tui-library.md) (same notation). **PENDING CONVENTION (R2-G1-03)**: `$stream[T]` used by `render_to_stream` (see the API library). **PENDING CONVENTION (R2-G1-06)**: DOM-event / browser-API bridge types (`SourceSpan`, `Subscription`, `Diagnostic`) are shared with `std-devtools-library.md`; the WASM-side `js-sys`-class FFI for real browsers is specified in `targets.md` and not duplicated here; Rust `wasm-bindgen`, C++ `emscripten::val`, Java `TeaVM`/`JSweet`, Python `Pyodide`/`js` module.
