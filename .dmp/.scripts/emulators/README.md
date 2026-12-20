# Emulator image for pbc target checks

Build: `docker build -t vetra/emulators:latest .dmp/.scripts/emulators` (about 10 minutes; nothing is installed on the host).
Run: `docker run --rm -v "$PWD":/workspace vetra/emulators:latest <command>`.

Inside: qemu user mode (aarch64, arm, riscv32/64, ppc, ppc64, m68k, sparc, sparc64, mips, hexagon, loongarch64) and system mode
(x86_64, i386, aarch64, arm, riscv32/64, ppc, ppc64, mips, m68k, sparc, sparc64, loongarch64, avr), Espressif's qemu-system-xtensa
(on PATH), simavr, mspdebug, the 8051 simulator `s51` (package sdcc-ucsim, not `ucsim_51`), Renode 1.17.1, spirv-tools, and
Mesa lavapipe (CPU Vulkan: llvmpipe). Verified present on 2026-12-20; no program of ours has been run in it yet.
Not covered: GPUs for real (PTX and GCN need hardware), Windows ARM64.
