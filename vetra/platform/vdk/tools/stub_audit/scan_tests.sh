#!/bin/sh
# scan_tests.sh VETRA OUT : method 6, tests. Rows (kind weak_test | skip):
#  empty expectation files; test units that pin a stub answer; runners whose interpreter path is never configured (always SKIP(path-b));
#  scripts that skip when a host tool is missing (with the answer for this host); test folders whose units have no oracle file beside them.
V=${1:-.}; O=${2:-/dev/stdout}
cd "$V" || exit 2
export LC_ALL=C
: > "$O"
find tests -name '*.expect' -empty | sort | while read f; do
  case $f in tests/tools/*) continue;; esac
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$f" 1 "$(basename "$f")" weak_test low empty_expect "empty expectation file: the test asserts nothing on stdout (only the exit status); give it real expected output" >> "$O"
done
# tests that pin a stub answer
find tests -type f \( -name '*.vtra' -o -name '*.table' -o -name '*.expect' \) | sort | xargs grep -Hac -E '[A-Z][A-Z0-9_]*(NOT_IMPL|NOT_BUILT|NYI|UNIMPL|NOSYS|E_GATE)' 2>/dev/null | awk -F: '$2>0' | while IFS=: read f n; do
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$f" 1 "$(basename "$f")" weak_test medium test_pins_stub_answer "the test names a not-implemented status $n times, so it pins the stub answer; replace it by assertions on the real behaviour when the stub is implemented" >> "$O"
done
# runners that never configure the interpreter path
find tests -name '*.sh' | sort | while read f; do
  if grep -qE 'unset VTEST_PATH_B|VTEST_PATH_B= ' "$f" && ! grep -qE 'VTEST_PATH_B="?[a-z$]' "$f"; then
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$f" 1 "$(basename "$f")" skip medium runner_path_b_unset "runner unsets VTEST_PATH_B: every case prints SKIP(path-b) on this runner, the interpreter path is never exercised; configure a real interpret path" >> "$O"
  fi
done
grep -rn 'SKIP(path-b)' --include='*.sh' tests | grep -v 'tests/tools' | awk -F: -v OFS='\t' '{ print $1, $2, "SKIP(path-b)", "skip", "medium", "runner_path_b_note", "script documents that path B is always skipped (interpreter handles level zero only); exercise the interpreter path" }' >> "$O"
# host-tool conditional skips
grep -rnE 'echo "SKIP\(' --include='*.sh' tests | grep -v 'tests/tools' | while IFS=: read f ln rest; do
  tools=$(printf '%s' "$rest" | sed -n 's/.*for t in \([^;]*\); do.*/\1/p')
  [ -n "$tools" ] || tools=$(printf '%s' "$rest" | sed -n 's/.*command -v \([A-Za-z0-9_-]*\).*/\1/p')
  miss=""; for t in $tools; do command -v "$t" >/dev/null 2>&1 || miss="$miss $t"; done
  if [ -n "$miss" ]; then ans="SKIPS on this host, missing:$miss"; sv=medium; else ans="runs on this host"; sv=low; fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$f" "$ln" "skip_when_tool_missing" skip "$sv" tool_conditional_skip "script prints SKIP when a host tool is absent ($ans); the differential layer must not silently vanish" >> "$O"
done
# folders whose test units have no oracle beside them
find tests -name '*.vtra' | while read f; do
  b=${f%.vtra}
  grep -q '^\$fn:"main"' "$f" 2>/dev/null || continue
  [ -f "$b.parts" ] && continue
  n=0; for x in "$b".*; do [ -e "$x" ] && n=$((n+1)); done
  [ "$n" -le 1 ] && echo "$(dirname "$f")"
done | sort | uniq -c | awk -v OFS='\t' '{ n=$1; $1=""; sub(/^[ \t]+/,""); print $0, n, "units_without_oracle", "weak_test", "low", "unit_without_oracle_file", n " unit(s) with a main and no expectation, status, output, error or reject file beside them; confirm the harness table carries their oracle or add one" }' >> "$O"
# runners that call the case harness and never mention path B at all (implicitly unset)
grep -rl 'vtest.sh' --include='*.sh' tests | grep -v '^tests/tools/' | sort | xargs grep -L 'VTEST_PATH_B' | while read f; do
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$f" 1 "$(basename "$f")" skip low runner_path_b_implicit "runner calls the case harness without ever setting VTEST_PATH_B: the interpreter path prints SKIP(path-b) for every case; configure a real interpret path" >> "$O"
done
