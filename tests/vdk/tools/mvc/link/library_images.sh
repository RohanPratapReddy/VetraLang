#!/bin/sh
# the firmware and kernel libraries link into boot images with a linker script; nothing is booted (no emulator on this host)
set -eu
MVC=$1
W=$2
LOWER=$3
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cat > "$W/boot.ld" <<LD
SECTIONS {
  . = 0x100000;
  .boot : { *(.boot) }
  .text : { *(.text*) }
  .rodata : { *(.rodata*) }
  .data : { *(.data*) }
  .bss : { *(.bss*) }
}
LD
"$MVC" build --profile=firmware "$HERE/firmware_image.vtra" -o "$W/firmware.vbf"
"$LOWER" build "$W/firmware.vbf" -T "$W/boot.ld" --entry=reset -o "$W/firmware.elf"
"$MVC" build --profile=kernel "$HERE/kernel_image.vtra" -o "$W/kernel.vbf"
"$LOWER" build "$W/kernel.vbf" -T "$W/boot.ld" --entry=start -o "$W/kernel.elf"
for f in firmware kernel; do
    readelf -h "$W/$f.elf" | grep -q 'Entry point address: *0x100000'
    nm -u "$W/$f.elf" | grep -q . && { echo "undefined symbols"; exit 1; }
    objdump -d "$W/$f.elf" > "$W/$f.dis"
    if grep -q '%[xyz]mm' "$W/$f.dis"; then echo "vector instructions in $f"; exit 1; fi
    grep -q 'iretq' "$W/$f.dis"
    grep -q 'lidt' "$W/$f.dis"
done
# the only system call instructions are none: sysretq belongs to the kernel entry
if grep -qw 'syscall' "$W/firmware.dis" "$W/kernel.dis"; then echo "a system call instruction appeared"; exit 1; fi
grep -q 'sysretq' "$W/kernel.dis"
grep -q 'wrmsr' "$W/kernel.dis"
