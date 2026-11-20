#!/bin/sh
# Moves compiler, interpreter, executor and debugger code under platform/vdk and platform/vvm
# and rewrites every path reference. Dry run by default; --apply performs it.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=${VETRA:-$(cd "$HERE/../../.." && pwd)}
REPO=$(cd "$VETRA/.." && pwd)
APPLY=0
[ "${1:-}" = "--apply" ] && APPLY=1

# old-path new-path (relative to vetra/)
MAP='bootstrap/src/compiler platform/vdk/compiler/parts
bootstrap/src/bootstrap_compiler.vtra platform/vdk/compiler/unit/bootstrap_compiler.vtra
bootstrap/src/verify_reproducibility.vtra platform/vdk/compiler/unit/verify_reproducibility.vtra
bootstrap/primitive platform/vdk/seed
bootstrap/build_chain.sh platform/vdk/compiler/build_chain.sh
bootstrap/README.md platform/vdk/compiler/README.md
bootstrap/spec platform/vdk/compiler/spec
bootstrap/tools platform/vdk/tools
bootstrap/gate platform/vdk/gate
bootstrap/lib platform/vdk/lib
engines/compilation platform/vdk/compilation
engines/translational platform/vdk/translational
engines/interpreter platform/vvm/interpreter
engines/execution platform/vvm/executor
engines/debug platform/vvm/debugger
tests/primitive tests/platform/vdk/seed
tests/bootstrap_compiler tests/platform/vdk/compiler
tests/interpreter tests/platform/vvm/interpreter
tests/engines/interpreter tests/platform/vvm/interpreter_engine
tests/engines/execution tests/platform/vvm/executor
tests/engines/debug tests/platform/vvm/debugger
tests/engines/compilation tests/platform/vdk/compilation
tests/engines/translational tests/platform/vdk/translational'

cd "$VETRA"
if [ "$APPLY" = 0 ]; then
  echo "$MAP" | while read -r o n; do [ -e "$o" ] && echo "mv $o -> $n"; done
  echo "(dry run; pass --apply)"; exit 0
fi
echo "$MAP" | while read -r o n; do
  [ -e "$o" ] || continue
  mkdir -p "$(dirname "$n")"
  git mv "$o" "$n"
done
find bootstrap -depth -type d -empty -exec rmdir {} \; 2>/dev/null || true
# rewrite references: tests/engines rules first so engines/<x> rules cannot capture them
SED=$(mktemp)
echo 's#bt=(\.\./){5}bootstrap/lib#bt=../../../../../../../platform/vdk/lib#g' > "$SED"
{ echo "$MAP" | grep '^tests/engines'; echo "$MAP" | grep -v '^tests/engines'; } |
  awk '{r="s#(^|[^A-Za-z0-9_-])" $1 "([^A-Za-z0-9_-]|$)#\\1" $2 "\\2#g"; print r; print r}' >> "$SED"
grep -rIlE 'bootstrap/|engines/|tests/(primitive|bootstrap_compiler|interpreter)' "$VETRA" "$REPO/docs" "$REPO/README.md" 2>/dev/null |
  grep -v -e '/docs/adv-math-calc/' -e '/docs/vetra/targets.md' -e '/\.git/' -e '/\.dmp' -e 'migrate_paths.sh' |
  while read -r f; do sed -E -i -f "$SED" "$f"; done
rm -f "$SED"
