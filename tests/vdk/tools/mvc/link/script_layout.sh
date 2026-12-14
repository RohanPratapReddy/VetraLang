#!/bin/sh
# builds image.vtra for the firmware and kernel profiles with a linker script and checks where things landed; nothing is booted
set -eu
MVC=$1
W=$2
LOWER=$3
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
for profile in firmware kernel; do
    "$MVC" build --profile=$profile "$HERE/image.vtra" -o "$W/image_$profile.vbf"
    "$LOWER" build "$W/image_$profile.vbf" -T "$HERE/image.ld" -o "$W/image_$profile"
    readelf -h "$W/image_$profile" | grep -q 'Entry point address: *0x1000[0-9a-f][0-9a-f]'
    readelf -SW "$W/image_$profile" | grep -q '\.vectors *PROGBITS *0000000000100000'
    nm "$W/image_$profile" | grep -q ' [Ww] spare$'
    nm "$W/image_$profile" | grep -q ' [Tt] reset$'
    nm "$W/image_$profile" | grep -q ' [Dd] marker$'
    # nothing hosted is linked in
    if nm "$W/image_$profile" | grep -q '_start\| main$'; then echo "a hosted entry appeared"; exit 1; fi
    if objdump -d "$W/image_$profile" | grep -q 'syscall\|%xmm'; then echo "a system call or vector instruction appeared"; exit 1; fi
done
"$MVC" build --profile=firmware "$HERE/image.vtra" -o "$W/image.vbf"
"$LOWER" build "$W/image.vbf" -c -o "$W/image.o"
readelf -h "$W/image.o" | grep -q 'REL '
# the same input gives the same bytes
"$MVC" build --profile=firmware "$HERE/image.vtra" -o "$W/image_again.vbf"
"$LOWER" build "$W/image_again.vbf" -c -o "$W/image_again.o"
cmp "$W/image.o" "$W/image_again.o"
