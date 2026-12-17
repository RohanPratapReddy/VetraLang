# Plan: Audit & Migration of `.dmp/.scripts/` Shell Scripts to Native `.vsh`

This plan audits all **78 shell scripts** in `/root/projects/Vetra/.dmp/.scripts/` (excluding `tests/` as requested) and maps out a phased migration to native Vetra `.vsh` scripts runnable on **`mvc-cmd`** (before `compl`/`vcmd` exists) and **`vetra` (`vcmd`)** (once `vcmd` is built), phasing out POSIX `.sh` scripts.

---

## 1. Complete Audit of `.dmp/.scripts/` (78 Scripts)

| Tier | Category | Count | Scripts | Target Runner | Key Features Needed |
| --- | --- | --- | --- | --- | --- |
| **Tier 1 (Bootstrap Core)** | Core toolchain & CLI builds | 4 | `build_tools.sh`, `build_compl.sh`, `build_front.sh`, `build_mvc.sh` | **`mvc-cmd`** (first 3 natively; `build_mvc.vsh` on `vetra` or `mvc-cmd`) | `mvc-cmd` built-ins (`build-compl`, `build-vcmd`, `bootstrap`), `SETOPT +errexit`, `#1`/`#2`, `cat`/`cmp`. |
| **Tier 2 (Post-Bootstrap Tools)** | Translational providers & lowering | 5 | `build_lowering.sh`, `provide_tree.sh`, `provide_class.sh`, `provide_module.sh`, `provide_mir.sh` | **`mvc-cmd`** (4 `provide_*.vsh`) & **`vetra`** (`build_lowering.vsh`) | External compilers (`clang`, `rustc`, `javac`, `llvm-dis`), `SETOPT +errexit`, `if`/`for`. |
| **Tier 2 (Post-Bootstrap Tools)** | VVM & container runner builds | 4 | `vvm/build_compl.sh`, `vvm/build.sh`, `runner/build_container_run.sh`, `runner/build.sh` | **`mvc-cmd`** (`build_container_run.vsh`) & **`vetra`** (other 3) | `sed`/`grep` loop variants, `parts*.list` reading, `#(...)`, `for`/`while`. |
| **Tier 2 (Post-Bootstrap Tools)** | Science units table tools | 2 | `units/table/check_table.sh`, `units/table/gen_table.sh` | **`vetra`** (`vcmd`) | Built-in `awk`/`sed`, `if`/`for`. |
| **Tier 3 (Seed Bootstrap)** | Seed `v0.0.0` / `v0.0.1` / `v0.0.2` (`assemble.sh` + `build.sh`) | 63 | 30 `assemble.sh` + 33 `build.sh` across `x86_64`, `aarch64`, `riscv64` × `LINUX`, `FREEBSD`, `NETBSD`, `OPENBSD`, `MACOS`, `WINDOWS` | **`mvc-cmd`** (Linux `assemble.vsh`) & **`vetra`** (all 63) | File concatenation (`cat`), `as`/`ld`, `cmp`, `SETOPT +errexit`, `if`/`for`. |

---

## 2. Small `mvc-cmd` Enhancements Needed for Tier 1 (Optional / Lightweight)

`mvc-cmd`'s `vsh_min.vtra` already supports `SETOPT +errexit/+pipefail`, `SETENV`, `#VAR`, `#{VAR:-def}`, `#0..#9`, `&&`/`||`, pipes, redirections, `echo`/`cd`/`pwd`/`mkdir`/`rm`/`cp`/`mv`/`cat`/`test`, and `build-compl`/`build-vcmd`/`bootstrap`/`handoff`.
Adding just **2 tiny built-ins** to [vsh_min.vtra](file:///root/projects/Vetra/vetra/vdk/tools/mvc_cmd/vsh_min.vtra) (~20 lines) lets even more scripts run natively on `mvc-cmd` with zero external tools:
- `cmp <fileA> <fileB>` (using `mc_files_equal` already in `sys.vtra` — needed for fixpoint checks!)
- `dirname <path>` (prints parent directory — needed for relative repo root lookup in `.vsh` scripts)

---

## 3. Phased Migration Plan

### Phase 1: Tier 1 Core Bootstrap `.vsh` Scripts (4 Scripts)
Create native `.vsh` equivalents in `.dmp/.scripts/` (using Vetra `.vsh` rules: `;` / `/* */` comments, `#VAR` / `#{VAR:-def}`, `SETOPT +errexit`, zero bash `$` syntax):
1. `.dmp/.scripts/vdk/tools/vcmd/build_compl.vsh` — runs on **`mvc-cmd`** via native `build-compl` (`--repo`, `--mvc`, `--out`, `--verify-fixpoint`).
2. `.dmp/.scripts/vdk/tools/vcmd/build_front.vsh` — runs on **`mvc-cmd`** via native `build-vcmd` / `bootstrap`.
3. `.dmp/.scripts/vdk/tools/tool_support/build_tools.vsh` — runs on **`mvc-cmd`** and **`vetra`**: compiles all 9 `vetra_libexec` tools (`var`, `vpackage`, `vfmt`, `vlint`, `vetradoc`, `vtest`, `vmake`, `vdigest`, `vetra_key`) using `#1` (`compl`) into `#2` (`out`).
4. `.dmp/.scripts/vdk/tools/vetrac/mvc/build_mvc.vsh` — runs on **`vetra`** (`vcmd`): expands `mvc/vpi.vtra`, compiles `first` → `second` → `third`, and checks byte-for-byte fixpoint with `cmp`.

### Phase 2: Tier 2 Post-Bootstrap `.vsh` Scripts (11 Scripts)
Convert all 11 scripts to native `.vsh`:
- **Translational (5)**: `build_lowering.vsh`, `c_tree/provide_tree.vsh`, `java_class/provide_class.vsh`, `llvm_ir/provide_module.vsh`, `rust_mir/provide_mir.vsh`.
- **VVM & Runner (4)**: `vvm/build_compl.vsh`, `vvm/build.vsh`, `vvm/exec/runner/build_container_run.vsh`, `vvm/exec/runner/build.vsh`.
- **Units Table (2)**: `units/table/check_table.vsh`, `units/table/gen_table.vsh`.

### Phase 3: Tier 3 Seed Bootstrap `.vsh` Scripts (63 Scripts)
- Convert all 30 `seed/*/*/*/assemble.sh` → `assemble.vsh` and 33 `seed/*/*/*/build.sh` → `build.vsh` into clean Vetra `.vsh` syntax (`SETOPT +errexit`, `#VAR`, `#(...)`, `;` comments, pointing source paths to `vetra/vdk/tools/vetrac/seed/...` and invoking sibling `assemble.vsh` via `vetra vsh` / `mvc-cmd`).

### Phase 4: Verification & Phase-Out of `.sh` Scripts
1. Validate **all 78 `.vsh` scripts** with `vetra vsh --vsh-check` (static syntax & anti-dunder validation — must be 78/78 pass, 0 errors).
2. Run functional smoke tests:
   - **`mvc-cmd` native**: run `build_tools.vsh` (building `vdigest` / tools), `build_compl.vsh`, `build_front.vsh`, `provide_class.vsh` / `provide_tree.vsh`, and `seed/v_0_0_1/x86_64/LINUX/assemble.vsh`.
   - **`vetra` (`vcmd`)**: run `build_mvc.vsh` (`MVC_STAGE=first`), `vvm/build_container_run.vsh`, and `units/table/check_table.vsh`.
3. Once all 78 `.vsh` scripts pass validation and smoke tests, **remove the 78 phased-out `.sh` files** from `.dmp/.scripts/` so `.dmp/.scripts/` contains strictly `.vsh` scripts (zero `.sh` remaining!).
4. Confirm `tests/` scripts are untouched and `vetra/` still has **0** non-Vetra scripts.
