# INPUT FORMS AND FRONT END

- **NOTE**: Status **DESIGN**. Decisions JD-01 to JD-04 and JD-14 of [`1-scope-decisions-and-status.md`](1-scope-decisions-and-status.md).

## 1. Input forms

| Form | Role | How it enters | Pinning |
| :--- | :--- | :--- | :--- |
| fused `$lang_block` with `$lang <- "java"` (`decl`, `body`, `expr`) | inline source in a `.vtra` unit | the engine writes the generated compilation unit (Section 3) to the private read-only directory | `PGLM.text_sha256` of the block text |
| `.java` files of the unit (`host` form, descriptor with a path) | primary user-facing form | compiled together by one `javac` invocation | SHA-256 per file in the build manifest |
| `.class` files | **primary lowering input** | read directly | SHA-256 per file |
| `.jar` (modular or not) | binary dependency | only from the unit's `vendor/java/` tree | `translate.pins` row with `sha256` of the archive |
| `.jmod` | binary dependency in module form | only from `vendor/java/` | same |
| `jrt` module image (`lib/modules` of a JDK), `ct.sym` | **never lowered** | `javac` reads it for compile-time signatures only | covered by the provider hash pin |
| `module-info.java`, `module-info.class` | module declaration | part of any of the forms above | with its file |
| compact source file (JLS: compact compilation unit with instance `main`) | accepted | compiled by `javac` like any source | with its file |
| source-launcher style single-file execution (`java File.java`) | not a form | use the compact source file with `javac` | - |
| `.jsh` JShell scripts, `.jimage`, serialized object streams, CDS archives | refused | `ERR_TRANSLATE_LOWERING_UNSUPPORTED` (serialized streams: `ERR_TRANSLATE_LOWERING_FORBIDDEN`) | - |

No input is ever fetched. A dependency that is not vendored is `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING`. Maven coordinates, Gradle files and POM resolution are not read.

## 2. The pinned compiler

Provider rows `javac` (`tool_id` 6, front end) and `java_vm` (`tool_id` 7, runtime, `vm_bridge` only) of engine Section 24.2. The presence rule applies: absent, too old or hash-mismatched `javac` stops the translation of any source input. Binary-only input (class files, JARs, jmods) needs **no** provider; its `PGLM` language row then has no pin, which VBF 32 permits (`npins` 0).

Invocation (argument vector, explicit environment, no shell, no network):

```text
javac -proc:none -implicit:none -encoding UTF-8 --release <N> -g -Xlint:none
      -XDsuppressNotes -d <out> -sourcepath <empty> --class-path <vendored list>
      [--module-path <vendored list>] <source files sorted by logical path>
```

| Rule | Statement |
| :--- | :--- |
| `<N>` | the dialect: 21 to 27, not above the pinned `javac` feature release |
| `-g` | line numbers, local variable names and source file attributes are needed for source maps and recovery; they never enter the VBF core |
| file order | sorted by logical path bytes; `javac` output must not depend on directory enumeration order |
| class path order | the order of the pin file; a class found in two entries is `ERR_TRANSLATE_JAVA_LINKAGE_CONFLICT`, not "first wins" |
| options from the block | only `$dialect`, `$preview`, `$params` (adds `-parameters`); no other option text can reach the command line (PGX-4) |
| processors | `-proc:none` always; a source that does not compile only because processor output is missing reports the `javac` errors plus `ERR_TRANSLATE_JAVA_ANNOTATION_PROCESSOR_REQUIRED` when a vendored JAR on the class path declares a processor service |
| diagnostics | `javac` errors are mapped to unit file, line and column and reported as `ERR_TRN_BLOCK_TYPE_ERROR`; output is bounded and escaped |
| limits | block text 4 MiB, 60 s, 2 GiB memory (PGX-8) |

## 3. Generated compilation units for fused blocks

| Block kind | Generated source |
| :--- | :--- |
| `decl` | the block text inside `final class <BlockClass> { ... }`, or the block text unchanged when it declares top-level types only (decided by a token scan for a leading type declaration keyword) |
| `body` | one `static` method; each `$capture` becomes a parameter, each `$out` a field of a generated result record returned at every normal exit |
| `expr` | one `static` method whose body is `return <text>;` with the declared result type |
| `host` | the file unchanged |

The generated class name is `Vtj_<first 16 hex digits of text_sha256>` in the unnamed package, so that equal text gives an equal name. Generated lines carry no user text other than the block, which is copied as bytes: no string interpolation into source. Line mapping is a constant offset recorded in `RFBL.line_base` and `RFMP`.

## 4. Marshaling at the block boundary

The table of engine Section 26.4.5 governs. Additional rules: `int[]` and other primitive array captures by `&mut` are copied in and copied out at block exit, including exceptional exit; a `String` capture is validated UTF-8 converted to UTF-16; `null` can never cross into a non-`Option` Vetra type (`Err(ForeignError::Managed{type_name: "java.lang.NullPointerException"})`); `Option[T]` maps to a nullable reference.

## 5. The class-file reader

A streaming reader written in Vetra. It treats every input as hostile.

| Step | Work | Failure |
| :-: | :--- | :--- |
| R1 | archive: parse the ZIP central directory (JAR) or the `JM` header plus ZIP (jmod); reject duplicate names, absolute or `..` paths, overlapping entries, encrypted entries, unknown compression methods, entry counts above `2^20`, one entry above 64 MiB, total above 2 GiB or ratio above 1024 | `ERR_TRANSLATE_JAVA_ARCHIVE_INVALID` |
| R2 | JAR: only `*.class` entries and resources named by constant strings are read; for a multi-release JAR (`Multi-Release: true`) pick the highest `META-INF/versions/<k>/` entry with `k <= N`; `Class-Path` manifest entries are ignored; `Main-Class` is informative; signature files are not trusted in place of the pin | same |
| R3 | jmod: only the `classes/` section; `lib/`, `bin/`, `conf/` content (native code, launchers) is ignored and listed in the report | same |
| R4 | order the classes by binary name bytes; reading order never depends on archive order | - |
| R5 | **declaration pass**: for each class read header, constant pool, fields, method signatures, class attributes; skip `Code` bodies | `ERR_TRANSLATE_JAVA_CLASS_FILE_MALFORMED`, `..._CLASS_VERSION_UNSUPPORTED` |
| R6 | **link** (file 4) | |
| R7 | **body pass**: decode one method's `Code` at a time, verify (file 3), lower, release | `..._VERIFICATION_FAILED` |

The reader keeps declarations (a table, not a syntax tree) and at most one method body in memory, in line with the streaming VBF pivot of engine Section 0.

## 6. Requirements for a future own source front end (not built, not scheduled)

If the owner later wants Java lowered without `javac`, the front end must provide, and be differentially tested against `javac`:

| Phase | JLS chapters | Requirement |
| :--- | :--- | :--- |
| lexing | 3 | Unicode escapes translated first; UTF-16 positions kept; contextual keywords (`var`, `yield`, `record`, `sealed`, `permits`, `non-sealed`, `when`, `module` words); text block indentation stripping and escape processing |
| parsing | 19 and the grammar of every chapter | full syntax, `>>` splitting in generics, cast versus parenthesized expression, lambda lookahead |
| names and packages | 6, 7 | scoping, shadowing, obscuring, import on demand, module imports |
| types | 4, 5 | subtyping, wildcard capture, intersection and union types, conversions and contexts |
| inference | 18 | invocation applicability, most specific method, lambda and method reference inference |
| attribution | 8 to 15 | member resolution, access, overriding and hiding, constant expressions |
| flow analysis | 16 and 14.22 | definite assignment, reachability, `switch` exhaustiveness, pattern binding scope |
| desugaring | 13 | the class-file shapes of file 5: bridges, accessors, synthetic captures, enum `switch` maps, string `switch`, `assert` |

The output must be class-file facts identical in meaning to `javac`, so the rest of this folder is unchanged.
