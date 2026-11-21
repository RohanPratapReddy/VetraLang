#!/bin/sh
# asm_target.sh : assemble every .s file of one seed kit with the integrated clang assembler for its target triple.
# Usage: sh asm_target.sh ARCH OS OUTDIR     (ARCH x86_64 | x86_32 | x86_16 | aarch64 | arm32 | thumb, OS directory name under seed/targets/ARCH)
# Needs clang on PATH (or /usr/lib/llvm-*/bin). The wide kits (riscv, loongarch, ppc64le, s390x, mips, sparcv9) go through the C preprocessor. Prints one line per file, exit 1 on the first assembler error.
HERE=$(cd "$(dirname "$0")" && pwd)
T=$HERE/../../seed/targets
arch=${1:?arch}; os=${2:?os}; out=${3:?outdir}
case $arch in x86_64) adir=x86/sixtyfour ;; x86_32) adir=x86/thirtytwo ;; x86_16) adir=x86/sixteen ;; riscv64) adir=riscv/sixtyfour ;; riscv32) adir=riscv/thirtytwo ;; mips64) adir=mips/sixtyfour ;; mips32) adir=mips/thirtytwo ;; *) adir=$arch ;; esac
case "$arch-$os" in
    x86_64-linux)   tr=x86_64-unknown-linux-gnu ;;
    x86_64-android) tr=x86_64-unknown-linux-android ;;
    x86_64-freebsd) tr=x86_64-unknown-freebsd ;;
    x86_64-netbsd)  tr=x86_64-unknown-netbsd ;;
    x86_64-openbsd) tr=x86_64-unknown-openbsd ;;
    x86_64-macos)   tr=x86_64-apple-macos ;;
    x86_64-windows) tr=x86_64-pc-windows-msvc ;;
    x86_32-linux)   tr=i686-unknown-linux-gnu ;;
    x86_32-android) tr=i686-unknown-linux-android ;;
    x86_32-freebsd) tr=i686-unknown-freebsd ;;
    x86_32-windows) tr=i686-pc-windows-msvc ;;
    x86_16-bios)    tr=i386-pc-none-elf ;;
    aarch64-linux)   tr=aarch64-unknown-linux-gnu ;;
    aarch64-android) tr=aarch64-unknown-linux-android ;;
    aarch64-freebsd) tr=aarch64-unknown-freebsd ;;
    aarch64-netbsd)  tr=aarch64-unknown-netbsd ;;
    aarch64-openbsd) tr=aarch64-unknown-openbsd ;;
    aarch64-macos)   tr=arm64-apple-macos ;;
    aarch64-ios)     tr=arm64-apple-ios ;;
    aarch64-windows) tr=aarch64-pc-windows-msvc ;;
    arm32-linux)     tr=armv7-unknown-linux-gnueabihf ;;
    arm32-android)   tr=armv7-unknown-linux-androideabi ;;
    arm32-freebsd)   tr=armv7-unknown-freebsd ;;
    thumb-windows)   tr=thumbv7-pc-windows-msvc ;;
    riscv64-linux)   tr=riscv64-unknown-linux-gnu ;;
    riscv64-freebsd) tr=riscv64-unknown-freebsd ;;
    riscv64-openbsd) tr=riscv64-unknown-openbsd ;;
    riscv32-linux)   tr=riscv32-unknown-linux-gnu ;;
    loongarch64-linux) tr=loongarch64-unknown-linux-gnu ;;
    ppc64le-linux)   tr=powerpc64le-unknown-linux-gnu ;;
    ppc64le-freebsd) tr=powerpc64le-unknown-freebsd ;;
    s390x-linux)     tr=s390x-unknown-linux-gnu ;;
    mips64-linux)    tr=mips64-unknown-linux-gnuabi64 ;;
    mips32-linux)    tr=mipsel-unknown-linux-gnu ;;
    sparcv9-linux)   tr=sparcv9-unknown-linux-gnu ;;
    wasm32-wasi)     tr=wasm32-unknown-wasi ;;
    wasm32-browser)  tr=wasm32-unknown-unknown ;;
    *) echo "asm_target: unknown target $arch/$os" >&2; exit 2 ;;
esac
case "$arch" in riscv64|riscv32|loongarch64|ppc64le|s390x|mips64|mips32|sparcv9|wasm32) lang=assembler-with-cpp ;; *) lang=assembler ;; esac
wflags=; [ "$arch" = wasm32 ] && wflags="-matomics -mbulk-memory"
mkdir -p "$out" || exit 2
for f in "$T/$adir/$os"/*.s; do
    b=$(basename "$f" .s)
    clang --target=$tr $wflags -c -x $lang -I"$T" -I"$T/$adir/$os" "$f" -o "$out/$b.o" 2>"$out/$b.err" || { cat "$out/$b.err" >&2; echo "FAIL $arch/$os/$b" >&2; exit 1; }
    echo "ok $arch/$os/$b"
done
