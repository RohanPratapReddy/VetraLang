#!/bin/sh
# tests/platform/vvm/interpreter/run.sh : the single test runner of the interpreter engine (POSIX sh + coreutils + awk + binutils).
# Usage: sh tests/platform/vvm/interpreter/run.sh [layer ...]        (default: every tests/platform/vvm/interpreter/*/run.sh, in name order)
# Builds the primitive compiler and vmtool once into a temp dir unless PRIMITIVE and VMTOOL are preset; exports both and TMPDIR.
# Exit 0 only if every layer exited 0 and at least one layer ran.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
STRAY_BEFORE=$(git -C "$ROOT" status --porcelain --untracked-files=all 2>/dev/null | grep "^??" | LC_ALL=C sort)
base_tmp=${TMPDIR:-/tmp}
mkdir -p "$base_tmp" || exit 99
RUN_DIR=$(mktemp -d "$base_tmp/interpreter-tests.XXXXXX") || exit 99
trap 'rm -rf "$RUN_DIR"' EXIT
trap 'exit 130' INT TERM
TMPDIR=$RUN_DIR/tmp
mkdir -p "$TMPDIR"
export TMPDIR
if [ -z "${PRIMITIVE:-}" ]; then
    PRIMITIVE=$(sh "$ROOT/platform/vdk/seed/build.sh" release "$RUN_DIR/build") || { echo "run.sh: primitive build FAILED" >&2; exit 1; }
fi
if [ -z "${VMTOOL:-}" ]; then
    VMTOOL=$(PRIMITIVE=$PRIMITIVE sh "$ROOT/platform/vvm/interpreter/build.sh" "$RUN_DIR/build") || { echo "run.sh: vmtool build FAILED" >&2; exit 1; }
fi
export PRIMITIVE VMTOOL
if [ "$#" -gt 0 ]; then LAYERS=$*; else LAYERS=$(cd "$HERE" && for d in */; do [ -f "$d/run.sh" ] && echo "${d%/}"; done); fi
ran=0
failed=""
for l in $LAYERS; do
    script=$HERE/$l/run.sh
    if [ ! -f "$script" ]; then echo "run.sh: no such layer: $l" >&2; failed="$failed $l"; continue; fi
    ran=$((ran + 1))
    echo "== layer $l"
    if ! sh "$script"; then failed="$failed $l"; fi
done
STRAY_AFTER=$(git -C "$ROOT" status --porcelain --untracked-files=all 2>/dev/null | grep "^??" | LC_ALL=C sort)
STRAY_NEW=$(printf "%s\n" "$STRAY_BEFORE" > "$RUN_DIR/sb"; printf "%s\n" "$STRAY_AFTER" | LC_ALL=C comm -13 "$RUN_DIR/sb" - | grep -v "^$" | grep -v "^?? vetra/bootstrap/\|^?? vetra/tests/platform/vdk/compiler/\|^?? vetra/engines/\(fs\|compiler\)")
if [ -n "$STRAY_NEW" ]; then echo "FAIL tree: the run left new untracked files in the repository: $STRAY_NEW"; failed="$failed tree"; fi
echo "----"
if [ "$ran" -eq 0 ]; then echo "SUMMARY: no layer ran"; exit 1; fi
if [ -n "$failed" ]; then echo "SUMMARY: $ran layer(s) run, FAILED:$failed"; exit 1; fi
echo "SUMMARY: $ran layer(s) run, all passed"
exit 0
