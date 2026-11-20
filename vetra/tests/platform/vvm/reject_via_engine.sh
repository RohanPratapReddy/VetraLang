#!/bin/sh
# reject_via_engine.sh : one rejected image through the interpreter verifier (the file-format boundary of vvm_verifier): the bad_magic case of tests/platform/vvm/interpreter is assembled, verified with `vmtool verify`,
# and the exit status and payload line are mapped by the same rules the VVM facade uses (status 65, check name `header`, launcher exit 65). Needs VMTOOL (else it is built; SKIP when it cannot be).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
D=$(mktemp -d "${TMPDIR:-/tmp}/vvmrej.XXXXXX") || exit 99
trap 'rm -rf "$D"' EXIT
if [ -z "${VMTOOL:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$D/prim") || { echo "SKIP reject_via_engine: no primitive compiler"; exit 0; }
    VMTOOL=$(PRIMITIVE=$PRIM sh "$VETRA/platform/vvm/interpreter/build.sh" "$D/vt") || { echo "SKIP reject_via_engine: no vmtool"; exit 0; }
fi
sh "$VETRA/platform/vvm/interpreter/tools/assemble.sh" "$VETRA/tests/platform/vvm/interpreter/verifier/reject/bad_magic.vasm" "$D/bad.vmar" || { echo "FAIL reject_via_engine: assemble"; exit 1; }
out=$("$VMTOOL" verify "$D/bad.vmar" 2>/dev/null); rc=$?
want=$(cat "$VETRA/tests/platform/vvm/interpreter/verifier/reject/bad_magic.expect")
[ "$rc" = 65 ] || { echo "FAIL reject_via_engine: exit $rc, want 65"; exit 1; }
[ "$out" = "$want" ] || { echo "FAIL reject_via_engine: payload '$out'"; exit 1; }
case $out in header:*) ;; *) echo "FAIL reject_via_engine: first check is not header"; exit 1 ;; esac
echo "ok reject_via_engine (65, $out)"
