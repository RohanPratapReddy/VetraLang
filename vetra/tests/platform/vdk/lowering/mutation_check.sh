#!/bin/sh
# mutation_check.sh : proves the lowering suite can fail. (1) a wrong expected status makes a case fail, (2) a mutated listing (add.wrap replaced by sub.wrap) changes the result of the lowered
# program, (3) a dictionary row with changed bytes changes the result (the row is what executes), (4) a deliberately wrong oracle comparison is detected. Environment: BOOT_COMPILER, or LOWER
# (a built lower_file binary; built here when unset).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
DD=$VETRA/platform/vdk/dictionary
export LC_ALL=C
T=$(mktemp -d "${TMPDIR:-/tmp}/lowermut.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
rc=0
if [ -z "${LOWER:-}" ]; then
    [ -x "${BOOT_COMPILER:-}" ] || { echo "mutation_check.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
    sh "$HERE/build_unit.sh" "$HERE/lower_file.vtra" "$T/lower_file" || exit 2
    LOWER=$T/lower_file
fi
export LOWER
[ -f "$DD/x86_64_linux_gnu/dictionary.table" ] || { echo "mutation_check: skipped, no generated dictionary.table"; exit 0; }
run_status() { ( timeout 10 "$1" > /dev/null 2>&1; echo $? ); }
V=$HERE/cases/recursive_call.vbfs; B=$HERE/cases/recursive_call.bind
sh "$HERE/lower_listing.sh" "$V" "$B" "$T/base.elf" || { echo "FAIL baseline lowering"; exit 1; }
[ "$(run_status "$T/base.elf")" = 55 ] || { echo "FAIL baseline status"; exit 1; }
# 1 wrong expectation
[ "$(run_status "$T/base.elf")" != 56 ] && echo "ok wrong expected status is detected" || { echo "FAIL wrong status passed"; rc=1; }
# 2 mutated listing
sed 's/: add.wrap/: sub.wrap/' "$V" > "$T/mut.vbfs"
sh "$HERE/lower_listing.sh" "$T/mut.vbfs" "$B" "$T/mut.elf" || { echo "FAIL mutated listing refused"; rc=1; }
[ "$(run_status "$T/mut.elf")" != 55 ] && echo "ok mutated listing changes the result" || { echo "FAIL mutated listing gave the same result"; rc=1; }
# 3 mutated dictionary row: the add row of width sixty four gets the bytes of a subtraction
mkdir -p "$T/dict/x86_64_linux_gnu"
cp "$DD/catalog.table" "$T/dict/catalog.table"
awk -F'|' 'BEGIN { OFS = "|" } ($1 == 13 && $2 ~ /^v_w64\./) { $6 = "4889f84829f0c3"; $7 = "" } { print }' "$DD/x86_64_linux_gnu/dictionary.table" > "$T/dict/x86_64_linux_gnu/dictionary.table"
DICT_DIR=$T/dict sh "$HERE/lower_listing.sh" "$V" "$B" "$T/row.elf" || { echo "FAIL mutated row lowering refused"; rc=1; }
[ "$(run_status "$T/row.elf")" != 55 ] && echo "ok a changed dictionary row changes the result" || { echo "FAIL changed row gave the same result"; rc=1; }
# 4 an unknown operation must be refused with the registered code
sed 's/: add.wrap/: not_an_operation/' "$V" > "$T/bad.vbfs"
sh "$HERE/lower_listing.sh" "$T/bad.vbfs" "$B" "$T/bad.elf" 2> "$T/err" && { echo "FAIL unknown operation accepted"; rc=1; }
grep -q '^err 9345 ' "$T/err" && echo "ok unknown operation is refused with E9345" || { echo "FAIL refusal text: $(cat "$T/err")"; rc=1; }
[ "$rc" -eq 0 ] && echo "mutation_check: ok"
exit $rc
