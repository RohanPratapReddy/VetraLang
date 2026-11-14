# Bootstrap: from assembly to a reproducible compiler written in Vetra-0

| Folder or file | Role |
| :--- | :--- |
| `primitive/` | the primitive compiler: x86-64 assembly, Vetra-0 to a static Linux ELF64 (needs only GNU `as` and `ld`) |
| `src/compiler/` | the bootstrap compiler as part files in dependency order (lexer, front end, back end, driver); `README.md` there lists every part and the command line |
| `src/bootstrap_compiler.vtra` | the generated unit (committed; `tools/amalgam.sh --check` proves it equals the parts) |
| `src/verify_reproducibility.vtra` | the reproducibility gate program |
| `gate/` | SHA-256, `sha256sum`, `compare_files`; built by the primitive compiler only |
| `lib/` | libraries for later levels |
| `spec/` | the language and compiler contracts and the generated tables |
| `tools/` | amalgamation, constants substitution, name lint, table generators (`tools/README.md`) |
| `build_chain.sh` | the chain: primitive compiler, gate programs, first, second and third generation, byte-for-byte verification |

```sh
sh build_chain.sh                 # build and verify; prints the sha256 of each generation; exit 0, 7 on a reproducibility mismatch
sh build_chain.sh --out build     # keep the products
```

Tests: `sh ../tests/primitive/run.sh` and `sh ../tests/bootstrap_compiler/run.sh` (layers `core lexical frontend backend driver differential chain gate tools`).
