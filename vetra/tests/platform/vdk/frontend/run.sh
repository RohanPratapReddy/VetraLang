#!/bin/sh
# run.sh : build the bootstrap compiler when BOOT_COMPILER is unset, build the syntax-only driver, check the grammar table against the catalog, run the corpus.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
DOCS=$(cd "$VETRA/.." && pwd)/docs
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/fetest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim" | tail -n 1) || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot; export BOOT_COMPILER
fi
sh "$VETRA/platform/vdk/frontend/gen_codes.sh" > /dev/null
sh "$VETRA/platform/vdk/frontend/check_grammar.sh" || exit 1
sh "$HERE/build_unit.sh" "$HERE/parse_file.vtra" "$RUN/parse_file" || { echo "run.sh: driver build failed"; exit 1; }
sh "$HERE/corpus.sh" "$RUN/parse_file" "$VETRA" "$DOCS" "${RESIDUE_LIST:-$RUN/residue.list}" || exit 1
sh "$HERE/build_unit.sh" "$HERE/convert_file.vtra" "$RUN/convert_file" || { echo "run.sh: converter build failed"; exit 1; }
sh "$HERE/build_unit.sh" "$HERE/inode_flags.vtra" "$RUN/inode_flags" || { echo "run.sh: inode flags build failed"; exit 1; }
sh "$HERE/convert.sh" "$RUN/convert_file" "$RUN/inode_flags" "$VETRA" || exit 1
sh "$HERE/memory.sh" "$RUN/convert_file" "$VETRA" || exit 1
sh "$HERE/build_unit.sh" "$HERE/pack_file.vtra" "$RUN/pack_file" || { echo "run.sh: pack driver build failed"; exit 1; }
sh "$HERE/packs.sh" "$RUN/pack_file" "$RUN/convert_file" || exit 1
