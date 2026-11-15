#!/bin/sh
# selftest.sh : proof that the layer can fail. The faithful run must pass; a copy of the unit directory with one character of the expected
# tree changed must make run.sh fail with the output-differs text.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
tmp=$(mktemp -d "${TMPDIR:-/tmp}/memfront-selftest.XXXXXX") || exit 99
trap 'rm -rf "$tmp"' EXIT
sh "$HERE/run.sh" > "$tmp/good.out" 2>&1 || { echo "selftest: the faithful run failed"; cat "$tmp/good.out"; exit 1; }
mkdir -p "$tmp/units"
cp "$HERE"/units/*.vtra "$tmp/units/"
for f in "$HERE"/units/*.out; do sed 's/slot=12/slot=13/' "$f" > "$tmp/units/$(basename "$f")"; done
if UNITS=$tmp/units sh "$HERE/run.sh" > "$tmp/bad.out" 2>&1; then echo "selftest: a corrupted expectation was accepted"; exit 1; fi
grep -q "output differs" "$tmp/bad.out" || { echo "selftest: the failure has the wrong text"; cat "$tmp/bad.out"; exit 1; }
echo "ladder_memory_front selftest: ok"
