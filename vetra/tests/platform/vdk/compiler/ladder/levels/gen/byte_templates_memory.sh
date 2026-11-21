#!/bin/sh
# gen/byte_templates_memory.sh : writes cases/byte_templates_memory/NAME.hex for every NAME.asm. The listing NAME.asm is the hand written
# expectation (Intel syntax, see ../backend/asm_oracle.sh for the dialect; the two runtime stubs of language level 1b are the files
# ../backend/stubs/rt_trap_bounds.s and rt_str_eq.s); the golden is the whole code of the image as --dump-code prints it (the 93 prelude
# bytes, the functions, the runtime stubs), 32 bytes per line, produced with GNU as and no help from the compiler under test.
# Usage: sh gen/byte_templates_memory.sh              write the goldens
#        REGEN_CHECK=1 sh gen/byte_templates_memory.sh   fail when a committed golden differs from what the listing assembles to
HERE=$(cd "$(dirname "$0")" && pwd)
ORACLE=$HERE/../../../backend/asm_oracle.sh
DIR=$HERE/../cases/byte_templates_memory
case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
W=$(mktemp -d "$TMPDIR/gen-byte-templates-memory.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT
bad=0
for asm in "$DIR"/*.asm; do
    [ -f "$asm" ] || continue
    name=$(basename "$asm" .asm)
    hex=$(sh "$ORACLE" --prelude "$asm") || { echo "gen/byte_templates_memory: cannot assemble $name" >&2; exit 1; }
    printf '%s' "$hex" | fold -w 64 > "$W/$name.hex"
    echo >> "$W/$name.hex"
    if [ -n "${REGEN_CHECK:-}" ]; then
        cmp -s "$W/$name.hex" "$DIR/$name.hex" || { echo "gen/byte_templates_memory: stale or missing golden: $name.hex" >&2; bad=1; }
    else
        cp "$W/$name.hex" "$DIR/$name.hex"
    fi
done
exit $bad
