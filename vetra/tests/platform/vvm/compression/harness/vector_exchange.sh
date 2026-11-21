#!/bin/sh
# vector_exchange.sh [FIXTURE ...] : the vector exchange test. Every fixture (default fixtures/*.json) is a JSON file produced by the LLM side scripts with the fields blob_hex, input_hex, frame_hex, model_id_hex, block_len, filter and filter_arg. For each fixture a unit is made from vector_unit_template.vtra (fields filled with sed), built with the bootstrap compiler and run; the unit decodes the frame, re-encodes the input and compares the frame bytes, and attacks the frame. Prints the unit lines prefixed with the fixture name and "vectors: <n> fixtures, <f> failed"; exit 1 on any failure. Environment: BOOT_COMPILER (a ready compiler; else the toolchain script builds it), TMPDIR (scratch).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "vectors: no compiler"; exit 1; }
export BOOT_COMPILER
[ "$#" -gt 0 ] || set -- "$HERE"/fixtures/*.json
T=$(mktemp -d "${TMPDIR:-/tmp}/vectorexchange.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
field() { sed -n "s/^ *\"$2\": \"\{0,1\}\([0-9a-fA-F]*\)\"\{0,1\},\{0,1\} *\$/\1/p" "$1" | head -n 1; }
n=0; f=0
for fx in "$@"; do
    n=$((n + 1))
    name=$(basename "$fx" .json)
    ok=1
    for k in blob_hex input_hex frame_hex model_id_hex block_len filter filter_arg; do
        [ -n "$(field "$fx" $k)" ] || { echo "$name: missing field $k"; ok=0; }
    done
    if [ $ok = 1 ]; then
        sed "s/@BLOB@/$(field "$fx" blob_hex)/; s/@INPUT@/$(field "$fx" input_hex)/; s/@FRAME@/$(field "$fx" frame_hex)/; s/@MODELID@/$(field "$fx" model_id_hex)/; s/@BLOCKLEN@/$(field "$fx" block_len)/; s/@FILTERARG@/$(field "$fx" filter_arg)/; s/@FILTER@/$(field "$fx" filter)/" "$HERE/vector_unit_template.vtra" > "$T/$name.vtra"
        if sh "$HERE/build_unit.sh" "$T/$name.vtra" "$T/$name.bin" > "$T/$name.log" 2>&1; then
            "$T/$name.bin" > "$T/$name.out" 2>&1 || ok=0
            sed "s/^/$name: /" "$T/$name.out"
            grep -q '^fail ' "$T/$name.out" && ok=0
            [ "$(grep -c '^ok ' "$T/$name.out")" -ge 7 ] || ok=0
        else
            echo "$name: build failed"; cat "$T/$name.log"; ok=0
        fi
    fi
    [ $ok = 1 ] || f=$((f + 1))
done
echo "vectors: $n fixtures, $f failed"
[ "$f" -eq 0 ] && [ "$n" -gt 0 ]
