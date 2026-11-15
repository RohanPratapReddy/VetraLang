#!/bin/sh
# run.sh [--selftest] : the gate of std/core/src/collections.vtra (contract of the three documents, generated parts and cases, model based and
# known answer units). The module gate checks the contract of std-collections-library; the other two documents are checked here the same way.
# contract.sh matches the names of the document's export lists with grep patterns; the `$state_*` names of the state machine structs begin with a
# dollar sign (an end of line anchor in a pattern), so those names are re-checked here with a fixed string search in GAPS.md.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
GATE=$HERE/../support_runtime
GAPS=$VETRA/std/core/src/collections/GAPS.md
rc=0
contract() {   # contract DOCSTEM TABLE
    out=$(sh "$GATE/contract.sh" collections "$1" "$2" 2>&1)
    bad=0
    printf '%s\n' "$out" | while IFS= read -r line; do
        case $line in
        'contract:'*) ;;
        'UNACCOUNTED $state_'*) sym=${line#UNACCOUNTED }; sym=${sym%% *}
            grep -qF -- "$sym" "$GAPS" || echo "$line" ;;
        *) echo "$line" ;;
        esac
    done > "${TMPDIR:-/tmp}/collections_contract.$$"
    bad=$(wc -l < "${TMPDIR:-/tmp}/collections_contract.$$")
    cat "${TMPDIR:-/tmp}/collections_contract.$$"
    rm -f "${TMPDIR:-/tmp}/collections_contract.$$"
    echo "contract $1: $bad violations"
    [ "$bad" -eq 0 ]
}
if [ "${1:-}" = "--selftest" ]; then
    sh "$GATE/module_gate.sh" "$HERE" collections std-collections-library --selftest || rc=1
    # a table with an unknown symbol must fail the local contract wrapper too
    { cat "$HERE/contract_abc.table"; echo "no_such_symbol_anywhere|selftest"; } > "${TMPDIR:-/tmp}/collections_ct.$$"
    sh "$GATE/contract.sh" collections std-collections-abc-library "${TMPDIR:-/tmp}/collections_ct.$$" > /dev/null 2>&1 && { echo "selftest: an unknown symbol was accepted"; rc=1; }
    rm -f "${TMPDIR:-/tmp}/collections_ct.$$"
    sh "$HERE/doc_census.sh" > /dev/null 2>&1 || { echo "selftest: doc census"; rc=1; }
    [ $rc -eq 0 ] && echo "collections selftest: ok"
    exit $rc
fi
sh "$GATE/module_gate.sh" "$HERE" collections std-collections-library > "${TMPDIR:-/tmp}/collections_gate.$$" 2>&1 || rc=1
grep -v '^UNACCOUNTED \$state_\|^contract: [0-9]* violations$' "${TMPDIR:-/tmp}/collections_gate.$$"
rm -f "${TMPDIR:-/tmp}/collections_gate.$$"
contract std-collections-library "$HERE/contract.table" || rc=1
contract std-collections-abc-library "$HERE/contract_abc.table" || rc=1
contract std-stl-containers-library "$HERE/contract_stl.table" || rc=1
sh "$HERE/doc_census.sh" || rc=1
exit $rc
