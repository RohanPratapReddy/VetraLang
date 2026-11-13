# END-TO-END HIGH-SPEED NETWORK EXECUTION ENGINE SPECIFICATION (`NetEngine`)

- **NOTE**: This specification defines Vetra's native **Network Execution Engine (`NetEngine`)**, providing ultra-fast, cache-aligned, space- and time-complexity-optimal runtime primitives powering **`$std::net`** (`socket`/`socketserver`/`Twisted`/`Scapy`), **`$std::ssl`** (`ssl`/`pyOpenSSL`/`Certifi`), **`$std::http`** (`Requests`/`HTTPX`/`urllib3`/`curl_cffi`), **`$std::browser`** (`Playwright`/`Selenium`/`Scrapy`/`Crawlee`), **`$std::net::automation`** (`Paramiko`/`Netmiko`/`NAPALM`/`Nornir`/`ncclient`/`Scrapli`/`TextFSM`), and **`$std::$file:markup`** (`BeautifulSoup4`/`lxml`/`Selectolax`/`Trafilatura` HTML ingest).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Top-level **Phase-0 engine dunders (`__nete_*__`)** execute **before** AST compilation and runtime step `0` to pre-initialize lock-free NIC/ring arenas, HPACK/QPACK tables, and JIT frame/DOM/packet parser dispatch tables per [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) — **100% forbidden inside functions, routines, classes, structs, traits, or `$export`** (`E0801`–`E0808`). Internal class members strictly use **`$_`**, **`_$`** , **`$_..._$`** anti-dunder sigils.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE (execution classes)**: every I/O, handshake, parse, timer and crawl operation of the engine is `ASYNC` (returns a `$handle[T]` or completes through `$intr` / `$intr_cycle`) unless it is labelled `SYNC-GATE`. The only synchronous gates are: the top half of NIC/completion interrupts (ISR acknowledge and the atomic Ring-0 `__pipeline__` slot commit), the page-table commit that makes a registered DMA slab / ring mapping visible, the capability / ECC trap, constant-time zeroization of TLS/SSH key material, and the strict durability fence of a crawl-state spill to `$tier5_storage`. Section 7.8 and Section 18.3 tabulate every operation.
- **NOTE (error codes)**: engine-level failures are values of `NetEngineError` (`@error_band("E9800..E9849")`, Section 18.1). Socket-level conditions that exist in the standard library keep their `NetError` registry codes (`E7300..E7329`, [`std-net-library.md`](../std/net/std-net-library.md)): `ConnectionReset` = `E7301`, `TimedOut` = `E7303`, `HostUnreachable` = `E7307`, `PermissionDenied` = `E7309`.

## Table of Contents

- [1. ENGINE POSITION, PIPELINE ARCHITECTURE & PHASE-0 `__nete_*__` INITIALIZATION](#1-engine-position-pipeline-architecture--phase-0-__nete___-initialization)
- [2. ASYMPTOTIC TIME & SPACE COMPLEXITY MATRIX (VS. CONVENTIONAL PYTHON RUNTIMES)](#2-asymptotic-time--space-complexity-matrix-vs-conventional-python-runtimes)
- [3. CORE ENGINE PRIMITIVES & LOCK-FREE DATA STRUCTURES (`NetEngine`)](#3-core-engine-primitives--lock-free-data-structures-netengine)
- [4. VETRA `$vmem` TIER OPTIMIZATION SCENARIOS (`VmemNetworkOptimizer`)](#4-vetra-vmem-tier-optimization-scenarios-vmemnetworkoptimizer)
- [5. FORMAL STATE MACHINE (`$stmac`) & COMPLETE `$export`](#5-formal-state-machine-stmac--complete-export)
- [6. END-TO-END WORKED EXAMPLE](#6-end-to-end-worked-example)
- [7. HYPER-ASYNC KERNEL-BYPASS NETWORKING, MINIMAL INTERNAL/BACKEND SYNC GATES, RING-0 `__pipeline__` & NIC FALLBACK](#7-hyper-async-kernel-bypass-networking-minimal-internalbackend-sync-gates-ring-0-__pipeline__--nic-fallback)
- [8. REACTOR BACKENDS IN DETAIL](#8-reactor-backends-in-detail)
- [9. SOCKET OPTION CATALOGUE, TCP TUNING & NIC OFFLOADS](#9-socket-option-catalogue-tcp-tuning--nic-offloads)
- [10. TLS STACK, kTLS & KEY MATERIAL](#10-tls-stack-ktls--key-material)
- [11. HTTP/1.1, HTTP/2 & HTTP/3 ENGINES](#11-http11-http2--http3-engines)
- [12. QUIC TRANSPORT (RFC 9000 / 9001 / 9002)](#12-quic-transport-rfc-9000--9001--9002)
- [13. NAME RESOLUTION, PROXIES, WEBSOCKET & RAW PACKETS](#13-name-resolution-proxies-websocket--raw-packets)
- [14. CRAWLER DATA PLANE: URL CANONICALIZATION, FRONTIER FILTER & DOM ARENA](#14-crawler-data-plane-url-canonicalization-frontier-filter--dom-arena)
- [15. SECURITY LIMITS, SSRF PROTECTION & DoS CONTROLS](#15-security-limits-ssrf-protection--dos-controls)
- [16. OBSERVABILITY, METRICS & TESTABILITY](#16-observability-metrics--testability)
- [17. ENGINE API: `NetReactor` FACADE, BACKENDS & SUPPORT TYPES](#17-engine-api-netreactor-facade-backends--support-types)
- [18. `NetEngineError`, FAILURE MODES & EXECUTION-CLASS SUMMARY](#18-netengineerror-failure-modes--execution-class-summary)
- [19. REFERENCE SUPPLEMENT: API CONTRACTS, PROTOCOL PARITY, FAILURE MODES & BENCHMARK GUIDANCE](#19-reference-supplement-api-contracts-protocol-parity-failure-modes--benchmark-guidance)

---

# 1. ENGINE POSITION, PIPELINE ARCHITECTURE & PHASE-0 `__nete_*__` INITIALIZATION

The **Network Engine** sits directly between Vetra's **Execution Engine** ([`execution-engine.md`](execution-engine.md)), **Compilation & Regex D-FSA Engines** ([`compilation-engine.md`](compilation-engine.md), [`regex-parser-engine.md`](regex-parser-engine.md)), **`$vmem` Unified Virtual Memory** ([`memory-safety.md`](memory-safety.md)), and all `$std::net` / `$std::http` / `$std::browser` / `$std::net::automation` standard libraries:

```mermaid
flowchart LR
    P0["Phase-0 Engine Dunders (__nete_*__)<br/>Pre-boot $vmem NIC rings, HPACK & JIT parsers"]
    IO["IoUringWaitFreeReactor / DPDK PMD<br/>O(1) Syscall-Free RX/TX & HierarchicalTimingWheel"]
    POOL["SwissConnPool & TLS Template Cache<br/>16-Way SIMD Probe O(1) + $rodata JA3/H2 Impersonation"]
    FRAME["SimdHttpFrameScanner & FlatDomNodeArena<br/>O(N/W) Slice Views + 24B/node Arena DOM + O(N) Trafilatura"]
    FRONT["CuckooUrlFilter & ZeroCopyPacketRing<br/>10-bit/URL Frontier + O(1) Scapy Slice + O(n) D-FSA TextFSM"]
    VMEM["Vetra $vmem & $tc Fabric<br/>$tier0_cache <-> $tier1_secure_sram <-> $tier2_dram <-> $tier4_zram"]

    P0 --> IO --> POOL --> FRAME --> FRONT --> VMEM
```

## 1.1 Phase-0 Top-Level Engine Startup Controls (`__nete_*__`, Pre-AST & Pre-Step 0)
Executed before user `$main` enters step `0` so zero steady-state allocations occur on hot packet, HTTP, or scraping paths:

```vetra
# Top-level Phase-0 Engine Scope ONLY (strictly forbidden inside $fn / $cls / $struct / $export)
__nete_io__   <- "io_uring_sqpoll";     # 128-bit (L=7 <= 12): wait-free SQPOLL / DPDK PMD backend
__nete_slab__ <- "2mb_hugepage_64k";    # 128-bit (L=9 <= 12): pre-pinned RX/TX mbuf slabs in $tier2_dram
__nete_h2__   <- "hpack_qpack_l1_pin";  # 128-bit (L=7 <= 12): pin Huffman + static tables in $tier0_cache
__nete_tls__  <- "ktls_aesni_tickets";  # 128-bit (L=8 <= 12): kTLS zero-copy TX + $tier1_secure_sram tickets
__nete_jit__  <- "swar_http_css_dfsa";  # 128-bit (L=8 <= 12): Tier-2/3 JIT HTTP/RESP/CSS/Scapy dissectors
__nete_dom__  <- "soa_arena_24b";       # 128-bit (L=8 <= 12): Structure-of-Arrays 24 B/node DOM layout
__nete_vmem_ring_map__     <- "numa_pinned_hugepage_spsc";  # 256-bit (L=18 <= 28): Phase-0 DMA SPSC ring descriptor map
__nete_jit_parser_table__  <- "avx2_hpack_css_dfsa_v1";     # 256-bit (L=21 <= 28): Phase-0 JIT parser/dissector dispatch table
```

---

# 2. ASYMPTOTIC TIME & SPACE COMPLEXITY MATRIX (VS. CONVENTIONAL PYTHON RUNTIMES)

| Operation / Subsystem | Python Conventional Cost | Vetra `NetEngine` Algorithm & Structure | `NetEngine` Time | `NetEngine` Space |
| :--- | :--- | :--- | :--- | :--- |
| **Event Loop / Multiplexer (`Twisted`, `HTTPX`)** | `selectors` syscall per tick: $O(K)$ ready copy + Python future allocs | `IoUringWaitFreeReactor` (`SQPOLL` / `DPDK` shared `$vmem` SPSC rings) | **$O(1)$ amortized** (0 syscalls/op under load) | **$O(R)$ fixed ring** ($0$ steady-state heap allocs) |
| **Timeouts & Retry Backoff (`urllib3`, `HTTPX`, `Scrapy`)** | Binary min-heap `heapq` / timer objects: $O(\log N)$ push/cancel | `HierarchicalTimingWheel` (4 cascaded levels of 4096 slots with 1 ms / 100 ms / 10 s / 1 min resolution, spans 4.1 s / 6.8 min / 11.4 h / 2.8 d; occupancy bitmask per level) | **$O(1)$ push, cancel, tick** (cascade moves are $O(1)$ amortized per timer) | **$O(N + W)$**, $16\text{ B}$ intrusive slot |
| **Host Pool, DNS & Cookie Lookup (`Requests`, `HTTPX`)** | Python `dict` w/ PyObject keys (~100+ B/entry + pointer chasing) | `SwissConnPool` (16-way SIMD control tags pinned in `$tier0_cache`) | **$O(1)$ expected** (1–2 cache misses max) | **$O(C)$**, $24\text{ B}$/slot + $0$ GC overhead |
| **Browser TLS/HTTP2 Impersonation (`curl_cffi`)** | Runtime dictionary rebuild + dynamic OpenSSL ext serialization | Immutable `$rodata` ClientHello / ALPN / H2 SETTINGS template blitz | **$O(1)$ fixed `memcpy`** (single AVX-512 store) | **$O(1)$ per preset** ($4\text{ KB}$ `$rodata`) |
| **HTTP/1.1 & Header Framing (`Requests`, `HTTPX`, `urllib3`)** | Byte-by-byte string split + per-header UTF-8 `str` heap alloc | `SimdHttpFrameScanner` (AVX2/NEON `SWAR` CRLF/colon byte-mask) | **$O(N / W)$** ($W \in \{16,32,64\}$ B/cycle) | **$O(H)$ slices** ($8\text{ B}$ `(off, len)` view; $0$ copies) |
| **HTML/XML Parse & CSS/XPath (`Selectolax`, `lxml`, `BS4`, `Trafilatura`)** | Linked Python/XML pointer graph (~120–240 B/node, cache misses) | `FlatDomNodeArena` (SoA pre-order byte-packed array + compiled CSS DFA) | **$O(N)$ single-pass** tokenize & query | **$24\text{ B/node}$** (~5–10× smaller than `BS4`) |
| **Crawler URL Dedupe (`Scrapy`, `Crawlee` `RequestQueue`)** | `set[str]` / Python objects (~150+ B/URL -> GBs at $10^7$ URLs) | `CuckooUrlFilter` (2 candidate buckets x 4 slots, `fingerprint_bits` default 12, XXH3 hash; max load ~95%) | **$O(1)$ lookup worst-case** ($\le 8$ tag compares); insert expected $O(1)$, bounded by 500 kicks | **$\approx f/0.95$ bits/URL** (12 bits -> ~15.8 bits/URL, ~19.7 MB for $10^7$ URLs; 10 bits -> ~13.2 MB); false-positive rate $\le 2b/2^f$ = 0.20% at $f=12$, 0.78% at $f=10$ |
| **Raw Packet Crafting & Sniffing (`Scapy`, `socket`)** | Layered Python `Packet` object recursion per frame copy | `ZeroCopyPacketRing` (packed header offset table over `$vmem` DMA mbuf) | **$O(1)$ encap/decap slice** | **$O(1)$ header meta** over RX DMA slab |
| **CLI Screen-Scraping (`Netmiko` + `TextFSM`, `NAPALM`)** | Backtracking `re` vulnerable to $O(2^n)$ ReDoS stalls | `regex-parser-engine.md` D-FSA (`$state_regex_node`, `is_div`) | **$O(n)$ guaranteed linear** | **$O(S)$ DFA table** |

---

# 3. CORE ENGINE PRIMITIVES & LOCK-FREE DATA STRUCTURES (`NetEngine`)

```vetra
$enum: ReactorBackendKind { IoUringSqpoll, DpdkPmdRing, EpollEdgeTriggered, KqueueEv, IocpCompletion }
$enum: TimerResolution    { Millisecond1, Millisecond100, Second10, Minute1 }
$enum: HttpParseStateKind { RequestLine, Headers, ContentLengthBody, ChunkedLength, ChunkedData, Complete, ParseFault }

$struct: NetEngineConfig {
    ReactorBackendKind backend;
    u32 rx_ring_depth;
    u32 tx_ring_depth;
    u32 slab_mbuf_bytes;          # Default 4096 B or 16384 B jumbo slice
    u32 timing_wheel_slots;       # Default 4096 per cascade level
    u64 cuckoo_url_capacity;      # Pre-sized power-of-2 frontier capacity
    bool enable_ktls_offload;
    bool enable_simd_dom_arena;
}

# 1. O(1) Syscall-Amortized Wait-Free Reactor
$cls: "IoUringWaitFreeReactor" {
    $field: NetEngineConfig $_cfg_$;
    $field: u64 $_sq_tail_$;
    $field: u64 $_cq_head_$;

    $static $mtd: "boot"(NetEngineConfig cfg) -> Result[IoUringWaitFreeReactor, NetEngineError];
    $mtd:"submit_rx_batch"(&mut self, &$list[u64] mbuf_vmem_addrs) -> u32;          # O(k) batch / 0 syscalls in SQPOLL
    $mtd:"submit_tx_zerocopy"(&mut self, u64 fd_handle, &$buf[u8] vmem_slice) -> Result[u64, NetEngineError];
    $mtd:"drain_cq_batch"(&mut self, u32 max_events) -> u32;                         # Single atomic load acquire
    $mtd:"shutdown"(&mut self) -> $void;
}

# 2. O(1) Insert / Cancel / Tick Cascaded Timing Wheel
$cls: "HierarchicalTimingWheel" {
    $field: u64 current_tick_ms;
    $field: u64 active_timers;

    $static $mtd: "new"(u32 wheel_slots <- 4096u32) -> HierarchicalTimingWheel;
    $mtd:"schedule"(&mut self, u64 delay_ms, u64 conn_or_req_id) -> u64;             # O(1)
    $mtd:"cancel"(&mut self, u64 timer_handle) -> bool;                              # O(1) intrusive unlink
    $mtd:"advance_ticks"(&mut self, u64 now_ms, &$list[u64] out_expired) -> u32;     # O(1) amortized per expired timer
}

# 3. O(1) SIMD-Probed SwissTable Connection Pool & JA3/H2 Template Vault
$cls: "SwissConnPool" {
    $field: u32 max_idle_per_host;
    $field: u64 cache_hits;
    $field: u64 cache_misses;

    $static $mtd: "new"(u32 initial_buckets <- 1024u32, u32 max_idle_per_host <- 32u32) -> SwissConnPool;
    $mtd:"acquire_slot"(&mut self, u64 host_port_alpn_hash) -> Option[u64];           # 16-byte SIMD tag probe -> O(1)
    $mtd:"release_slot"(&mut self, u64 host_port_alpn_hash, u64 conn_fd) -> bool;
    $mtd:"lookup_ja3_rodata_template"(&self, u32 browser_profile_id) -> &$buf[u8]; # O(1) zero-alloc ClientHello template
    $mtd:"evict_idle_expired"(&mut self, &$list[u64] expired_conns) -> u32;
}

# 4. O(N / W) Zero-Copy SWAR/AVX2 HTTP & HPACK Scanner
$struct: HttpSliceSpan { u32 offset; u32 len; }

$cls: "SimdHttpFrameScanner" {
    $field: u32 simd_lane_bytes;   # 16 (SSE/NEON), 32 (AVX2), 64 (AVX-512)

    $static $mtd: "new"(u32 simd_lane_bytes <- 32u32) -> SimdHttpFrameScanner;
    $mtd:"scan_headers_inplace"(&self, &$buf[u8] rx_slab, &mut $list[(HttpSliceSpan, HttpSliceSpan)] out_headers) -> Result[u32, NetEngineError];
    $mtd:"decode_hpack_huffman_simd"(&self, &$buf[u8] hpack_bytes, &mut $buf[u8] out_arena) -> Result[u32, NetEngineError];
    $mtd:"parse_chunk_lengths_fast"(&self, &$buf[u8] rx_slab) -> Result[u64, NetEngineError];
}

# 5. Compact 24-Byte Stride Structure-of-Arrays (SoA) DOM Arena & Single-Pass Extractor
$struct: CompactDomNode {
    u32 parent_idx;
    u32 first_child_idx;
    u32 next_sibling_idx;
    u32 tag_id;                   # Interned 16-bit tag/attr symbol ID
    u32 text_off;
    u32 text_len;                 # Total = 24 bytes/node, cache-line contiguous
}

$cls: "FlatDomNodeArena" {
    $field: u32 node_count;
    $field: u64 arena_bytes_capacity;

    $static $mtd: "new"(u32 initial_nodes <- 4096u32) -> FlatDomNodeArena;
    $mtd:"parse_html_linear"(&mut self, &$buf[u8] html_bytes) -> Result[u32, NetEngineError];     # O(N) Lexbor/lxml speed
    $mtd:"select_css_bitset"(&self, str css_selector) -> $list[u32];                       # Linear O(N) bitmask filter
    $mtd:"eval_xpath_compiled"(&self, str xpath_expr) -> $list[u32];
    $mtd:"extract_main_text_density"(&self) -> str;                                        # O(N) time, O(1) extra space (Trafilatura)
    $mtd:"reset_reuse"(&mut self) -> $void;                                                     # O(1) bump-pointer reset (zero free())
}

# 6. 10-Bit/URL Lock-Free Cuckoo Frontier Filter & Zero-Copy Packet Ring
$cls: "CuckooUrlFilter" {
    $field: u64 capacity_entries;
    $field: u64 inserted_count;

    $static $mtd: "with_capacity"(u64 expected_urls, u8 fingerprint_bits <- 12u8) -> CuckooUrlFilter;                    # ~1.5-2 bytes per URL (Section 14.2 gives the false-positive trade-off)
    $mtd:"test_and_insert_xxh3"(&mut self, str canonical_url) -> bool;                         # True if newly seen (a false return may be a false positive, Section 14.2); O(1) bounded
    $mtd:"contains"(&self, str canonical_url) -> bool;                                     # O(1) worst-case (<= 8 tag probes)
}

$cls: "ZeroCopyPacketRing" {
    $field: u32 slot_stride_bytes;
    $mtd:"attach_dma_rx_ring"(&mut self, u64 vmem_ring_addr, u32 ring_slots) -> Result[$void, NetEngineError];
    $mtd:"slice_l2_l4_offsets"(&self, u32 slot_idx) -> (u16 eth_off, u16 ip_off, u16 l4_off, u16 payload_off); # O(1)
    $mtd:"compile_bpf_jit_filter"(&mut self, str filter_expr) -> Result[u64, NetEngineError];
}
```

---

# 4. VETRA `$vmem` TIER OPTIMIZATION SCENARIOS (`VmemNetworkOptimizer`)

To ensure minimal memory footprint and sub-microsecond latency across wildly different workloads (from a 10M-URL `Scrapy`/`Crawlee` crawl to a 100 Gbps `DPDK`/`Scapy` ring or `Playwright` cluster), `NetEngine` orchestrates **five `$vmem` optimization scenarios**, each routing its working set onto one or more of the six canonical tiers (`$tier0_cache`..`$tier5_storage`):

| `$vmem` Scenario | Hardware Tier Routing | Complexity / Latency Benefit | Target Libraries |
| :--- | :--- | :--- | :--- |
| **`L1HotControlPin`** | Pin `SwissConnPool` 16-byte SIMD tags, `Hpack` static/dynamic tables, & active `CuckooUrlFilter` buckets in **`$tier0_cache`** | Avoids DRAM ~80ns pointer chase; keeps pool + HPACK lookup <= 4 CPU cycles ($O(1)$) | `HTTPX`, `urllib3`, `curl_cffi`, `Crawlee` |
| **`ZeroCopyNicDmaSlab`** | Map `io_uring` / `DPDK` RX/TX mbufs directly onto 2MB HugePages in **`$tier2_dram`** (zero kernel->user copy) | Reduces frame copy $O(N)$ memory traffic to $O(1)$ DMA descriptor flip + eliminates TLB misses | `socket`, `Twisted`, `Scapy`, `Requests` |
| **`ArenaDomBumpPool`** | Allocate `FlatDomNodeArena` as contiguous bump-resettable chunks in **`$tier2_dram`**; reuse arena in **$O(1)$** per scraped page | Eliminates `malloc`/`free` fragmentation and GC pauses across millions of HTML pages | `Selectolax`, `lxml`, `BeautifulSoup4`, `Trafilatura` |
| **`ZramFrontierSpillover`** | Compress cold/visited `RequestQueue` bodies & historical crawl state via LZ4 into **`$tier4_zram`** / NVMe **`$tier5_storage`** | Keeps RAM growth sublinear during massive multi-million URL crawls without OOM | `Scrapy`, `Crawlee`, `Playwright` traces |
| **`MlockCipherKeyVault`** | Pin `Paramiko` private keys, `curl_cffi` TLS secrets, and `pyOpenSSL` session caches inside **`$tier1_secure_sram`** (`mlock` + MPK) | Constant-time zero-swap isolation; mitigates key leakage via pagefile or cache side channels | `Paramiko`, `Netmiko`, `ssl`, `pyOpenSSL`, `curl_cffi` |

```vetra
$cls: "VmemNetworkOptimizer" {
    $static $mtd: "pin_l1_hot_tables"(&mut SwissConnPool pool, &mut CuckooUrlFilter filter) -> Result[$void, VmemErrc];
    $static $mtd: "bind_hugepage_dma_slabs"(u32 slab_count, u32 slab_bytes) -> Result[u64, VmemErrc];
    $static $mtd: "spill_cold_frontier_to_zram"(u64 bytes_over_budget) -> Result[u64, VmemErrc];
    $static $mtd: "lock_tls_ssh_secrets_tier1"(&$buf[u8] secret_region) -> Result[$void, VmemErrc];
}
```

---

# 5. FORMAL STATE MACHINE (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_nete_phase0_rings_pinned { $id: 0; u32 ring_slots; u64 arena_bytes; }
$struct: $state_nete_reactor_polling     { $id: 1; u64 inflight_conns; u32 batch_events; }
$struct: $state_nete_simd_parsing        { $id: 2; u64 bytes_scanned; u32 arena_nodes; }
$struct: $state_nete_frontier_filter     { $id: 3; u64 cuckoo_urls; u64 zram_spilled_bytes; }
$struct: $state_nete_drain_shutdown      { $id: 4; bool dma_rings_released; }

$stmac: ($name <- "NetworkEngineStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_nete_phase0_rings_pinned;
    $transition: ($from <- &$state_nete_phase0_rings_pinned, $to <- &$state_nete_reactor_polling, $guard <- (io_backend_ready == true)) { $current_state <- &$state_nete_reactor_polling; }
    $transition: ($from <- &$state_nete_reactor_polling,     $to <- &$state_nete_simd_parsing,    $guard <- (rx_slab_nonempty == true)) { $current_state <- &$state_nete_simd_parsing; }
    $transition: ($from <- &$state_nete_simd_parsing,        $to <- &$state_nete_frontier_filter, $guard <- (dom_or_links_extracted == true)) { $current_state <- &$state_nete_frontier_filter; }
    $transition: ($from <- &$state_nete_frontier_filter,     $to <- &$state_nete_reactor_polling, $guard <- (frontier_dispatched == true)) { $current_state <- &$state_nete_reactor_polling; }
    $transition: ($from <- &$state_nete_reactor_polling,     $to <- &$state_nete_drain_shutdown,  $guard <- (shutdown_requested == true)) { $current_state <- &$state_nete_drain_shutdown; }
}

$export: {
    ReactorBackendKind, TimerResolution, HttpParseStateKind,
    NetEngineConfig, HttpSliceSpan, CompactDomNode,
    IoUringWaitFreeReactor, HierarchicalTimingWheel, SwissConnPool,
    SimdHttpFrameScanner, FlatDomNodeArena, CuckooUrlFilter, ZeroCopyPacketRing,
    VmemNetworkOptimizer,
    $state_nete_phase0_rings_pinned, $state_nete_reactor_polling, $state_nete_simd_parsing,
    $state_nete_frontier_filter, $state_nete_drain_shutdown,
    NetworkEngineStateMachine
};
```

---

# 6. END-TO-END WORKED EXAMPLE

Boots a reactor, pins hot tables, and tears down; every call that can wait returns a `$handle` internally and the example `await`s only where a result is required.

```vetra
at $env:$path::$default <- "std.http" get { "AsyncClient" }

$fn:"run_high_throughput_http_dom_engine"() -> Result[u32, NetEngineError] {
    $var: NetEngineConfig cfg <- NetEngineConfig {
        backend: ReactorBackendKind::IoUringSqpoll,
        rx_ring_depth: 4096u32, tx_ring_depth: 4096u32,
        slab_mbuf_bytes: 16384u32, timing_wheel_slots: 4096u32,
        cuckoo_url_capacity: 10000000u64, enable_ktls_offload: true, enable_simd_dom_arena: true
    };
    $var: IoUringWaitFreeReactor reactor <- IoUringWaitFreeReactor::boot(cfg)?;
    $var: HierarchicalTimingWheel tw <- HierarchicalTimingWheel::new(4096u32);
    $var: SwissConnPool pool <- SwissConnPool::new(2048u32, 64u32);
    $var: FlatDomNodeArena arena <- FlatDomNodeArena::new(8192u32);
    VmemNetworkOptimizer::pin_l1_hot_tables(&mut pool, &mut CuckooUrlFilter::with_capacity(cfg.cuckoo_url_capacity))?;
    arena.reset_reuse();
    reactor.shutdown();
    $ret Ok(0u32);
}
```


---

# 7. HYPER-ASYNC KERNEL-BYPASS NETWORKING, MINIMAL INTERNAL/BACKEND SYNC GATES, RING-0 `__pipeline__` & NIC FALLBACK

The Vetra Network Engine uses a **Hyper-Async with Minimal Internal/Backend Synchronous Gates** architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously (such as the NIC-interrupt top half, Ring-0 `__pipeline__` slot commits, constant-time TLS key zeroization, and the catastrophic NIC freeze; descriptor registration is `ASYNC` ahead of the page-table commit of the DMA slab), while **everything else**—RX/TX packet I/O, QUIC/TLS handshakes, HTTP/2/3 parsing, `$spec_predict` mbuf staging, and `$rate_limiter` metering—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)** for super hyperspeed, memory safety, and stability.

## 7.1 Non-Blocking Asynchronous Socket & Packet Processing
- **Kernel-Bypass I/O**: Sockets, streams, and raw packet channels utilize `io_uring` SQPOLL, DPDK PMD, and hardware RDMA queues to process RX/TX completions asynchronously via `$intr` bottom-half callbacks with zero user-thread syscall overhead.
- **Immediate `$handle[T]` Connection Futures**: Connection establishment, TLS handshakes, and packet transmissions via `$async` return `$handle[T]` futures immediately without thread sleeping, while descriptor registration remains a minimal backend synchronous gate.

## 7.2 Ring-0 `__pipeline__` Network Inflow Waitlisting
- During extreme packet floods, DDoS bursts, or distributed microservice surges, incoming requests that exceed socket processing capacity are queued in the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Isolation**: `__pipeline__` sits strictly in the Ring-0 supervisor domain, distinct from physical NIC ring buffers and distinct from userland `$pl` and `$ppl`.
- **PB-FCFE Scheduling**: Dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as socket buffers become available.

## 7.3 Asynchronous Multi-Step Lookahead Packet Staging (`$spec_predict`)
- Anticipates incoming protocol sequences $K$ steps in advance:
  - **Buffer Ring Pre-Allocation**: Pre-stages zero-copy DMA packet buffers into free-only `$vmem.$tier0_cache` before packets arrive off the wire.
  - **Protocol State Pre-Arming**: Pre-configures HTTP/3 and QUIC state machines and TLS decryption keys in hardware accelerators.
  - **Zero-Loss Near-Miss Locality Retention**: If incoming packets arrive with out-of-order sequence numbers, pre-staged packet headers and pre-allocated buffer rings are retained and reused directly with zero re-allocation penalty.

## 7.4 Self-Sustaining Asynchronous Network Rate Limiter (`$rate_limiter`)
- An autonomous rate limiter tracks NIC ring occupancies, TCP window congestion signals, and hardware queue latencies.
- Meters packet submission rates dynamically using non-blocking token buckets, avoiding packet loss and socket buffer bloat.

## 7.5 Network Priority Giveaway to Host OS Daemons
- The Network Engine guarantees that Vetra network traffic **never starves host OS networking, SSH management sessions, DNS queries, or system VPNs**:
- When host system network contention is detected, Vetra cooperatively throttles worker socket bandwidth and yields NIC queues until OS networking pressure normalizes.

## 7.6 Catastrophic NIC Reset & Synchronous Fallback Recovery
- If an unrecoverable hardware NIC reset, PCIe link drop, or driver DMA crash occurs:
  1. The Network Engine catches the fault, freezes asynchronous socket queues, and halts ring polling.
  2. Initiates **Deterministic Synchronous Network Fallback**: transitions active connections to synchronous in-memory socket queues and fallback OS loopback sockets.
  3. Re-establishes physical links in lock-step mode, retransmits unacknowledged packets, and safely restores normal asynchronous throughput.

## 7.7 Formal Asynchronous Network State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Network State Machine Phase (E4001 compliance)
$struct: $state_anet_idle                  { u64 timestamp; }
$struct: $state_anet_waitlisted            { u64 connection_id; u8 priority_tier; u32 waitlist_depth; }
$struct: $state_anet_lookahead_prestaged   { u64 connection_id; u32 prestaged_mbufs; }
$struct: $state_anet_rate_throttled        { u32 link_congestion_tokens; u64 rtt_ns; }
$struct: $state_anet_async_transmitting    { u64 connection_id; u32 packets_in_flight; }
$struct: $state_anet_near_miss_reused      { u64 connection_id; u64 reused_mbuf_bytes; }
$struct: $state_anet_catastrophic_nic_fault { u32 error_code; u64 nic_status_reg; }
$struct: $state_anet_sync_recovery         { u32 salvaged_connections; bool lock_step_active; }

$stmac: ($name <- "AsyncNetworkEngineFSM"; $model <- "finite-state-machines") {
    $states: [$struct:$state_anet_idle, $struct:$state_anet_waitlisted, $struct:$state_anet_lookahead_prestaged,
              $struct:$state_anet_rate_throttled, $struct:$state_anet_async_transmitting,
              $struct:$state_anet_near_miss_reused, $struct:$state_anet_catastrophic_nic_fault,
              $struct:$state_anet_sync_recovery];
    $init: $struct:$state_anet_idle;

    $transition: (from: $state_anet_idle,                   to: $state_anet_waitlisted,           on: "network_packet_surge");
    $transition: (from: $state_anet_waitlisted,             to: $state_anet_lookahead_prestaged,  on: "lookahead_prestage");
    $transition: (from: $state_anet_lookahead_prestaged,    to: $state_anet_rate_throttled,       on: "nic_ring_saturated");
    $transition: (from: $state_anet_lookahead_prestaged,    to: $state_anet_async_transmitting,   on: "tokens_available");
    $transition: (from: $state_anet_rate_throttled,         to: $state_anet_async_transmitting,   on: "backpressure_cleared");
    $transition: (from: $state_anet_async_transmitting,     to: $state_anet_near_miss_reused,     on: "out_of_order_packet_adjacent");
    $transition: (from: $state_anet_near_miss_reused,       to: $state_anet_async_transmitting,   on: "adjacent_packet_processed");
    $transition: (from: $state_anet_async_transmitting,     to: $state_anet_idle,                 on: "queues_drained");
    $transition: (from: $state_anet_async_transmitting,     to: $state_anet_catastrophic_nic_fault, on: "nic_pcie_trip");
    $transition: (from: $state_anet_catastrophic_nic_fault, to: $state_anet_sync_recovery,        on: "engage_sync_socket_recovery");
    $transition: (from: $state_anet_sync_recovery,          to: $state_anet_idle,                 on: "link_reestablished_clean");
}
```

"Synchronous recovery" is a *degraded lock-step mode* (one recovery routine serializes the salvaged connections over OS loopback/kernel sockets), not a blocking call: every I/O in it is still an `ASYNC` handle; only the fault-entry top half and the DMA-ring freeze are `SYNC-GATE`s.

## 7.8 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Class | Operations & Rationale |
| :--- | :--- | :--- |
| **Socket creation, `connect`/`accept`, `io_uring` fixed-buffer / DPDK queue registration** | `ASYNC` (+ page-table commit `SYNC-GATE` for the DMA slab mapping) | Registration syscalls are submitted as ring entries or `$async` calls; only the commit that maps a DMA slab into the NIC IOMMU domain is a gate. RX/TX start only after the registration `$handle` completes. |
| **NIC completion interrupt top half** (CQE / MSI-X vector) | `SYNC-GATE` (top-half ISR ack) | Ack, advance the completion head, atomic `__pipeline__` slot commit (`< 50 ns`); packet dispatch runs in the bottom half. |
| **Ring-0 `__pipeline__` slot commit** | `SYNC-GATE` (atomic slot commit) | Atomic PB-FCFE waitlist slot commit. |
| **kTLS/TLS key zeroization** (`TlsAlert`, session close) | `SYNC-GATE` (constant-time zeroization) | Wipes `$tier1_secure_sram` ephemeral keys before control returns to async coroutines. |
| **Catastrophic NIC freeze** (PCIe link drop, DMA fault, ECC) | `SYNC-GATE` (capability/ECC trap) | Halts SQPOLL/PMD polling atomically so no stale DMA descriptor is read. |
| **Crawl-state spill durability fence** | `SYNC-GATE` (strict durability fence) | One fence per spill batch on `$tier5_storage`. |
| **Packet RX/TX, TLS/QUIC handshakes, HTTP/1.1/2/3 parsing, DNS, timers, crawl scheduling** | `ASYNC` (`$async`, `$handle[T]`) | Zero-copy `net_recv_zc` / `net_send_zc`, QUIC stream multiplexing, SIMD HTTP/HPACK/BPF parsing. |
| **NIC CQE batching & congestion metering** | `ASYNC` (`$intr`, `$intr_cycle`) | Bottom-half packet dispatch; `$intr_cycle` drives `$spec_predict` mbuf pre-staging and `$rate_limiter` congestion pacing. |

```vetra
# Hyper-Async network pipeline. Phase-0 dunders (__nete_*__) are never named inside functions (E0801);
# handlers reach engine services through the injected `NetAgent` handle.
$intr:"on_nic_rx_cqe"(u32 queue_id, u32 mbuf_idx) -> $void {
    NetAgent::current().dispatch_rx_mbuf(queue_id, mbuf_idx);      # enqueue to the owning reactor core
}

$intr_cycle:"net_rate_meter"(u64 tick_ns) -> $void {
    NetAgent::current().rate_limiter().replenish_tokens(tick_ns);
}

$async $fn:"serve_connection_async"($own NetReactor reactor, SocketAddr peer) -> Result[$handle[u64], NetEngineError] {
    # ASYNC: register the socket/buffer descriptors and wait for the registration handle.
    $own NetStream stream <- await reactor.connect_and_register(peer)?;
    $var: $handle[u64] bytes_fut <- handle_echo_stream($move(stream));
    $ret Result::Ok(bytes_fut);
}
```

**Failure & Stability Invariants**:
1. Ephemeral TLS session keys in `$tier1_secure_sram` are zeroized synchronously inside the `TlsAlert` gate before control returns to async coroutines.
2. On `ERR_NETE_NIC_LINK_DOWN`, the capability/ECC trap gate halts SQPOLL/PMD polling atomically so no stale DMA descriptors are read during link reset recovery.

---

---

# 8. REACTOR BACKENDS IN DETAIL

`NetReactor` (Section 17.2) is the facade; each backend implements the same contract with different mechanics. `__nete_io__` (Phase-0) selects the backend at boot; a missing capability degrades to the next backend in the chain (`io_uring` -> `epoll` -> `poll`), never to a blocking implementation, and reports the result through `NetReactor::backend_info()`.

| Backend (`ReactorBackendKind`) | Mechanism | Strengths | Limits / fallbacks |
| :--- | :--- | :--- | :--- |
| `IoUringSqpoll` | Linux `io_uring` with `IORING_SETUP_SQPOLL` (kernel thread polls the SQ, `sq_thread_idle` default `2 ms`) | zero syscalls under load; registered buffers/files; multishot accept/recv; zero-copy send (`IORING_OP_SEND_ZC`) | kernel `>= 5.19` for multishot + provided buffer rings, `>= 6.0` for `SEND_ZC`, `>= 6.1` `DEFER_TASKRUN`; container seccomp may block it -> falls back to `EpollEdgeTriggered` |
| `DpdkPmdRing` | userspace PMD on VFIO (`rte_eth_rx_burst`/`tx_burst`, `rte_mempool`, `rte_ring`, RSS) | `~10-100 Mpps` per core class, line rate at 100 GbE | owns the NIC (no kernel stack): the engine ships its own ARP/ICMP/UDP/TCP/QUIC stack for those ports; needs hugepages + IOMMU |
| `AfXdpUmem` | `AF_XDP` socket with UMEM, fill/completion/RX/TX rings, XDP redirect program | kernel stack coexists, `~10-24 Mpps` per queue | needs XDP-capable driver (zero-copy mode) else copy mode |
| `EpollEdgeTriggered` | `epoll` with `EPOLLET | EPOLLEXCLUSIVE | EPOLLRDHUP`, `accept4`, `recvmmsg`/`sendmmsg` | portable Linux, `~1-3 M req/s/core` | one syscall per wake; `splice`/`sendfile` for static bodies |
| `KqueueEv` | `kqueue` `EVFILT_READ`/`WRITE`/`TIMER`, `NOTE_*` | BSD/macOS | no zero-copy RX; `EVFILT_USER` for cross-thread wake |
| `IocpCompletion` | Windows I/O completion ports + Registered I/O (RIO) for RX/TX rings | Windows scalability | `AcceptEx`/`ConnectEx`/`WSARecv` overlapped; RIO needs registered buffers |
| `RdmaVerbs` (optional) | `ibv_post_send/recv`, completion channels, RC/UD QPs | kernel bypass, `~1-2 us` latency | InfiniBand/RoCE hardware; RC connection setup via CM |

## 8.1 `io_uring` Feature Use

| Feature | Use in the engine | Notes |
| :--- | :--- | :--- |
| SQ/CQ rings (`IORING_SETUP_CQSIZE`) | per-core ring pair; `rx_ring_depth`/`tx_ring_depth` sizes; CQ = 2x SQ | `drain_cq_batch` reads the CQ tail with one `load_acquire` |
| `IORING_REGISTER_BUFFERS` / `REGISTER_FILES` | fixed buffers and fixed file descriptors (`IOSQE_FIXED_FILE`) | removes per-op `get_user_pages`/fd lookup; registration is `ASYNC` + page-table commit |
| Provided buffer rings (`IORING_REGISTER_PBUF_RING`, `IOSQE_BUFFER_SELECT`) | kernel picks an RX buffer at completion time -> no pre-bound buffer per socket | essential for 100k+ idle connections (memory proportional to *active* sockets) |
| Multishot accept / recv (`IORING_ACCEPT_MULTISHOT`, `IORING_RECV_MULTISHOT`) | one SQE, many CQEs | `IORING_CQE_F_MORE` signals the multishot is still armed; re-arm on `!F_MORE` |
| `IORING_OP_SEND_ZC` / `SENDMSG_ZC` | zero-copy TX of `$vmem` slab slices | two CQEs: send result + `IORING_CQE_F_NOTIF` buffer-release notification; the slab slice is returned only after the notif |
| Linked SQEs (`IOSQE_IO_LINK`) + `IORING_OP_LINK_TIMEOUT` | per-operation timeouts (connect/recv deadline) without timer objects | complements the `HierarchicalTimingWheel` for coarse timers |
| `IORING_SETUP_SINGLE_ISSUER` + `DEFER_TASKRUN` | one submitting thread per ring (thread-per-core design) | task work runs in `io_uring_enter` of the owner -> no IPIs |
| `IORING_OP_POLL_ADD`, `SHUTDOWN`, `CLOSE`, `READ_MULTISHOT` | readiness, half-close, fd release | `close` is asynchronous: fd reuse only after completion |
| Zero-copy receive (`zcrx`, newer kernels) | NIC header/data split into hugepage areas | backend feature-probed through `IORING_REGISTER_PROBE`; absent -> provided-buffer-ring path |

Feature probing: at `boot`, the reactor issues `IORING_REGISTER_PROBE` and builds an immutable capability bitmask stored in `NetEngineConfig`'s derived state; unsupported ops are never submitted. Completion handling: `drain_cq_batch(max_events)` yields `(user_data, res, flags)`; `user_data` packs `(conn_slot:32, op_kind:8, generation:24)` so a late completion for a recycled slot is detected by generation mismatch and dropped (no use-after-free of connection state).

```vetra
# Boot-time backend selection with graceful degradation (all ASYNC; the handle completes after registration).
$async $fn:"boot_best_reactor"(NetEngineConfig cfg) -> Result[NetReactor, NetEngineError] {
    $var: $list[ReactorBackendKind] chain <- [ReactorBackendKind::IoUringSqpoll,
                                              ReactorBackendKind::EpollEdgeTriggered];
    for ($var: ReactorBackendKind k in chain) {
        $var: Result[NetReactor, NetEngineError] r <- await NetReactor::boot_with(k, cfg);
        if (r.is_ok()) { $ret r; }
        if (r.err() != Option::Some(NetEngineError::ERR_NETE_BACKEND_UNSUPPORTED)) { $ret r; }   # real failure: stop
    }
    $ret Result::Err(NetEngineError::ERR_NETE_BACKEND_UNSUPPORTED);
}
```

## 8.2 Thread-per-Core Model

One reactor, one `$tc` worker, one NIC queue (RSS) and one connection table per physical core; connections never migrate (accept via `SO_REUSEPORT` with `SO_INCOMING_CPU`/eBPF steering, or per-queue DPDK RSS). Cross-core hand-off uses bounded SPSC rings in `$vmem.$tier0_cache`/`$tier2_dram` (`__nete_vmem_ring_map__`). Work-stealing is *disabled* for I/O-bound connection handlers (it would break cache/NIC-queue affinity) and enabled only for CPU-bound stages (parse/extract) through `$tc`. Memory per idle connection target: `< 1 KiB` (slot `64 B` + TLS state via `$tier1_secure_sram` handle, buffers only when active).

---

# 9. SOCKET OPTION CATALOGUE, TCP TUNING & NIC OFFLOADS

## 9.1 Socket Options Surfaced by `NetReactor::set_opt`

| Level / option | Meaning | Default in engine |
| :--- | :--- | :--- |
| `SO_REUSEADDR`, `SO_REUSEPORT` | rebind in `TIME_WAIT`; per-core listeners with kernel load-balancing | both on for listeners |
| `SO_KEEPALIVE`, `TCP_KEEPIDLE`/`KEEPINTVL`/`KEEPCNT` | dead-peer detection | on; `60 s` / `15 s` / `4` |
| `TCP_USER_TIMEOUT` | max time unacked data may linger | `30 s` |
| `TCP_NODELAY` / `TCP_CORK` (`TCP_NOPUSH` on BSD) | disable Nagle / coalesce small writes | `NODELAY` on for request/response, `CORK` around `sendfile` header+body |
| `TCP_QUICKACK` | immediate ACKs | off (delayed-ACK interaction tested) |
| `TCP_FASTOPEN` (server queue len, client `MSG_FASTOPEN`) | TFO RFC 7413 | server `4096`; client only for idempotent first flights |
| `TCP_NOTSENT_LOWAT` | bound unsent bytes in the socket buffer | `128 KiB` (reduces bufferbloat, improves `$rate_limiter` accuracy) |
| `TCP_CONGESTION` | per-socket congestion control (`cubic`, `bbr`, `reno`, ...) | `bbr` for long-haul, `cubic` default |
| `TCP_INFO` / `TCP_CC_INFO` | RTT, cwnd, retrans, delivery rate | feeds `$state_anet_rate_throttled.rtt_ns` |
| `SO_RCVBUF`/`SO_SNDBUF` | buffer sizes (autotuning disabled when set) | autotune on |
| `SO_ZEROCOPY` + `MSG_ZEROCOPY` | zero-copy TX with `MSG_ERRQUEUE` completions | on when payload `>= 10 KiB` (below that copy is faster) |
| `SO_TIMESTAMPING` (`SOF_TIMESTAMPING_RX_HARDWARE`, `TX_SOFTWARE`, ...) | HW/SW timestamps | optional (latency histograms) |
| `SO_BUSY_POLL`, `SO_PREFER_BUSY_POLL` | NAPI busy polling | off unless `latency_mode` |
| `SO_LINGER` | abortive close | off; `RST` only by explicit `abort()` |
| `SO_BINDTODEVICE`, `IP_FREEBIND`, `IP_TRANSPARENT`, `IPV6_V6ONLY` | binding control | per listener |
| `IP_TOS`/`IPV6_TCLASS`, `SO_PRIORITY`, `SO_MARK` | QoS marks (`$p0` -> `AF41`/`EF`, `$p1` -> `AF21`, `$p2` -> `CS1`) | derived from `$tc` class |
| `UDP_SEGMENT` (GSO), `UDP_GRO` | UDP GSO/GRO for QUIC | on |
| `IP_PKTINFO`, `IP_RECVTOS`, `IP_RECVERR` | ancillary data | on for QUIC |

Options that do not exist on a platform are no-ops reported in `backend_info().unsupported_opts`; they never fail a connection.

## 9.2 NIC and Kernel Offload Interaction

| Offload | Engine behaviour |
| :--- | :--- |
| TSO/GSO (TX segmentation), GRO/LRO (RX coalescing) | the parser sees *coalesced* segments (up to `64 KiB`); the raw-packet engine (Scapy-like) disables LRO on capture interfaces to preserve wire framing |
| Checksum offload (`CHECKSUM_PARTIAL`) | engine-crafted frames set the partial-checksum flag when the NIC supports it, otherwise compute with a SIMD one's-complement sum (`~30 GB/s` AVX2) |
| RSS / `ethtool -X` / flow director | per-core queue pinning; RSS key is random per boot, so hash collisions are not attacker-predictable |
| RPS/XPS/RFS | not used with thread-per-core + RSS |
| IOMMU / VFIO | DPDK/AF_XDP DMA slabs are mapped through the IOMMU; a device can only DMA into the slab (page-table commit gate) |
| MTU / PMTUD | default `1500`; jumbo `9000` slab slices `16384 B`; PMTU black-hole detection (`tcp_mtu_probing=1`-equivalent) and QUIC `PMTUD` probes (DPLPMTUD, RFC 8899) |

---

# 10. TLS STACK, kTLS & KEY MATERIAL

| Topic | Specification |
| :--- | :--- |
| Versions / suites | TLS 1.3 (RFC 8446) default; TLS 1.2 behind `allow_tls12`; suites `TLS_AES_128_GCM_SHA256`, `TLS_AES_256_GCM_SHA384`, `TLS_CHACHA20_POLY1305_SHA256`; key exchange `X25519`, `secp256r1`, hybrid `X25519MLKEM768` (post-quantum hybrid) when `std-crypto` provides it; signatures `Ed25519`, `ECDSA-P256`, `RSA-PSS` |
| Handshake flow | ClientHello -> ServerHello/EncryptedExtensions/Certificate/CertificateVerify/Finished -> client Finished: 1 RTT; resumption with PSK; `0-RTT` early data **only** for requests marked idempotent and only with a server-side anti-replay cache (single-use tickets or time-windowed `ClientHello` filter); default off |
| ALPN / SNI / ECH | ALPN `h2`, `http/1.1`, `h3`; SNI always sent unless ECH (Encrypted Client Hello) config is present |
| Session tickets | stored in `$tier1_secure_sram`; lifetime `<= 7 days` (RFC 8446 cap), rotation every `12 h` with two active keys |
| kTLS (`__nete_tls__`) | after the handshake (done in userspace by `std-ssl`), the traffic secrets are installed with `setsockopt(TCP_ULP, "tls")` + `TLS_TX`/`TLS_RX` (`AES-GCM-128/256`, `ChaCha20-Poly1305`; TLS 1.3 TX and RX on current kernels, `>= 5.2` class) so `sendfile`/`io_uring send` encrypt in-kernel or in NIC (TLS offload); the userspace copy of the secrets is zeroized immediately after installation (constant-time zeroization `SYNC-GATE`) |
| Certificate validation | delegated to [`std-ssl-tls-library.md`](../std/crypto/std-ssl-tls-library.md) / PKI libraries: chain building, name matching, revocation (OCSP stapling), pinning; the engine only enforces *deadlines* and never skips verification |
| JA3/JA4 impersonation | `lookup_ja3_rodata_template` returns an immutable ClientHello template (cipher order, extension order, GREASE, ALPS, H2 SETTINGS/priority frames) for a browser profile id; templates are `$rodata`, refreshed by package updates, never built at runtime |
| Key material | all secrets live in `$tier1_secure_sram` (`mlock`ed, excluded from dumps and from debugger reads; see [`debug-engine.md`](debug-engine.md) Section 19.1); `TlsAlert` or connection close triggers constant-time zeroization before the slot is reused |
| Side channels | constant-time record processing (AEAD from the crypto library), no secret-dependent branching in the engine's own code, padding policy for record sizes configurable |
| Renegotiation | TLS 1.2 renegotiation refused (`ERR_NETE_TLS_ALERT` with `no_renegotiation`) |

---

# 11. HTTP/1.1, HTTP/2 & HTTP/3 ENGINES

## 11.1 HTTP/1.1 Parsing Rules (RFC 9110/9112), Strict Mode

`SimdHttpFrameScanner::scan_headers_inplace` is *strict by default* because lenient parsing is the root of request smuggling:

| Rule | Behaviour |
| :--- | :--- |
| Line endings | CRLF only; bare `LF` or bare `CR` is rejected (`ERR_NETE_HTTP_SMUGGLING_REJECTED`) |
| `Content-Length` + `Transfer-Encoding` | both present -> reject (the message is a smuggling vector); `TE` must end with `chunked`; unknown `TE` -> `501`-class |
| Duplicate/invalid `Content-Length` | multiple differing values, signs, whitespace or non-digits -> reject |
| Header syntax | field-name = RFC 9110 `token`; no whitespace before the colon; no `obs-fold` (continuation lines) |
| Request target forms | origin-form, absolute-form, authority-form (`CONNECT`), asterisk-form (`OPTIONS *`) validated per method |
| Limits | request line `8 KiB`, total headers `64 KiB`, header count `128`, chunk-size line `64 B`, trailer size `8 KiB`, URL `8 KiB` -> `ERR_NETE_HEADER_LIMIT_EXCEEDED` |
| Methods | token; `GET`/`HEAD` with body is accepted only when the caller opts in |
| Pipelining | parsed, but responses are strictly ordered; engine does not *emit* pipelined requests by default |
| Chunked | hex size with optional extensions (ignored, capped `1 KiB`), `0\r\n` terminator, trailers parsed as headers with forbidden-name filter |
| `100-continue` / `Upgrade` / `CONNECT` | handled by the connection state machine (`HttpParseStateKind`) |

SIMD technique: one 32-byte AVX2 (`vpcmpeqb` against `\r`, `\n`, `:`) or 16-byte NEON (`vceqq_u8` + `shrn` narrowing) compare produces a bitmask; `tzcnt`/`ctz` iterates delimiters; spans are written as `(offset, len)` pairs, so the scanner copies nothing and allocates nothing.

## 11.2 HTTP/2 (RFC 9113) Engine

| Item | Value / rule |
| :--- | :--- |
| Frame types | `DATA 0x0`, `HEADERS 0x1`, `PRIORITY 0x2` (ignored, deprecated), `RST_STREAM 0x3`, `SETTINGS 0x4`, `PUSH_PROMISE 0x5` (push disabled: `SETTINGS_ENABLE_PUSH=0`), `PING 0x6`, `GOAWAY 0x7`, `WINDOW_UPDATE 0x8`, `CONTINUATION 0x9` |
| SETTINGS (RFC 9113 protocol defaults vs Vetra policy) | RFC 9113 defaults: `HEADER_TABLE_SIZE 4096`, `INITIAL_WINDOW_SIZE 65535`, `MAX_FRAME_SIZE 16384`, `ENABLE_PUSH 1`; `MAX_CONCURRENT_STREAMS` and `MAX_HEADER_LIST_SIZE` have **no protocol default limit** (unlimited until advertised). Vetra advertises its own policy limits: `MAX_CONCURRENT_STREAMS 100`, `MAX_HEADER_LIST_SIZE 64 KiB`, `INITIAL_WINDOW_SIZE` (engine advertises `1 MiB` stream / `16 MiB` connection with auto-tuned `WINDOW_UPDATE`), `MAX_FRAME_SIZE` stays 16384 until raised to `64 KiB` by SETTINGS |
| HPACK (RFC 7541) | static table of 61 entries pinned in `$tier0_cache`; dynamic table `<= SETTINGS_HEADER_TABLE_SIZE` (cap `64 KiB`); Huffman decoded with a SIMD-friendly 8-bit-at-a-time table (`decode_hpack_huffman_simd`); literal `Never-Indexed` honored for `authorization`, `cookie`, `set-cookie` |
| Flow control | per-stream and per-connection windows as signed 31-bit; a `WINDOW_UPDATE` overflow (`> 2^31-1`) is a connection error; the engine never sends `DATA` past the peer window |
| Stream states | idle / open / half-closed (local/remote) / reserved / closed with the exact RFC transition table; frames in the wrong state are `STREAM_CLOSED`/`PROTOCOL_ERROR` |
| DoS controls | *Rapid Reset* (CVE-2023-44487): `RST_STREAM` budget `100` per connection per second and a cap on streams *created and cancelled* in a window -> `GOAWAY(ENHANCE_YOUR_CALM)`; *CONTINUATION flood*: header block size accounted across frames, abort when `> MAX_HEADER_LIST_SIZE`; *HPACK bomb*: decoded header list size accounted; *PING/SETTINGS flood*: ACK queue depth cap `1000`; *zero-length DATA flood*, *empty frames* rate limited -> `ERR_NETE_FRAME_FLOOD` |
| Extended CONNECT / WebSockets over H2 | RFC 8441 supported (`SETTINGS_ENABLE_CONNECT_PROTOCOL`) |
| Priority | RFC 9218 extensible priorities (`priority` header, `urgency` 0..7, `incremental`) mapped to `$tc` classes |

## 11.3 HTTP/3 (RFC 9114) and QPACK (RFC 9204)

Frames: `DATA 0x00`, `HEADERS 0x01`, `CANCEL_PUSH 0x03`, `SETTINGS 0x04`, `PUSH_PROMISE 0x05`, `GOAWAY 0x07`, `MAX_PUSH_ID 0x0d`. Unidirectional streams: control (type `0x00`), push (`0x01`), QPACK encoder (`0x02`), QPACK decoder (`0x03`). QPACK: static table 99 entries, dynamic table with required-insert-count / base accounting; blocked streams `<= SETTINGS_QPACK_BLOCKED_STREAMS` (default `16`); QPACK decoder instructions (Insert Count Increment, Section Acknowledgment, Stream Cancellation) generated on the transport's unidirectional stream. Datagrams (RFC 9297) and WebTransport (RFC 9220-lineage) are optional.

---

# 12. QUIC TRANSPORT (RFC 9000 / 9001 / 9002)

| Topic | Specification |
| :--- | :--- |
| Packet number spaces | Initial, Handshake, Application (1-RTT/0-RTT); each with its own ACK ranges and loss state; packet numbers encoded 1-4 bytes, header protection with the AES/ChaCha mask |
| Datagram sizing | client Initial datagram `>= 1200 B` (padding); max UDP payload default `1252` (IPv6-safe) then DPLPMTUD up to `1452`/`MTU-28` |
| Anti-amplification | before address validation the server sends `<= 3x` received bytes; Retry tokens (AEAD-sealed, `15 s` lifetime) and NEW_TOKEN for return visitors |
| Loss detection (RFC 9002) | `kPacketThreshold = 3`, `kTimeThreshold = 9/8 x max(smoothed_rtt, latest_rtt)`, `kGranularity = 1 ms`; PTO `= smoothed_rtt + max(4 x rttvar, kGranularity) + max_ack_delay` with exponential backoff; initial RTT `333 ms` |
| Congestion control | NewReno (RFC 9002 reference), CUBIC (RFC 9438), BBR (v1/v3); initial window `min(10 x MSS, max(14720, 2 x MSS))`, minimum window `2 x MSS`; persistent congestion `3 x PTO`; pacing at `window / smoothed_rtt x 1.25` with `UDP_SEGMENT` GSO bursts |
| Flow control | connection `MAX_DATA`, stream `MAX_STREAM_DATA`, stream-count `MAX_STREAMS`; limits auto-tuned with receive-rate; blocked frames sent when stalled |
| Connection IDs / migration | `NEW_CONNECTION_ID` pool of 4-8 IDs, rotation per path; path validation (`PATH_CHALLENGE`/`PATH_RESPONSE`) before using a new 4-tuple; `preferred_address` supported |
| Version negotiation | v1 (`0x00000001`) and v2 (`0x6b3343cf`, RFC 9369); Version Negotiation packets never reveal more than the supported list |
| Key update | 1-RTT keys rotated every `2^23` packets or `1 h`; old keys retained `3 x PTO` |
| Stateless reset | token derived by HMAC from the connection ID with a per-boot key |
| Receive path | `recvmmsg` or `IORING_OP_RECVMSG` multishot with `UDP_GRO`; packets handed to per-connection state by connection-ID lookup in `SwissConnPool` (`O(1)`) |
| `$spec_predict` | pre-stage ACK-eliciting sends and decryption contexts for predicted next packets (Section 7.3) |

QUIC protocol violations are connection errors with transport error codes (`PROTOCOL_VIOLATION 0xa`, `FLOW_CONTROL_ERROR 0x3`, `STREAM_LIMIT_ERROR 0x4`, `FRAME_ENCODING_ERROR 0x7`, `CRYPTO_BUFFER_EXCEEDED 0xd`); the engine maps them to `ERR_NETE_QUIC_PROTOCOL_VIOLATION` with the wire code in the payload.

---

# 13. NAME RESOLUTION, PROXIES, WEBSOCKET & RAW PACKETS

## 13.1 DNS (`$std::net` resolver on top of the reactor)

| Item | Rule |
| :--- | :--- |
| Transport | UDP with EDNS0 (advertised size `1232` B, DNS flag day 2020), TCP fallback on `TC=1`, DoT (TLS 853) and DoH (HTTP/2 or HTTP/3 POST/GET `application/dns-message`) |
| Resolution | async stub resolver (no `getaddrinfo` thread pool); parallel A/AAAA; negative caching (RFC 2308, `SOA.minimum`); cache bounded `64 K` entries, TTL clamp `[1 s, 1 d]`, stored in `$tier2_dram` |
| Security | random source port + random 16-bit ID + `0x20` case randomization; DNSSEC validation optional (`AD` bit trusted only from a trusted DoT/DoH upstream) |
| Happy Eyeballs v2 (RFC 8305) | resolution delay `50 ms`, connection attempt delay `250 ms` (range `100 ms-2 s`), alternate address family interleaving |
| SSRF-safe mode | the crawler resolves, **pins the resolved IP**, validates it against the blocklist (Section 15.2), and connects to that IP (defeats DNS rebinding) |

## 13.2 Proxies and Tunnels

`CONNECT` tunneling (HTTP/1.1 and HTTP/2), SOCKS5 (RFC 1928, username/password RFC 1929), SOCKS4a, HTTP proxy authentication (Basic/Digest/Negotiate delegated to libraries), PROXY protocol v1/v2 (inbound for load-balanced servers) and `NO_PROXY` matching; proxy credentials live in `$tier1_secure_sram`.

## 13.3 WebSocket (RFC 6455 / 7692 / 8441)

Handshake `Sec-WebSocket-Key`/`Accept` (SHA-1 + base64), frame opcodes `0x0` continuation, `0x1` text, `0x2` binary, `0x8` close, `0x9` ping, `0xA` pong; client-to-server frames masked with a per-frame random key (SIMD unmasking), UTF-8 validation of text frames streamed (`SIMD` validator), fragment reassembly capped (`max_message_bytes` default `16 MiB`), `permessage-deflate` with bounded window bits and a decompression-ratio cap (`ERR_NETE_DECOMPRESSION_BOMB`), idle ping interval default `30 s`.

## 13.4 Raw Packet Engine (`ZeroCopyPacketRing`)

| Feature | Detail |
| :--- | :--- |
| Capture | AF_PACKET `TPACKET_V3` ring, AF_XDP, or DPDK RX; `pcap`/`pcapng` read/write (`SHB`, `IDB`, `EPB` blocks, nanosecond timestamps) |
| Dissection | header offset table per slot (`slice_l2_l4_offsets`): Ethernet (802.1Q/QinQ), IPv4/IPv6 (extension headers walked with a bound of 8), ARP, ICMP/ICMPv6, TCP (options), UDP, SCTP, GRE, VXLAN/GENEVE |
| BPF | classic BPF and eBPF-subset filter expression (`tcpdump` syntax) compiled to a Tier-2/3 JIT matcher (`compile_bpf_jit_filter`); verified for termination and bounds before execution (`ERR_NETE_BPF_COMPILE_FAILED`) |
| Crafting | builders compute lengths/checksums (IPv4 header, TCP/UDP pseudo-header) with SIMD sums; frames are written directly into TX slab slots |
| TCP stream reassembly | per-flow 4-tuple hash, out-of-order segment map (interval tree bounded `64` segments), overlap policy `first`/`last`/`linux`/`bsd` (selectable to mirror target OS), timeouts, `RST/FIN` handling |
| Privileges | raw sockets / AF_PACKET require `CAP_NET_RAW` (`NetError::PermissionDenied` `E7309` surfaced); engine never requests it implicitly |

---

# 14. CRAWLER DATA PLANE: URL CANONICALIZATION, FRONTIER FILTER & DOM ARENA

## 14.1 URL Canonicalization (input to the dedupe filter)

Canonical form follows RFC 3986 normalization + WHATWG URL parsing: lowercase scheme/host, IDNA 2008 (UTS #46 processing, Punycode) for hosts, remove default ports, resolve `.`/`..` segments, percent-encode normalization (uppercase hex, decode unreserved), sort query parameters only when the profile `sort_query` is on (changes semantics for some sites), drop fragments, strip tracking parameters from a configurable list (`utm_*`, `gclid`, ...), trailing-slash policy configurable. The canonical string (not the raw URL) is hashed with XXH3-128; the low bits select buckets, the next `f` bits form the fingerprint (non-zero).

## 14.2 Cuckoo Filter Mathematics and Trade-off

`CuckooUrlFilter`: `m` buckets of 4 fingerprints; item `x` has fingerprint `fp = F(hash(x))` and two candidate buckets `i1 = H(x) mod m`, `i2 = i1 xor H(fp)` (partial-key cuckoo hashing, so relocation never needs the original key). Lookup compares `fp` against 8 slots (two buckets, one SIMD compare each). Insert: place in a free slot of `i1`/`i2`, else evict a random victim and re-home it (`<= 500` kicks) -> `ERR_NETE_CUCKOO_FULL` when exhausted (caller grows/rehashes the filter into a second generation).

| `fingerprint_bits` f | Max load (b = 4) | Bits/URL (`f / load`) | False-positive upper bound `2b / 2^f` | Memory for `10^7` URLs |
| :--- | :--- | :--- | :--- | :--- |
| 8 | ~95% | 8.4 | 3.1% | 10.5 MB |
| 10 | ~95% | 10.5 | 0.78% | 13.2 MB |
| 12 (default) | ~95% | 12.6 | 0.20% | 15.8 MB |
| 16 | ~95% | 16.8 | 0.012% | 21 MB |

A false positive means *a new URL is wrongly treated as already seen* (one page skipped); a false negative cannot occur for items still in the filter. Deletions (`remove`) are supported for items known to be present. For exact dedupe the frontier spills `(hash128, state)` records to `$tier4_zram`/`$tier5_storage` (Section 4, `ZramFrontierSpillover`) and consults them only on filter hits when `exact_check: true`.

## 14.3 `FlatDomNodeArena` Parsing Conformance and Limits

`parse_html_linear` implements the WHATWG HTML tokenizer (~80 states) and tree construction (23 insertion modes) in a single pass with the SoA node layout of Section 3; error recovery follows the spec (misnested tags, implied end tags, foster parenting, adoption agency algorithm bounded to 8 outer / 3 inner iterations per the spec). Hard limits against hostile pages: nesting depth `512`, nodes per document `4 M` (`96 MB` at 24 B/node), attribute count per element `1024`, text bytes per document `256 MiB`; exceeding returns `ERR_NETE_DOM_LIMIT_EXCEEDED` and the arena is reset in `O(1)`. Character encoding sniffing: BOM -> `Content-Type` charset -> `<meta charset>` prescan (first `1024` bytes) -> `chardetng`-style statistical detector; decoded into UTF-8 slices.

| Query facility | Support |
| :--- | :--- |
| CSS selectors (Level 4 subset) | type, class, id, attribute operators (`=`, `~=`, `|=`, `^=`, `$=`, `*=`, `i`), combinators (` `, `>`, `+`, `~`), `:first-child`, `:last-child`, `:nth-child(an+b)`, `:nth-of-type`, `:not()`, `:is()`, `:has()` (bounded), `:empty`, `:root`; compiled to a bitmask DFA over interned tag/attribute ids |
| XPath | XPath 1.0 location paths with predicates, axes `child`, `descendant(-or-self)`, `parent`, `ancestor(-or-self)`, `following-sibling`, `preceding-sibling`, `attribute`, `self`; functions `text()`, `contains()`, `starts-with()`, `normalize-space()`, `position()`, `last()`, `count()`; XPath 2+ not provided |
| Text extraction | `extract_main_text_density`: link-density and text-density scoring per block (Trafilatura/readability family) with boilerplate removal; `O(N)` time, `O(1)` extra space beyond the arena |
| Serialization | WHATWG fragment serialization; `outerHTML`/`innerHTML` equivalents |

`FlatDomNodeArena` handles `HTML` and XML-in-HTML (`SVG`/`MathML` foreign content); standalone XML documents are parsed by `$std::file` XML (`std-file-xml-html-library.md`), not by this arena.

## 14.4 Politeness, `robots.txt` & Scheduling

Per-host token buckets (default `1 req/s`, burst `2`, adjustable by `Crawl-delay`), `robots.txt` (RFC 9309: longest-match `Allow/Disallow`, `*` and `$` wildcards, `Sitemap`, 24 h cache, `4xx` = allow all, `5xx` = disallow all for `<= 30` days) evaluated *before* the request; global concurrency governed by the `$rate_limiter` and the host-OS giveaway rule (Section 7.5). Frontier ordering is a priority queue keyed `(depth, host-politeness-ready-time, score)` held in `$tier2_dram`; cold buckets spill as in Section 14.2.

---

# 15. SECURITY LIMITS, SSRF PROTECTION & DoS CONTROLS

## 15.1 Default Resource Limits (all configurable in `NetEngineConfig` extensions)

| Resource | Default | Violation |
| :--- | :--- | :--- |
| Connections per reactor core | `1 M` (memory-bound, `< 1 KiB` idle) | accept backoff + `$rate_limiter`; `ERR_NETE_SLAB_EXHAUSTED` only when slabs run out |
| Idle connection timeout | `60 s` (HTTP/1.1 keep-alive `5 s` server-side), TLS handshake `10 s`, header read `10 s`, body read inactivity `30 s` | close, `ERR_NETE_STREAM_IDLE_TIMEOUT` (slowloris) |
| Minimum request throughput | `1 KiB/s` after the first `5 s` | close |
| HTTP/1.1 request line / headers / count | `8 KiB` / `64 KiB` / `128` | `ERR_NETE_HEADER_LIMIT_EXCEEDED` |
| HTTP/2 concurrent streams / header list / RST budget | `100` / `64 KiB` / `100 per s` | `GOAWAY` + `ERR_NETE_FRAME_FLOOD` |
| QUIC handshakes in flight / Retry threshold | `4096` / enable Retry when `> 1024` half-open | stateless Retry |
| Decompressed size / ratio (gzip, deflate, br, zstd, `permessage-deflate`) | `64 MiB` / `100:1` | `ERR_NETE_DECOMPRESSION_BOMB` |
| DOM limits | Section 14.3 | `ERR_NETE_DOM_LIMIT_EXCEEDED` |
| Redirects (client) | `10`, loop detection by canonical URL set | `ERR_NETE_SSRF_BLOCKED` when a hop violates policy |
| Response body (client) | `256 MiB` streamed, no buffering requirement | caller error |

## 15.2 SSRF and Address-Policy Blocklist (crawler/client)

After DNS resolution (and on **every redirect hop**) the destination IP must not fall in: loopback `127.0.0.0/8`, `::1`; private `10/8`, `172.16/12`, `192.168/16`; link-local `169.254/16` (includes cloud metadata `169.254.169.254`), `fe80::/10`; CGNAT `100.64/10`; ULA `fc00::/7`; multicast `224/4`, `ff00::/8`; unspecified `0.0.0.0/8`, `::`; documentation/test nets; IPv4-mapped IPv6 forms of the above; and the host's own interface addresses. Violation -> `ERR_NETE_SSRF_BLOCKED` (never connects). The policy is a deny-list by default; server-side use inside a trusted network can supply an allow-list. The connection is made to the **pinned resolved address** with the original hostname as SNI/`Host`.

## 15.3 Attack Catalogue and Mitigations

| Attack | Layer | Mitigation |
| :--- | :--- | :--- |
| SYN flood | TCP | SYN cookies (kernel) / DPDK stack SYN cookie, backlog sizing, `TCP_FASTOPEN` cookie keys rotated |
| Slowloris / slow POST (R-U-Dead-Yet) | HTTP/1.1 | per-phase deadlines and minimum throughput (Section 15.1), timing-wheel timers (`O(1)`), no thread per connection |
| Request smuggling / desync | HTTP/1.1, H2->H1 downgrade | strict parser (Section 11.1); no H2->H1 downgrade of ambiguous framing; reject pseudo-header/`:authority` mismatches |
| HTTP/2 Rapid Reset, CONTINUATION flood, HPACK bomb, SETTINGS/PING flood | HTTP/2 | Section 11.2 budgets |
| QUIC amplification, version-negotiation/Retry abuse, stateless reset loops | QUIC | 3x limit, Retry tokens, reset rate limiting (Section 12) |
| TLS renegotiation / CBC padding oracles / downgrade | TLS | TLS 1.3 default, `TLS_FALLBACK_SCSV`, no renegotiation, AEAD-only |
| Decompression / zip bomb | content | ratio and absolute caps with streaming decode |
| ReDoS in header/URL/CSS handling | parsing | linear-time automata only (`regex-parser-engine.md` D-FSA); no backtracking engine on network input |
| DNS poisoning / rebinding | resolver | port + ID + `0x20` randomization, IP pinning, optional DNSSEC/DoT |
| Host-header and cache poisoning | HTTP semantics | host validation vs SNI/authority; caches key on normalized authority |
| Resource starvation of the host | system | host-OS giveaway (Section 7.5), per-reactor `$rate_limiter`, connection caps |
| Side channels on keys | TLS/SSH | constant-time AEAD, secrets only in `$tier1_secure_sram`, zeroization gate |

---

# 16. OBSERVABILITY, METRICS & TESTABILITY

| Facility | Specification |
| :--- | :--- |
| Counters (per core, cache-line padded, merged on read) | `accepts`, `conn_active`, `bytes_rx/tx`, `pkts_rx/tx`, `cq_batches`, `sq_submits`, `syscalls` (must stay `~0` under SQPOLL), `slab_in_use`, `timer_active`, `tls_handshakes`, `tls_resumes`, `h2_streams_open`, `h2_rst_budget_used`, `quic_loss_events`, `cuckoo_load_factor`, `dom_nodes_peak`, `spec_hits/misses`, `near_miss_reused_bytes` |
| Latency histograms | HDR-style log-linear (3 significant digits) for accept->first-byte, request parse, TLS handshake, DNS, connect, end-to-end; p50/p99/p99.9/max; recorded with `rdtsc`/`CNTVCT_EL0` and converted lazily |
| Tracing | structured events (`connection_id`, `stream_id`, `phase`) to a lock-free ring; export OTLP/Chrome-trace by [`std-devtools-library.md`](../std/devtools/std-devtools-library.md); sampled `1:1024` by default, always-on for errors |
| Packet capture of the engine's own traffic | `$ttd`-compatible ring capture with key-log export (`SSLKEYLOGFILE` format) **only** when `allow_keylog: true` (never in `$release`) |
| Debugger integration | the debug engine reads these rings without stopping the reactor (see [`debug-engine.md`](debug-engine.md) Sections 7 and 16); redaction rules apply to `$tier1_secure_sram` |
| Deterministic simulation | loopback virtual NIC + virtual clock (`$sim` clock injected into the timing wheel) allows replaying packet loss, reordering, duplication, MTU fragmentation deterministically in `$test` |
| Health | `NetReactor::health()` returns ring occupancies, last NIC fault, backend info; exported as `$intr_cycle` snapshots |

```vetra
$test: "h2_rapid_reset_is_contained" {
    $var: SimNet net <- SimNet::new(seed: 7);                       # virtual NIC + virtual clock
    $var: NetReactor srv <- await NetReactor::boot_with(ReactorBackendKind::EpollEdgeTriggered, NetEngineConfig::test_default())?;
    $var: u64 conn <- await net.h2_connect(&mut srv)?;
    for ($var: u32 i in 0..10000) { net.h2_open_and_reset_stream(conn, i * 2 + 1); }   # classic Rapid Reset
    net.advance(Duration::ms(1000));
    assert_true(srv.metrics().h2_goaway_enhance_your_calm >= 1);    # GOAWAY(ENHANCE_YOUR_CALM) sent
    assert_true(srv.metrics().conn_active == 0);
}
```

---

# 17. ENGINE API: `NetReactor` FACADE, BACKENDS & SUPPORT TYPES

## 17.1 Relationship of Names

| Name | Role |
| :--- | :--- |
| `NetReactor` | the single user-facing facade (what `$std::net` calls); owns the backend, per-core rings and the slab |
| `IoUringWaitFreeReactor` | the `IoUringSqpoll` *backend implementation* (Section 3); `epoll`, `kqueue`, IOCP, DPDK, AF_XDP, RDMA have sibling implementations behind the same facade |
| `NetStream`, `Listener`, `MbufSlice` | ownership-carrying handles (`$own`): a `NetStream` owns the connection slot and fd; an `MbufSlice` owns a slice of the slab and returns it on `$drop` |
| `NetEngineConfig` | boot parameters (Section 3) plus the Phase-0 `__nete_*__` values |

## 17.2 `NetReactor`

```vetra
$cls: "NetReactor" {
    $static $mtd:"boot_with"(ReactorBackendKind kind, NetEngineConfig cfg) -> $handle[Result[NetReactor, NetEngineError]];
    $mtd:"backend_info"(&self) -> BackendInfo;                                                         # COMPUTE
    $mtd:"listen"(&mut self, SocketAddr addr, u32 backlog) -> Result[$own Listener, NetEngineError];  # COMPUTE; registration async inside
    $async $mtd:"accept"(&mut self, &mut Listener l) -> Result[$own NetStream, NetEngineError];
    $async $mtd:"connect_and_register"(&mut self, SocketAddr peer) -> Result[$own NetStream, NetEngineError];
    $async $mtd:"recv_zc"(&mut self, &mut NetStream s, usize max_bytes) -> Result[$own MbufSlice, NetEngineError];
    $async $mtd:"send_zc"(&mut self, &mut NetStream s, $own MbufSlice data) -> Result[usize, NetEngineError];
    $async $mtd:"shutdown_write"(&mut self, &mut NetStream s) -> Result[$void, NetEngineError];
    $async $mtd:"close"(&mut self, $own NetStream s) -> Result[$void, NetEngineError];
    $mtd:"set_opt"(&mut self, &mut NetStream s, SockOpt opt) -> Result[$void, NetEngineError];        # no-op on unsupported options
    $mtd:"metrics"(&self) -> NetMetrics;                                                               # wait-free snapshot
    $mtd:"health"(&self) -> NetHealth;
    $async $mtd:"shutdown"(&mut self) -> Result[$void, NetEngineError];                                # drains in-flight I/O, releases DMA rings
}

$struct: BackendInfo { ReactorBackendKind kind; u64 capability_mask; $list[str] unsupported_opts; bool zero_copy_tx; bool zero_copy_rx; u32 cores; }
```

## 17.3 Timer, Pool, Scanner Contracts

| Symbol | Contract | Complexity | Thread-safety |
| :--- | :--- | :--- | :--- |
| `HierarchicalTimingWheel::schedule(delay_ms, id)` | returns a handle; fires within `[delay, delay + resolution(level)]` (level chosen by delay: `< 4.096 s` -> L0 1 ms, `< 6.8 min` -> L1 100 ms, `< 11.4 h` -> L2 10 s, else L3 1 min; delays above the span are clamped, `ERR_NETE_TIMER_OVERFLOW` for `> 2.8 d`) | `O(1)` | single-owner per core |
| `HierarchicalTimingWheel::cancel(h)` | intrusive unlink, idempotent | `O(1)` | single-owner |
| `HierarchicalTimingWheel::advance_ticks(now, out)` | cascades one slot of the next level per full rotation of the previous; expired ids appended to `out` | `O(1)` amortized per timer | single-owner |
| `SwissConnPool::acquire_slot(hash)` | 16-byte control-group probe (7-bit tag `H2`), load factor `7/8`, tombstone-free deletion via `EMPTY`/`DELETED` encoding | `O(1)` expected | single-owner per core; cross-core use through hand-off rings |
| `SimdHttpFrameScanner::scan_headers_inplace` | zero-copy `(offset,len)` spans | `O(N/W)` | stateless/reentrant |
| `FlatDomNodeArena::parse_html_linear` | single pass, bump allocation | `O(N)` | single-owner; `reset_reuse` is `O(1)` |
| `CuckooUrlFilter::test_and_insert_xxh3` | expected `O(1)`, kick bound 500 | `O(1)` | internally sharded (`2^k` shards by high hash bits) with per-shard seqlock for lock-free reads, one writer per shard |

---

# 18. `NetEngineError`, FAILURE MODES & EXECUTION-CLASS SUMMARY

## 18.1 Error Enum

```vetra
@error_band("E9800..E9849")
$enum: NetEngineError : u16 {
    ERR_NETE_SLAB_EXHAUSTED,             # E9800 mbuf slab out of slices: backpressure via $rate_limiter then Ring-0 __pipeline__
    ERR_NETE_TLS_ALERT,                  # E9801 payload: alert description; key slot zeroized before return
    ERR_NETE_NIC_LINK_DOWN,              # E9802 PCIe/link drop or DMA fault: triggers the catastrophic NIC fault state
    ERR_NETE_PARTIAL_WRITE,              # E9803 internal: the remaining MbufSlice cursor was re-queued; surfaced only when re-queue is disabled
    ERR_NETE_RING_FULL,                  # E9804 SQ/TX ring full and the waitlist is saturated
    ERR_NETE_BACKEND_UNSUPPORTED,        # E9805 backend/capability not available on this kernel/NIC/platform
    ERR_NETE_REGISTER_FAILED,            # E9806 buffer/file/queue registration failed
    ERR_NETE_HUGEPAGE_UNAVAILABLE,       # E9807 2 MiB / 1 GiB pages could not be reserved
    ERR_NETE_HTTP_SMUGGLING_REJECTED,    # E9808 ambiguous or malformed HTTP/1 framing
    ERR_NETE_HEADER_LIMIT_EXCEEDED,      # E9809 request line/header size or count above limit
    ERR_NETE_HPACK_DECODE_FAILED,        # E9810 invalid HPACK/QPACK block (connection error COMPRESSION_ERROR)
    ERR_NETE_FRAME_FLOOD,                # E9811 H2/QUIC frame-rate budget exceeded (Rapid Reset, PING/SETTINGS flood)
    ERR_NETE_QUIC_PROTOCOL_VIOLATION,    # E9812 payload: QUIC transport error code
    ERR_NETE_CUCKOO_FULL,                # E9813 frontier filter needs a new generation
    ERR_NETE_TIMER_OVERFLOW,             # E9814 timer beyond the 2.8-day span
    ERR_NETE_DOM_LIMIT_EXCEEDED,         # E9815 depth/node/attribute/text cap
    ERR_NETE_DMA_ATTACH_FAILED,          # E9816 attach_dma_rx_ring / IOMMU mapping failure
    ERR_NETE_BPF_COMPILE_FAILED,         # E9817 filter does not verify or compile
    ERR_NETE_SSRF_BLOCKED,               # E9818 destination address policy violation
    ERR_NETE_DECOMPRESSION_BOMB,         # E9819 ratio or absolute cap exceeded
    ERR_NETE_STREAM_IDLE_TIMEOUT         # E9820 slowloris / stalled peer / handshake deadline
}
```

> **PENDING CONVENTION (R2-B5-06)**: the slot `E9800..E9849` (ENGSEC block; neighbours: `E9740..E9769` `DistError`, `E9860..E9879` `SecurityEngineError`) must be added to the enum-slot table of `error-handling-and-diagnostics.md` Section 8.12 by the registry post-pass.

`NetEngineError` wraps, never replaces, standard errors: when a condition has a registry meaning in `NetError` (`E7300..E7329`), the std error is returned unchanged by std-level APIs; the engine uses `NetEngineError` only for engine-specific conditions and carries the OS `errno`/NIC status in the payload. Standard layers translate: `ERR_NETE_STREAM_IDLE_TIMEOUT` -> `NetError::TimedOut` (`E7303`), `ERR_NETE_TLS_ALERT` -> `SslErrorKind` (`E7120..E7139`), `ERR_NETE_SSRF_BLOCKED` -> `HttpClientError` (`E7230..E7259`).

## 18.2 Failure Mode Table

| Condition | Required behaviour |
| :--- | :--- |
| `NetError::ConnectionReset` (`ECONNRESET`, `E7301`) | Closes the stream cleanly, reclaims in-flight RX/TX mbufs to `__nete_slab__`, never leaks HugePages; pending `$handle`s complete with `Err` |
| `ERR_NETE_PARTIAL_WRITE` | Automatically re-queues the remaining `MbufSlice` cursor into the SQPOLL/TX ring without any caller copy; caller only sees `Ok(n)` with the final count |
| `ERR_NETE_SLAB_EXHAUSTED` | Applies backpressure via `$rate_limiter`, routes excess to the Ring-0 `__pipeline__` PB-FCFE waitlist, yields to host OS daemons; accept pauses until slices free |
| `ERR_NETE_TLS_ALERT` | Zeroizes the ephemeral key slot in `$tier1_secure_sram` immediately (`SYNC-GATE`) and returns `Err(ERR_NETE_TLS_ALERT)`; the connection slot is quarantined for one tick before reuse |
| `ERR_NETE_NIC_LINK_DOWN` | Transitions `AsyncNetworkEngineFSM` to `$state_anet_catastrophic_nic_fault` -> `$state_anet_sync_recovery` |
| `ERR_NETE_RING_FULL` | Submission returns pending; the caller's `$handle` completes when a slot frees; never spins |
| Peer half-close (`FIN`) | `recv_zc` returns `Ok(empty)` (`len == 0`), send side remains valid until `shutdown_write`/`close` |
| `EMFILE`/`ENFILE` | `accept` backoff `10 ms`..`1 s`, metric `accept_emfile`, listener stays armed |
| Late completion for a recycled slot | dropped by generation check (Section 8.1) |

## 18.3 Execution-Class Summary

| Class | Operations |
| :--- | :--- |
| `SYNC-GATE` (minimal) | NIC/completion top half + `__pipeline__` slot commit; DMA slab page-table/IOMMU commit; capability/ECC trap (NIC freeze); constant-time key zeroization; strict durability fence on crawl-state spill |
| `ASYNC` | all `NetReactor` methods that can wait (`accept`, `connect_and_register`, `recv_zc`, `send_zc`, `close`, `shutdown`, `boot_with`), TLS/QUIC handshakes, DNS, HTTP parsing, timers firing, crawl scheduling |
| `COMPUTE` | `listen` (descriptor creation; registration is async), `backend_info`, `metrics`, SIMD scanning/parsing calls, timing-wheel schedule/cancel/advance, pool lookups |

---

# 19. REFERENCE SUPPLEMENT: API CONTRACTS, PROTOCOL PARITY, FAILURE MODES & BENCHMARK GUIDANCE

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 19.1 Cross-Language Network Engine Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Go | Vetra (`NetEngine`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Async I/O reactor | `epoll` / `io_uring` (`liburing`) / `kqueue` | `Boost.Asio` / `libuv` / `libevent` | `asyncio` selector / `uvloop` | `tokio` / `mio` / `glommio` / `monoio` | NIO `Selector` / Netty / Loom | `netpoll` (epoll) | `__nete_io__` (`io_uring` SQPOLL / DPDK PMD / IOCP / `kqueue`) |
| Zero-copy buffers | `splice` / `MSG_ZEROCOPY` / `sendfile` | `asio::const_buffer` | `memoryview` / `sendfile` | `bytes::Bytes` / `IoSlice` | `ByteBuffer.allocateDirect`, `FileChannel.transferTo` | `io.Copy` -> `sendfile` | 2MB HugePage `$vmem.$tier2_dram` mbuf slab (`__nete_slab__`), `send_zc` |
| TLS offload | OpenSSL / kTLS `setsockopt` | OpenSSL / BoringSSL | `ssl.SSLContext` | `rustls` / `openssl` / `ktls` | `SSLEngine` / JSSE | `crypto/tls` | `__nete_tls__` kTLS AES-NI + `$tier1_secure_sram` session vault |
| HTTP/2 & HTTP/3 | `nghttp2` / `ngtcp2` | `nghttp2`, `mvfst`, `msquic` | `h2` / `aioquic` | `h2` / `quinn` / `h3` | `java.net.http` / Netty / Jetty | `net/http` / `quic-go` | `__nete_h2__` `$tier0_cache`-pinned HPACK/QPACK + QUIC |
| JIT packet/protocol parse | eBPF / XDP | handcrafted SIMD (`simdjson`-style) | `scapy` (interpreted) | `nom` / `etherparse` | Netty codecs | `gopacket` | `__nete_jit__` Tier-2/3 JIT HTTP, CSS DFA & Scapy BPF dissector |
| Rate limiting / backpressure | `tc` / token bucket | custom | `asyncio.Semaphore` | `tower::limit` | Netty `ChannelWritability` | `x/time/rate` | Autonomous `$rate_limiter` + Ring-0 `__pipeline__` PB-FCFE |
| Timer facility | `timerfd` / timing wheels | `asio::steady_timer` | `loop.call_later` (heap) | `tokio::time` (hierarchical wheel) | `ScheduledThreadPoolExecutor` / Netty `HashedWheelTimer` | runtime timers (heap) | `HierarchicalTimingWheel` (`O(1)`) |
| Connection pool | libcurl multi handle | `Poco::Net` pools | `urllib3.PoolManager` | `hyper-util` pool / `deadpool` | OkHttp `ConnectionPool` | `http.Transport` | `SwissConnPool` |
| DNS | `getaddrinfo` / c-ares | `asio::ip::resolver` | `socket.getaddrinfo` (threadpool) | `hickory-dns` | `InetAddress` | pure-Go resolver | async stub resolver with Happy Eyeballs v2 (Section 13.1) |
| Raw packets | `libpcap`, `AF_PACKET`, DPDK | same | `scapy` | `pnet`, `pcap` | `pcap4j` | `gopacket` | `ZeroCopyPacketRing` |
| HTML parse / query | `libxml2`, `lexbor`, `gumbo` | `lexbor`, `Gumbo` | `lxml`, `BeautifulSoup`, `selectolax` | `scraper`, `html5ever` | `jsoup` | `goquery` | `FlatDomNodeArena` |
| Crawl dedupe | Bloom filters | `folly::BloomFilter` | `set` / `pybloom` | `cuckoofilter` crate | Guava `BloomFilter` | `bits-and-blooms` | `CuckooUrlFilter` (supports deletion, bounded FP) |
| GIL / global interpreter lock | n/a | n/a | yes (asyncio runs on one thread) | n/a | n/a | n/a | Not provided: thread-per-core reactors, no global lock |

## 19.2 Public Symbol Contracts

| Symbol | Signature | Complexity | Class | Thread-safety | Memory ownership |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `net_reactor_init` | `$fn:"net_reactor_init"(NetEngineConfig cfg) -> $handle[Result[$own NetReactor, NetEngineError]]` | `O(rings)` | `ASYNC` | single-owner per core; thread-per-core SPSC | allocates mbuf slab in `$vmem.$tier2_dram`; freed on `$drop` |
| `net_listen` | `$fn:"net_listen"($mut_ref NetReactor r, SocketAddr addr, u32 backlog) -> Result[$own Listener, NetEngineError]` | `O(1)` | `COMPUTE` | thread-local reactor affinity | borrows reactor epoch; `Listener` owns the kernel/DPDK port |
| `net_accept` | `$async $fn:"net_accept"($mut_ref Listener l) -> Result[$own NetStream, NetEngineError]` | `O(1)` | `ASYNC` | wait-free SQE/CQE ring pop | transfers `$own NetStream` to the caller coroutine |
| `net_connect` | `$async $fn:"net_connect"($mut_ref NetReactor r, SocketAddr peer) -> Result[$own NetStream, NetEngineError]` | `O(1)` + handshake RTTs | `ASYNC` | exclusive reactor access | allocates the connection slot (`64 B`) |
| `net_recv_zc` | `$async $fn:"net_recv_zc"($mut_ref NetStream s, usize max_bytes) -> Result[$own MbufSlice, NetEngineError]` | `O(1)` | `ASYNC` | exclusive `$mut_ref` borrow on the stream | zero-copy slice into `__nete_slab__`; returns to slab on `$drop` |
| `net_send_zc` | `$async $fn:"net_send_zc"($mut_ref NetStream s, $own MbufSlice data) -> Result[usize, NetEngineError]` | `O(1)` | `ASYNC` | exclusive `$mut_ref` borrow | moves `$own MbufSlice` into the NIC TX ring; reclaimed on TX completion (notif CQE) |
| `net_shutdown_write` | `$async $fn:"net_shutdown_write"($mut_ref NetStream s) -> Result[$void, NetEngineError]` | `O(1)` | `ASYNC` | exclusive borrow | none |
| `net_parse_http` | `$fn:"net_parse_http"($ref MbufSlice raw) -> Result[HttpFrameView, NetEngineError]` | `O(n)` SIMD | `COMPUTE` | pure, stateless | zero-copy `HttpFrameView` borrowing `raw`'s lifetime |

## 19.3 Edge Cases

1. **Zero-byte `net_send_zc`**: returns `Ok(0)` immediately without submitting a descriptor to the NIC/SQE ring.
2. **Half-closed TCP (`FIN` received)**: `net_recv_zc` returns `Ok(empty_slice)` (`len == 0`) while `net_send_zc` remains valid until `net_shutdown_write` or `$drop`.
3. **Out-of-order QUIC / TCP segments**: pre-staged `$spec_predict` mbufs remain in `$tier0_cache` (`$state_anet_near_miss_reused`) and are consumed directly on reassembly.
4. **Slowloris / stalled peer**: per-stream idle timer triggers eviction (`ERR_NETE_STREAM_IDLE_TIMEOUT`) without blocking other connections on the same reactor core.
5. **`MbufSlice` outliving its stream**: the slice owns its slab slice, so it stays valid; the slab refuses to reuse the slice until it is dropped (no dangling reads).
6. **Fork/exec**: reactors are not inherited (rings are `MADV_DONTFORK`, fds `CLOEXEC`); a child must `boot_with` anew.
7. **IPv6 dual-stack**: `IPV6_V6ONLY=0` listeners accept both families; blocklists compare IPv4-mapped addresses as IPv4.
8. **Clock jumps**: timers use the monotonic clock only; wall-clock changes never fire or delay timers.
9. **Backend downgrade at runtime** (e.g. `io_uring` disabled by a sysctl after boot): existing rings keep working; new reactors use the next backend; `backend_info()` reports the active one.
10. **HTTP/2 stream reset with data in flight**: slab slices of the cancelled stream are returned only after TX completion notifs arrive (zero-copy safety).
11. **Huge responses**: `sendfile`-class transmit uses `splice`/`SEND_ZC` with page-pinned files; kTLS required for in-kernel encryption, otherwise userspace AEAD into slab slices.
12. **PMTU black holes**: TCP falls back to MSS clamping after `3` retransmitted full-size segments; QUIC probes down to `1200 B`.

## 19.4 Pure-Vetra Worked Examples

```vetra
# Zero-copy echo with an explicit state machine (Form G) and ownership transfer.
$struct: $state_echo_ready     { u64 conn_id; }
$struct: $state_echo_streaming { u64 conn_id; u64 bytes_echoed; }
$struct: $state_echo_closed    { u64 conn_id; u32 close_reason; }

$stmac: ($name <- "zc_echo_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_echo_ready;
    $transition: ($from <- &$state_echo_ready, $to <- &$state_echo_streaming, $guard <- (rx_bytes > 0)) {
        $current_state <- &$state_echo_streaming;
    }
    $transition: ($from <- &$state_echo_streaming, $to <- &$state_echo_closed, $guard <- (eof == true)) {
        $current_state <- &$state_echo_closed;
    }
}

$async $fn:"handle_echo_stream"($own NetStream stream) -> Result[u64, NetEngineError] {
    u64 total = 0;
    while (true) {
        $own MbufSlice frame <- await net_recv_zc(&mut stream, 65536)?;
        if (frame.len() == 0) {
            break;
        }
        total += frame.len();
        await net_send_zc(&mut stream, $move(frame))?;
    }
    $ret Result::Ok(total);
}
```

```vetra
# HTTP/2 server accept loop: one routine per core, each connection a micro-routine; backpressure is automatic.
$async $fn:"serve_h2"(&mut NetReactor reactor, SocketAddr addr) -> Result[$void, NetEngineError] {
    $var: $own Listener l <- reactor.listen(addr, 4096)?;
    while (true) {
        $own NetStream s <- await reactor.accept(&mut l)?;
        ~> $micro_routine:"h2_conn"($move(s));              # spawn: never blocks the accept loop
    }
    $ret Result::Ok(());
}

$micro_routine:"h2_conn"($own NetStream s) {
    $var: SimdHttpFrameScanner scanner <- SimdHttpFrameScanner::new(32u32);
    $var: $list[(HttpSliceSpan, HttpSliceSpan)] headers <- $list::with_capacity(128);
    $own MbufSlice chunk <- await net_recv_zc(&mut s, 16384)?;
    $var: Result[u32, NetEngineError] n <- scanner.scan_headers_inplace(chunk.as_buf(), &mut headers);
    if (n.is_err()) { log("rejected: ", n.err().unwrap().error_id()); $ret; }     # smuggling/limit errors close the connection
    # ... route request, build response in a slab slice, await net_send_zc ...
}
```

```vetra
$test: "cuckoo_false_positive_rate_within_bound" {
    $var: CuckooUrlFilter f <- CuckooUrlFilter::with_capacity(1_000_000u64, 12u8);
    for ($var: u64 i in 0..950_000) { assert_true(f.test_and_insert_xxh3(f"https://example.org/p/{i}")); }
    $var: u64 fp <- 0;
    for ($var: u64 j in 1_000_000..1_500_000) { if (!f.test_and_insert_xxh3(f"https://example.org/p/{j}")) { fp += 1; } }
    assert_true((fp as f64) / 500_000.0 < 0.0020 * 1.5);          # <= 2b/2^f with a 1.5x statistical margin
}

$bench: "swar_header_scan_8kb"(iterations: 1_000_000, warmup: 10_000) {
    $measure: ["ns_per_call", "gb_per_s", "branch_misses"];
    scanner.scan_headers_inplace(&REQ_8K, &mut spans);
}
```

## 19.5 Performance, Platform & Test Guidance

- **Performance notes**: pin one `NetReactor` per physical core (`SO_REUSEPORT` / RSS queue 1:1); enable `__nete_io__` `SQPOLL` for sub-microsecond syscall-free bursts; keep `__nete_dom__` 24-byte SoA arenas cache-line aligned; targets on a modern x86-64 core: `>= 1.5 M` small HTTP/1.1 req/s with `io_uring` + kTLS off, `~0.5 M` req/s with TLS 1.3 (AES-NI), SIMD header scan `>= 10 GB/s` (AVX2), timer schedule/cancel `< 30 ns`, Swiss pool lookup `< 25 ns`, Cuckoo test-and-insert `< 60 ns`, DOM parse `>= 300 MB/s`.
- **Platform notes**: Linux uses `io_uring` `SQPOLL` + `IORING_REGISTER_BUFFERS` or DPDK PMD; Windows uses Registered I/O (RIO) / IOCP; macOS/BSD use `kqueue` `EVFILT_READ`/`EVFILT_WRITE` with userspace TLS fallback; ARM64 uses NEON `vceqq_u8` scanners and `PMULL`-accelerated GCM; Apple Silicon has no kTLS (userspace AEAD).
- **Test & benchmark guidance**: test under packet loss, reordering, duplication and MTU fragmentation using loopback virtual NICs and the deterministic simulation clock (Section 16); conformance suites: `h2spec` (RFC 9113/7541), `quic-interop-runner`, `Autobahn|Testsuite` (WebSocket), `html5lib-tests` (tokenizer/tree construction), `web-platform-tests` URL cases; benchmark p50/p99/p99.9 tail latency and Mpps with `$bench` (`$measure: ["p99_ns", "mpps", "llc_misses"]`); fuzz HTTP/HPACK/QPACK/QUIC/DNS/WebSocket/BPF parsers with `$fuzz`; sanitizer runs under `$asan`/`$ubsan` for the DMA slab allocator.

## 19.6 Migration Table: C / C++ / Java / Python / Rust -> Vetra

| Source idiom | Equivalent in Vetra |
| :--- | :--- |
| C `epoll_wait` loop with `accept4`/`read`/`write` | `NetReactor` + `await reactor.accept` / `recv_zc` / `send_zc` (no explicit loop over fds) |
| C `liburing` `io_uring_prep_recv_multishot` + provided buffer ring | `recv_zc` on an `IoUringSqpoll` reactor (multishot + buffer ring are internal) |
| C/C++ `setsockopt(TCP_NODELAY, ...)` | `set_opt(SockOpt::TcpNoDelay(true))` |
| C `sendfile` / `splice` | `send_zc` with a file-backed `MbufSlice` (page-pinned) |
| C++ `boost::asio::io_context::run` | one `NetReactor` per core; `$tc` runs the routines |
| C++ `boost::beast::http::parser` | `SimdHttpFrameScanner` (spans, no allocation) |
| Java `Selector.select()` / Netty `EventLoop` | `NetReactor` per core, `~> $micro_routine` per connection |
| Java `HashedWheelTimer` | `HierarchicalTimingWheel` |
| Python `asyncio.start_server` / `aiohttp` | `$async $fn` + `NetReactor::listen/accept` (see `$std::net` for the high-level wrapper) |
| Python `requests.Session` / `httpx.AsyncClient` | `$std::http` clients over `SwissConnPool` |
| Python `scapy.sniff` | `ZeroCopyPacketRing` + `compile_bpf_jit_filter` |
| Python `BeautifulSoup(html).select(css)` | `FlatDomNodeArena::parse_html_linear` + `select_css_bitset` |
| Rust `tokio::net::TcpListener::accept` | `reactor.accept(&mut listener)` |
| Rust `hyper` + `h2` | HTTP/2 engine of Section 11.2 |
| Rust `rustls::ClientConfig` | `std-ssl` config + engine kTLS install |
| Go `net/http.Server` | one `$async` accept routine per core + `~>` per connection |
| `libcurl` multi interface | `$std::http` over `NetReactor` (no `select`-style API) |
| Bloom filter for seen URLs | `CuckooUrlFilter` (deletable, `fingerprint_bits` selectable) |

## 19.7 Cross-Links
[`networking-and-distributed.md`](networking-and-distributed.md) · [`security-and-cryptography.md`](security-and-cryptography.md) · [`memory-safety.md`](memory-safety.md) · [`execution-engine.md`](execution-engine.md) · [`debug-engine.md`](debug-engine.md) · [`regex-parser-engine.md`](regex-parser-engine.md) · [`../std/net/std-net-library.md`](../std/net/std-net-library.md) · [`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) · [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md)
