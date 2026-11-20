#!/bin/sh
# asm_target.sh : assemble every .s file of one seed kit with the integrated clang assembler for its target triple.
# Usage: sh asm_target.sh ARCH OS OUTDIR     (ARCH x86_64 | x86_32 | x86_16 | aarch64 | arm32 | thumb, OS directory name under seed/targets/ARCH)
# Needs clang on PATH (or /usr/lib/llvm-*/bin). Prints one line per file, exit 1 on the first assembler error.
HERE=$(cd "$(dirname "$0")" && pwd)
T=$HERE/../../seed/targets
arch=${1:?arch}; os=${2:?os}; out=${3:?outdir}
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
    *) echo "asm_target: unknown target $arch/$os" >&2; exit 2 ;;
esac
mkdir -p "$out" || exit 2
for f in "$T/$arch/$os"/*.s; do
    b=$(basename "$f" .s)
    clang --target=$tr -c -x assembler -I"$T" -I"$T/$arch/$os" "$f" -o "$out/$b.o" 2>"$out/$b.err" || { cat "$out/$b.err" >&2; echo "FAIL $arch/$os/$b" >&2; exit 1; }
    echo "ok $arch/$os/$b"
done
