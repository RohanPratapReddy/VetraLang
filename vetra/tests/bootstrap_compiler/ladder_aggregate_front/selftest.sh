#!/bin/sh
# selftest.sh : proof that the layer can fail. The faithful run must pass; a copy of the cases with one expected number changed must make run.sh fail
# with the "tree differs" text, and a copy with one character of a rejection line changed must fail with the diagnostic text.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
tmp=$(mktemp -d "${TMPDIR:-/tmp}/aggfront-selftest.XXXXXX") || exit 99
trap 'rm -rf "$tmp"' EXIT
sh "$HERE/run.sh" > "$tmp/good.out" 2>&1 || { echo "selftest: the faithful run failed"; cat "$tmp/good.out"; exit 1; }
mkdir -p "$tmp/cases"
cp "$HERE"/cases/* "$tmp/cases/"
for f in "$tmp"/cases/*.tree; do sed 's/offset=8/offset=9/' "$f" > "$f.x" && mv "$f.x" "$f"; done
if CASES=$tmp/cases sh "$HERE/run.sh" > "$tmp/bad.out" 2>&1; then echo "selftest: a corrupted tree was accepted"; exit 1; fi
grep -q "tree differs" "$tmp/bad.out" || { echo "selftest: the failure has the wrong text"; cat "$tmp/bad.out"; exit 1; }
cp "$HERE"/cases/* "$tmp/cases/"
for f in "$tmp"/cases/*.rej; do sed 's/struct/strukt/' "$f" > "$f.x" && mv "$f.x" "$f"; done
if CASES=$tmp/cases sh "$HERE/run.sh" > "$tmp/bad2.out" 2>&1; then echo "selftest: a corrupted rejection was accepted"; exit 1; fi
grep -q "diagnostic" "$tmp/bad2.out" || { echo "selftest: the rejection failure has the wrong text"; cat "$tmp/bad2.out"; exit 1; }
echo "ladder_aggregate_front selftest: ok"
