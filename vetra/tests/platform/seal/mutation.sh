#!/bin/sh
# mutation.sh : the seal suite must fail when an oracle constant or an expectation is wrong. Copies oracle_vectors to a scratch suite, changes one
# known answer in the unit (and, in a second run, one line of the expectation) and requires vtest.sh to report failure. Environment: BOOT_COMPILER.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
[ -x "${BOOT_COMPILER:-}" ] || { echo "mutation.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
T=$(mktemp -d "${TMPDIR:-/tmp}/sealmut.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
rc=0
mkdir "$T/a" "$T/b"
# mutation one: the first expected section key loses one nibble
first=$(sed -n 's/.*ck_ok("section_key_0", tk_hexeq(sk\[0:32\], "\([0-9a-f]*\)")).*/\1/p' "$HERE/oracle_vectors.vtra")
bad=$(printf '%s' "$first" | sed 's/^./0/; s/^00/01/')
sed "s/$first/$bad/" "$HERE/oracle_vectors.vtra" > "$T/a/oracle_vectors.vtra"
cp "$HERE/oracle_vectors.expect" "$T/a/"
sh "$VETRA/tests/tools/vtest.sh" "$T/a" > "$T/out" 2>&1 && { echo "mutation.sh: a wrong known answer passed"; rc=1; }
# mutation two: a wrong expectation line
cp "$HERE/oracle_vectors.vtra" "$T/b/"
sed 's/^ok wrap_ct_3$/fail wrap_ct_3/' "$HERE/oracle_vectors.expect" > "$T/b/oracle_vectors.expect"
sh "$VETRA/tests/tools/vtest.sh" "$T/b" > "$T/out" 2>&1 && { echo "mutation.sh: a wrong expectation passed"; rc=1; }
[ "$rc" -eq 0 ] && echo "mutation: ok"
exit $rc
