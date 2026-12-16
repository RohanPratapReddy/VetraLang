# stdlib builder progress (vetra/vdk/vre/vlib/stdlib)

State after commits up to 94dc730f on branch staging (pushed). Nothing here is tested. NOT complete: most names declared in the std documents are still unwritten.

## What was done
- Removed the imitation units that were in stdlib (they reported TLS, signature, token, passkey, proof, bind and flashing success that was never performed).
- Ported the real library from branch dev (vetra/std/<family>) as nested modules. Mechanical conversion only: `.len` to `.len()`, `$lang: 6`, import paths to the new layout and to _base, `$pub $module:` in facades, `$reexport` to `$export`.
- Renamed repeated folder names: net/net to net/transport, backend/backend to backend/service, devtools/devtools to devtools/toolkit, math/math to math/elementary, cache/cache to cache.
- New family folder cache. New code: backend/api/signed_tokens, backend/api/http_semantics (7 former not implemented entries replaced), net/remote_shell/session and net/transport/dns_security (explicit not supported).

## Defaults taken
- A capability that is not built answers a not implemented or unsupported status; imitation names with no real counterpart were deleted, not re-created.
- No shell session transport and no signed name record validation exist: both fail closed. No LDIF reader (no document declares one).
- Systems and simd_math of the old tree were not ported into stdlib: _base holds hw, os, sync and container/math. old simd_math field, modular and numtheory parts were not seen in _base: owner of _base to confirm.
- `$const_time` and `$secret` annotations were kept although the compiler rejects them today.

## Deferred (owner instruction: docs/adv-math-calc is being rewritten)
- Not ported: math/advanced_math/base, math/advanced_math/float, math/signals (needs the advanced math integer transforms).
- The older imitation units were dealt with later: graphs/core, graphs/rule_tree_containers and ml_dl/deep_learning_layers_autograd removed, ml_dl/core reduced to error bands, math/calculus_diffeq_symbolic rewritten (tests/vdk/stdlib/math_calculus_test.vtra passes), math/core domain handling repaired.
- The catalog sections of docs/std/math that cite adv-math-calc.

## Ledger
Rows pointing into stdlib carry almost no vetra_name. The only named ones (13 socket family and kind constants in stdlib/net) are present. Rows per family not out of scope (not mapped to names, so not countable as written or remaining): math 675, crypto 4621, file 11154, net 16441, loom 1779, graphics_flow 524, db 44130, ml_dl 58, backend 1211, devtools 209.

## Per family (written)
| family | files | lines | top level definitions | entries that only fail closed |
| :--- | ---: | ---: | ---: | ---: |
| backend | 136 | 12770 | 1114 | 18 |
| cache | 18 | 925 | 221 | 10 |
| crypto | 91 | 13752 | 1227 | 48 |
| db | 52 | 7579 | 814 | 0 |
| devtools | 307 | 10096 | 1915 | 421 |
| file | 183 | 20058 | 1608 | 7 |
| graphics_flow | 19 | 1686 | 231 | 38 |
| graphs | 23 | 3289 | 256 | 0 |
| loom | 177 | 11556 | 3136 | 12 |
| math | 71 | 8163 | 854 | 0 |
| ml_dl | 52 | 6848 | 739 | 0 |
| net | 67 | 11280 | 1560 | 4 |
| science | 34 | 3310 | 302 | 0 |

## Per document (required against written)
Script count: names declared in the `vetra` code blocks of each document, looked up by bare name in all of _base and stdlib. A common method name matches anywhere, so "defined" overstates; document spellings often differ from the flat function names of the ported code, so "missing" also overstates what is functionally absent. The missing names are listed in build-stdlib-missing.tsv.

| doc | declared names | defined | missing |
| backend/std-backend-api-library.md | 128 | 12 | 116 |
| backend/std-backend-desktop-library.md | 137 | 24 | 113 |
| backend/std-backend-fullstack-library.md | 79 | 6 | 73 |
| backend/std-backend-library.md | 110 | 8 | 102 |
| backend/std-backend-orm-auth-library.md | 227 | 43 | 184 |
| backend/std-backend-workers-library.md | 141 | 28 | 113 |
| cache/std-cache-library.md | 59 | 28 | 31 |
| crypto/std-crypto-advanced-schemes-library.md | 484 | 50 | 434 |
| crypto/std-crypto-library.md | 164 | 59 | 105 |
| crypto/std-crypto-primitives-library.md | 720 | 102 | 618 |
| crypto/std-crypto-secure-transport-library.md | 551 | 38 | 513 |
| db/std-dataframe-library.md | 627 | 135 | 492 |
| db/std-db-library.md | 259 | 42 | 217 |
| db/std-db-nosql-library.md | 302 | 46 | 256 |
| db/std-db-orm-library.md | 618 | 75 | 543 |
| db/std-time-series-library.md | 1 | 1 | 0 |
| db/std-vector-index-library.md | 4 | 3 | 1 |
| devtools/std-devtools-cli-library.md | 124 | 17 | 107 |
| devtools/std-devtools-code-quality-library.md | 97 | 94 | 3 |
| devtools/std-devtools-debugger-library.md | 0 | 0 | 0 |
| devtools/std-devtools-editor-support-library.md | 0 | 0 | 0 |
| devtools/std-devtools-firmware-library.md | 156 | 12 | 144 |
| devtools/std-devtools-gui-library.md | 146 | 8 | 138 |
| devtools/std-devtools-library.md | 66 | 8 | 58 |
| devtools/std-devtools-profiler-library.md | 15 | 15 | 0 |
| devtools/std-devtools-source-parsing-library.md | 0 | 0 | 0 |
| devtools/std-devtools-sysdev-library.md | 130 | 4 | 126 |
| devtools/std-devtools-terminal-ui-library.md | 0 | 0 | 0 |
| devtools/std-devtools-testing-library.md | 27 | 15 | 12 |
| devtools/std-devtools-tui-library.md | 345 | 49 | 296 |
| devtools/std-devtools-type-checker-library.md | 28 | 28 | 0 |
| devtools/std-devtools-webui-library.md | 208 | 28 | 180 |
| file/std-file-archive-bundle-library.md | 97 | 17 | 80 |
| file/std-file-csv-tsv-library.md | 87 | 19 | 68 |
| file/std-file-excel-library.md | 185 | 11 | 174 |
| file/std-file-external-store-formats-library.md | 83 | 6 | 77 |
| file/std-file-json-jsonl-library.md | 106 | 27 | 79 |
| file/std-file-media-formats-library.md | 178 | 21 | 157 |
| file/std-file-parquet-arrow-library.md | 133 | 20 | 113 |
| file/std-file-pdf-docx-library.md | 236 | 20 | 216 |
| file/std-file-sqlite-hdf5-binary-library.md | 207 | 44 | 163 |
| file/std-file-text-markdown-library.md | 180 | 23 | 157 |
| file/std-file-xml-html-library.md | 226 | 37 | 189 |
| file/std-file-yaml-toml-ini-library.md | 156 | 31 | 125 |
| file/std-geospatial-formats-library.md | 2 | 1 | 1 |
| file/std-lakehouse-tables-library.md | 3 | 2 | 1 |
| file/std-model-formats-library.md | 2 | 1 | 1 |
| file/std-notebook-cells-library.md | 3 | 2 | 1 |
| file/std-object-store-library.md | 5 | 4 | 1 |
| graphics-flow/std-charts-library.md | 2 | 2 | 0 |
| graphics-flow/std-disp-library.md | 194 | 14 | 180 |
| graphics-flow/std-graphics-library.md | 166 | 22 | 144 |
| graphs/std-graphs-vgr-format.md | 0 | 0 | 0 |
| loom/std-loom-architecture-library.md | 3 | 1 | 2 |
| loom/std-loom-blueprints-library.md | 4 | 0 | 4 |
| loom/std-loom-build-deploy-library.md | 146 | 1 | 145 |
| loom/std-loom-channels-library.md | 130 | 1 | 129 |
| loom/std-loom-compilers-library.md | 178 | 1 | 177 |
| loom/std-loom-consensus-library.md | 98 | 1 | 97 |
| loom/std-loom-errors-library.md | 1 | 0 | 1 |
| loom/std-loom-execution-library.md | 178 | 2 | 176 |
| loom/std-loom-identity-library.md | 178 | 1 | 177 |
| loom/std-loom-library.md | 0 | 0 | 0 |
| loom/std-loom-memory-library.md | 112 | 2 | 110 |
| loom/std-loom-messaging-library.md | 98 | 1 | 97 |
| loom/std-loom-networking-library.md | 290 | 1 | 289 |
| loom/std-loom-observability-library.md | 162 | 1 | 161 |
| loom/std-loom-pipelines-library.md | 66 | 1 | 65 |
| loom/std-loom-reference-tables-library.md | 0 | 0 | 0 |
| loom/std-loom-storage-library.md | 225 | 2 | 223 |
| loom/std-loom-sysdgn-components-and-builders-library.md | 27 | 0 | 27 |
| loom/std-loom-sysdgn-library.md | 4 | 0 | 4 |
| loom/std-loom-sysdgn-nodes-daemons-and-dcompute-library.md | 16 | 0 | 16 |
| loom/std-loom-testing-library.md | 0 | 0 | 0 |
| math/std-advanced-math-library.md | 907 | 79 | 828 |
| math/std-control-library.md | 233 | 14 | 219 |
| math/std-linalg-decompositions-solvers-library.md | 224 | 11 | 213 |
| math/std-linalg-polynomials-library.md | 126 | 24 | 102 |
| math/std-linalg-tensors-library.md | 365 | 51 | 314 |
| math/std-linalg-vectors-matrices-library.md | 247 | 43 | 204 |
| math/std-math-library.md | 170 | 41 | 129 |
| math/std-matrix-tensor-library.md | 270 | 64 | 206 |
| math/std-numerics-library.md | 283 | 55 | 228 |
| math/std-signals-library.md | 295 | 5 | 290 |
| math/std-transforms-library.md | 121 | 6 | 115 |
| ml-dl/std-agent-orchestrators-rewoo-codeact-library.md | 33 | 3 | 30 |
| ml-dl/std-deep-learning-library.md | 5764 | 422 | 5342 |
| ml-dl/std-langchain-and-langgraph-library.md | 20 | 4 | 16 |
| ml-dl/std-machine-learning-library.md | 443 | 24 | 419 |
| net/std-directory-services-library.md | 3 | 2 | 1 |
| net/std-message-queue-library.md | 4 | 3 | 1 |
| net/std-net-library.md | 1031 | 95 | 936 |
| net/std-remote-shell-library.md | 4 | 3 | 1 |
| net/std-web-platform-library.md | 7 | 6 | 1 |
| science/std-physics-library.md | 504 | 32 | 472 |
TOTAL declared 21174 missing 18869 stubbed entries 558

## Unverified assumptions and known problems
- Nothing was run. A syntax check of the converted tree before commit failed on 728 of about 1200 files (later partial runs did not finish). Main causes: string literal passed where a byte slice is expected (375 first errors), indexing a str, `$static`, `$const_time`, `$secret`, `$declassify` not accepted, functions of _base/os/services not visible through its facade, errors inside _base files (crypto/hash/bytes, value_container bitstream).
- `.len` conversion was done by pattern; a struct field named len read as `x.len` may have been turned into a call (found cases need hand repair).
- _base was being renamed by its builders while this was written; references from stdlib to renamed _base functions are not re-verified. All import paths resolved to existing files at commit 3d7093ff.
- Ported GAPS and INTERFACES references in comments point to documents that exist only on dev.
- New backend/api code: http_semantics passes the syntax check; signed_tokens could not be checked past compiler gaps in its dependencies.
- A generated lookup under vetra/vdk/tools/vetrac/lookups/math/calculus/grad still names removed ml_dl files (not in these paths).
