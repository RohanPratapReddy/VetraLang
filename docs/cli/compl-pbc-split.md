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

## One program, shared files

`pbc` is one program (`vcmd/build_compl.sh` writes `compl`, `pbc_core` and `pbc`). Its unit is the list in `pbc/command/vpi.vtra`: the base, the files that compl and pbc share (`pbc/shared/container`: VIR, the container reader and writer, the recovery code, the session), the back ends for compl's containers, and, tagged `lower`, the lowering of other languages (`pbc/translate`), the C and assembly text and the programs of mvc's container; tagged `native`, the back ends that read mvc's intermediate form, which are built with mvc's sources as one world (colliding names get the prefix `native_`). `pbc_core` is the same list without `lower` and `native`. mvc names none of the back ends: what its files share with them is `pbc/shared/machine_description/build_context.vtra`.

## mvc writes the container only

`mvc build [options] file.vtra [-o file.vbf]` runs every check of mvc and writes the VBF container (`--emit-dcvbf` writes its recovery form); the container is the default and the only output. `mvc nano-debug` gives the static findings and runs nothing. These are refused with `error[moved_to_pbc]`: `-S`, `-c`, `--link`, `mvc run`, `--as`, `--ld`, `--clang`, `--pic`, `--format`, `--entry`, `-T`, `--gc-sections`, `--code-model`, `--startup-out`, `--script-out`, arguments after `--`, and object files on the command line.

The program is made from the container by `pbc` (the program of `pbc/build_pbc.sh`):

```
mvc build --profile=kernel program.vtra -o program.vbf
pbc build program.vbf --target=x86_64 -T image.ld --entry=reset -o image.elf [object.o ...]
pbc emit-asm program.vbf --target=riscv64 -o program.s
pbc assemble program.s --target=riscv64 --flags=1 -o program.o
```

`pbc build --ld=mvc` links with pbc's own linker; without `-T` or `--chip` it uses the default script of the target (code, constants, data and zeroed data on pages from the usual base address, entry `_start`). `build_mvc.sh` makes mvc with compl and pbc twice from one unit and compares the two programs; mvc no longer builds itself.

Still open: `mvc-cmd build-compl` and the installer need a `pbc` beside `mvc`, and the installer has no stage that builds it yet.
