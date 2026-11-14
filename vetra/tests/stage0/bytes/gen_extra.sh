#!/bin/sh
# gen_extra.sh : regenerate extra.tsv (name TAB hex) from extra.spec. Bytes of asm lines are computed with
# GNU as (+ objcopy); raw lines are decoded with objdump and compared with the expected text (mismatch = error).
# Usage: gen_extra.sh [extra.spec] > extra.tsv       Needs: as, objcopy, objdump, awk (binutils only).
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
SPEC=${1:-$HERE/extra.spec}
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
grep -v '^#' "$SPEC" | grep -v '^$' | while IFS='|' read -r name a b; do
  case "$a" in
    =*)  hex=${a#=}
         : > "$T/r.s"; echo ".intel_syntax noprefix" > "$T/r.s"
         echo "$hex" | sed 's/../.byte 0x&\n/g' >> "$T/r.s"
         as --64 -o "$T/r.o" "$T/r.s"; objcopy -O binary -j .text "$T/r.o" "$T/r.bin"
         got=$(objdump -D -b binary -m i386:x86-64 -M intel "$T/r.bin" | awk -F'\t' '/^ *[0-9a-f]+:/ {print $3}' | \
               tr -d ' ' | tr 'A-Z' 'a-z' | paste -sd';' -)
         want=$(printf '%s' "$b" | tr -d ' ' | tr 'A-Z' 'a-z')
         [ "$got" = "$want" ] || { echo "gen_extra: $name decodes as '$got', expected '$want'" >&2; exit 1; }
         printf '%s\t%s\n' "$name" "$hex" ;;
    *)   { echo ".intel_syntax noprefix"; echo "$a" | sed 's/; */\n/g'; } > "$T/a.s"
         as --64 -o "$T/a.o" "$T/a.s"; objcopy -O binary -j .text "$T/a.o" "$T/a.bin"
         hex=$(od -An -v -tx1 "$T/a.bin" | tr -d ' \n' | tr 'a-f' 'A-F')
         printf '%s\t%s\n' "$name" "$hex" ;;
  esac
done
