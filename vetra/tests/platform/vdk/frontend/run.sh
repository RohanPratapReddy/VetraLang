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
sh "$HERE/build_unit.sh" "$HERE/parse_file_eol.vtra" "$RUN/parse_file_eol" || { echo "run.sh: end of line driver build failed"; exit 1; }
sh "$HERE/build_unit.sh" "$HERE/tokens_file.vtra" "$RUN/tokens_file" || { echo "run.sh: token driver build failed"; exit 1; }
sh "$HERE/build_unit.sh" "$HERE/tree_file.vtra" "$RUN/tree_file" || { echo "run.sh: tree driver build failed"; exit 1; }
# the corpus run fails (nonzero) when any valid file or doc block is rejected (residue must be 0) or a negative case differs
sh "$HERE/corpus.sh" "$RUN/parse_file" "$VETRA" "$DOCS" "${RESIDUE_LIST:-$RUN/residue.list}" "${CLASS_REPORT:-$RUN/classes.tsv}" || exit 1
sh "$HERE/token_roundtrip.sh" "$RUN/tokens_file" "$VETRA/platform/vdk/frontend" || exit 1
sh "$HERE/tree_roundtrip.sh" "$RUN/tokens_file" "$RUN/tree_file" "$VETRA/platform/vdk/frontend" || exit 1
find "$VETRA/tests/platform/vdk/seed" "$VETRA/tests/platform/vdk/compiler" "$VETRA/tests/platform/vdk/frontend" -name "*.vtra" | sort | awk "NR % 3 == 1" > "$RUN/difflist"
# unexplained token differences fail the run (listed level differences are in token_levels.table)
sh "$HERE/diff_tokens.sh" "$RUN/tokens_file" "$BOOT_COMPILER" "$RUN/difflist" || exit 1
find "$VETRA/tests/platform/vdk/seed" "$VETRA/tests/platform/vdk/compiler" -name "*.vtra" | sort | awk "NR % 5 == 2" | head -1200 > "$RUN/acclist"
# the compiler accepts but the front end rejects: fails; compiler syntax rejects that the front end accepts are findings (see docs/platform/vdk/20)
sh "$HERE/diff_accept.sh" "$RUN/parse_file" "$BOOT_COMPILER" "$RUN/acclist" || exit 1
# independent negative oracle: cases written from the documented rules
sh "$HERE/rules_negative.sh" "$RUN/parse_file" || exit 1
sh "$HERE/mutate.sh" "$RUN/parse_file" "$VETRA/tests/platform/vdk/seed/end_to_end" "$RUN/mut" "${MUTANTS:-600}" 1 || exit 1
sh "$HERE/build_unit.sh" "$HERE/convert_file.vtra" "$RUN/convert_file" || { echo "run.sh: converter build failed"; exit 1; }
sh "$HERE/build_unit.sh" "$HERE/inode_flags.vtra" "$RUN/inode_flags" || { echo "run.sh: inode flags build failed"; exit 1; }
sh "$HERE/quantity_literals.sh" "$RUN/convert_file" "$RUN/parse_file" || exit 1
sh "$HERE/compiler_suffix_families.sh" "$BOOT_COMPILER" || exit 1
sh "$HERE/convert.sh" "$RUN/convert_file" "$RUN/inode_flags" "$VETRA" || exit 1
sh "$HERE/compound_equal.sh" "$RUN/convert_file" || exit 1
sh "$HERE/operators.sh" "$RUN/convert_file" || exit 1
sh "$HERE/memory.sh" "$RUN/convert_file" "$VETRA" || exit 1
sh "$HERE/build_unit.sh" "$HERE/pack_file.vtra" "$RUN/pack_file" || { echo "run.sh: pack driver build failed"; exit 1; }
sh "$HERE/packs.sh" "$RUN/pack_file" "$RUN/convert_file" || exit 1
