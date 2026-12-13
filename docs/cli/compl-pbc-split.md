# compl, pbc and the native build

`compl` turns source into the VBF container and does nothing else. `pbc` (the primitive bytecode compiler, `vetra/vdk/tools/vetrac/pbc`) turns a container into machine code, assembly, PTX, AMDGCN or other output. All checks of the program (types, ownership, privilege, `$unsafe`, whether an `$asm` block may enter the kernel) are in `compl` and `mvc`; `pbc` trusts the container it reads and refuses only what it cannot encode.

## Commands

| Step | Command |
| :--- | :--- |
| source to container | `compl [options] source.vtra -o program.vbf` (`--emit-vbf FILE` writes the same file; `--check` writes nothing) |
| container to program | `pbc [options] program.vbf -o program` |
| both | `vetra/vdk/tools/vetrac/compile_native.sh [options] source.vtra -o program` |

`compile_native.sh` takes the command line `compl` had before the split, sends each option to the step that reads it and removes the container afterwards. `COMPL` and `PBC` name the two programs (by default `compl` and `pbc` next to the script). `--from-vbf FILE` runs `pbc` alone; `--lib` stops after `compl`.

| Option | Read by |
| :--- | :--- |
| `--prelude`, `--with`, `--lib`, `--no-prelude`, `--seed-dialect`, `--ssa`, `--disable` | compl |
| `--target`, `--profile`, `--entry` | both: compl chooses the entry function and the conditional code; pbc names the GPU kernel and the code of the system |
| `--gpu-arch`, `--gpu-baseline`, `--gpu-cubin-dir`, `-O0`..`-O3` | pbc |
| `--dcv-recover`, `--dcv-inspect` | pbc |

## What the container carries for the back end

- **GPU targets (`nvptx64`, `amdgcn`).** The container does not say which functions the library supplied. The back ends emit the entry and every function it reaches; a construct the GPU cannot run (`$sys_*`, `$extern`, host SIMD) in a function the entry reaches is refused by name. The output is the same as the one the single process gave before the split.
- **`$asm` blocks.** `compl` checks the block (the target, `$unsafe`, the operands) and stores its text in a record of the global data (kind 2: size of the result at 16, length of the text at 40, flags at 48, source offset at 56, text from 64). `pbc` assembles the text when it lowers the program (`compile/machine/x86_64/inline_asm.vtra`). Flag 1 is set by `compl` for the BSD, Windows and macOS targets: `pbc` then refuses a block whose bytes hold `syscall`, `sysenter` or `int 0x80`. An instruction the assembler does not know is reported by `pbc` with the offset of the block, not a line.
- **Names.** The container has no function names; the kernel name comes from `--entry=NAME` on `pbc` (default `main`).

## Who still links `pbc` code in its own unit

`mvc` and the lowering program (`vtra_lower`) have no VBF emitter of their own yet, so their unit lists name files under `pbc/` (`mvc/vpi.vtra`, `mvc/chip/vpi.vtra`, `mvc/output/vpi.vtra`, `translational/_from/build_lowering.sh`). The chip registry is `pbc/shared/machine_description/chips.chips`, read through `pbc_root()`, which the build scripts write into the unit.

## mvc writes the container only

`mvc build [options] file.vtra [-o file.vbf]` runs every check of mvc and writes the VBF container (`--emit-dcvbf` writes its recovery form); the container is the default and the only output. `mvc nano-debug` gives the static findings and runs nothing. These are refused with `error[moved_to_pbc]`: `-S`, `-c`, `--link`, `mvc run`, `--as`, `--ld`, `--clang`, `--pic`, `--format`, `--entry`, `-T`, `--gc-sections`, `--code-model`, `--startup-out`, `--script-out`, arguments after `--`, and object files on the command line.

The program is made from the container by `vtra_lower` (the program of `translational/_from/build_lowering.sh`):

```
mvc build --profile=kernel program.vtra -o program.vbf
vtra_lower build program.vbf --target=x86_64 -T image.ld --entry=reset -o image.elf [object.o ...]
vtra_lower emit-asm program.vbf --target=riscv64 -o program.s
vtra_lower assemble program.s --target=riscv64 --flags=1 -o program.o
```

`vtra_lower build --ld=mvc` links with pbc's own linker; without `-T` or `--chip` it uses the default script of the target (code, constants, data and zeroed data on pages from the usual base address, entry `_start`). `build_mvc.sh` makes mvc with compl and pbc twice from one unit and compares the two programs; mvc no longer builds itself.

Still open: mvc's facades name the pbc back ends (`mvc/vpi.vtra`, `mvc/output/vpi.vtra`) because `vtra_lower` is built from the same unit and because constants of the context lie in the pbc common modules; the back ends leave mvc's own program when those constants and helpers are split out of `pbc/compile/machine/common`. The compl core is no longer built by `mvc` alone: `mvc-cmd build-compl` and the installer need a `vtra_lower` beside `mvc`, and the installer has no stage that builds it yet.
