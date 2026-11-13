# STANDARD WEB UI/UX DEVELOPMENT TOOLS LIBRARY ($std::devtools::webui)

- **NOTE**: This specification defines **`$std::devtools::webui`** (a member module of the [`std-devtools`](std-devtools-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.devtools.webui" get .`).
- **NOTE**: Provides exhaustive Web UI/UX engineering primitives: fine-grained reactive Signals/Effects, keyed LIS VDOM & streaming SSR/Hydration/Islands/Resumability, CSSOM specificity & `@layer` cascade, W3C Design Tokens + OKLCH gamut mapping, Flexbox/Grid/Subgrid layout box inspection, Radix `Router` + View Transitions + `FLIP`/WAAPI animations, Web Components & `ShadowRoot`, Schema `FormStore` & ICU i18n/RTL, static + live DOM **WCAG 2.2 / APCA / ARIA 1.2 / Keyboard-Nav** auditing, ESM/WASM **HMR** bundler, SourceMap v3, and Core Web Vitals (`LCP`, `INP`, `CLS`) telemetry. Pairs with server-rendered RSC/App-Router/ISR backends in [`$std::backend::fullstack`](../backend/std-backend-fullstack-library.md) and live multi-browser E2E UI automation/DOM testing in [`$std::browser`](../net/std-browser-scraping-library.md) (`Playwright` / `Selenium`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. SUB-NAMESPACE ARCHITECTURE (`$std::devtools::webui`)

| Module Group | Core Types & Capabilities | Primary Targets |
| :--- | :--- | :--- |
| **`webui::reactive`** | `Signal<T>`, `Derived<T>`, `Effect`, `Resource<T>`, `batch_updates`, dependency graph cycle guard | Zero-glitch Glitch-Free DAG Reactivity |
| **`webui::dom`** | `VNode`, `KeyedReconciler` (LIS move diff), `StreamingSsrRenderer`, `IslandBoundary`, `QrlChunk`, `CustomElement` / `ShadowRoot` | Browser DOM / Streaming SSR / Islands |
| **`webui::style`** | `CssSpecificity`, `CssCascadeResolver`, `DesignTokenCompiler` (`light`/`dark`/`hc`), `OklchColor`, `LayoutBoxInspector` (Flex/Grid/Subgrid) | CSSOM / Design Systems / Colorimetry |
| **`webui::ux`** | `RadixRouter`, `ViewTransitionSpec`, `FlipAnimator`, `WaapiTrack`, `FormStore<T>`, `IcuFormatter`, `BidiChecker` | Navigation / Motion / Forms / L10n |
| **`webui::a11y`** | `WcagContrastChecker` (WCAG 2.2 + APCA), `AriaValidator` (ARIA 1.2), `FocusAudit` (roving tabindex, focus traps, 24px target size) | Automated Accessibility & UX QA |
| **`webui::bundler`** | `ModuleGraph`, `HmrRuntime`, `SourceMapV3`, `CoreWebVitalsCollector` (`LCP`/`INP`/`CLS`), `HeadlessDomHarness` | Build / HMR / Telemetry / Testing |

---

# 2. REACTIVE GRAPH, KEYED VDOM & STREAMING SSR / ISLANDS (`webui::reactive`, `webui::dom`)

## 1. Fine-Grained Glitch-Free Signals (`Signal<T>`, `Derived<T>`, `Effect`)

```vetra
$class: "Signal<T>" {
    $field: u64 signal_id;
    $field: T current_value;
    $field: u64 version;

    $fn:"new"(T initial) -> Signal<T>;
    $fn:"get"($self_ref) -> T;                       # Auto-tracks inside active Derived/Effect
    $fn:"get_untracked"($self_ref) -> T;             # Reads without subscribing
    $fn:"set"(&mut $self, T next_value) -> void;
    $fn:"update"(&mut $self, $fn(T) -> T mutator) -> void;
}

$class: "Derived<T>" {
    $fn:"memo"($fn() -> T compute_fn) -> Derived<T>;
    $fn:"get"($self_ref) -> T;
    $fn:"subscriber_count"($self_ref) -> u32;
}

$class: "Effect" {
    $fn:"watch"($fn() -> void effect_fn) -> Effect;
    $fn:"on_cleanup"($self_ref, $fn() -> void cleanup_fn) -> void;
    $fn:"dispose"(&mut $self) -> void;
}

$fn:"batch_updates"($fn() -> void tx_body) -> void;
```

## 2. Keyed VDOM, Custom Elements (`ShadowRoot`) & Streaming SSR / Islands

```vetra
$enum: HydrationMode {
    EagerLoad,
    OnVisible,      # IntersectionObserver hydration trigger
    OnIdle,         # requestIdleCallback
    OnInteraction,  # click / focusin / keydown
    ServerOnly,     # Zero client JS shipped
    ResumableQrl    # Lazy closure deserialize on event
}

$enum: EncapsulationMode { OpenShadow, ClosedShadow, LightDom }

$struct: VAttr { string key; string value; bool is_event; }

$struct: VNode {
    string tag;
    Option<string> key;
    $list<VAttr>: attrs;
    $list<VNode>: children;
    Option<string> text_content;
    Option<HydrationMode> island_mode;
}

$enum: DomPatchOp {
    CreateElement(VNode node),
    RemoveNode(u64 node_id),
    ReplaceNode(u64 node_id, VNode next),
    SetAttr(u64 node_id, string key, string value),
    RemoveAttr(u64 node_id, string key),
    MoveChild(u64 parent_id, u64 child_id, u32 to_index)
}

$class: "KeyedReconciler" {
    # Uses head/tail skip + O(n log n) Longest Increasing Subsequence to minimize DOM moves
    $fn:"diff"(Option<&VNode> prev, Option<&VNode> next) -> $list<DomPatchOp>;
}

$class: "StreamingSsrRenderer" {
    $fn:"render_to_html"(&VNode root, bool include_hydration_markers) -> string;
    $fn:"stream_with_suspense"(&VNode root, $fn(string chunk) -> void on_flush) -> void; # Emits out-of-order <template> swaps
}

$struct: WebComponentSpec {
    string tag_name; # Must contain hyphen (e.g., "ui-data-grid")
    EncapsulationMode shadow_mode;
    $list<string>: observed_attributes;
    $list<string>: adopted_stylesheets;
    bool form_associated;
}
```

---

# 3. CSSOM CASCADE, DESIGN TOKENS, OKLCH & LAYOUT INSPECTOR (`webui::style`)

## 1. Specificity, `@layer` Cascade & Perceptually Uniform OKLCH Color

```vetra
$struct: CssSpecificity {
    u16 id_selectors;
    u16 class_attr_pseudo;
    u16 type_pseudo_elem;

    $fn:"compare"($self_ref, &CssSpecificity other) -> i8;
}

$struct: OklchColor {
    float64 l;      # Lightness [0.0 .. 1.0]
    float64 c;      # Chroma    [0.0 .. ~0.4]
    float64 h_deg;  # Hue       [0.0 .. 360.0)
    float64 alpha;  # [0.0 .. 1.0]

    $fn:"to_srgb_hex"($self_ref) -> string;
    $fn:"to_display_p3_css"($self_ref) -> string;
    $fn:"is_inside_srgb_gamut"($self_ref) -> bool;
    $fn:"gamut_map_srgb"($self_ref) -> OklchColor; # CSS Color 4 chroma-reduction gamut mapping
}

$struct: DesignToken {
    string path;          # e.g., "color.surface.elevated" or "space.gap.md"
    string kind;          # "color", "dimension", "fontFamily", "cubicBezier", "shadow"
    string value_expr;
    Option<string> dark_override;
    Option<string> high_contrast_override;
}

$class: "DesignTokenCompiler" {
    $fn:"from_file"(string w3c_tokens_json_path) -> Result[DesignTokenCompiler, string];
    $fn:"emit_css_variables"($self_ref, string selector_root) -> string;
    $fn:"emit_fluid_clamp"(float64 min_px, float64 max_px, float64 min_vw, float64 max_vw) -> string;
    $fn:"validate_contrast"($self_ref, ContrastLevel level) -> $list<Diagnostic>;
}
```

## 2. Flexbox / Grid / Subgrid Layout Box-Model Inspector

```vetra
$struct: BoxRect { float64 x; float64 y; float64 width; float64 height; }

$struct: ComputedLayoutBox {
    u64 dom_node_id;
    string display_mode;     # "flex", "grid", "subgrid", "block", "inline-flex"
    BoxRect content_box;
    BoxRect padding_box;
    BoxRect border_box;
    BoxRect margin_box;
    bool has_horizontal_overflow;
    bool has_cls_shift_risk;
    $list<string>: grid_track_sizes;
}

$class: "LayoutBoxInspector" {
    $fn:"inspect_subtree"(u64 root_dom_id, float64 viewport_w, float64 viewport_h) -> $list<ComputedLayoutBox>;
    $fn:"find_overflow_offenders"($list<ComputedLayoutBox> boxes, float64 viewport_w) -> $list<Diagnostic>;
}
```

---

# 4. ROUTER, VIEW TRANSITIONS, FORMS & I18N / RTL (`webui::ux`)

```vetra
$struct: RouteNode {
    string pattern; # Radix URLPattern: "/orgs/:orgId/settings/*"
    Option<HydrationMode> mode;
    $list<RouteNode>: children;
}

$struct: FlipSnapshot {
    BoxRect first_rect;
    BoxRect last_rect;
    float64 duration_ms;
    string easing_css; # e.g., "cubic-bezier(0.22, 1, 0.36, 1)"
}

$class: "RadixRouter" {
    $fn:"compile"($list<RouteNode> routes) -> Result[RadixRouter, string];
    $fn:"match_url"($self_ref, string url_path) -> Option<$map<string, string>>;
    $fn:"view_transition_css"(string transition_name, FlipSnapshot flip) -> string;
}

$struct: FormFieldError { string field_path; string message; }

$class: "FormStore<T>" {
    $field: T draft_values;
    $field: bool is_dirty;
    $field: bool is_submitting;
    $field: $list<FormFieldError> errors;

    $fn:"new"(T initial_state, $fn(&T) -> $list<FormFieldError> validator) -> FormStore<T>;
    $fn:"set_field"(&mut $self, string path, string raw_val) -> void;
    $fn:"submit_optimistic"(&mut $self, $fn(&T) -> Result[void, string] rpc_fn) -> Result[void, string]; # Rolls back on Err
}

$class: "IcuFormatter" {
    $fn:"format_message"(string locale_bcp47, string icu_pattern, $map<string, string> args) -> string;
    $fn:"is_rtl_locale"(string locale_bcp47) -> bool;
    $fn:"audit_logical_css_properties"(string css_source) -> $list<Diagnostic>; # Flags margin-left vs margin-inline-start
}
```

---

# 5. ACCESSIBILITY (`WCAG 2.2` / `APCA` / `ARIA 1.2`) & KEYBOARD UX AUDITOR (`webui::a11y`)

```vetra
$enum: ContrastLevel { AA_Normal, AA_Large, AAA_Normal, AAA_Large, ApcaLc75, ApcaLc90 }

$struct: ContrastMetrics {
    float64 wcag_ratio;     # [1.0 .. 21.0]
    float64 apca_lc;        # [-108.0 .. +106.0] perceptual Lc
    bool passes_aa;
    bool passes_aaa;
}

$class: "A11yAuditor" {
    $fn:"compute_contrast"(OklchColor fg, OklchColor bg) -> ContrastMetrics;
    $fn:"audit_vdom_accessibility"(&VNode root, $list<ComputedLayoutBox> boxes) -> $list<Diagnostic>;
    $fn:"check_wcag_target_size"(ComputedLayoutBox target) -> bool; # WCAG 2.2 SC 2.5.8 (>= 24x24 CSS px)
    $fn:"verify_keyboard_focus_order"(&VNode root) -> $list<Diagnostic>; # Flags positive tabindex, missing focus-trap escape, missing skip-link
    $fn:"verify_reduced_motion_fallback"(string css_source) -> $list<Diagnostic>;
}
```

---

# 6. HMR BUNDLER, SOURCEMAPS, CORE WEB VITALS & WEB TEST HARNESS (`webui::bundler`)

## 1. Incremental ESM Module Graph & HMR State Machine (`$stmac`)

```vetra
$struct: $state_hmr_cold         { u32 entrypoints; }
$struct: $state_hmr_graph_ready  { u32 module_count; u64 cold_build_ms; }
$struct: $state_hmr_invalidating { string changed_file; $list<string> affected_boundaries; }
$struct: $state_hmr_pushing_ws   { u32 connected_clients; string update_hash; }
$struct: $state_hmr_full_reload  { string reason; }

$stmac: ($name <- "webui_hmr_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_hmr_cold, $struct:$state_hmr_graph_ready,
        $struct:$state_hmr_invalidating, $struct:$state_hmr_pushing_ws,
        $struct:$state_hmr_full_reload
    ];
    $init: $struct:$state_hmr_cold;
    $transition: (from: $state_hmr_cold,         to: $state_hmr_graph_ready,  on: graph_built);
    $transition: (from: $state_hmr_graph_ready,  to: $state_hmr_invalidating, on: file_modified);
    $transition: (from: $state_hmr_invalidating, to: $state_hmr_pushing_ws,   on: boundary_found);
    $transition: (from: $state_hmr_invalidating, to: $state_hmr_full_reload,  on: boundary_missed);
    $transition: (from: $state_hmr_pushing_ws,   to: $state_hmr_graph_ready,  on: ack_received);
    $transition: (from: $state_hmr_full_reload,  to: $state_hmr_graph_ready,  on: reloaded);
}
```

## 2. SourceMap v3, Core Web Vitals (`LCP` / `INP` / `CLS`) & Headless Harness

```vetra
$struct: CoreWebVitalsReport {
    float64 lcp_ms;   # Good <= 2500 ms
    float64 inp_ms;   # Good <= 200 ms
    float64 cls_score;# Good <= 0.1
    float64 fcp_ms;
    float64 ttfb_ms;
    u64 js_bundle_gzip_bytes;
}

$class: "SourceMapV3" {
    $fn:"new"(string generated_file) -> SourceMapV3;
    $fn:"add_mapping"(&mut $self, u32 gen_line, u32 gen_col, string src_file, u32 src_line, u32 src_col, Option<string> name) -> void;
    $fn:"to_json"($self_ref) -> string;
    $fn:"lookup_original"($self_ref, u32 gen_line, u32 gen_col) -> Option<SourceSpan>;
}

$class: "HmrServer" {
    $fn:"start"(string root_dir, string entry_html, u16 port) -> Result[HmrServer, string];
    $fn:"inject_css_patch"(&mut $self, string css_id, string new_css) -> void;
    $fn:"collect_vitals"($self_ref) -> CoreWebVitalsReport;
}

$class: "HeadlessDomHarness" {
    $fn:"mount"(VNode root, float64 viewport_w, float64 viewport_h) -> HeadlessDomHarness;
    $fn:"click_selector"(&mut $self, string css_selector) -> Result[void, string];
    $fn:"type_text"(&mut $self, string css_selector, string text) -> Result[void, string];
    $fn:"query_role_name"($self_ref, string aria_role, string accessible_name) -> Option<u64>;
    $fn:"assert_no_a11y_violations"($self_ref) -> void;
}
```

---

# 7. END-TO-END WORKED EXAMPLE (`Signal` Counter Island + Accessible Button + Test)

```vetra
at $env:$path::$default <- "std.devtools.webui" get .

$fn:"render_theme_toggle_island"(bool initial_dark) -> VNode {
    $var: Signal<bool> is_dark <- Signal<bool>::new(initial_dark);
    $var: Derived<string> label <- Derived<string>::memo(|| {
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
        island_mode: Some(HydrationMode::OnInteraction)
    };
}

$test: "webui_island_a11y_and_ssr_smoke" {
    $var: VNode dom <- render_theme_toggle_island(false);
    $var: string html <- StreamingSsrRenderer::render_to_html(&dom, true);
    assert_true(html.contains("aria-label=\"Switch to Dark Theme\""));

    $var: HeadlessDomHarness page <- HeadlessDomHarness::mount(dom, 1280.0, 800.0);
    assert_true(page.query_role_name("button", "Switch to Dark Theme").is_some());
    page.assert_no_a11y_violations();
}
```

---

# 8. HMR SYNTAX/TYPE ERROR OVERLAY STATE & UNIFIED `$export` MANIFEST

```vetra
$struct: $state_hmr_error_overlay {
    Diagnostic compile_diagnostic;
    string source_frame_html;
}

$export: {
    Signal, Derived, Effect, batch_updates, HydrationMode, EncapsulationMode,
    VAttr, VNode, DomPatchOp, KeyedReconciler, StreamingSsrRenderer,
    WebComponentSpec, CssSpecificity, OklchColor, DesignToken, DesignTokenCompiler,
    BoxRect, ComputedLayoutBox, LayoutBoxInspector, RouteNode, FlipSnapshot,
    RadixRouter, FormFieldError, FormStore, IcuFormatter, ContrastLevel,
    ContrastMetrics, A11yAuditor, CoreWebVitalsReport, SourceMapV3, HmrServer,
    HeadlessDomHarness, webui_hmr_fsm,
    $state_hmr_cold, $state_hmr_graph_ready, $state_hmr_invalidating,
    $state_hmr_pushing_ws, $state_hmr_full_reload, $state_hmr_error_overlay
};
```

---

# 9. TYPED ERROR MODEL & EDGE CASES (`$std::devtools::webui`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `WebuiError` -> `@error_band("E10640..E10659")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10640..E10659")
$enum: WebuiError {
    ErrSignalCycleDetected(u64), # Effect/Derived read its own upstream Signal in a cycle
    ErrTokenParseFailed(string),
    ErrContrastBelowThreshold(float64, float64), # (actual_ratio, required_ratio)
    ErrA11yViolationCount(u32),
    ErrRouterPatternConflict(string),
    ErrHmrPortInUse(u16),
    ErrDomSelectorNotFound(string)
}

$fn:"webui_error_message"(WebuiError err) -> string;
```

**Edge cases**:
- `Signal<T>` / `Derived<T>` enforce glitch-free topological propagation inside `batch_updates`: a `Derived` node whose two dependencies both change in one batch evaluates **once**, never twice with a stale intermediate state.
- `KeyedReconciler.diff` requires unique `key` strings among sibling `VNode`s; duplicate keys emit a `Warning` diagnostic and fall back to positional diffing.
- `OklchColor.gamut_map_srgb` reduces chroma `c` via binary search at fixed lightness `l` and hue `h_deg` until `is_inside_srgb_gamut() == true` (matching CSS Color Module Level 4).
- `A11yAuditor.check_wcag_target_size` enforces `>= 24x24 CSS px` (WCAG 2.2 SC 2.5.8) for interactive elements unless inline within a sentence of text.

---

# 10. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `Signal<T>` / `Derived<T>` | no | no (UI/render thread) | Owns reactive value & subscriber set | `O(1)` read; `O(S)` topological notify |
| `KeyedReconciler` | yes | yes | Stateless VDOM differ | `O(N log N)` LIS move minimization |
| `DesignTokenCompiler` | yes | yes | Owns parsed W3C token graph | `O(T)` emit (`T` tokens) |
| `RadixRouter` | yes | yes (immutable trie) | Owns compiled route trie | `O(L)` URL match (`L` segments) |
| `HeadlessDomHarness` | no | no | Owns simulated DOM + layout tree | `O(N)` query/audit |

---

# 11. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Signals + Keyed VDOM | none | `Reflex` / `NiceGUI` | `leptos` / `sycamore` / `dioxus` | Vaadin | `Signal<T>`, `KeyedReconciler` |
| Design Tokens + OKLCH | none | `colormath` | `palette` / `style-dictionary` | none | `DesignTokenCompiler`, `OklchColor` |
| WCAG / APCA / ARIA Audit | `axe-core` (JS) | `axe-selenium` | custom | `axe-core-java` | `A11yAuditor` |
| ESM HMR + SourceMap v3 | `esbuild` (Go) | none | `rolldown` / `parcel_sourcemap` | none | `HmrServer`, `SourceMapV3` |

---

# 12. PERFORMANCE & PLATFORM NOTES

- **Streaming SSR**: `StreamingSsrRenderer.stream_with_suspense` flushes the synchronous shell immediately and emits `<template id="S:n">` + inline `<script>` swap chunks as async islands resolve, keeping `TTFB` and `FCP` minimal.
- **Core Web Vitals Targets**: `CoreWebVitalsReport` flags `lcp_ms > 2500`, `inp_ms > 200`, or `cls_score > 0.1` as performance regressions in CI.

---

# 13. TESTING & BENCHMARK GUIDANCE

- Run `HeadlessDomHarness.assert_no_a11y_violations()` and `A11yAuditor.verify_keyboard_focus_order` in every component unit test; use [`$std::browser`](../net/std-browser-scraping-library.md) for real-browser Chromium/WebKit/Firefox E2E tests.
- Benchmark `KeyedReconciler.diff` on `1_000`-row shuffled lists (`< 0.5 ms`) and `Signal` diamond graphs (`10_000` derived nodes).

---

# 14. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { WebuiError };
    $fn: { webui_error_message }
}
```
