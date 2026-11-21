#!/bin/sh
# run.sh [--selftest] [case ...] : the gate of the std/core data_structures library (foundational, adapter, graph store, tree, collection and fixed
# capacity containers, heap queue and stack): contract of the documents, generated parts and cases, known answer, model based, fuzz and differential units.
# Builds the bootstrap compiler unless BOOT_COMPILER is set, then runs tests/tools/vtest.sh on this folder with the build script beside it.
# With case names only those cases run. The contract layer matches the names of the export lists of the merged document with grep patterns; the
# `$state_*` names of its state machine structs begin with a dollar sign (an end of line anchor in a pattern), so those names are re-checked here with
# a fixed string search in GAPS.md. Symbols of the sections of the former documents other than the collection ones are accounted in their own sections.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
GATE=$HERE/../../support/runtime
GAPS=$VETRA/../docs/.vetra/std/core/data_structures/GAPS.md
export LC_ALL=C
contract() {   # contract TABLE
    out=$(sh "$GATE/contract.sh" data_structures std-data-structures-library "$1" 2>&1)
    printf '%s\n' "$out" | while IFS= read -r line; do
        case $line in
        'contract:'*) ;;
        'UNACCOUNTED '*) sec=${line##*(}; sec=${sec%%)*}; sec=${sec#*#}; sec=${sec%%.*}
            # only the collection sections 46 to 85 (collections and the fixed capacity containers) are held to the accounting rule
            case $sec in
            4[6-9]|5[0-9]|6[0-9]|7[0-9]|8[0-5])
                case $line in
                'UNACCOUNTED $state_'*) sym=${line#UNACCOUNTED }; sym=${sym%% *}
                    grep -qF -- "$sym" "$GAPS" || echo "$line" ;;
                *) echo "$line" ;;
                esac ;;
            esac ;;
        *) echo "$line" ;;
        esac
    done > "${TMPDIR:-/tmp}/data_structures_contract.$$"
    bad=$(wc -l < "${TMPDIR:-/tmp}/data_structures_contract.$$")
    cat "${TMPDIR:-/tmp}/data_structures_contract.$$"
    rm -f "${TMPDIR:-/tmp}/data_structures_contract.$$"
    echo "contract $(basename "$1" .table): $bad violations"
    [ "$bad" -eq 0 ]
}
rc=0
if [ "${1:-}" = "--selftest" ]; then
    RUN=$(mktemp -d "${TMPDIR:-/tmp}/stddatastruct.XXXXXX") || exit 99
    trap 'rm -rf "$RUN"' EXIT
    # a table with an unknown symbol must fail the contract layer
    { cat "$HERE/contract.table"; echo "no_such_symbol_anywhere|selftest"; } > "$RUN/table"
    sh "$GATE/contract.sh" data_structures std-data-structures-library "$RUN/table" > /dev/null 2>&1 && { echo "selftest: an unknown symbol was accepted"; rc=1; }
    sh "$HERE/doc_census.sh" > /dev/null 2>&1 || { echo "selftest: doc census"; rc=1; }
    sh "$HERE/selftest.sh" || rc=1
    [ $rc -eq 0 ] && echo "data_structures selftest: ok"
    exit $rc
fi
if [ -z "${BOOT_COMPILER:-}" ]; then
    RUN=$(mktemp -d "${TMPDIR:-/tmp}/stddatastruct.XXXXXX") || exit 99
    trap 'rm -rf "$RUN"' EXIT
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
if [ "$#" -eq 0 ]; then
    contract "$HERE/contract.table" || rc=1
    contract "$HERE/contract_container_usage.table" || rc=1
    # generated parts: every <name>.stamp of the parts folder is regenerated and compared with the committed <name>.vtra (tests/tools/stamp.awk)
    D=$VETRA/std/core/data_structures/stamped
    for t in "$D"/*.stamp; do
        [ -f "$t" ] || continue
        b=$(basename "$t" .stamp)
        awk -f "$VETRA/tests/tools/stamp.awk" -v list="$D/stamp.list" -v template="$b.stamp" "$t" | cmp -s - "$D/$b.vtra" || { echo "DRIFT std/core/data_structures/stamped/$b.vtra"; rc=1; }
    done
    for g in "$HERE"/gen_*.sh; do
        [ -f "$g" ] || continue
        sh "$g" --check || rc=1
    done
    sh "$HERE/doc_census.sh" || rc=1
fi
export VTEST_NESTED=1
sh "$VETRA/tests/tools/vtest.sh" "$HERE" "$@" || rc=1
exit $rc
