#!/bin/sh
# gen/byte_templates.sh : writes cases/byte_templates/NAME.hex for every NAME.asm. The listing NAME.asm is the hand written expectation (Intel
# syntax, see ../backend/asm_oracle.sh for the dialect); the golden is the whole code of the image as --dump-code prints it (the 93 prelude
# bytes, the function, the runtime stubs), 32 bytes per line, produced with GNU as and no help from the compiler under test.
# Usage: sh gen/byte_templates.sh            write the goldens
#        REGEN_CHECK=1 sh gen/byte_templates.sh   fail when a committed golden differs from what the listing assembles to
HERE=$(cd "$(dirname "$0")" && pwd)
ORACLE=$HERE/../../../backend/asm_oracle.sh
DIR=$HERE/../cases/byte_templates
case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
W=$(mktemp -d "$TMPDIR/gen-byte-templates.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT
bad=0
for asm in "$DIR"/*.asm; do
    [ -f "$asm" ] || continue
    name=$(basename "$asm" .asm)
    hex=$(sh "$ORACLE" --prelude "$asm") || { echo "gen/byte_templates: cannot assemble $name" >&2; exit 1; }
    printf '%s' "$hex" | fold -w 64 > "$W/$name.hex"
    echo >> "$W/$name.hex"
    if [ -n "${REGEN_CHECK:-}" ]; then
        cmp -s "$W/$name.hex" "$DIR/$name.hex" || { echo "gen/byte_templates: stale or missing golden: $name.hex" >&2; bad=1; }
    else
        cp "$W/$name.hex" "$DIR/$name.hex"
    fi
done
exit $bad
