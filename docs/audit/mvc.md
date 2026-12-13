# mvc, the minimal systems compiler (2026-12-13)

`vetra/vdk/tools/vetrac/mvc`: checks firmware, kernel and system programs and writes **the VBF container, nothing else**. Replaces the 1,559 line "mvc: state and resume list" of 2026-12-03 to 2026-12-05, whose commands (`-S`, `-c`, `--link`, `run`, `--ld`, `mvc assemble`, `mvc link`) no longer exist. What was lost is in [not-done.md](not-done.md).

## Command line (source: `mvc/command/main.vtra`)

```
mvc build [options] file.vtra [-o file.vbf]     the container (default file.vbf); --emit-vbf and --emit-dcvbf say it in words
mvc nano-debug [options] file.vtra              static findings only; runs nothing
```

Options kept: `--profile=firmware|kernel|user`, `--target=NAME` (any target the container writer names: `vbfw_isa_name`; `aarch64` is an alias), `--chip=`, `--chip-folder=`, `--chip-set=`, `--os=`, `--float=off|scalar`, `--build=development|production`, `--checks=on|off`, `--seed-dialect`, `--unmarked-sources=compl`, `--bypass=`, `--sync=`, `--stack-probe`, `--thread-stack-limit[=core]`, `--armv6m-masked-atomics`, `-g`, `--library=`, `--lib-path=`, `--symlink-policy=`, `--startup-text=FILE`, `--script-text=FILE` (the text travels in the container), the budget options and `--exercised` (accepted, not carried: see below), `--null-below=`, `--rv32-float=`.

Refused with `error[moved_to_pbc]`: `-S`, `-c`, `--link`, `-T`, `--pic`, `--gc-sections`, `--code-model=`, `--format=`, `--entry=`, `--as=`, `--ld=`, `--clang=`, `--startup-out=`, `--script-out=`, `--`, object files, and the verb `run`. The verbs `assemble` and `link` were refused already.

## What was run on 2026-12-13

- mvc built from the trimmed sources with compl and pbc (`build_mvc.sh`, whole chain, two programs byte identical, plus the container of its own unit).
- `mvc build` of a program returning 7 wrote a 97 KB container; `vtra_lower build` of it gave a program that returned 7. `-S`, `-c`, `--link`, `--ld=x`, `--pic`, `-T` and `run` each printed the `moved_to_pbc` error. `nano-debug` printed its findings count and said nothing was run.
- Development build: 145,976 byte program; production: 9,016 bytes.
- The 636 refusal cases (`tests/vdk/tools/mvc/refuse`) were run against the new mvc with the old runner's flags: 222 passed, 414 failed. 106 of the failures print `unmarked_function` (the cases carry no `# [$sync]: [$all]` tag, which the runner does not add); many others name targets (`armv4t`, `avr`, `avrrc`, ...) that mvc refused before this pass (`moved_to_vbf_asm`). Which of the 414 the pass caused was not separated. 20 cases that name a removed option were moved out.

## Tests (`tests/vdk/tools/mvc`)

64 programs in `run/`, 7 in `compare/`, 616 refusal cases, `link/` (two scripts: `library_images.sh`, `script_layout.sh`) and the helpers `differential.py`, `fuzz.py`, `traps.py`, `subset.sh`, `bootstrap.sh`. All now build with `mvc build` and make the program with `vtra_lower build`. Not one of them was run through `run_tests.sh` in this pass. `bootstrap.sh` still describes the old chain (compl core built by mvc) and was not changed.

## Structure

`common`, `front` (lexer, syntax, tags, types, floating, changes), `middle` (borrow, hooks, marks, tasks, generators, findings, nano, ...), `library` (core, development, devices, kernel, rtos, user), `chip`, `output` (`container`, `vbf`, `artifact`), `command`. 14,937 lines under `mvc/*/`. `middle/inference.vtra` is another session's untracked file.

The unit of mvc still names pbc modules: the machine back ends, `pbc/compile/machine/common/*`, the image writers, the linker and the address patchers (`mvc/vpi.vtra`, `mvc/output/vpi.vtra`). They are dead code in the mvc program and are needed by `vtra_lower`, which is built from this same unit; see [not-done.md](not-done.md) for what splitting them out takes.

## Not known

- every claim of the old page about devices, chips, asynchronous code, locks, schedulers and development checks was not rechecked; the design pages are `docs/platform/vdk/24` to `35`, now with a banner that the commands changed
- `--target=` values other than `x86_64` were not built or lowered in this pass
