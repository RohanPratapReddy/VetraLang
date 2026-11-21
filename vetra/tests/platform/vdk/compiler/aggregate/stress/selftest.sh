#!/bin/sh
# selftest.sh : proof that the layer can fail. (1) the faithful run passes; (2) with every expectation corrupted (STRESS_CORRUPT) each generated
# family fails; (3) a candidate that accepts what it must reject, (4) one that leaves an output file behind after an error, (5) one that crashes on
# some inputs, and (6) one whose binaries differ between runs are each caught. Wrapper candidates call the real compiler.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
tmp=$(mktemp -d "${TMPDIR:-/tmp}/aggstress-selftest.XXXXXX") || exit 99
trap 'rm -rf "$tmp"' EXIT
fail() { echo "selftest: $*"; exit 1; }
export STRESS_NO_CHAIN=1 STRESS_FUZZ_N=150 STRESS_SCALE=5
# build the real candidate once
ROOT=$(cd "$HERE/../../../../../../" && pwd)
PRIMITIVE=${PRIMITIVE:-$(sh "$ROOT/platform/vdk/seed/build.sh" release "$tmp/pb")} || fail "primitive build"
export PRIMITIVE
"$PRIMITIVE" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$tmp/real" --arena-mb 64 || fail "candidate build"
CANDIDATE=$tmp/real sh "$HERE/run.sh" structs big params fnptr enum expr recur limits hand fuzz > "$tmp/good.out" 2>&1 || { cat "$tmp/good.out"; fail "the faithful run failed"; }
STRESS_CORRUPT=1 CANDIDATE=$tmp/real sh "$HERE/run.sh" structs big params fnptr enum expr recur limits > "$tmp/bad.out" 2>&1 && fail "corrupted expectations were accepted"
for fam in structs big params fnptr enum expr recur limits; do grep -q "FAIL aggregate_stress/$fam/" "$tmp/bad.out" || fail "family $fam did not fail on a corrupted expectation"; done
# wrappers: output file name is the argument after -o
cat > "$tmp/lenient" <<EOS
#!/bin/sh
"$tmp/real" "\$@"; rc=\$?
if [ \$rc = 1 ]; then while [ \$# -gt 0 ]; do [ "\$1" = -o ] && cp "$tmp/real" "\$2"; shift; done; exit 0; fi
exit \$rc
EOS
cat > "$tmp/leftover" <<EOS
#!/bin/sh
"$tmp/real" "\$@"; rc=\$?
if [ \$rc = 1 ]; then while [ \$# -gt 0 ]; do [ "\$1" = -o ] && echo junk > "\$2"; shift; done; fi
exit \$rc
EOS
cat > "$tmp/crashy" <<EOS
#!/bin/sh
n=\$(cksum < "\$1" | cut -d' ' -f1)
[ \$((n % 5)) = 0 ] && kill -SEGV \$\$
exec "$tmp/real" "\$@"
EOS
cat > "$tmp/flaky" <<EOS
#!/bin/sh
"$tmp/real" "\$@"; rc=\$?
case "\$(pwd)" in */alt) if [ \$rc = 0 ]; then while [ \$# -gt 0 ]; do [ "\$1" = -o ] && printf x >> "\$2"; shift; done; fi ;; esac
exit \$rc
EOS
chmod +x "$tmp/lenient" "$tmp/leftover" "$tmp/crashy" "$tmp/flaky"
CANDIDATE=$tmp/lenient sh "$HERE/run.sh" diag limits > "$tmp/o1" 2>&1 && fail "a lenient candidate was accepted"
grep -q "rejection expected" "$tmp/o1" || fail "the lenient candidate failed for the wrong reason"
CANDIDATE=$tmp/leftover sh "$HERE/run.sh" diag fuzz > "$tmp/o2" 2>&1 && fail "a candidate leaving output files was accepted"
grep -q "output file created" "$tmp/o2" || fail "the leftover candidate failed for the wrong reason"
CANDIDATE=$tmp/crashy sh "$HERE/run.sh" fuzz > "$tmp/o3" 2>&1 && fail "a crashing candidate was accepted"
grep -q "signal or hang" "$tmp/o3" || fail "the crashing candidate failed for the wrong reason"
CANDIDATE=$tmp/flaky sh "$HERE/run.sh" structs > "$tmp/o4" 2>&1 && fail "a nondeterministic candidate was accepted"
grep -q "not deterministic" "$tmp/o4" || fail "the flaky candidate failed for the wrong reason"
echo "aggregate_stress selftest: ok"
