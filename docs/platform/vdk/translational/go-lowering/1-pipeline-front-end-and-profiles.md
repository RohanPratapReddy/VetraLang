# 1. PIPELINE, FRONT END AND PROFILES

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 1.1 Pipeline

```text
 packages (.go, go.mod, go.sum, vendor/)
   | P0 presence: go_tool probe and hash pin
   | P1 judge:   go list -deps -json ; go vet ; go build (no run)      accept or reject, file set
   | P2 read:    Vetra reader, per top-level declaration
   | P3 check:   Vetra type checker: constants, types, method sets, instantiation, init order
   | P4 lower:   escape and capture analysis per function, SSA, one VBF function per instance
   | P5 link:    type descriptors, itabs, package init order, FRIT, PGLM, FTYP, verifier check 19
   v
 .vbf (+ DCVBF), as section bytes and 64-bit word runs
```

Streaming rule: packages are processed in dependency order; of a finished package only its export summary (types, signatures, constants, escape facts, generic bodies by file position) is retained. Function bodies are re-read when instantiated.

# 1.2 Front end

| Item | Value |
| :--- | :--- |
| provider | `go_tool`; base minimum go1.22 (engine, unchanged); full-profile minimum go1.27 (proposed) |
| environment | `GOTOOLCHAIN=local`, `GOPROXY=off`, `GOFLAGS=-mod=vendor`, `CGO_ENABLED=0`, `GOOS=linux`, `GOARCH=amd64` or `arm64` after the Vetra target, `GOWORK=off`, empty `HOME` and cache directory |
| file set | taken from `go list` (so that build constraints are applied by the provider), tag `purego` added |
| judge | `go vet` and a build of the same file set; a program the provider rejects is rejected (`ERR_GOL_PROVIDER_REJECTED`) |
| why a Vetra checker (GOD-02) | lowering depends on the type of every expression (untyped constants, method sets, conversions, escape). The provider's export data is a private, version-specific binary form, and no Go helper program ships (Vetra's own code is `.vtra`). The checker is a large component; disagreement with the provider is `ERR_GOL_CHECKER_DISAGREES` |
| language version | the module's `go` directive selects semantics per file (loop variable scoping before 1.22 included); a directive newer than the pin is `ERR_GOL_VERSION` |

# 1.3 Profiles

| Topic | `base` (engine 26.6) | `full` (PROPOSED) |
| :--- | :--- | :--- |
| runtime panics | nil and bounds as `trap` | recoverable panics (Go semantics) |
| `recover` | boundary shim | everywhere the specification allows |
| unsynchronised sharing across goroutines | `ERR_TRANSLATE_BLOCK_ISOLATION_VIOLATION` | accepted when the domain runs serially (file 4) |
| `reflect` | refused | read-only reflection over the closed type set; construction or call selected by run-time names refused (PGX-2) |
| standard library | closed list | translated `GOROOT` packages with overlays |
| generics | requested instances | all instances reachable from roots |

The base profile's nil-dereference trap differs from Go, where it is a recoverable panic; the base text is left unchanged and the difference is recorded (GOQ-02).

# 1.4 Refused in both profiles

| Construct | Cause |
| :--- | :--- |
| `import "C"` (cgo) | `ERR_GOL_CGO`; C is reached with a C block |
| assembly files in user packages | `ERR_GOL_ASSEMBLY` |
| `//go:linkname` and other compiler directives that change semantics in user packages | `ERR_GOL_LINKNAME` |
| `plugin` | PGX-3 |
| `reflect` `MethodByName`, `FieldByName` or `Call` chosen by a run-time string | PGX-2 (V19.32) |
| `unsafe.Pointer` arithmetic through `uintptr`, `reflect.SliceHeader` tricks | `ERR_GOL_UNSAFE`; `unsafe.Sizeof`, `Alignof`, `Offsetof`, and `unsafe.Slice`, `String`, `SliceData`, `StringData` on values with known extent are accepted in the full profile |
| deserialisers that construct arbitrary types (`encoding/gob` of external input) | PGX-10 |
| `go:generate` | never executed; presence is ignored with a diagnostic in the full profile |

# 1.5 Packages and programs

| Topic | Rule |
| :--- | :--- |
| unit | one VBF module per program or per library; one `PGLM` block per source file (host-file form); a program with more than 4096 files is split into modules by package |
| modules | vendored and verified against `go.sum`; no network |
| package initialisation | variables in dependency order, then `init` functions in file order as presented to the provider; packages in import order; run in the block init phase (PGX-11) |
| `main` | entry; returning ends the program even with live goroutines |
| `embed` | files become constant data; paths must be inside the unit and hash-listed |
| test files | lowered only by the test harness |

# 1.6 Determinism of the lowering

Output bytes are a function of sources, vendored tree, pins, profile, target and flags. Instantiations are ordered by (declaring package path, declaration position, type argument encoding); type descriptors and itabs by their canonical encoding. No map iteration of the translator reaches the output.
